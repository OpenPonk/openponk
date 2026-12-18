#!/usr/bin/env node
/**
 * OpenPonk User Guide Static HTML Generator
 *
 * Transforms single-source CommonMark ∩ Pharo Microdown chapters from
 * openponk/docs/user-guide/ plus sibling plugin repositories'
 * docs/user-guide/notations/*.json overlays into static HTML matching
 * openponk.org's Read-the-Docs light/dark theme.
 *
 * Zero external npm dependencies (requires Node.js 18+).
 *
 * Usage:
 *   node openponk/scripts/docs/build-docs.mjs [options]
 *
 * Options:
 *   --core <dir>        Core docs directory (default: ../../docs/user-guide)
 *   --repos-root <dir>  Workspace root to scan for sibling plugin repos (default: ../../..)
 *   --plugin-dir <dir>  Explicit plugin docs/user-guide directory (repeatable; skips --repos-root scan when given)
 *   --out <dir>         Output directory (default: ../../../openponk.github.io/docs/user)
 *   --site-root <url>   Canonical site origin (default: https://openponk.org)
 *   --dry-run           Validate and render without writing to --out
 *   --help              Show this help text
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));
const PNG_SIGNATURE = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
const IGNORED_REPOS = new Set(['.agents', '.idea', 'openponk', 'openponk.github.io']);

const ICON_HOME =
  '<svg class="svg-icon" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3 2 12h3v8h6v-5h2v5h6v-8h3L12 3z"/></svg>';
const ICON_MENU =
  '<svg class="svg-icon" viewBox="0 0 24 24" aria-hidden="true"><path d="M3 6h18v2H3V6zm0 5h18v2H3v-2zm0 5h18v2H3v-2z"/></svg>';
const ICON_THEME =
  '<svg class="svg-icon icon-moon" viewBox="0 0 24 24" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3a7 7 0 0 0 9.79 9.79z"/></svg>' +
  '<svg class="svg-icon icon-sun" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 7a5 5 0 1 0 0 10 5 5 0 0 0 0-10zm0-5a1 1 0 0 1 1 1v2a1 1 0 1 1-2 0V3a1 1 0 0 1 1-1zm0 16a1 1 0 0 1 1 1v2a1 1 0 1 1-2 0v-2a1 1 0 0 1 1-1zm9-7a1 1 0 0 1-1 1h-2a1 1 0 1 1 0-2h2a1 1 0 0 1 1 1zM6 12a1 1 0 0 1-1 1H3a1 1 0 1 1 0-2h2a1 1 0 0 1 1 1zm12.36-6.36a1 1 0 0 1 0 1.41l-1.41 1.41a1 1 0 0 1-1.41-1.41l1.41-1.41a1 1 0 0 1 1.41 0zM8.46 15.54a1 1 0 0 1 0 1.41l-1.41 1.41a1 1 0 1 1-1.41-1.41l1.41-1.41a1 1 0 0 1 1.41 0zm9.9 2.82a1 1 0 0 1-1.41 0l-1.41-1.41a1 1 0 0 1 1.41-1.41l1.41 1.41a1 1 0 0 1 0 1.41zM8.46 8.46a1 1 0 0 1-1.41 0L5.64 7.05a1 1 0 1 1 1.41-1.41l1.41 1.41a1 1 0 0 1 0 1.41z"/></svg>';

const THEME_INIT_SCRIPT = `(function () {
        var t;
        try { t = localStorage.getItem("openponk-theme"); } catch (e) {}
        if (t !== "light" && t !== "dark") {
          t = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
        }
        document.documentElement.setAttribute("data-theme", t);
      })();`;

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

export function escapeHtml(value) {
  return String(value)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

export function stripInlineMarkdown(text) {
  return String(text)
    .replace(/!\[([^\]]*)\]\([^)]+\)/g, '$1')
    .replace(/\[([^\]]+)\]\([^)]+\)/g, '$1')
    .replace(/`([^`]+)`/g, '$1')
    .replace(/\*\*([^*]+)\*\*/g, '$1')
    .replace(/\*([^*]+)\*/g, '$1')
    .replace(/\\([\\`*_{}[\]()#+\-.!|])/g, '$1');
}

export function slugify(text) {
  return stripInlineMarkdown(text)
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '') || 'section';
}

export function readPngDimensions(buffer, label = 'buffer') {
  if (!Buffer.isBuffer(buffer) || buffer.length < 24 || !buffer.subarray(0, 8).equals(PNG_SIGNATURE)) {
    throw new Error(`Invalid PNG file: ${label}`);
  }
  const chunkType = buffer.subarray(12, 16).toString('ascii');
  if (chunkType !== 'IHDR') {
    throw new Error(`Invalid PNG header chunk (${chunkType}) in: ${label}`);
  }
  const width = buffer.readUInt32BE(16);
  const height = buffer.readUInt32BE(20);
  if (width === 0 || height === 0) {
    throw new Error(`Invalid PNG dimensions (${width}x${height}) in: ${label}`);
  }
  return { width, height };
}

const ACTION_HINTS = new Map([
  ['new-project', 'Available in OpenPonk: click OpenPonk in the top bar (or OpenPonk \u2192 New project)'],
  ['settings', 'Available in OpenPonk: OpenPonk \u2192 Settings'],
  ['zoomer', 'Available in OpenPonk: OpenPonk \u2192 Settings \u2192 Display zoom / scaling tool'],
  ['ontouml-styles', 'Available in OpenPonk: OpenPonk \u2192 Settings \u2192 OntoUML Element Styles'],
  ['theme/light', 'Available in OpenPonk: OpenPonk \u2192 Settings \u2192 User interface theme'],
  ['theme/dark', 'Available in OpenPonk: OpenPonk \u2192 Settings \u2192 User interface theme'],
]);

export function rewriteOpenPonkUri(uri) {
  const normalized = String(uri).replace(/\/+$/, '');
  if (!normalized.startsWith('openponk://')) {
    throw new Error(`Expected openponk:// URI, got: ${uri}`);
  }
  const rest = normalized.slice('openponk://'.length);
  if (rest.startsWith('action/')) {
    const actionPath = rest.slice('action/'.length);
    if (ACTION_HINTS.has(actionPath)) {
      return { kind: 'action', hint: ACTION_HINTS.get(actionPath) };
    }
    if (/^settings\/[A-Za-z0-9_-]+$/.test(actionPath)) {
      const group = actionPath.slice('settings/'.length);
      return { kind: 'action', hint: `Available in OpenPonk: OpenPonk \u2192 Settings (${group})` };
    }
    if (/^notation-styles\/[A-Za-z0-9_]+$/.test(actionPath)) {
      const plugin = actionPath.slice('notation-styles/'.length);
      return { kind: 'action', hint: `Available in OpenPonk: OpenPonk \u2192 Settings \u2192 Notation Styles (${plugin})` };
    }
    throw new Error(`Unsupported openponk:// action URI: ${uri}`);
  }
  if (rest.startsWith('template/')) {
    const parts = rest.slice('template/'.length).split('/');
    if (parts.length !== 2 || !parts[0] || !parts[1]) {
      throw new Error(`Malformed openponk:// template URI: ${uri}`);
    }
    const templateName = decodeURIComponent(parts[1]);
    return { kind: 'template', hint: `Available in OpenPonk: Quick Start \u2192 ${templateName}` };
  }
  throw new Error(`Unsupported openponk:// URI: ${uri}`);
}

function toPosix(p) {
  return p.split(path.sep).join('/');
}

function relativePosix(fromDir, toFile) {
  const rel = path.posix.relative(fromDir || '.', toFile);
  return rel || '.';
}

function normalizeTextForSearch(markdown) {
  return stripInlineMarkdown(markdown)
    .replace(/```[\s\S]*?```/g, ' ')
    .replace(/^#{1,6}\s+/gm, '')
    .replace(/^\|[\s|:-]+\|$/gm, ' ')
    .replace(/\|/g, ' ')
    .replace(/^[\s>*+-]+/gm, ' ')
    .replace(/^\s*\d+\.\s+/gm, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

// ---------------------------------------------------------------------------
// Markdown Renderer (CommonMark ∩ Pharo 14 Microdown)
// ---------------------------------------------------------------------------

function splitTableRow(line) {
  let trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.slice(1);
  if (trimmed.endsWith('|') && !trimmed.endsWith('\\|')) trimmed = trimmed.slice(0, -1);

  const cells = [];
  let current = '';
  let inCode = false;
  for (let i = 0; i < trimmed.length; i += 1) {
    const ch = trimmed[i];
    if (ch === '\\' && !inCode && i + 1 < trimmed.length && trimmed[i + 1] === '|') {
      current += '|';
      i += 1;
      continue;
    }
    if (ch === '`') {
      inCode = !inCode;
      current += ch;
      continue;
    }
    if (ch === '|' && !inCode) {
      cells.push(current.trim());
      current = '';
      continue;
    }
    current += ch;
  }
  cells.push(current.trim());
  return cells;
}

function isTableSeparator(line) {
  const trimmed = line.trim();
  if (!trimmed.includes('|') || !trimmed.includes('-')) return false;
  const cells = splitTableRow(trimmed);
  return cells.length > 0 && cells.every((cell) => /^:?-{3,}:?$/.test(cell));
}

function parseTableAlignments(line) {
  return splitTableRow(line).map((cell) => {
    const left = cell.startsWith(':');
    const right = cell.endsWith(':');
    if (left && right) return 'center';
    if (right) return 'right';
    if (left) return 'left';
    return null;
  });
}

function findMatching(text, openIdx, openChar, closeChar) {
  let depth = 0;
  let inCode = false;
  for (let i = openIdx; i < text.length; i += 1) {
    const ch = text[i];
    if (ch === '\\' && !inCode && i + 1 < text.length) {
      i += 1;
      continue;
    }
    if (ch === '`') {
      inCode = !inCode;
      continue;
    }
    if (inCode) continue;
    if (ch === openChar) depth += 1;
    else if (ch === closeChar) {
      depth -= 1;
      if (depth === 0) return i;
    }
  }
  return -1;
}

function renderInline(text, ctx) {
  let out = '';
  let i = 0;
  while (i < text.length) {
    const ch = text[i];

    // Escaped character
    if (ch === '\\' && i + 1 < text.length && /[\\`*_{}[\]()#+\-.!|]/.test(text[i + 1])) {
      out += escapeHtml(text[i + 1]);
      i += 2;
      continue;
    }

    // Inline HTML comment check (forbidden by Pharo 14 Microdown)
    if (text.startsWith('<!--', i)) {
      ctx.errors.push(`${ctx.sourceLabel}: HTML comment "<!--" is forbidden in docs (Pharo 14 Microdown parser hazard)`);
    }

    // Inline code
    if (ch === '`') {
      const end = text.indexOf('`', i + 1);
      if (end !== -1) {
        out += `<code>${escapeHtml(text.slice(i + 1, end))}</code>`;
        i = end + 1;
        continue;
      }
    }

    // Image ![alt](src)
    if (ch === '!' && text[i + 1] === '[') {
      const closeBracket = findMatching(text, i + 1, '[', ']');
      if (closeBracket !== -1 && text[closeBracket + 1] === '(') {
        const closeParen = findMatching(text, closeBracket + 1, '(', ')');
        if (closeParen !== -1) {
          const alt = text.slice(i + 2, closeBracket);
          const src = text.slice(closeBracket + 2, closeParen).trim();
          out += ctx.renderImage(src, alt);
          i = closeParen + 1;
          continue;
        }
      }
    }

    // Link [label](href)
    if (ch === '[') {
      const closeBracket = findMatching(text, i, '[', ']');
      if (closeBracket !== -1 && text[closeBracket + 1] === '(') {
        const closeParen = findMatching(text, closeBracket + 1, '(', ')');
        if (closeParen !== -1) {
          const label = text.slice(i + 1, closeBracket);
          const href = text.slice(closeBracket + 2, closeParen).trim();
          out += ctx.renderLink(href, label);
          i = closeParen + 1;
          continue;
        }
      }
    }

    // Strong **...**
    if (text.startsWith('**', i)) {
      const end = text.indexOf('**', i + 2);
      if (end !== -1 && end > i + 2) {
        out += `<strong>${renderInline(text.slice(i + 2, end), ctx)}</strong>`;
        i = end + 2;
        continue;
      }
    }

    // Emphasis *...*
    if (ch === '*' && text[i + 1] !== '*' && text[i + 1] !== ' ') {
      let end = i + 1;
      while (end < text.length) {
        if (text[end] === '\\') {
          end += 2;
          continue;
        }
        if (text[end] === '`') {
          const codeEnd = text.indexOf('`', end + 1);
          end = codeEnd === -1 ? text.length : codeEnd + 1;
          continue;
        }
        if (text[end] === '*' && text[end - 1] !== ' ' && text[end + 1] !== '*') {
          break;
        }
        end += 1;
      }
      if (end < text.length && end > i + 1) {
        out += `<em>${renderInline(text.slice(i + 1, end), ctx)}</em>`;
        i = end + 1;
        continue;
      }
    }

    out += escapeHtml(ch);
    i += 1;
  }
  return out;
}

const STANDALONE_IMAGE_RE = /^!\[([^\]]*)\]\(([^)]+)\)$/;

function renderMarkdown(markdown, ctx) {
  const lines = markdown.replace(/\r\n/g, '\n').split('\n');
  const blocks = [];
  const usedIds = new Map();
  let i = 0;

  function uniqueId(raw) {
    const base = slugify(raw);
    const count = usedIds.get(base) || 0;
    usedIds.set(base, count + 1);
    return count === 0 ? base : `${base}-${count + 1}`;
  }

  function isListLine(line) {
    return /^(\s*)([-*]|\d+\.)\s+(.+)$/.exec(line);
  }

  function isBlockStart(idx) {
    const line = lines[idx];
    if (!line || !line.trim()) return true;
    if (/^```/.test(line)) return true;
    if (/^#{1,6}\s+/.test(line)) return true;
    if (/^(\s*[-*_]\s*){3,}$/.test(line.trim())) return true;
    if (/^>\s?/.test(line)) return true;
    if (isListLine(line)) return true;
    if (line.trim().startsWith('|') && idx + 1 < lines.length && isTableSeparator(lines[idx + 1])) {
      return true;
    }
    return false;
  }

  while (i < lines.length) {
    const line = lines[i];

    if (!line.trim()) {
      i += 1;
      continue;
    }

    // Fenced code block
    const fenceMatch = /^```([A-Za-z0-9_-]*)\s*$/.exec(line);
    if (fenceMatch) {
      const lang = fenceMatch[1] || '';
      const codeLines = [];
      i += 1;
      while (i < lines.length && !/^```\s*$/.test(lines[i])) {
        codeLines.push(lines[i]);
        i += 1;
      }
      if (i < lines.length) i += 1;
      const cls = lang ? ` class="language-${escapeHtml(lang)}"` : '';
      const wrapClass = lang === 'smalltalk' ? 'highlight-smalltalk' : 'highlight-code';
      blocks.push(
        `<div class="${wrapClass} notranslate"><div class="highlight"><pre><code${cls}>${escapeHtml(codeLines.join('\n'))}</code></pre></div></div>`,
      );
      continue;
    }

    // Heading
    const headingMatch = /^(#{1,6})\s+(.+?)\s*#*$/.exec(line);
    if (headingMatch) {
      const level = headingMatch[1].length;
      const rawText = headingMatch[2];
      const id = uniqueId(rawText);
      const plain = stripInlineMarkdown(rawText).trim();
      if (level === 2) {
        ctx.headings.push({ id, text: plain });
      }
      const permalink =
        level >= 2
          ? `<a class="headerlink" href="#${escapeHtml(id)}" title="Permalink to this headline">\u00b6</a>`
          : '';
      blocks.push(`<h${level} id="${escapeHtml(id)}">${renderInline(rawText, ctx)}${permalink}</h${level}>`);
      i += 1;
      continue;
    }

    // Horizontal rule
    if (/^(\s*[-*_]\s*){3,}$/.test(line.trim())) {
      blocks.push('<hr>');
      i += 1;
      continue;
    }

    // Blockquote
    if (/^>\s?/.test(line)) {
      const quoteLines = [];
      while (i < lines.length && /^>\s?/.test(lines[i])) {
        quoteLines.push(lines[i].replace(/^>\s?/, ''));
        i += 1;
      }
      blocks.push(`<blockquote><p>${renderInline(quoteLines.join(' ').trim(), ctx)}</p></blockquote>`);
      continue;
    }

    // GFM pipe table
    if (line.trim().startsWith('|') && i + 1 < lines.length && isTableSeparator(lines[i + 1])) {
      const headers = splitTableRow(line);
      const aligns = parseTableAlignments(lines[i + 1]);
      i += 2;
      const rows = [];
      while (i < lines.length && lines[i].trim().startsWith('|')) {
        rows.push(splitTableRow(lines[i]));
        i += 1;
      }
      const thead = headers
        .map((cell, idx) => {
          const align = aligns[idx] ? ` style="text-align: ${aligns[idx]}"` : '';
          return `<th${align}>${renderInline(cell, ctx)}</th>`;
        })
        .join('');
      const tbody = rows
        .map((row) => {
          const tds = headers
            .map((_, idx) => {
              const align = aligns[idx] ? ` style="text-align: ${aligns[idx]}"` : '';
              return `<td${align}>${renderInline(row[idx] ?? '', ctx)}</td>`;
            })
            .join('');
          return `<tr>${tds}</tr>`;
        })
        .join('\n');
      blocks.push(
        `<div class="wy-table-responsive"><table class="docutils">\n<thead><tr>${thead}</tr></thead>\n<tbody>\n${tbody}\n</tbody>\n</table></div>`,
      );
      continue;
    }

    // Ordered / unordered lists (with nesting)
    if (isListLine(line)) {
      const stack = [];
      let html = '';

      while (i < lines.length) {
        const match = isListLine(lines[i]);
        if (!match) break;
        const indent = match[1].replace(/\t/g, '  ').length;
        const tag = /^\d+\.$/.test(match[2]) ? 'ol' : 'ul';
        const content = match[3].trim();

        while (stack.length > 0 && indent < stack[stack.length - 1].indent) {
          const top = stack.pop();
          if (top.liOpen) html += '</li>';
          html += `</${top.tag}>`;
        }

        if (stack.length === 0 || indent > stack[stack.length - 1].indent) {
          html += `<${tag}>`;
          stack.push({ tag, indent, liOpen: false });
        } else if (stack[stack.length - 1].tag !== tag) {
          const top = stack.pop();
          if (top.liOpen) html += '</li>';
          html += `</${top.tag}><${tag}>`;
          stack.push({ tag, indent, liOpen: false });
        } else if (stack[stack.length - 1].liOpen) {
          html += '</li>';
          stack[stack.length - 1].liOpen = false;
        }

        html += `<li>${renderInline(content, ctx)}`;
        stack[stack.length - 1].liOpen = true;
        i += 1;
      }

      while (stack.length > 0) {
        const top = stack.pop();
        if (top.liOpen) html += '</li>';
        html += `</${top.tag}>`;
      }
      blocks.push(html);
      continue;
    }

    // Standalone image or paragraph
    const paraLines = [];
    while (i < lines.length && !isBlockStart(i)) {
      paraLines.push(lines[i].trim());
      i += 1;
    }
    const paraText = paraLines.join(' ').trim();
    const imgMatch = STANDALONE_IMAGE_RE.exec(paraText);
    if (imgMatch) {
      const alt = imgMatch[1];
      const src = imgMatch[2].trim();
      blocks.push(`<figure class="doc-figure">${ctx.renderImage(src, alt)}</figure>`);
    } else if (paraText) {
      blocks.push(`<p>${renderInline(paraText, ctx)}</p>`);
    }
  }

  return blocks.join('\n');
}

// ---------------------------------------------------------------------------
// Catalog Loading & Overlay
// ---------------------------------------------------------------------------

function discoverPluginDocsDirs(reposRoot) {
  if (!fs.existsSync(reposRoot)) return [];
  return fs
    .readdirSync(reposRoot, { withFileTypes: true })
    .filter((entry) => entry.isDirectory() && !IGNORED_REPOS.has(entry.name))
    .map((entry) => entry.name)
    .sort((a, b) => a.localeCompare(b, 'en'))
    .map((name) => path.join(reposRoot, name, 'docs', 'user-guide'))
    .filter((dir) => fs.existsSync(dir));
}

function loadCatalog(coreDir, pluginDirs) {
  const tocPath = path.join(coreDir, 'toc.json');
  if (!fs.existsSync(tocPath)) {
    throw new Error(`Missing core toc.json: ${tocPath}`);
  }
  const toc = JSON.parse(fs.readFileSync(tocPath, 'utf8'));
  if (!Array.isArray(toc.topics) || toc.topics.length === 0) {
    throw new Error(`toc.json must define a non-empty topics array: ${tocPath}`);
  }

  const byId = new Map();
  const rootTopics = [];

  function registerTopic(raw, docsRoot, parent = null) {
    if (!raw.id || !raw.title) {
      throw new Error(`Topic in ${docsRoot} is missing required "id" or "title"`);
    }
    if (byId.has(raw.id)) {
      throw new Error(`Duplicate topic id "${raw.id}"`);
    }
    const topic = {
      id: raw.id,
      title: raw.title,
      file: raw.file ? toPosix(raw.file) : null,
      index: Boolean(raw.index),
      widget: raw.widget || null,
      pluginClass: raw.pluginClass || null,
      parent: raw.parent || (parent ? parent.id : null),
      order: typeof raw.order === 'number' ? raw.order : 1000,
      description: raw.description || '',
      emptyMessage: raw.emptyMessage || '',
      docsRoot,
      children: [],
    };
    byId.set(topic.id, topic);
    if (parent) {
      parent.children.push(topic);
    } else {
      rootTopics.push(topic);
    }
    if (Array.isArray(raw.children)) {
      for (const child of raw.children) {
        registerTopic(child, docsRoot, topic);
      }
    }
    return topic;
  }

  for (const raw of toc.topics) {
    registerTopic(raw, coreDir);
  }

  // Load decentralized notations/*.json fragments from plugin directories
  const contributors = [];
  for (const pluginDir of pluginDirs) {
    const notationsDir = path.join(pluginDir, 'notations');
    if (!fs.existsSync(notationsDir)) continue;
    const manifests = fs
      .readdirSync(notationsDir)
      .filter((name) => name.endsWith('.json'))
      .sort((a, b) => a.localeCompare(b, 'en'));
    if (manifests.length === 0) continue;
    contributors.push(pluginDir);

    for (const fileName of manifests) {
      const manifestPath = path.join(notationsDir, fileName);
      const raw = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
      for (const field of ['id', 'title', 'file', 'parent', 'order', 'description']) {
        if (raw[field] === undefined || raw[field] === null || raw[field] === '') {
          throw new Error(`Manifest ${manifestPath} is missing required field "${field}"`);
        }
      }
      const parent = byId.get(raw.parent);
      if (!parent) {
        throw new Error(`Manifest ${manifestPath} references unknown parent "${raw.parent}"`);
      }
      registerTopic(raw, pluginDir, parent);
    }
  }

  // Sort children deterministically (order, title, id)
  for (const topic of byId.values()) {
    if (topic.children.length > 0) {
      topic.children.sort(
        (a, b) => a.order - b.order || a.title.localeCompare(b.title, 'en') || a.id.localeCompare(b.id, 'en'),
      );
    }
  }

  // Assign output paths (first leaf topic getting-started becomes index.html)
  const sourceFileToOutPath = new Map();
  const flatTopics = [];

  function assignPaths(topic) {
    if (topic.index) {
      topic.outPath = `${topic.id}/index.html`;
    } else if (topic.id === 'getting-started') {
      topic.outPath = 'index.html';
    } else if (topic.file && topic.file.endsWith('.md')) {
      topic.outPath = `${topic.file.slice(0, -3)}.html`;
    } else {
      topic.outPath = `${topic.id}.html`;
    }
    if (topic.file) {
      sourceFileToOutPath.set(topic.file, topic.outPath);
    }
    flatTopics.push(topic);
    for (const child of topic.children) {
      assignPaths(child);
    }
  }

  for (const topic of rootTopics) {
    assignPaths(topic);
  }

  return { rootTopics, flatTopics, byId, sourceFileToOutPath, contributors };
}

// ---------------------------------------------------------------------------
// Page Template
// ---------------------------------------------------------------------------

function renderSidebarNav(rootTopics, currentTopic, currentDir, headings, byId, sitePrefix) {
  function renderItem(topic) {
    const isSelf = topic.id === currentTopic.id;
    const isAncestor = currentTopic.parent === topic.id;
    const isCurrent = isSelf || isAncestor;
    const href = escapeHtml(relativePosix(currentDir, topic.outPath));
    const aria = isSelf ? ' aria-current="page"' : '';
    let inner = `<a class="reference internal" href="${href}"${aria}>${escapeHtml(topic.title)}</a>`;

    if (topic.children.length > 0) {
      inner += `\n<ul>\n${topic.children.map(renderItem).join('\n')}\n</ul>`;
    } else if (isSelf && headings.length >= 2) {
      const sub = headings
        .map(
          (h) =>
            `<li><a class="reference internal" href="#${escapeHtml(h.id)}">${escapeHtml(h.text)}</a></li>`,
        )
        .join('\n');
      inner += `\n<ul class="page-toc">\n${sub}\n</ul>`;
    }

    return `<li${isCurrent ? ' class="current"' : ''}>${inner}</li>`;
  }

  const guideItems = rootTopics.map(renderItem).join('\n');
  const homeHref = escapeHtml(`${sitePrefix}index.html`);
  const devHref = escapeHtml(`${sitePrefix}docs/dev/index.html`);
  const downloadHref = escapeHtml(`${sitePrefix}index.html#download`);

  return `<p class="caption"><span class="caption-text">User Guide</span></p>
<ul>
${guideItems}
</ul>
<p class="caption"><span class="caption-text">More</span></p>
<ul>
<li><a class="reference internal" href="${homeHref}">OpenPonk Home</a></li>
<li><a class="reference internal" href="${devHref}">Developer Docs</a></li>
<li><a class="reference internal" href="${downloadHref}">Download</a></li>
</ul>`;
}

function renderBreadcrumbs(topic, currentDir, byId, sitePrefix) {
  const parts = [
    `<li><a href="${escapeHtml(`${sitePrefix}index.html`)}">OpenPonk</a></li>`,
  ];
  if (topic.outPath === 'index.html') {
    parts.push(`<li aria-current="page">User Guide</li>`);
  } else {
    parts.push(`<li><a href="${escapeHtml(relativePosix(currentDir, 'index.html'))}">User Guide</a></li>`);
    if (topic.parent && byId.has(topic.parent)) {
      const parent = byId.get(topic.parent);
      parts.push(
        `<li><a href="${escapeHtml(relativePosix(currentDir, parent.outPath))}">${escapeHtml(parent.title)}</a></li>`,
      );
    }
    parts.push(`<li aria-current="page">${escapeHtml(topic.title)}</li>`);
  }
  return `<nav class="docs-breadcrumbs" aria-label="Breadcrumb"><ol>${parts.join('')}</ol></nav>`;
}

function renderPager(topicIndex, flatTopics, currentDir) {
  const prev = topicIndex > 0 ? flatTopics[topicIndex - 1] : null;
  const next = topicIndex < flatTopics.length - 1 ? flatTopics[topicIndex + 1] : null;
  const prevHtml = prev
    ? `<a class="pager-link pager-prev" href="${escapeHtml(relativePosix(currentDir, prev.outPath))}" rel="prev">\u2190 ${escapeHtml(prev.title)}</a>`
    : '<span></span>';
  const nextHtml = next
    ? `<a class="pager-link pager-next" href="${escapeHtml(relativePosix(currentDir, next.outPath))}" rel="next">${escapeHtml(next.title)} \u2192</a>`
    : '<span></span>';
  return `<nav class="docs-pager" aria-label="Page navigation">${prevHtml}${nextHtml}</nav>`;
}

function renderPageHtml({
  topic,
  topicIndex,
  flatTopics,
  rootTopics,
  byId,
  bodyHtml,
  headings,
  siteRoot,
}) {
  const currentDir = path.posix.dirname(topic.outPath);
  const depth = currentDir === '.' ? 0 : currentDir.split('/').length;
  const docsPrefix = '../'.repeat(depth);
  const sitePrefix = '../'.repeat(depth + 2);
  const cleanSiteRoot = siteRoot.replace(/\/+$/, '');
  const canonicalPath = topic.outPath === 'index.html'
    ? '/docs/user/'
    : topic.outPath.endsWith('/index.html')
      ? `/docs/user/${topic.outPath.slice(0, -'index.html'.length)}`
      : `/docs/user/${topic.outPath}`;
  const canonicalUrl = `${cleanSiteRoot}${canonicalPath}`;
  const pageTitle = topic.outPath === 'index.html'
    ? 'User Guide \u2014 OpenPonk'
    : `${topic.title} \u2014 OpenPonk User Guide`;
  const description = topic.description
    || `OpenPonk User Guide: ${topic.title}.`;

  const sidebarNav = renderSidebarNav(rootTopics, topic, currentDir, headings, byId, sitePrefix);
  const breadcrumbs = renderBreadcrumbs(topic, currentDir, byId, sitePrefix);
  const pager = renderPager(topicIndex, flatTopics, currentDir);
  const homeHref = escapeHtml(`${sitePrefix}index.html`);

  return `<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="utf-8">
    <meta content="width=device-width, initial-scale=1.0" name="viewport">
    <title>${escapeHtml(pageTitle)}</title>
    <meta name="description" content="${escapeHtml(description)}">
    <link rel="canonical" href="${escapeHtml(canonicalUrl)}">
    <meta property="og:title" content="${escapeHtml(pageTitle)}">
    <meta property="og:description" content="${escapeHtml(description)}">
    <meta property="og:type" content="article">
    <meta property="og:url" content="${escapeHtml(canonicalUrl)}">
    <link rel="icon" type="image/svg+xml" href="${escapeHtml(sitePrefix)}favicon.svg">
    <link href="${escapeHtml(sitePrefix)}apple-touch-icon.png" rel="apple-touch-icon" sizes="180x180">
    <link href="${escapeHtml(sitePrefix)}favicon-32x32.png" rel="icon" sizes="32x32" type="image/png">
    <link href="${escapeHtml(sitePrefix)}favicon-16x16.png" rel="icon" sizes="16x16" type="image/png">
    <meta content="#2980b9" name="theme-color">
    <script>
      ${THEME_INIT_SCRIPT}
    </script>
    <link href="${escapeHtml(sitePrefix)}lib/style.css" rel="stylesheet" type="text/css">
    <link href="${escapeHtml(sitePrefix)}lib/docs.css" rel="stylesheet" type="text/css">
    <script defer src="${escapeHtml(sitePrefix)}lib/site.js"></script>
    <script defer src="${escapeHtml(docsPrefix)}search-index.js"></script>
    <script defer src="${escapeHtml(sitePrefix)}lib/docs-search.js"></script>
  </head>
  <body class="wy-body-for-nav docs-page">
    <div class="wy-grid-for-nav">
      <div class="wy-body-mask" aria-hidden="true"></div>
      <nav class="wy-nav-side" aria-label="User Guide navigation">
        <div class="wy-side-scroll">
          <div class="wy-side-nav-search wy-side-nav-search-docs">
            <div class="wy-side-brand-row">
              <a class="brand-link" href="${homeHref}">
                ${ICON_HOME}
                <span>OpenPonk</span>
              </a>
              <button type="button" class="theme-toggle" aria-label="Switch to dark theme" title="Switch to dark theme" aria-pressed="false">
                ${ICON_THEME}
              </button>
            </div>
            <div class="docs-search" role="search">
              <label class="sr-only" for="docs-search-input">Search user guide</label>
              <input id="docs-search-input" class="docs-search-input" type="search" placeholder="Search docs\u2026" autocomplete="off" data-docs-root="${escapeHtml(docsPrefix)}">
              <div id="docs-search-results" class="docs-search-results" hidden></div>
            </div>
          </div>
          <div class="wy-menu wy-menu-vertical" data-toc-mode="static">
            ${sidebarNav}
          </div>
        </div>
      </nav>
      <div class="wy-nav-content-wrap">
        <header class="wy-nav-top" aria-label="Mobile navigation">
          <button type="button" class="nav-toggle" aria-label="Toggle navigation" aria-expanded="false">
            ${ICON_MENU}
          </button>
          <a class="brand-title" href="${homeHref}">OpenPonk Docs</a>
          <button type="button" class="theme-toggle" aria-label="Switch to dark theme" title="Switch to dark theme" aria-pressed="false">
            ${ICON_THEME}
          </button>
        </header>
        <div class="wy-nav-content">
          <div class="rst-content">
            ${breadcrumbs}
            <main class="document docs-content" itemscope="itemscope" itemtype="https://schema.org/Article">
              <div itemprop="articleBody">
                ${bodyHtml}
              </div>
            </main>
            ${pager}
            <footer>
              <hr>
              <div role="contentinfo">
                <p>&copy; 2014&ndash;present Faculty of Information Technology, Czech Technical University in Prague</p>
              </div>
              <p>
                Theme based on <a href="https://github.com/rtfd/sphinx_rtd_theme" target="_blank" rel="noopener">sphinx_rtd_theme</a> by <a href="https://readthedocs.org" target="_blank" rel="noopener">Read the Docs</a>.
                <span class="footer-analytics-sep" aria-hidden="true">&middot;</span>
                <button type="button" id="analytics-settings-btn" class="footer-link-btn">Analytics settings</button>
              </p>
            </footer>
          </div>
        </div>
      </div>
    </div>
    <div id="analytics-consent" class="consent-bar" role="region" aria-label="Analytics consent" hidden>
      <div class="consent-inner">
        <p class="consent-text">
          We use Google Analytics to measure anonymous usage statistics for academic reporting (ELIXIR CZ). No tracking is loaded unless you accept.
        </p>
        <div class="consent-actions">
          <button type="button" id="consent-accept" class="consent-btn consent-btn-accept">Accept</button>
          <button type="button" id="consent-decline" class="consent-btn consent-btn-decline">Decline</button>
        </div>
      </div>
    </div>
  </body>
</html>
`;
}

// ---------------------------------------------------------------------------
// Main Build Pipeline
// ---------------------------------------------------------------------------

export function buildDocs({
  coreDir = path.resolve(SCRIPT_DIR, '../../docs/user-guide'),
  reposRoot = path.resolve(SCRIPT_DIR, '../../..'),
  pluginDirs = null,
  outDir = path.resolve(SCRIPT_DIR, '../../../openponk.github.io/docs/user'),
  siteRoot = 'https://openponk.org',
  dryRun = false,
} = {}) {
  const resolvedCore = path.resolve(coreDir);
  const resolvedPlugins = pluginDirs !== null
    ? pluginDirs.map((d) => path.resolve(d))
    : discoverPluginDocsDirs(path.resolve(reposRoot));

  const { rootTopics, flatTopics, byId, sourceFileToOutPath, contributors } = loadCatalog(
    resolvedCore,
    resolvedPlugins,
  );

  const errors = [];
  const usedImages = new Map(); // logical out path (images/foo.png) -> abs path
  const imageDimensions = new Map(); // abs path -> { width, height }
  const renderedFiles = new Map(); // outPath -> html
  const searchIndex = [];

  function resolveAssetFile(logicalPosix, primaryRoot) {
    const relOs = logicalPosix.split('/').join(path.sep);
    const primary = path.join(primaryRoot, relOs);
    if (fs.existsSync(primary)) return primary;
    const fallback = path.join(resolvedCore, relOs);
    if (primaryRoot !== resolvedCore && fs.existsSync(fallback)) return fallback;
    return null;
  }

  function getDimensions(absPath) {
    if (!imageDimensions.has(absPath)) {
      imageDimensions.set(absPath, readPngDimensions(fs.readFileSync(absPath), absPath));
    }
    return imageDimensions.get(absPath);
  }

  function registerImagePair(logicalPosix, primaryRoot) {
    const lightAbs = resolveAssetFile(logicalPosix, primaryRoot);
    if (!lightAbs) return null;
    const lightDims = getDimensions(lightAbs);
    usedImages.set(logicalPosix, lightAbs);

    const ext = path.posix.extname(logicalPosix);
    const stem = logicalPosix.slice(0, -ext.length);
    for (const suffix of ['-dark', '-dark-canvas']) {
      const darkLogical = `${stem}${suffix}${ext}`;
      const darkAbs = resolveAssetFile(darkLogical, primaryRoot);
      if (darkAbs) {
        const darkDims = getDimensions(darkAbs);
        usedImages.set(darkLogical, darkAbs);
        return {
          light: { logical: logicalPosix, ...lightDims },
          dark: { logical: darkLogical, ...darkDims },
        };
      }
    }
    return { light: { logical: logicalPosix, ...lightDims }, dark: null };
  }

  function renderThemedImgTag(pair, alt, currentDir, extraClass = '') {
    const lightSrc = escapeHtml(relativePosix(currentDir, pair.light.logical));
    const cls = extraClass ? ` ${escapeHtml(extraClass)}` : '';
    if (pair.dark) {
      const darkSrc = escapeHtml(relativePosix(currentDir, pair.dark.logical));
      return (
        `<span class="themed-img${cls}">` +
        `<img class="img-light" src="${lightSrc}" alt="${escapeHtml(alt)}" width="${pair.light.width}" height="${pair.light.height}" loading="lazy">` +
        `<img class="img-dark" src="${darkSrc}" alt="" aria-hidden="true" width="${pair.dark.width}" height="${pair.dark.height}" loading="lazy">` +
        `</span>`
      );
    }
    return `<img${cls ? ` class="${escapeHtml(extraClass)}"` : ''} src="${lightSrc}" alt="${escapeHtml(alt)}" width="${pair.light.width}" height="${pair.light.height}" loading="lazy">`;
  }

  function makeRenderContext(topic) {
    const currentDir = path.posix.dirname(topic.outPath);
    const sourceDir = topic.file ? path.posix.dirname(topic.file) : currentDir;
    const sourceLabel = topic.file ? path.join(topic.docsRoot, topic.file) : `index:${topic.id}`;
    const ctx = {
      sourceLabel,
      headings: [],
      errors,
      renderImage(src, alt) {
        if (/^https?:\/\//.test(src)) {
          return `<img src="${escapeHtml(src)}" alt="${escapeHtml(alt)}" loading="lazy">`;
        }
        const logical = path.posix.normalize(path.posix.join(sourceDir === '.' ? '' : sourceDir, src));
        if (logical.startsWith('..')) {
          errors.push(`${sourceLabel}: Image path escapes docs root: ${src}`);
          return '';
        }
        const pair = registerImagePair(logical, topic.docsRoot);
        if (!pair) {
          errors.push(`${sourceLabel}: Missing image: ${src} (resolved to ${logical})`);
          return '';
        }
        return renderThemedImgTag(pair, alt, currentDir);
      },
      renderLink(href, label) {
        const renderedLabel = renderInline(label, ctx);
        if (/^(https?:\/\/|mailto:)/.test(href)) {
          return `<a class="reference external" href="${escapeHtml(href)}" target="_blank" rel="noopener">${renderedLabel}</a>`;
        }
        if (href.startsWith('openponk://')) {
          try {
            const { hint } = rewriteOpenPonkUri(href);
            return `<span class="op-app-action" title="${escapeHtml(hint)}">${renderedLabel}</span>`;
          } catch (err) {
            errors.push(`${sourceLabel}: ${err.message}`);
            return `<span class="op-app-action">${renderedLabel}</span>`;
          }
        }
        if (href.startsWith('#')) {
          return `<a class="reference internal" href="${escapeHtml(href)}">${renderedLabel}</a>`;
        }
        const hashIdx = href.indexOf('#');
        const rawPath = hashIdx === -1 ? href : href.slice(0, hashIdx);
        const hash = hashIdx === -1 ? '' : href.slice(hashIdx);
        if (rawPath.endsWith('.md')) {
          const targetSource = path.posix.normalize(
            path.posix.join(sourceDir === '.' ? '' : sourceDir, rawPath),
          );
          const targetOut = sourceFileToOutPath.get(targetSource);
          if (!targetOut) {
            errors.push(`${sourceLabel}: Broken internal link "${href}" (no topic for ${targetSource})`);
            return renderedLabel;
          }
          const relHref = `${relativePosix(currentDir, targetOut)}${hash}`;
          return `<a class="reference internal" href="${escapeHtml(relHref)}">${renderedLabel}</a>`;
        }
        errors.push(`${sourceLabel}: Unsupported relative link "${href}"`);
        return renderedLabel;
      },
    };
    return ctx;
  }

  for (let idx = 0; idx < flatTopics.length; idx += 1) {
    const topic = flatTopics[idx];
    const currentDir = path.posix.dirname(topic.outPath);
    const ctx = makeRenderContext(topic);
    let bodyHtml = '';
    let searchText = '';

    if (topic.index) {
      const heading = `<h1 id="${escapeHtml(slugify(topic.title))}">${escapeHtml(topic.title)}</h1>`;
      const intro = topic.description ? `<p>${renderInline(topic.description, ctx)}</p>` : '';
      let content = '';
      if (topic.children.length === 0) {
        content = topic.emptyMessage ? renderMarkdown(topic.emptyMessage, ctx) : '';
        searchText = normalizeTextForSearch(`${topic.title} ${topic.description} ${topic.emptyMessage}`);
      } else {
        const cards = topic.children
          .map((child) => {
            const href = escapeHtml(relativePosix(currentDir, child.outPath));
            const thumbLogical = `images/notation-${child.id}.png`;
            const pair = registerImagePair(thumbLogical, child.docsRoot);
            const thumbHtml = pair
              ? `<a class="notation-card-thumb" href="${href}">${renderThemedImgTag(pair, `${child.title} preview`, currentDir)}</a>`
              : '';
            return `<article class="notation-card">${thumbHtml}<div class="notation-card-body"><h2><a href="${href}">${escapeHtml(child.title)}</a></h2><p>${escapeHtml(child.description)}</p></div></article>`;
          })
          .join('\n');
        content = `<div class="notation-grid">\n${cards}\n</div>`;
        searchText = normalizeTextForSearch(
          `${topic.title} ${topic.description} ${topic.children.map((c) => `${c.title} ${c.description}`).join(' ')}`,
        );
      }
      bodyHtml = `${heading}\n${intro}\n${content}`;
    } else {
      const mdPath = path.join(topic.docsRoot, topic.file.split('/').join(path.sep));
      if (!fs.existsSync(mdPath)) {
        errors.push(`Missing Markdown file for topic "${topic.id}": ${mdPath}`);
        continue;
      }
      const markdown = fs.readFileSync(mdPath, 'utf8');
      bodyHtml = renderMarkdown(markdown, ctx);
      if (topic.widget === 'quick-setup') {
        bodyHtml +=
          '\n<aside class="doc-note"><p><strong>In-app Quick Setup:</strong> When reading this page inside OpenPonk (press <code>F1</code>), an interactive <strong>Quick Setup</strong> bar appears here to switch themes and open the display scaling tool.</p></aside>';
      }
      searchText = normalizeTextForSearch(markdown);
    }

    // Post-render link hygiene assertion
    for (const match of bodyHtml.matchAll(/\bhref="([^"]+)"/g)) {
      const val = match[1];
      if (val.startsWith('openponk://')) {
        errors.push(`${topic.outPath}: Unrewritten openponk:// href remained in output: ${val}`);
      } else if (!/^(https?:\/\/|mailto:|#)/.test(val) && /\.md($|#)/.test(val)) {
        errors.push(`${topic.outPath}: Unrewritten .md href remained in output: ${val}`);
      }
    }

    const html = renderPageHtml({
      topic,
      topicIndex: idx,
      flatTopics,
      rootTopics,
      byId,
      bodyHtml,
      headings: ctx.headings,
      siteRoot,
    });
    renderedFiles.set(topic.outPath, html);

    const parentTopic = topic.parent ? byId.get(topic.parent) : null;
    searchIndex.push({
      id: topic.id,
      title: topic.title,
      url: topic.outPath,
      section: parentTopic ? parentTopic.title : 'User Guide',
      headings: ctx.headings,
      text: searchText,
    });
  }

  if (errors.length > 0) {
    throw new Error(`Documentation build failed with ${errors.length} error(s):\n- ${errors.join('\n- ')}`);
  }

  if (!dryRun) {
    const resolvedOut = path.resolve(outDir);
    fs.rmSync(resolvedOut, { recursive: true, force: true });
    fs.mkdirSync(resolvedOut, { recursive: true });

    for (const [relOut, html] of renderedFiles.entries()) {
      const absOut = path.join(resolvedOut, relOut.split('/').join(path.sep));
      fs.mkdirSync(path.dirname(absOut), { recursive: true });
      fs.writeFileSync(absOut, html, 'utf8');
    }

    for (const [logicalImg, absSrc] of usedImages.entries()) {
      const absOut = path.join(resolvedOut, logicalImg.split('/').join(path.sep));
      fs.mkdirSync(path.dirname(absOut), { recursive: true });
      fs.copyFileSync(absSrc, absOut);
    }

    const serializedIndex = JSON.stringify(searchIndex, null, 2).replace(/<\//g, '<\\/');
    fs.writeFileSync(
      path.join(resolvedOut, 'search-index.js'),
      `window.OPENPONK_DOCS_INDEX = ${serializedIndex};\n`,
      'utf8',
    );
  }

  return {
    pagesWritten: renderedFiles.size,
    imagesCopied: usedImages.size,
    contributors: contributors.map((d) => path.basename(path.resolve(d, '../..'))),
    notations: (byId.get('notations')?.children || []).map((c) => `${c.id}(${c.order})`),
  };
}

// ---------------------------------------------------------------------------
// CLI Entry Point
// ---------------------------------------------------------------------------

export function parseArgs(argv) {
  const opts = { pluginDirs: [], hasExplicitPlugins: false, dryRun: false, help: false };
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg === '--help' || arg === '-h') opts.help = true;
    else if (arg === '--dry-run') opts.dryRun = true;
    else if (arg === '--core') opts.coreDir = argv[++i];
    else if (arg === '--repos-root') opts.reposRoot = argv[++i];
    else if (arg === '--plugin-dir') {
      opts.hasExplicitPlugins = true;
      opts.pluginDirs.push(argv[++i]);
    } else if (arg === '--out') opts.outDir = argv[++i];
    else if (arg === '--site-root') opts.siteRoot = argv[++i];
    else throw new Error(`Unknown option: ${arg}`);
  }
  if (!opts.hasExplicitPlugins) opts.pluginDirs = null;
  return opts;
}

function main() {
  const opts = parseArgs(process.argv.slice(2));
  if (opts.help) {
    console.log(
      'Usage: node build-docs.mjs [--core <dir>] [--repos-root <dir>] [--plugin-dir <dir>]... [--out <dir>] [--site-root <url>] [--dry-run]',
    );
    return;
  }
  const result = buildDocs(opts);
  const mode = opts.dryRun ? 'Dry-run validated' : 'Built';
  console.log(
    `${mode} ${result.pagesWritten} pages and ${result.imagesCopied} images from core + ${result.contributors.length} plugin repo(s) [${result.notations.join(', ')}].`,
  );
}

if (process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url) {
  try {
    main();
  } catch (err) {
    console.error(err.message);
    process.exitCode = 1;
  }
}
