import { gridToSVG, textGrid } from './pixels.js';

const ARROWS = {
  up: ['..#..', '.###.', '#####', '..#..', '..#..', '..#..', '..#..'],
  down: ['..#..', '..#..', '..#..', '..#..', '#####', '.###.', '..#..'],
  left: ['..#....', '.##....', '#######', '.##....', '..#....'],
  right: ['....#..', '....##.', '#######', '....##.', '....#..'],
  arrows: ['....#....', '...###...', '....#....', '.#..#..#.', '#########', '.#..#..#.', '....#....', '...###...', '....#....'],
};

const MOUSE = [
  '...#####...',
  '..#..#..#..',
  '.#...#...#.',
  '#....#....#',
  '#....#....#',
  '#....#....#',
  '###########',
  '#.........#',
  '#.........#',
  '#.........#',
  '#.........#',
  '.#.......#.',
  '..#######..',
];

const fillMouse = (inside) =>
  MOUSE.map((line, y) => {
    const first = line.indexOf('#');
    const last = line.lastIndexOf('#');
    return [...line].map((c, x) => (y < 6 && x > first && x < last && inside(x) ? '#' : c)).join('');
  });

const MICE = {
  mouse: MOUSE,
  mouseLeft: fillMouse((x) => x < 5),
  mouseRight: fillMouse((x) => x > 5),
};

function keycap(glyph) {
  const w = Math.max(9, glyph[0].length + 4);
  const h = 11;
  const left = Math.floor((w - glyph[0].length) / 2);
  const top = Math.floor((h - glyph.length) / 2);
  const rows = Array.from({ length: h }, (_, y) =>
    Array.from({ length: w }, (_, x) => (glyph[y - top]?.[x - left] === '#' ? '#' : '.')).join(''),
  );
  return [`.${'#'.repeat(w)}.`, ...rows.map((r) => `#${r}#`), `#${'#'.repeat(w)}#`, `.${'#'.repeat(w)}.`];
}

export function keyGrid(name) {
  if (MICE[name]) return MICE[name];
  return keycap(ARROWS[name] ?? textGrid(name));
}

export function keySVG(name, scale = 2) {
  return gridToSVG(keyGrid(name), scale);
}
