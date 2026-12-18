import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {
  buildDocs,
  readPngDimensions,
  rewriteOpenPonkUri,
  slugify,
} from './build-docs.mjs';

function makeMinimalPng(width, height) {
  const buf = Buffer.alloc(24);
  Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]).copy(buf, 0);
  buf.writeUInt32BE(13, 8);
  buf.write('IHDR', 12, 'ascii');
  buf.writeUInt32BE(width, 16);
  buf.writeUInt32BE(height, 20);
  return buf;
}

function writeFile(filePath, content) {
  fs.mkdirSync(path.dirname(filePath), { recursive: true });
  fs.writeFileSync(filePath, content);
}

function withTempWorkspace(fn) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'openponk-docs-test-'));
  try {
    return fn(dir);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

function createFixture(root) {
  const coreDir = path.join(root, 'openponk', 'docs', 'user-guide');
  const pluginA = path.join(root, 'plugin-b', 'docs', 'user-guide');
  const pluginB = path.join(root, 'plugin-a', 'docs', 'user-guide');
  const outDir = path.join(root, 'out');

  writeFile(
    path.join(coreDir, 'toc.json'),
    JSON.stringify({
      version: 1,
      topics: [
        {
          id: 'getting-started',
          title: 'Getting Started',
          file: 'getting-started.md',
          widget: 'quick-setup',
        },
        {
          id: 'settings',
          title: 'Settings',
          file: 'settings.md',
        },
        {
          id: 'notations',
          title: 'Modeling Notations',
          index: true,
          description: 'Pick a notation below.',
          emptyMessage: 'No notations installed.',
          children: [],
        },
      ],
    }),
  );

  writeFile(
    path.join(coreDir, 'getting-started.md'),
    [
      '# Getting Started',
      '',
      'Open [Project Browser](openponk://action/new-project) or read [Settings](settings.md).',
      '',
      '![Workbench](images/workbench.png)',
      '',
      '## Key Shortcuts',
      '',
      '| Key | Meaning |',
      '| --- | --- |',
      '| **`?`** | Help with `a | b` pipe |',
      '',
      '- Top item',
      '  - Nested item',
      '    - Deep item',
      '',
      '1. First',
      '2. Second',
      '',
    ].join('\n'),
  );

  writeFile(
    path.join(coreDir, 'settings.md'),
    [
      '# Settings',
      '',
      'Back to [Getting Started](getting-started.md).',
      'Try [Dark](openponk://action/theme/dark) or [Example](openponk://template/OPDemoPlugin/Car%20Rental).',
      '',
      '![Solo](images/solo.png)',
      '',
    ].join('\n'),
  );

  writeFile(path.join(coreDir, 'images', 'workbench.png'), makeMinimalPng(800, 500));
  writeFile(path.join(coreDir, 'images', 'workbench-dark.png'), makeMinimalPng(800, 500));
  writeFile(path.join(coreDir, 'images', 'solo.png'), makeMinimalPng(320, 200));
  writeFile(path.join(coreDir, 'images', 'unused.png'), makeMinimalPng(100, 100));

  writeFile(
    path.join(pluginA, 'notations', 'zeta.json'),
    JSON.stringify({
      id: 'zeta',
      title: 'Zeta Notation',
      file: 'notations/zeta.md',
      pluginClass: 'OPZetaPlugin',
      parent: 'notations',
      order: 20,
      description: 'Second notation by order.',
    }),
  );
  writeFile(
    path.join(pluginA, 'notations', 'zeta.md'),
    [
      '# Zeta Notation',
      '',
      'See [Alpha](alpha.md) and [Getting Started](../getting-started.md) and [Settings](../settings.md).',
      '',
      '![Zeta diagram](../images/notation-zeta.png)',
      '',
    ].join('\n'),
  );
  writeFile(path.join(pluginA, 'images', 'notation-zeta.png'), makeMinimalPng(600, 300));
  writeFile(path.join(pluginA, 'images', 'notation-zeta-dark-canvas.png'), makeMinimalPng(600, 300));

  writeFile(
    path.join(pluginB, 'notations', 'alpha.json'),
    JSON.stringify({
      id: 'alpha',
      title: 'Alpha Notation',
      file: 'notations/alpha.md',
      pluginClass: 'OPAlphaPlugin',
      parent: 'notations',
      order: 10,
      description: 'First notation by order.',
    }),
  );
  writeFile(
    path.join(pluginB, 'notations', 'alpha.md'),
    '# Alpha Notation\n\nSimple intro with *emphasis* and **bold**.\n',
  );

  return { coreDir, pluginDirs: [pluginA, pluginB], outDir };
}

describe('build-docs helpers', () => {
  it('slugifies headings consistently', () => {
    assert.equal(slugify('Projects, Models, and Diagrams'), 'projects-models-and-diagrams');
    assert.equal(slugify('Canvas & Zoom Bar'), 'canvas-zoom-bar');
    assert.equal(slugify('OntoUML UFO-A'), 'ontouml-ufo-a');
  });

  it('reads PNG dimensions and rejects non-PNG buffers', () => {
    assert.deepEqual(readPngDimensions(makeMinimalPng(640, 480)), { width: 640, height: 480 });
    assert.throws(() => readPngDimensions(Buffer.from('not a png')), /Invalid PNG/);
  });

  it('maps allowlisted openponk:// URIs and rejects unknown ones', () => {
    assert.match(rewriteOpenPonkUri('openponk://action/new-project').hint, /Project Browser|New project/i);
    assert.match(rewriteOpenPonkUri('openponk://template/OPDemoPlugin/Car%20Rental').hint, /Car Rental/);
    assert.throws(() => rewriteOpenPonkUri('openponk://eval/1+1'), /Unsupported openponk:\/\//);
  });
});

describe('buildDocs end-to-end', () => {
  it('builds core + sorted plugin overlays, rewrites links, pairs dark images, and skips unused PNGs', () => {
    withTempWorkspace((root) => {
      const { coreDir, pluginDirs, outDir } = createFixture(root);
      writeFile(path.join(outDir, 'stale.html'), 'old');

      const result = buildDocs({ coreDir, pluginDirs, outDir, siteRoot: 'https://openponk.org' });
      assert.equal(result.pagesWritten, 5);
      assert.equal(fs.existsSync(path.join(outDir, 'stale.html')), false);

      const indexHtml = fs.readFileSync(path.join(outDir, 'index.html'), 'utf8');
      assert.match(indexHtml, /<link rel="canonical" href="https:\/\/openponk\.org\/docs\/user\/">/);
      assert.match(indexHtml, /<span class="op-app-action"[^>]*>Project Browser<\/span>/);
      assert.match(indexHtml, /href="settings\.html"/);
      assert.match(indexHtml, /class="img-light" src="images\/workbench\.png"[^>]*width="800" height="500"/);
      assert.match(indexHtml, /class="img-dark" src="images\/workbench-dark\.png"[^>]*aria-hidden="true"/);
      assert.match(indexHtml, /<strong><code>\?<\/code><\/strong>/);
      assert.match(indexHtml, /Help with <code>a \| b<\/code> pipe/);
      assert.match(indexHtml, /<ul>[\s\S]*<li>Top item[\s\S]*<ul>[\s\S]*<li>Nested item/);
      assert.match(indexHtml, /<ol>[\s\S]*<li>First<\/li>[\s\S]*<li>Second<\/li>[\s\S]*<\/ol>/);
      assert.match(indexHtml, /doc-note/);
      assert.doesNotMatch(indexHtml, /href="openponk:\/\//);
      assert.doesNotMatch(indexHtml, /href="[^"]*\.md"/);
      assert.equal(indexHtml.includes('\r'), false);

      const settingsHtml = fs.readFileSync(path.join(outDir, 'settings.html'), 'utf8');
      assert.match(settingsHtml, /href="index\.html"/);
      assert.match(settingsHtml, /src="images\/solo\.png"[^>]*width="320" height="200"/);
      assert.doesNotMatch(settingsHtml, /solo-dark/);

      const notationsIndex = fs.readFileSync(path.join(outDir, 'notations', 'index.html'), 'utf8');
      assert.ok(
        notationsIndex.indexOf('Alpha Notation') < notationsIndex.indexOf('Zeta Notation'),
        'Notations must be ordered by manifest order field',
      );
      assert.match(notationsIndex, /notation-zeta\.png/);

      const zetaHtml = fs.readFileSync(path.join(outDir, 'notations', 'zeta.html'), 'utf8');
      assert.match(zetaHtml, /href="alpha\.html"/);
      assert.match(zetaHtml, /href="\.\.\/index\.html"/);
      assert.match(zetaHtml, /href="\.\.\/settings\.html"/);
      assert.match(zetaHtml, /src="\.\.\/images\/notation-zeta-dark-canvas\.png"/);

      assert.equal(fs.existsSync(path.join(outDir, 'images', 'workbench.png')), true);
      assert.equal(fs.existsSync(path.join(outDir, 'images', 'workbench-dark.png')), true);
      assert.equal(fs.existsSync(path.join(outDir, 'images', 'notation-zeta-dark-canvas.png')), true);
      assert.equal(fs.existsSync(path.join(outDir, 'images', 'unused.png')), false);

      const searchJs = fs.readFileSync(path.join(outDir, 'search-index.js'), 'utf8');
      assert.ok(searchJs.startsWith('window.OPENPONK_DOCS_INDEX = '));
      assert.match(searchJs, /"notations\/zeta\.html"/);
    });
  });

  it('rejects duplicate notation IDs across plugin directories', () => {
    withTempWorkspace((root) => {
      const { coreDir, pluginDirs, outDir } = createFixture(root);
      const dupPlugin = path.join(root, 'plugin-dup', 'docs', 'user-guide');
      writeFile(
        path.join(dupPlugin, 'notations', 'alpha.json'),
        JSON.stringify({
          id: 'alpha',
          title: 'Duplicate Alpha',
          file: 'notations/alpha.md',
          parent: 'notations',
          order: 30,
          description: 'Dup.',
        }),
      );
      writeFile(path.join(dupPlugin, 'notations', 'alpha.md'), '# Dup\n');
      assert.throws(
        () => buildDocs({ coreDir, pluginDirs: [...pluginDirs, dupPlugin], outDir }),
        /Duplicate topic id "alpha"/,
      );
    });
  });

  it('fails on broken relative markdown links and HTML comments', () => {
    withTempWorkspace((root) => {
      const { coreDir, pluginDirs, outDir } = createFixture(root);
      writeFile(path.join(coreDir, 'settings.md'), '# Settings\n\nSee [Missing](nope.md).\n');
      assert.throws(() => buildDocs({ coreDir, pluginDirs, outDir }), /Broken internal link/);

      writeFile(path.join(coreDir, 'settings.md'), '# Settings\n\n<!-- forbidden -->\n');
      assert.throws(() => buildDocs({ coreDir, pluginDirs, outDir }), /HTML comment/);
    });
  });

  it('supports dry-run without writing output directory', () => {
    withTempWorkspace((root) => {
      const { coreDir, pluginDirs, outDir } = createFixture(root);
      const result = buildDocs({ coreDir, pluginDirs, outDir, dryRun: true });
      assert.equal(result.pagesWritten, 5);
      assert.equal(fs.existsSync(outDir), false);
    });
  });
});
