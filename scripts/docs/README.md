# OpenPonk User Guide Static HTML Generator

Builds the online User Guide for [openponk.org/docs/user/](https://openponk.org/docs/user/) from the same single-source Markdown chapters bundled inside the OpenPonk desktop app.

- **Zero external dependencies:** requires Node.js 18+ only (no `npm install`).
- **Decentralized overlay:** reads `openponk/docs/user-guide/` (`toc.json`, core `.md` chapters, `images/`) and discovers `docs/user-guide/notations/*.json` across sibling plugin repositories, matching `OPUserGuideCatalog` in Pharo and `bundle-user-guide.sh` in `ci-scripts`.

## Usage

From the workspace root containing `openponk`, the sibling plugin repositories, and `openponk.github.io`:

```bash
node openponk/scripts/docs/build-docs.mjs
```

### Options

| Option | Default | Description |
| --- | --- | --- |
| `--core <dir>` | `openponk/docs/user-guide` | Core docs directory containing `toc.json`. |
| `--repos-root <dir>` | Parent directory of `openponk` | Workspace scanned for sibling `<repo>/docs/user-guide/` directories. |
| `--plugin-dir <dir>` | *(auto-discovered)* | Explicit plugin `docs/user-guide/` directory (repeatable; disables `--repos-root` scan). |
| `--out <dir>` | `openponk.github.io/docs/user` | Output directory (cleaned before writing). |
| `--site-root <url>` | `https://openponk.org` | Origin used for canonical and Open Graph URLs. |
| `--dry-run` | Off | Parse, render, and validate without writing `--out`. |

## What It Generates

- `index.html` (from `getting-started.md`, canonical `/docs/user/`) and one `.html` file per remaining core chapter.
- `notations/index.html` (overview card grid sorted by manifest `order`, `title`, `id`) and `notations/<id>.html` per notation.
- `images/*.png` containing only referenced light PNGs and their matching `-dark.png` or `-dark-canvas.png` variants, with `IHDR` `width`/`height` attributes.
- `search-index.js` (`window.OPENPONK_DOCS_INDEX`) so client-side search works both over HTTPS and when opening local `index.html` files directly (`file://`).

## Validation & Tests

Every run fails fast on missing files, duplicate topic IDs, HTML comments (`<!--`, which break Pharo 14's Microdown parser), broken relative `.md` links, missing/invalid PNGs, or unknown `openponk://` URIs.

Run the unit tests with Node's built-in test runner:

```bash
node --test openponk/scripts/docs/build-docs.test.mjs
```
