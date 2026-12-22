import { writeFileSync, mkdirSync } from 'node:fs';
import { deflateSync } from 'node:zlib';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { ICONS, wordmark, textGrid, forEachRun } from '../core/pixels.js';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const swiftOut = join(root, 'ios', 'ArcadeKit', 'Sources', 'ArcadeKit', 'Generated');
const iconOut = join(root, 'ios', 'PopupArcade', 'Assets.xcassets', 'AppIcon.appiconset');

const FONT_CHARS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -+!:.?';
const ACCENTED_CHARS = 'ÇĞİÖŞÜ';

const swiftString = (s) => `"${s.replace(/\\/g, '\\\\').replace(/"/g, '\\"')}"`;
const swiftGrid = (grid, indent) =>
  `PixelGrid([\n${grid.map((r) => `${indent}    ${swiftString(r)},`).join('\n')}\n${indent}])`;

function buildSwift() {
  const glyphs = (chars) =>
    [...chars].map((ch) => `        ${swiftString(ch)}: ${swiftGrid(textGrid(ch), '        ')},`).join('\n');
  const icons = Object.keys(ICONS)
    .sort()
    .map((key) => `        ${swiftString(key)}: ${swiftGrid(ICONS[key], '        ')},`)
    .join('\n');
  return `public enum Pixels {
    public static let font: [Character: PixelGrid] = [
${glyphs(FONT_CHARS)}
    ]

    public static let accented: [Character: PixelGrid] = [
${glyphs(ACCENTED_CHARS)}
    ]

    public static let icons: [String: PixelGrid] = [
${icons}
    ]

    public static let wordmarkStacked = ${swiftGrid(wordmark('stacked'), '    ')}

    public static let wordmarkRow = ${swiftGrid(wordmark('row'), '    ')}
}
`;
}

const CRC_TABLE = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});

function crc32(buf) {
  let c = 0xffffffff;
  for (const b of buf) c = CRC_TABLE[(c ^ b) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const body = Buffer.concat([Buffer.from(type), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body));
  return Buffer.concat([len, body, crc]);
}

function encodeRGB(w, h, rgb) {
  const raw = Buffer.alloc((w * 3 + 1) * h);
  for (let y = 0; y < h; y++) rgb.copy(raw, y * (w * 3 + 1) + 1, y * w * 3, (y + 1) * w * 3);
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0);
  ihdr.writeUInt32BE(h, 4);
  ihdr.set([8, 2, 0, 0, 0], 8);
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk('IHDR', ihdr),
    chunk('IDAT', deflateSync(raw)),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

function appIcon(fg, bg) {
  const size = 1024;
  const scale = 32;
  const grid = ICONS.cabinet;
  const data = Buffer.alloc(size * size * 3);
  for (let i = 0; i < size * size; i++) data.set(bg, i * 3);
  const ox = Math.floor((size - grid[0].length * scale) / 2);
  const oy = Math.floor((size - grid.length * scale) / 2);
  forEachRun(grid, (gx, gy, len) => {
    for (let y = 0; y < scale; y++) {
      for (let x = 0; x < len * scale; x++) {
        data.set(fg, ((oy + gy * scale + y) * size + ox + gx * scale + x) * 3);
      }
    }
  });
  return encodeRGB(size, size, data);
}

const ICON_CONTENTS = {
  images: [
    { filename: 'AppIcon.png', idiom: 'universal', platform: 'ios', size: '1024x1024' },
    {
      appearances: [{ appearance: 'luminosity', value: 'dark' }],
      filename: 'AppIcon-Dark.png',
      idiom: 'universal',
      platform: 'ios',
      size: '1024x1024',
    },
  ],
  info: { author: 'xcode', version: 1 },
};

mkdirSync(swiftOut, { recursive: true });
mkdirSync(iconOut, { recursive: true });
writeFileSync(join(swiftOut, 'Pixels.swift'), buildSwift());
writeFileSync(join(iconOut, 'AppIcon.png'), appIcon([255, 255, 255], [17, 17, 17]));
writeFileSync(join(iconOut, 'AppIcon-Dark.png'), appIcon([242, 242, 242], [13, 13, 13]));
writeFileSync(join(iconOut, 'Contents.json'), `${JSON.stringify(ICON_CONTENTS, null, 2)}\n`);

console.log('iOS pixel art and app icons generated');
