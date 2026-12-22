import { drawGrid } from '../core/pixels.js';
import { palette, drawMessage } from '../core/canvas-ui.js';
import { nextFrame, now } from '../core/clock.js';
import { px } from '../core/i18n.js';

const WIDTH = 600;
const HEIGHT = 260;
const ROAD_TOP = 24;
const LANES = 4;
const LANE_H = 52;
const ROAD_BOTTOM = ROAD_TOP + LANES * LANE_H;
const PLAYER_X = 56;
const SCALE = 3;
const START_SPEED = 260;
const MAX_SPEED = 720;
const ACCELERATION = 7;
const SCORE_RATE = 0.05;
const SHIFT_SPEED = 900;
const HIT_PADDING = 5;
const RESTART_DELAY = 350;
const DASH = 28;
const DASH_GAP = 22;

function vehicle(length, cab) {
  const h = 10;
  const rows = [];
  for (let y = 0; y < h; y++) {
    let line = '';
    for (let x = 0; x < length; x++) {
      const wheel = (y === 0 || y === h - 1) && ((x >= 2 && x <= 4) || (x >= length - 5 && x <= length - 3));
      const inBody = y >= 1 && y <= h - 2;
      const corner = (x === 0 || x === length - 1) && (y === 1 || y === h - 2);
      const edge = x === 0 || x === length - 1 || y === 1 || y === h - 2;
      const windows = y >= 3 && y <= h - 4 && cab.includes(x);
      line += wheel || (inBody && !corner && (edge || windows)) ? '#' : '.';
    }
    rows.push(line);
  }
  return rows;
}

function fill(grid, holes) {
  return grid.map((row, y) => {
    const first = row.indexOf('#', 0);
    if (y === 0 || y === grid.length - 1 || first < 0) return row;
    const last = row.lastIndexOf('#');
    let out = '';
    for (let x = 0; x < row.length; x++) {
      const inside = x >= first && x <= last;
      out += inside && !(y >= 3 && y <= grid.length - 4 && holes.includes(x)) ? '#' : row[x];
    }
    return out;
  });
}

export const CAR = vehicle(15, [3, 10, 11]);
export const PLAYER = fill(vehicle(15, []), [3, 10, 11]);
export const TRUCK = (() => {
  const trailer = vehicle(16, [5, 10]);
  const cab = vehicle(8, [5]);
  return trailer.map((row, y) => `${row}${y >= 4 && y <= 5 ? '#' : '.'}${cab[y]}`);
})();

const CAR_W = CAR[0].length * SCALE;
const CAR_H = CAR.length * SCALE;
const TRUCK_W = TRUCK[0].length * SCALE;

export const laneY = (lane) => ROAD_TOP + lane * LANE_H + (LANE_H - CAR_H) / 2;

export function waveLanes(score, random = Math.random) {
  const maxBlocked = score < 80 ? 2 : 3;
  const count = 1 + Math.floor(random() * maxBlocked);
  const lanes = [0, 1, 2, 3];
  for (let i = lanes.length - 1; i > 0; i--) {
    const j = Math.floor(random() * (i + 1));
    [lanes[i], lanes[j]] = [lanes[j], lanes[i]];
  }
  return lanes.slice(0, Math.min(count, LANES - 1));
}

function createLaneweave({ canvas, ctx }, api) {
  const colors = palette();
  let state = 'ready';
  let overAt = 0;
  let lane;
  let y;
  let speed;
  let distance;
  let score;
  let nextWave;
  let traffic;
  let dashOffset;
  let record;
  let last = 0;
  let raf = 0;

  function reset() {
    lane = 1;
    y = laneY(lane);
    speed = START_SPEED;
    distance = 0;
    score = 0;
    nextWave = 260;
    traffic = [];
    dashOffset = 0;
    record = false;
    api.setScore(0);
  }

  function shift(d) {
    if (state !== 'running') return;
    lane = Math.max(0, Math.min(LANES - 1, lane + d));
  }

  function spawnWave() {
    for (const l of waveLanes(score)) {
      const truck = Math.random() < 0.3;
      traffic.push({
        lane: l,
        x: WIDTH + 10 + Math.random() * 40,
        y: laneY(l),
        w: truck ? TRUCK_W : CAR_W,
        h: CAR_H,
        truck,
      });
    }
    nextWave = Math.max(CAR_W * 3.2, speed * (0.75 + Math.random() * 0.5));
  }

  function hits(o) {
    const p = HIT_PADDING;
    return (
      PLAYER_X + p < o.x + o.w - p &&
      PLAYER_X + CAR_W - p > o.x + p &&
      y + p < o.y + o.h - p &&
      y + CAR_H - p > o.y + p
    );
  }

  function update(dt) {
    speed = Math.min(MAX_SPEED, speed + ACCELERATION * dt);
    const dx = speed * dt;
    distance += dx;
    dashOffset = (dashOffset + dx) % (DASH + DASH_GAP);

    const target = laneY(lane);
    const step = SHIFT_SPEED * dt;
    y = Math.abs(target - y) <= step ? target : y + Math.sign(target - y) * step;

    nextWave -= dx;
    if (nextWave <= 0) spawnWave();
    for (const o of traffic) o.x -= dx;
    traffic = traffic.filter((o) => o.x + o.w > -10);

    const next = Math.floor(distance * SCORE_RATE);
    if (next !== score) {
      score = next;
      api.setScore(score);
      if (api.submit(score)) record = true;
    }

    if (traffic.some(hits)) {
      state = 'over';
      overAt = now();
      api.flush();
    }
  }

  function drawRoad() {
    ctx.fillStyle = colors.ink;
    ctx.fillRect(0, ROAD_TOP - 4, WIDTH, 2);
    ctx.fillRect(0, ROAD_BOTTOM + 2, WIDTH, 2);
    ctx.fillStyle = colors.soft;
    for (let k = 1; k < LANES; k++) {
      const ly = ROAD_TOP + k * LANE_H - 1;
      for (let x = -dashOffset; x < WIDTH; x += DASH + DASH_GAP) {
        ctx.fillRect(Math.round(x), ly, DASH, 2);
      }
    }
  }

  function draw(t) {
    ctx.clearRect(0, 0, WIDTH, HEIGHT);
    drawRoad();
    ctx.fillStyle = colors.ink;
    for (const o of traffic) drawGrid(ctx, o.truck ? TRUCK : CAR, Math.round(o.x), Math.round(o.y), SCALE);
    const crashed = state === 'over' && Math.floor(t / 200) % 2 === 1;
    if (!crashed) drawGrid(ctx, PLAYER, PLAYER_X, Math.round(y), SCALE);

    const box = (title, lines) => drawMessage(ctx, colors, { cx: WIDTH / 2, top: 70, title, lines, t });
    if (state === 'ready') {
      box('Laneweave', [{ text: px('spaceToStart'), blink: true }]);
    } else if (state === 'over') {
      const lines = [];
      if (record) lines.push({ text: px('newHighScore'), blink: true });
      lines.push({ text: px('spaceToRestart') });
      box(px('crash'), lines);
    }
  }

  function frame(t) {
    const dt = last ? Math.min((t - last) / 1000, 0.05) : 0;
    last = t;
    if (state === 'running') update(dt);
    draw(t);
    raf = nextFrame(frame);
  }

  function start() {
    if (state === 'running') return;
    if (state === 'over' && now() - overAt < RESTART_DELAY) return;
    reset();
    state = 'running';
  }

  function onKeyDown(e) {
    if (e.code === 'ArrowUp' || e.code === 'KeyW') {
      e.preventDefault();
      if (state === 'running') shift(-1);
      else if (!e.repeat) start();
    } else if (e.code === 'ArrowDown' || e.code === 'KeyS') {
      e.preventDefault();
      if (state === 'running') shift(1);
      else if (!e.repeat) start();
    } else if (e.code === 'Space' || e.code === 'Enter') {
      e.preventDefault();
      if (!e.repeat) start();
    }
  }

  function onPointerDown(e) {
    e.preventDefault();
    if (state !== 'running') {
      start();
      return;
    }
    shift(e.offsetY < y + CAR_H / 2 ? -1 : 1);
  }

  reset();
  window.addEventListener('keydown', onKeyDown);
  canvas.addEventListener('pointerdown', onPointerDown);
  raf = nextFrame(frame);

  return {
    isRunning: () => state === 'running',
    destroy() {
      cancelAnimationFrame(raf);
      window.removeEventListener('keydown', onKeyDown);
      canvas.removeEventListener('pointerdown', onPointerDown);
    },
  };
}

let instance = null;

export default {
  id: 'laneweave',
  name: 'Laneweave',
  icon: 'laneweave',
  width: WIDTH,
  height: HEIGHT,
  guide: {
    goal: ['Weave through the gap in each wave of traffic.', 'Her trafik dalgasındaki boşluktan geç.'],
    hints: [
      {
        keys: ['up', 'down'],
        label: ['Change lane', 'Şerit değiştir'],
        detail: ['↑ and ↓ to change lane, W and S also work', 'Şerit değiştirmek için ↑ ve ↓, W ve S de olur'],
      },
      {
        keys: ['mouseLeft'],
        label: ['Or click', 'Ya da tıkla'],
        detail: ['Or click above or below the car', 'İstersen arabanın üstüne ya da altına tıkla'],
      },
    ],
  },
  start(surface, api) {
    instance?.destroy();
    instance = createLaneweave(surface, api);
  },
  isRunning: () => instance?.isRunning() ?? false,
  stop() {
    instance?.destroy();
    instance = null;
  },
};
