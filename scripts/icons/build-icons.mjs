#!/usr/bin/env node
/**
 * OpenPonk Hi-DPI Icon Build & Preview Pipeline
 *
 * Commands:
 *   preview [--orig <origDir>] --svg <svgDir> --out <previewHtml>
 *           [--compare-with <refSvgDir>] [--pharo-ref <pharoRefDir>]
 *           [--only <sel1,sel2>] [--dark-text #DCDCDC]
 *           [--dark-colored openponkIcon,logo,opCheckAllIcon,propertiesIcon]
 *
 *   export  --svg <svgDir> --out <manifestJson>
 *           [--only <sel1,sel2>] [--png-dir <dir>]
 *           [--dark-colored openponkIcon,logo,opCheckAllIcon,propertiesIcon]
 *           [--class OPCoreIcons] [--singular]
 */

import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { Resvg } from '@resvg/resvg-js';

// ---------------------------------------------------------------------------
// Minimal pure-JS RGBA -> PNG encoder (zero native deps beyond @resvg/resvg-js)
// ---------------------------------------------------------------------------
const CRC_TABLE = (() => {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) {
      c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
    }
    table[n] = c >>> 0;
  }
  return table;
})();

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  }
  return (c ^ 0xffffffff) >>> 0;
}

function pngChunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const typeBuf = Buffer.from(type, 'ascii');
  const crcInput = Buffer.concat([typeBuf, data]);
  const crcBuf = Buffer.alloc(4);
  crcBuf.writeUInt32BE(crc32(crcInput), 0);
  return Buffer.concat([len, typeBuf, data, crcBuf]);
}

function encodeRgbaToPng(rgba, width, height) {
  const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  ihdr[10] = 0;
  ihdr[11] = 0;
  ihdr[12] = 0;

  const stride = width * 4;
  const raw = Buffer.alloc((stride + 1) * height);
  for (let y = 0; y < height; y++) {
    const rowStart = y * (stride + 1);
    raw[rowStart] = 0; // filter: None
    const srcStart = y * stride;
    for (let i = 0; i < stride; i++) {
      raw[rowStart + 1 + i] = rgba[srcStart + i];
    }
  }
  const compressed = zlib.deflateSync(raw, { level: 9 });
  return Buffer.concat([
    signature,
    pngChunk('IHDR', ihdr),
    pngChunk('IDAT', compressed),
    pngChunk('IEND', Buffer.alloc(0)),
  ]);
}

// ---------------------------------------------------------------------------
// Exact Pharo 14 Color + OPIconThemeAdapter + OPIconsTest pixel math
// ---------------------------------------------------------------------------
function parseHexColor(hex) {
  const clean = hex.replace(/^#/, '').trim();
  if (clean.length !== 6) {
    throw new Error(`Invalid hex color: ${hex}`);
  }
  return {
    r: parseInt(clean.slice(0, 2), 16) / 255,
    g: parseInt(clean.slice(2, 4), 16) / 255,
    b: parseInt(clean.slice(4, 6), 16) / 255,
  };
}

function colorLuminance(r, g, b) {
  return (299 * r + 587 * g + 114 * b) / 1000;
}

function colorHsvSaturation(r, g, b) {
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  return max === 0 ? 0 : (max - min) / max;
}

function colorLightness(r, g, b) {
  return (Math.max(r, g, b) + Math.min(r, g, b)) / 2;
}

function colorHslSaturation(r, g, b) {
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const chroma = max - min;
  if (chroma === 0) return 0;
  const l = (max + min) / 2;
  return chroma / (1 - Math.abs(2 * l - 1));
}

function colorHue(r, g, b) {
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const span = max - min;
  if (span === 0) return 0;
  let h;
  if (r === max) h = ((g - b) / span) * 60;
  else if (g === max) h = 120 + ((b - r) / span) * 60;
  else h = 240 + ((r - g) / span) * 60;
  if (h < 0) h += 360;
  return h;
}

function hslToRgb(h, s, l) {
  const c = (1 - Math.abs(2 * l - 1)) * s;
  const x = c * (1 - Math.abs(((h / 60) % 2) - 1));
  const m = l - c / 2;
  let r = 0, g = 0, b = 0;
  if (h < 60) [r, g, b] = [c, x, 0];
  else if (h < 120) [r, g, b] = [x, c, 0];
  else if (h < 180) [r, g, b] = [0, c, x];
  else if (h < 240) [r, g, b] = [0, x, c];
  else if (h < 300) [r, g, b] = [x, 0, c];
  else [r, g, b] = [c, 0, x];
  return { r: r + m, g: g + m, b: b + m };
}

function softTargetColorFor(targetColor) {
  const l = colorLightness(targetColor.r, targetColor.g, targetColor.b);
  const s = colorHslSaturation(targetColor.r, targetColor.g, targetColor.b);
  if (l > 0.86 && s < 0.15) {
    return { r: 220 / 255, g: 220 / 255, b: 220 / 255 };
  }
  return targetColor;
}

function isMonochromeDarkRgba(rgba) {
  let opaqueCount = 0;
  let saturatedCount = 0;
  let darkCount = 0;
  let luminanceSum = 0;
  for (let i = 0; i < rgba.length; i += 4) {
    const a = rgba[i + 3];
    if (a > 16) {
      const r = rgba[i] / 255;
      const g = rgba[i + 1] / 255;
      const b = rgba[i + 2] / 255;
      const lum = colorLuminance(r, g, b);
      opaqueCount++;
      luminanceSum += lum;
      if (colorHsvSaturation(r, g, b) > 0.15) saturatedCount++;
      if (lum < 0.35) darkCount++;
    }
  }
  if (opaqueCount === 0) return false;
  return (
    saturatedCount / opaqueCount < 0.1 &&
    luminanceSum / opaqueCount < 0.32 &&
    darkCount / opaqueCount >= 0.7
  );
}

function adaptMonochromeDarkRgba(rgba, targetColor) {
  const out = new Uint8Array(rgba.length);
  const tr = Math.round(targetColor.r * 255);
  const tg = Math.round(targetColor.g * 255);
  const tb = Math.round(targetColor.b * 255);
  for (let i = 0; i < rgba.length; i += 4) {
    const a = rgba[i + 3];
    if (a > 0) {
      const lum = colorLuminance(rgba[i] / 255, rgba[i + 1] / 255, rgba[i + 2] / 255);
      const factor = Math.max(0, Math.min(1.0, (1.0 - lum) / 0.7));
      const scaledAlpha = Math.round(a * factor);
      if (scaledAlpha > 0) {
        out[i] = tr;
        out[i + 1] = tg;
        out[i + 2] = tb;
        out[i + 3] = scaledAlpha;
      }
    }
  }
  return out;
}

function adaptedDarkNeutralColor(r, g, b, targetColor) {
  const lightness = colorLightness(r, g, b);
  if (lightness >= 0.50) return { r, g, b };
  const targetLightness = colorLightness(targetColor.r, targetColor.g, targetColor.b);
  const lightnessDelta = targetLightness - 0.55;
  const adaptedLightness = targetLightness - lightnessDelta * (lightness / 0.50);
  const targetSat = colorHslSaturation(targetColor.r, targetColor.g, targetColor.b);
  if (targetSat < 0.05) {
    return { r: adaptedLightness, g: adaptedLightness, b: adaptedLightness };
  }
  return hslToRgb(colorHue(targetColor.r, targetColor.g, targetColor.b), targetSat, adaptedLightness);
}

function adaptedDarkChromaticColor(r, g, b) {
  const lightness = colorLightness(r, g, b);
  if (lightness >= 0.55) return { r, g, b };
  const cappedSaturation = Math.min(colorHslSaturation(r, g, b), 0.64);
  const liftedLightness = Math.min(0.515 + lightness * 0.12, 0.68);
  return hslToRgb(colorHue(r, g, b), cappedSaturation, liftedLightness);
}

function adaptDarkColoredRgba(rgba, targetColor) {
  const soft = softTargetColorFor(targetColor);
  const out = new Uint8Array(rgba.length);
  for (let i = 0; i < rgba.length; i += 4) {
    const a = rgba[i + 3];
    if (a > 0) {
      const r = rgba[i] / 255;
      const g = rgba[i + 1] / 255;
      const b = rgba[i + 2] / 255;
      const chroma = Math.max(r, g, b) - Math.min(r, g, b);
      let adapted;
      if (chroma <= 0.06) {
        adapted = adaptedDarkNeutralColor(r, g, b, soft);
      } else {
        const chromatic = adaptedDarkChromaticColor(r, g, b);
        if (chroma >= 0.16) {
          adapted = chromatic;
        } else {
          const neutral = adaptedDarkNeutralColor(r, g, b, soft);
          const blend = (chroma - 0.06) / 0.10;
          adapted = {
            r: chromatic.r * blend + neutral.r * (1 - blend),
            g: chromatic.g * blend + neutral.g * (1 - blend),
            b: chromatic.b * blend + neutral.b * (1 - blend),
          };
        }
      }
      out[i] = Math.round(adapted.r * 255);
      out[i + 1] = Math.round(adapted.g * 255);
      out[i + 2] = Math.round(adapted.b * 255);
      out[i + 3] = a;
    }
  }
  return out;
}

function averageOpaqueLuminance(rgba) {
  let count = 0;
  let sum = 0;
  for (let i = 0; i < rgba.length; i += 4) {
    if (rgba[i + 3] > 16) {
      count++;
      sum += colorLuminance(rgba[i] / 255, rgba[i + 1] / 255, rgba[i + 2] / 255);
    }
  }
  return count === 0 ? 0 : sum / count;
}

function whiteMatteHaloCounts(rgba, width, height) {
  let opaqueMatte = 0;
  let semiMatte = 0;

  const alphaAt = (x, y) => rgba[(y * width + x) * 4 + 3];
  const lumAt = (x, y) => {
    const idx = (y * width + x) * 4;
    return colorLuminance(rgba[idx] / 255, rgba[idx + 1] / 255, rgba[idx + 2] / 255);
  };
  const hasExteriorTransparent = (x, y) => {
    const dirs = [[-1, 0], [1, 0], [0, -1], [0, 1]];
    for (const [dx, dy] of dirs) {
      const nx = x + dx;
      const ny = y + dy;
      if (nx >= 0 && nx < width && ny >= 0 && ny < height && alphaAt(nx, ny) <= 16) {
        return true;
      }
    }
    return false;
  };
  const hasDarkerOpaqueNeighbor = (x, y, radius, threshold) => {
    for (let ny = Math.max(0, y - radius); ny <= Math.min(height - 1, y + radius); ny++) {
      for (let nx = Math.max(0, x - radius); nx <= Math.min(width - 1, x + radius); nx++) {
        if (alphaAt(nx, ny) >= 200 && lumAt(nx, ny) < threshold) {
          return true;
        }
      }
    }
    return false;
  };

  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const idx = (y * width + x) * 4;
      const a = rgba[idx + 3];
      if (a > 16 && hasExteriorTransparent(x, y)) {
        const r = rgba[idx] / 255;
        const g = rgba[idx + 1] / 255;
        const b = rgba[idx + 2] / 255;
        const sat = colorHsvSaturation(r, g, b);
        const lum = colorLuminance(r, g, b);
        if (a >= 220 && sat < 0.25 && lum > 0.55 && hasDarkerOpaqueNeighbor(x, y, 2, lum - 0.15)) {
          opaqueMatte++;
        }
        if (a > 16 && a < 220 && sat < 0.25 && lum > 0.68 && hasDarkerOpaqueNeighbor(x, y, 1, lum - 0.20)) {
          semiMatte++;
        }
      }
    }
  }
  return { opaqueMatte, semiMatte };
}

function maxBrandMetrics(rgba) {
  let maxHslSat = 0;
  let maxLightness = 0;
  for (let i = 0; i < rgba.length; i += 4) {
    if (rgba[i + 3] > 16) {
      const r = rgba[i] / 255;
      const g = rgba[i + 1] / 255;
      const b = rgba[i + 2] / 255;
      maxHslSat = Math.max(maxHslSat, colorHslSaturation(r, g, b));
      maxLightness = Math.max(maxLightness, colorLightness(r, g, b));
    }
  }
  return { maxHslSat, maxLightness };
}

// ---------------------------------------------------------------------------
// SVG dimension parsing & rasterization
// ---------------------------------------------------------------------------
function parseSvgLogicalSize(svgSource, filePath) {
  const rootMatch = svgSource.match(/<svg\b[^>]*>/i);
  if (!rootMatch) throw new Error(`Missing <svg> root tag in ${filePath}`);
  const rootTag = rootMatch[0];
  const widthMatch = rootTag.match(/\bwidth\s*=\s*["']\s*([0-9.]+)(?:px)?\s*["']/i);
  const heightMatch = rootTag.match(/\bheight\s*=\s*["']\s*([0-9.]+)(?:px)?\s*["']/i);
  if (widthMatch && heightMatch) {
    return {
      width: Math.round(parseFloat(widthMatch[1])),
      height: Math.round(parseFloat(heightMatch[1])),
    };
  }
  const vbMatch = rootTag.match(/\bviewBox\s*=\s*["']\s*[0-9.-]+[\s,]+[0-9.-]+[\s,]+([0-9.]+)[\s,]+([0-9.]+)\s*["']/i);
  if (vbMatch) {
    return {
      width: Math.round(parseFloat(vbMatch[1])),
      height: Math.round(parseFloat(vbMatch[2])),
    };
  }
  throw new Error(`Could not determine width/height or viewBox in ${filePath}`);
}

function rasterizeSvg(svgSource, targetWidth, targetHeight) {
  const resvg = new Resvg(svgSource, {
    fitTo: { mode: 'width', value: targetWidth },
    background: 'rgba(0, 0, 0, 0)',
    shapeRendering: 2, // geometricPrecision
  });
  const rendered = resvg.render();
  if (rendered.width !== targetWidth || rendered.height !== targetHeight) {
    throw new Error(
      `Expected ${targetWidth}x${targetHeight}, but resvg rendered ${rendered.width}x${rendered.height}`
    );
  }
  return {
    width: rendered.width,
    height: rendered.height,
    pixels: rendered.pixels,
    png: Buffer.from(rendered.asPng()),
  };
}

function readPngDimensions(pngBuffer) {
  if (pngBuffer.length < 24) return null;
  return {
    width: pngBuffer.readUInt32BE(16),
    height: pngBuffer.readUInt32BE(20),
  };
}

function discoverSvgs(svgDir, onlySet) {
  const files = fs.readdirSync(svgDir).filter((f) => f.endsWith('.svg')).sort();
  const baseFiles = files.filter((f) => !f.endsWith('-dark.svg'));
  const entries = [];
  for (const file of baseFiles) {
    const selector = file.slice(0, -4);
    if (onlySet && !onlySet.has(selector)) continue;
    const darkFile = `${selector}-dark.svg`;
    const darkPath = path.join(svgDir, darkFile);
    entries.push({
      selector,
      svgPath: path.join(svgDir, file),
      darkSvgPath: fs.existsSync(darkPath) ? darkPath : null,
    });
  }
  return entries;
}

const VALID_ALLOWED_SIZES = new Set(['16x16', '32x16', '425x147']);

function isValidLogicalSize(width, height) {
  return VALID_ALLOWED_SIZES.has(`${width}x${height}`);
}

// ---------------------------------------------------------------------------
// CLI argument parsing
// ---------------------------------------------------------------------------
function parseArgs(argv) {
  const command = argv[2];
  const flags = {};
  for (let i = 3; i < argv.length; i++) {
    const token = argv[i];
    if (token.startsWith('--')) {
      const key = token.slice(2);
      const next = argv[i + 1];
      if (!next || next.startsWith('--')) {
        flags[key] = true;
      } else {
        flags[key] = next;
        i++;
      }
    }
  }
  return { command, flags };
}

function parseCsvSet(value) {
  if (!value) return null;
  return new Set(value.split(',').map((s) => s.trim()).filter(Boolean));
}

function escapeHtml(str) {
  return String(str)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function toDataUri(pngBuffer) {
  return `data:image/png;base64,${pngBuffer.toString('base64')}`;
}

// ---------------------------------------------------------------------------
// Command: preview
// ---------------------------------------------------------------------------
function runPreview(flags) {
  const svgDir = flags.svg;
  const outHtml = flags.out;
  if (!svgDir || !outHtml) {
    throw new Error('Usage: preview [--orig <origDir>] --svg <svgDir> --out <previewHtml> [--compare-with <refSvgDir>] [--pharo-ref <dir>] [--only <sels>] [--dark-text #FFFFFF] [--dark-colored <sels>]');
  }
  const origDir = flags.orig || null;
  const compareWithDir = flags['compare-with'] || null;
  const pharoRefDir = flags['pharo-ref'] || (origDir && fs.existsSync(path.join(origDir, 'pharo-ref')) ? path.join(origDir, 'pharo-ref') : null);
  const onlySet = parseCsvSet(flags.only);
  const darkColoredSet = parseCsvSet(flags['dark-colored']) || new Set();
  const darkTextHex = typeof flags['dark-text'] === 'string' ? flags['dark-text'] : '#FFFFFF';
  const targetColor = parseHexColor(darkTextHex);

  const entries = discoverSvgs(svgDir, onlySet);
  const rows = [];

  for (const entry of entries) {
    const svgSource = fs.readFileSync(entry.svgPath, 'utf8');
    const { width, height } = parseSvgLogicalSize(svgSource, entry.svgPath);
    const r1 = rasterizeSvg(svgSource, width, height);
    const r2 = rasterizeSvg(svgSource, width * 2, height * 2);

    const isMono = isMonochromeDarkRgba(r1.pixels);
    const isDarkColored = darkColoredSet.has(entry.selector);
    const halo1 = whiteMatteHaloCounts(r1.pixels, r1.width, r1.height);
    const halo2 = whiteMatteHaloCounts(r2.pixels, r2.width, r2.height);

    // Compute algorithmic dark adaptation
    let autoDark1Rgba, autoDark2Rgba, modeLabel;
    if (isDarkColored) {
      autoDark1Rgba = adaptDarkColoredRgba(r1.pixels, targetColor);
      autoDark2Rgba = adaptDarkColoredRgba(r2.pixels, targetColor);
      modeLabel = 'darkColored';
    } else if (isMono) {
      autoDark1Rgba = adaptMonochromeDarkRgba(r1.pixels, targetColor);
      autoDark2Rgba = adaptMonochromeDarkRgba(r2.pixels, targetColor);
      modeLabel = 'monochrome';
    } else {
      autoDark1Rgba = r1.pixels;
      autoDark2Rgba = r2.pixels;
      modeLabel = 'colored';
    }
    const autoDark1Png = encodeRgbaToPng(autoDark1Rgba, r1.width, r1.height);
    const autoDark2Png = encodeRgbaToPng(autoDark2Rgba, r2.width, r2.height);

    // Optional originals
    let orig1Light = null, orig1Dark = null, orig2Light = null, origDimText = null;
    let origWidth = width, origHeight = height;
    if (origDir) {
      const p1L = path.join(origDir, 'orig-1x-light', `${entry.selector}.png`);
      const p1D = path.join(origDir, 'orig-1x-dark', `${entry.selector}.png`);
      const p2L = path.join(origDir, 'orig-2x-light', `${entry.selector}.png`);
      if (fs.existsSync(p1L)) {
        orig1Light = fs.readFileSync(p1L);
        const dim = readPngDimensions(orig1Light);
        if (dim) {
          origDimText = `${dim.width}×${dim.height}`;
          origWidth = dim.width;
          origHeight = dim.height;
        }
      }
      if (fs.existsSync(p1D)) orig1Dark = fs.readFileSync(p1D);
      if (fs.existsSync(p2L)) orig2Light = fs.readFileSync(p2L);
    }

    const pushRow = (label, dark1Rgba, dark2Rgba, dark1Png, dark2Png, mode) => {
      const darkLum1 = averageOpaqueLuminance(dark1Rgba);
      const darkLum2 = averageOpaqueLuminance(dark2Rgba);
      const brand = maxBrandMetrics(dark1Rgba);
      rows.push({
        selector: entry.selector,
        label,
        width,
        height,
        origWidth,
        origHeight,
        origDimText,
        mode,
        halo1,
        halo2,
        darkLum1,
        darkLum2,
        brand,
        orig1Light,
        orig1Dark,
        orig2Light,
        new1Light: r1.png,
        new1Dark: dark1Png,
        new2Light: r2.png,
        new2Dark: dark2Png,
      });
    };

    if (entry.darkSvgPath) {
      const darkSvgSource = fs.readFileSync(entry.darkSvgPath, 'utf8');
      const d1 = rasterizeSvg(darkSvgSource, width, height);
      const d2 = rasterizeSvg(darkSvgSource, width * 2, height * 2);
      pushRow(`${entry.selector} (explicit -dark.svg)`, d1.pixels, d2.pixels, d1.png, d2.png, 'explicitDark');
      if (isDarkColored) {
        pushRow(`${entry.selector} (auto darkColored)`, autoDark1Rgba, autoDark2Rgba, autoDark1Png, autoDark2Png, 'darkColored');
      }
    } else {
      pushRow(entry.selector, autoDark1Rgba, autoDark2Rgba, autoDark1Png, autoDark2Png, modeLabel);
    }
  }

  // Optional Pharo svgPack reference icons
  const pharoRefs = [];
  if (pharoRefDir && fs.existsSync(pharoRefDir)) {
    const names = ['smallSave', 'smallUndo', 'smallRedo', 'home', 'package', 'github', 'checkBoxOff'];
    for (const name of names) {
      const p1 = path.join(pharoRefDir, `${name}-1x.png`);
      const p2 = path.join(pharoRefDir, `${name}-2x.png`);
      if (fs.existsSync(p1)) {
        pharoRefs.push({
          name,
          png1: fs.readFileSync(p1),
          png2: fs.existsSync(p2) ? fs.readFileSync(p2) : null,
        });
      }
    }
  }

  // Optional sibling SVG references (--compare-with)
  const siblingRefs = [];
  if (compareWithDir && fs.existsSync(compareWithDir)) {
    for (const ref of discoverSvgs(compareWithDir, null).slice(0, 12)) {
      const src = fs.readFileSync(ref.svgPath, 'utf8');
      const { width, height } = parseSvgLogicalSize(src, ref.svgPath);
      if (width > 64) continue;
      const r1 = rasterizeSvg(src, width, height);
      const r2 = rasterizeSvg(src, width * 2, height * 2);
      const darkRgba = isMonochromeDarkRgba(r1.pixels)
        ? adaptMonochromeDarkRgba(r1.pixels, targetColor)
        : r1.pixels;
      siblingRefs.push({
        selector: ref.selector,
        width,
        height,
        light1: r1.png,
        light2: r2.png,
        dark1: encodeRgbaToPng(darkRgba, width, height),
      });
    }
  }

  const isMigration = Boolean(origDir);
  const html = renderPreviewHtml({
    title: path.basename(path.dirname(path.resolve(outHtml))),
    isMigration,
    darkTextHex,
    rows,
    pharoRefs,
    siblingRefs,
  });

  fs.mkdirSync(path.dirname(path.resolve(outHtml)), { recursive: true });
  fs.writeFileSync(outHtml, html, 'utf8');

  // Print concise CLI verification summary
  const haloFails = rows.filter(
    (r) => r.halo1.opaqueMatte > 0 || r.halo1.semiMatte > 0 || r.halo2.opaqueMatte > 0 || r.halo2.semiMatte > 0
  );
  const monoLowLum = rows.filter((r) => r.mode === 'monochrome' && (r.darkLum1 <= 0.65 || r.darkLum2 <= 0.65));
  console.log(`Preview written to ${outHtml}`);
  console.log(`Rows: ${rows.length} (${entries.length} base SVGs) | Mode: ${isMigration ? '7-col migration' : '4-col standalone'}`);
  console.log(`Halo failures: ${haloFails.length} | Monochrome dark-lum<=0.65: ${monoLowLum.length}`);
  if (haloFails.length > 0) {
    for (const r of haloFails) {
      console.log(`  HALO WARN ${r.label}: 1x=${r.halo1.opaqueMatte}/${r.halo1.semiMatte}, 2x=${r.halo2.opaqueMatte}/${r.halo2.semiMatte}`);
    }
  }
  if (monoLowLum.length > 0) {
    for (const r of monoLowLum) {
      console.log(`  LUM WARN  ${r.label}: dark1x=${r.darkLum1.toFixed(2)}, dark2x=${r.darkLum2.toFixed(2)}`);
    }
  }
}

function renderPreviewHtml({ title, isMigration, darkTextHex, rows, pharoRefs, siblingRefs }) {
  const renderImgPair = (pngBuf, logicalW, logicalH, is2x, allowPixelZoom) => {
    if (!pngBuf) return '<span class="missing">—</span>';
    const uri = toDataUri(pngBuf);
    const isLarge = logicalW > 64;
    const zoomScale = isLarge ? 1 : (is2x ? 2 : 4);
    const zoomW = isLarge ? logicalW : (is2x ? logicalW * 2 * zoomScale / 2 : logicalW * zoomScale);
    const zoomH = isLarge ? logicalH : (is2x ? logicalH * 2 * zoomScale / 2 : logicalH * zoomScale);
    const physicalInspect = is2x && !isLarge
      ? `<img class="phys2x" src="${uri}" width="${logicalW * 2}" height="${logicalH * 2}" title="Physical 2× (${logicalW * 2}×${logicalH * 2}px)">`
      : '';
    const zoomed = allowPixelZoom && !isLarge
      ? `<img class="zoom" src="${uri}" width="${logicalW * 4}" height="${logicalH * 4}" title="4× pixelated inspection">`
      : '';
    return `<div class="cell-imgs">
      <img class="native" src="${uri}" width="${logicalW}" height="${logicalH}" title="Logical ${logicalW}×${logicalH} (${is2x ? '2× retina' : '1×'})">
      ${physicalInspect}
      ${zoomed}
    </div>`;
  };

  const toolbarSmallRows = rows.filter((r) => r.width <= 32 && !r.label.includes('(auto darkColored)'));
  const toolbarStripHtml = (theme) => {
    const bgClass = theme === 'dark' ? 'dark-bg' : 'light-bg';
    const pharoItems = pharoRefs.map((ref) => {
      const uri = toDataUri(ref.png2 || ref.png1);
      return `<span class="tb-item pharo" title="Pharo svgPack: #${escapeHtml(ref.name)}"><img src="${uri}" width="16" height="16"></span>`;
    }).join('');
    const newItems = toolbarSmallRows.map((r) => {
      const buf = theme === 'dark' ? r.new2Dark : r.new2Light;
      return `<span class="tb-item" title="${escapeHtml(r.selector)}"><img src="${toDataUri(buf)}" width="${r.width}" height="${r.height}"></span>`;
    }).join('');
    return `<div class="toolbar-strip ${bgClass}">
      <span class="tb-label">${theme === 'dark' ? 'Dark (#2D2D2D)' : 'Light (#F0F0F0)'}:</span>
      ${pharoItems ? `${pharoItems}<span class="tb-sep"></span>` : ''}
      ${newItems}
    </div>`;
  };

  const siblingHtml = siblingRefs.length === 0 ? '' : `
    <section class="panel">
      <h2>Sibling Reference Icons (--compare-with)</h2>
      <div class="toolbar-strip light-bg">
        ${siblingRefs.map((s) => `<span class="tb-item" title="${escapeHtml(s.selector)}"><img src="${toDataUri(s.light2)}" width="${s.width}" height="${s.height}"></span>`).join('')}
      </div>
      <div class="toolbar-strip dark-bg">
        ${siblingRefs.map((s) => `<span class="tb-item" title="${escapeHtml(s.selector)}"><img src="${toDataUri(s.dark1)}" width="${s.width}" height="${s.height}"></span>`).join('')}
      </div>
    </section>`;

  const tableRowsHtml = rows.map((r) => {
    const dimBadge = r.origDimText
      ? `${r.origDimText} → ${r.width}×${r.height} / ${r.width * 2}×${r.height * 2}`
      : `${r.width}×${r.height} / ${r.width * 2}×${r.height * 2}`;
    const haloOk = r.halo1.opaqueMatte === 0 && r.halo1.semiMatte === 0 && r.halo2.opaqueMatte === 0 && r.halo2.semiMatte === 0;
    const haloBadge = haloOk
      ? '<span class="badge ok">halo 0/0</span>'
      : `<span class="badge err">halo 1×:${r.halo1.opaqueMatte}/${r.halo1.semiMatte} 2×:${r.halo2.opaqueMatte}/${r.halo2.semiMatte}</span>`;
    const lumBadge = `<span class="badge ${r.mode === 'monochrome' && r.darkLum1 <= 0.65 ? 'err' : 'neutral'}">darkL ${r.darkLum1.toFixed(2)} / ${r.darkLum2.toFixed(2)}</span>`;
    const modeBadge = `<span class="badge mode-${r.mode}">${r.mode}</span>`;
    const brandBadge = (r.mode === 'darkColored' || r.mode === 'explicitDark')
      ? `<span class="badge ${r.brand.maxHslSat <= 0.68 && r.brand.maxLightness <= 0.90 ? 'ok' : 'err'}">S≤${r.brand.maxHslSat.toFixed(2)} L≤${r.brand.maxLightness.toFixed(2)}</span>`
      : '';
    const isLarge = r.width > 64;

    if (isLarge) {
      return `<tr class="large-row">
        <td colspan="${isMigration ? 8 : 5}">
          <div class="large-header">
            <strong>${escapeHtml(r.label)}</strong>
            <span class="badge dim">${escapeHtml(dimBadge)}</span>
            ${modeBadge} ${haloBadge} ${lumBadge} ${brandBadge}
          </div>
          <div class="large-grid">
            ${isMigration ? `
              <div class="large-card light-bg"><div class="cap">Orig 1× Light</div>${renderImgPair(r.orig1Light, r.origWidth, r.origHeight, false, false)}</div>
              <div class="large-card dark-bg"><div class="cap">Orig 1× Dark</div>${renderImgPair(r.orig1Dark, r.origWidth, r.origHeight, false, false)}</div>
            ` : ''}
            <div class="large-card light-bg"><div class="cap">New 1× Light (${r.width}×${r.height})</div>${renderImgPair(r.new1Light, r.width, r.height, false, false)}</div>
            <div class="large-card dark-bg"><div class="cap">New 1× Dark (${r.width}×${r.height})</div>${renderImgPair(r.new1Dark, r.width, r.height, false, false)}</div>
            <div class="large-card light-bg"><div class="cap">New 2× Light (Retina ${r.width * 2}×${r.height * 2} @ logical ${r.width}×${r.height})</div>${renderImgPair(r.new2Light, r.width, r.height, true, false)}</div>
            <div class="large-card dark-bg"><div class="cap">New 2× Dark (Retina ${r.width * 2}×${r.height * 2} @ logical ${r.width}×${r.height})</div>${renderImgPair(r.new2Dark, r.width, r.height, true, false)}</div>
          </div>
        </td>
      </tr>`;
    }

    return `<tr>
      <td class="meta">
        <div class="sel">${escapeHtml(r.label)}</div>
        <div class="badges">
          <span class="badge dim">${escapeHtml(dimBadge)}</span>
          ${modeBadge}
          ${haloBadge}
          ${lumBadge}
          ${brandBadge}
        </div>
      </td>
      ${isMigration ? `
        <td class="light-bg">${renderImgPair(r.orig1Light, r.origWidth, r.origHeight, false, true)}</td>
        <td class="dark-bg">${renderImgPair(r.orig1Dark, r.origWidth, r.origHeight, false, true)}</td>
        <td class="light-bg">${renderImgPair(r.orig2Light, r.origWidth, r.origHeight, true, true)}</td>
      ` : ''}
      <td class="light-bg">${renderImgPair(r.new1Light, r.width, r.height, false, true)}</td>
      <td class="dark-bg">${renderImgPair(r.new1Dark, r.width, r.height, false, true)}</td>
      <td class="light-bg">${renderImgPair(r.new2Light, r.width, r.height, true, true)}</td>
      <td class="dark-bg">${renderImgPair(r.new2Dark, r.width, r.height, true, true)}</td>
    </tr>`;
  }).join('\n');

  return `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>OpenPonk Hi-DPI Icon Preview — ${escapeHtml(title)}</title>
<style>
  :root { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; color: #1f2328; background: #fafafa; }
  body { margin: 20px; }
  header { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 12px; margin-bottom: 16px; }
  h1 { margin: 0; font-size: 20px; }
  h2 { margin: 0 0 8px 0; font-size: 14px; color: #475569; }
  .controls { display: flex; gap: 10px; align-items: center; font-size: 13px; }
  .controls label { display: inline-flex; align-items: center; gap: 5px; background: #fff; border: 1px solid #d0d7de; padding: 5px 10px; border-radius: 6px; cursor: pointer; }
  .panel { background: #fff; border: 1px solid #d0d7de; border-radius: 8px; padding: 12px; margin-bottom: 16px; }
  .toolbar-strip { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; padding: 8px 10px; border-radius: 6px; margin-bottom: 6px; }
  .toolbar-strip:last-child { margin-bottom: 0; }
  .tb-label { font-size: 12px; font-weight: 600; min-width: 115px; }
  .dark-bg .tb-label { color: #e2e8f0; }
  .tb-item { display: inline-flex; align-items: center; justify-content: center; padding: 4px; border-radius: 4px; }
  .tb-item.pharo { outline: 1px dashed rgba(128,128,128,0.45); }
  .tb-sep { width: 1px; height: 20px; background: rgba(128,128,128,0.5); margin: 0 4px; }
  .light-bg { background: #F0F0F0; }
  .dark-bg { background: #2D2D2D; }
  table { width: 100%; border-collapse: collapse; background: #fff; border: 1px solid #d0d7de; border-radius: 8px; overflow: hidden; }
  th, td { border: 1px solid #d0d7de; padding: 8px; text-align: center; vertical-align: middle; }
  th { background: #f6f8fa; font-size: 12px; font-weight: 600; position: sticky; top: 0; z-index: 2; }
  td.meta { text-align: left; min-width: 210px; background: #fff; }
  .sel { font-family: ui-monospace, SFMono-Regular, Consolas, monospace; font-size: 13px; font-weight: 600; margin-bottom: 5px; }
  .badges { display: flex; flex-wrap: wrap; gap: 4px; }
  .badge { font-size: 10.5px; padding: 1px 6px; border-radius: 10px; font-family: ui-monospace, Consolas, monospace; border: 1px solid transparent; }
  .badge.dim { background: #eef2ff; color: #3730a3; border-color: #c7d2fe; }
  .badge.ok { background: #dcfce7; color: #166534; border-color: #bbf7d0; }
  .badge.err { background: #fee2e2; color: #991b1b; border-color: #fecaca; font-weight: 700; }
  .badge.neutral { background: #f1f5f9; color: #334155; border-color: #cbd5e1; }
  .badge.mode-monochrome { background: #e2e8f0; color: #0f172a; }
  .badge.mode-colored { background: #fef3c7; color: #92400e; }
  .badge.mode-darkColored { background: #dbeafe; color: #1e40af; }
  .badge.mode-explicitDark { background: #ede9fe; color: #5b21b6; }
  .cell-imgs { display: inline-flex; flex-direction: column; align-items: center; gap: 6px; }
  img.zoom { image-rendering: pixelated; border: 1px solid rgba(128,128,128,0.25); }
  img.phys2x { image-rendering: auto; border: 1px dashed rgba(128,128,128,0.3); }
  body.hide-zoom img.zoom { display: none; }
  body.hide-phys img.phys2x { display: none; }
  .missing { color: #94a3b8; font-size: 12px; }
  .large-row td { text-align: left; background: #fff; padding: 14px; }
  .large-header { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; margin-bottom: 10px; font-family: ui-monospace, Consolas, monospace; }
  .large-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(440px, 1fr)); gap: 10px; }
  .large-card { padding: 12px; border-radius: 6px; text-align: center; }
  .large-card .cap { font-size: 11px; margin-bottom: 8px; font-weight: 600; color: #475569; }
  .large-card.dark-bg .cap { color: #cbd5e1; }
</style>
</head>
<body>
<header>
  <div>
    <h1>OpenPonk Hi-DPI Icon Preview — ${escapeHtml(title)}</h1>
    <div style="font-size:12px;color:#57606a;margin-top:2px;">Dark target text color: <code>${escapeHtml(darkTextHex)}</code> | Light bg: <code>#F0F0F0</code> | Dark bg: <code>#2D2D2D</code></div>
  </div>
  <div class="controls">
    <label><input type="checkbox" checked onchange="document.body.classList.toggle('hide-zoom', !this.checked)"> Show 4× pixel zoom</label>
    <label><input type="checkbox" checked onchange="document.body.classList.toggle('hide-phys', !this.checked)"> Show physical 2× (32px)</label>
  </div>
</header>

<section class="panel">
  <h2>Simulated Toolbar / Palette Strip (Dashed = Pharo 14 svgPack reference icons)</h2>
  ${toolbarStripHtml('light')}
  ${toolbarStripHtml('dark')}
</section>

${siblingHtml}

<table>
  <thead>
    <tr>
      <th>Icon &amp; Diagnostics</th>
      ${isMigration ? `
        <th>Original 1× Light</th>
        <th>Original 1× Dark</th>
        <th>Original 2× Light<br>(Pharo upscaled)</th>
      ` : ''}
      <th>New 1× Light</th>
      <th>New 1× Dark</th>
      <th>New 2× Light</th>
      <th>New 2× Dark</th>
    </tr>
  </thead>
  <tbody>
    ${tableRowsHtml}
  </tbody>
</table>
</body>
</html>`;
}

// ---------------------------------------------------------------------------
// Command: export
// ---------------------------------------------------------------------------
function runExport(flags) {
  const svgDir = flags.svg;
  const outJson = flags.out;
  if (!svgDir || !outJson) {
    throw new Error('Usage: export --svg <svgDir> --out <manifestJson> [--only <sels>] [--png-dir <dir>] [--dark-colored <sels>] [--class OPCoreIcons] [--singular]');
  }
  const onlySet = parseCsvSet(flags.only);
  const darkColoredSet = parseCsvSet(flags['dark-colored']) || new Set();
  const pngDir = flags['png-dir'] || null;
  const targetClass = flags.class || 'OPCoreIcons';
  const singular = Boolean(flags.singular);
  const allowHalo = Boolean(flags['allow-halo']);

  const entries = discoverSvgs(svgDir, onlySet);
  const manifest = {};
  const errors = [];

  if (pngDir) fs.mkdirSync(pngDir, { recursive: true });

  for (const entry of entries) {
    const svgSource = fs.readFileSync(entry.svgPath, 'utf8');
    const { width, height } = parseSvgLogicalSize(svgSource, entry.svgPath);
    if (!isValidLogicalSize(width, height)) {
      errors.push(`${entry.selector}: invalid logical size ${width}x${height} (allowed: 16x16, 32x16, 425x147)`);
      continue;
    }

    const r1 = rasterizeSvg(svgSource, width, height);
    const r2 = rasterizeSvg(svgSource, width * 2, height * 2);

    const halo1 = whiteMatteHaloCounts(r1.pixels, r1.width, r1.height);
    const halo2 = whiteMatteHaloCounts(r2.pixels, r2.width, r2.height);
    if (!allowHalo && (halo1.opaqueMatte > 0 || halo1.semiMatte > 0 || halo2.opaqueMatte > 0 || halo2.semiMatte > 0)) {
      errors.push(`${entry.selector}: white-matte halo detected (1x=${halo1.opaqueMatte}/${halo1.semiMatte}, 2x=${halo2.opaqueMatte}/${halo2.semiMatte})`);
    }

    const item = {
      width,
      height,
      mode: entry.darkSvgPath ? 'explicitDark' : (darkColoredSet.has(entry.selector) ? 'darkColored' : 'standard'),
      base64_1x: r1.png.toString('base64'),
      base64_2x: r2.png.toString('base64'),
    };

    if (pngDir) {
      fs.writeFileSync(path.join(pngDir, `${entry.selector}-1x.png`), r1.png);
      fs.writeFileSync(path.join(pngDir, `${entry.selector}-2x.png`), r2.png);
    }

    if (entry.darkSvgPath) {
      const darkSource = fs.readFileSync(entry.darkSvgPath, 'utf8');
      const d1 = rasterizeSvg(darkSource, width, height);
      const d2 = rasterizeSvg(darkSource, width * 2, height * 2);
      item.base64_dark_1x = d1.png.toString('base64');
      item.base64_dark_2x = d2.png.toString('base64');
      if (pngDir) {
        fs.writeFileSync(path.join(pngDir, `${entry.selector}-dark-1x.png`), d1.png);
        fs.writeFileSync(path.join(pngDir, `${entry.selector}-dark-2x.png`), d2.png);
      }
    }

    manifest[entry.selector] = item;
  }

  if (errors.length > 0) {
    console.error('Export validation failed:');
    for (const err of errors) console.error(`  - ${err}`);
    process.exit(1);
  }

  fs.mkdirSync(path.dirname(path.resolve(outJson)), { recursive: true });
  fs.writeFileSync(outJson, JSON.stringify(manifest, null, 2) + '\n', 'utf8');
  console.log(`Exported ${Object.keys(manifest).length} icons to ${outJson}`);
  const absPath = path.resolve(outJson).replace(/\\/g, '/');
  if (singular) {
    console.log(`Pharo Playground:\n  OPIconImporter new targetClass: ${targetClass}; useInstanceSideSingularConvention; importManifest: '${absPath}' asFileReference.`);
  } else {
    console.log(`Pharo Playground:\n  OPIconImporter importManifest: '${absPath}' asFileReference into: ${targetClass}.`);
  }
}

// ---------------------------------------------------------------------------
// Entrypoint
// ---------------------------------------------------------------------------
try {
  const { command, flags } = parseArgs(process.argv);
  if (command === 'preview') {
    runPreview(flags);
  } else if (command === 'export') {
    runExport(flags);
  } else {
    console.error('Usage: node build-icons.mjs <preview|export> [options]');
    process.exit(1);
  }
} catch (err) {
  console.error(err.message || err);
  process.exit(1);
}
