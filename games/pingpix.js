import { ICONS, drawGrid, drawText } from '../core/pixels.js';
import { palette, drawMessage } from '../core/canvas-ui.js';
import { nextFrame, now } from '../core/clock.js';
import { px } from '../core/i18n.js';

const WIDTH = 600;
const HEIGHT = 320;
const TOP = 34;
const BOTTOM = HEIGHT;
const PADDLE_W = 8;
const PADDLE_H = 56;
const PLAYER_X = 24;
const CPU_X = WIDTH - 24 - PADDLE_W;
const BALL = 8;
const PLAYER_SPEED = 430;
const POINTER_SPEED = 1100;
const BALL_START = 280;
const BALL_STEP = 18;
const BALL_MAX = 700;
const MAX_BOUNCE = (60 * Math.PI) / 180;
const SERVE_DELAY = 800;
const RESTART_DELAY = 350;
const LIVES = 3;
const RETURN_POINTS = 1;
const RALLY_POINTS = 5;

export function cpuSpeed(pointsWon) {
  return Math.min(430, 240 + pointsWon * 22);
}

export function bounceVelocity(speed, offset, direction) {
  const clamped = Math.max(-1, Math.min(1, offset));
  const angle = clamped * MAX_BOUNCE;
  return { vx: direction * speed * Math.cos(angle), vy: speed * Math.sin(angle) };
}

function createPingpix({ canvas, ctx }, api) {
  const colors = palette();
  let state = 'ready';
  let overAt = 0;
  let playerY;
  let cpuY;
  let ball;
  let speed;
  let serveAt;
  let lives;
  let pointsWon;
  let score;
  let record;
  let cpuError = 0;
  let pointerY = null;
  const keys = { up: false, down: false };
  let last = 0;
  let raf = 0;

  const clampPaddle = (v) => Math.max(TOP, Math.min(BOTTOM - PADDLE_H, v));

  function serve(now) {
    speed = BALL_START;
    ball = { x: WIDTH / 2 - BALL / 2, y: (TOP + BOTTOM) / 2 - BALL / 2, vx: 0, vy: 0 };
    serveAt = now + SERVE_DELAY;
    cpuError = (Math.random() * 2 - 1) * 20;
  }

  function launch() {
    const angle = (Math.random() * 2 - 1) * (Math.PI / 6);
    ball.vx = -speed * Math.cos(angle);
    ball.vy = speed * Math.sin(angle);
  }

  function reset(now) {
    playerY = (TOP + BOTTOM - PADDLE_H) / 2;
    cpuY = playerY;
    lives = LIVES;
    pointsWon = 0;
    score = 0;
    record = false;
    api.setScore(0);
    serve(now);
  }

  function addScore(points) {
    score += points;
    api.setScore(score);
    if (api.submit(score)) record = true;
  }

  function movePlayer(dt) {
    if (pointerY != null) {
      const target = clampPaddle(pointerY - PADDLE_H / 2);
      const step = POINTER_SPEED * dt;
      playerY = Math.abs(target - playerY) <= step ? target : playerY + Math.sign(target - playerY) * step;
      return;
    }
    const dir = (keys.down ? 1 : 0) - (keys.up ? 1 : 0);
    playerY = clampPaddle(playerY + dir * PLAYER_SPEED * dt);
  }

  function moveCpu(dt) {
    const center = cpuY + PADDLE_H / 2;
    const target = ball.vx > 0 ? ball.y + BALL / 2 + cpuError : (TOP + BOTTOM) / 2;
    const step = cpuSpeed(pointsWon) * dt;
    const delta = target - center;
    cpuY = clampPaddle(cpuY + Math.max(-step, Math.min(step, delta)));
  }

  function paddleHit(paddleY, direction) {
    const offset = (ball.y + BALL / 2 - (paddleY + PADDLE_H / 2)) / (PADDLE_H / 2);
    speed = Math.min(BALL_MAX, speed + BALL_STEP);
    const v = bounceVelocity(speed, offset, direction);
    ball.vx = v.vx;
    ball.vy = v.vy;
  }

  function update(dt, now) {
    movePlayer(dt);
    if (now < serveAt) {
      moveCpu(dt);
      return;
    }
    if (ball.vx === 0) launch();
    moveCpu(dt);

    ball.x += ball.vx * dt;
    ball.y += ball.vy * dt;

    if (ball.y < TOP) {
      ball.y = TOP;
      ball.vy = Math.abs(ball.vy);
    } else if (ball.y + BALL > BOTTOM) {
      ball.y = BOTTOM - BALL;
      ball.vy = -Math.abs(ball.vy);
    }

    if (
      ball.vx < 0 &&
      ball.x <= PLAYER_X + PADDLE_W &&
      ball.x + BALL >= PLAYER_X &&
      ball.y + BALL >= playerY &&
      ball.y <= playerY + PADDLE_H
    ) {
      ball.x = PLAYER_X + PADDLE_W;
      paddleHit(playerY, 1);
      addScore(RETURN_POINTS);
    } else if (
      ball.vx > 0 &&
      ball.x + BALL >= CPU_X &&
      ball.x <= CPU_X + PADDLE_W &&
      ball.y + BALL >= cpuY &&
      ball.y <= cpuY + PADDLE_H
    ) {
      ball.x = CPU_X - BALL;
      paddleHit(cpuY, -1);
      cpuError = (Math.random() * 2 - 1) * (20 + pointsWon * 2);
    }

    if (ball.x + BALL < 0) {
      lives -= 1;
      if (lives <= 0) {
        state = 'over';
        overAt = now;
        api.flush();
        return;
      }
      serve(now);
    } else if (ball.x > WIDTH) {
      pointsWon += 1;
      addScore(RALLY_POINTS);
      serve(now);
    }
  }

  function drawCourt() {
    ctx.fillStyle = colors.ink;
    ctx.fillRect(0, TOP - 4, WIDTH, 2);
    ctx.fillStyle = colors.soft;
    for (let y = TOP + 4; y < BOTTOM; y += 16) ctx.fillRect(WIDTH / 2 - 1, y, 2, 8);
  }

  function drawHud() {
    ctx.fillStyle = colors.ink;
    drawText(ctx, px('you'), 16, 8, 2, 'left');
    drawText(ctx, String(pointsWon), 60, 8, 2, 'left');
    drawText(ctx, px('lives'), WIDTH - 16 - LIVES * 18 - 8, 8, 2, 'right');
    for (let i = 0; i < LIVES; i++) {
      ctx.fillStyle = i < lives ? colors.ink : colors.soft;
      drawGrid(ctx, ICONS.heart, WIDTH - 16 - (LIVES - i) * 18 + 4, 9, 2);
    }
  }

  function draw(t) {
    ctx.clearRect(0, 0, WIDTH, HEIGHT);
    drawCourt();
    drawHud();
    ctx.fillStyle = colors.ink;
    ctx.fillRect(PLAYER_X, Math.round(playerY), PADDLE_W, PADDLE_H);
    ctx.fillRect(CPU_X, Math.round(cpuY), PADDLE_W, PADDLE_H);
    const waiting = state === 'running' && t < serveAt && Math.floor(t / 150) % 2 === 1;
    if (state !== 'over' && !waiting) ctx.fillRect(Math.round(ball.x), Math.round(ball.y), BALL, BALL);

    const box = (title, lines) => drawMessage(ctx, colors, { cx: WIDTH / 2, top: 90, title, lines, t });
    if (state === 'ready') {
      box('Pingpix', [{ text: px('spaceToStart'), blink: true }]);
    } else if (state === 'over') {
      const lines = [];
      if (record) lines.push({ text: px('newHighScore'), blink: true });
      lines.push({ text: px('spaceToRestart') });
      box(px('gameOver'), lines);
    }
  }

  function frame(t) {
    const dt = last ? Math.min((t - last) / 1000, 0.05) : 0;
    last = t;
    if (state === 'running') update(dt, t);
    draw(t);
    raf = nextFrame(frame);
  }

  function start() {
    if (state === 'running') return;
    const at = now();
    if (state === 'over' && at - overAt < RESTART_DELAY) return;
    reset(at);
    state = 'running';
  }

  function onKeyDown(e) {
    if (e.code === 'ArrowUp' || e.code === 'KeyW') {
      e.preventDefault();
      keys.up = true;
      pointerY = null;
    } else if (e.code === 'ArrowDown' || e.code === 'KeyS') {
      e.preventDefault();
      keys.down = true;
      pointerY = null;
    } else if (e.code === 'Space' || e.code === 'Enter') {
      e.preventDefault();
      if (!e.repeat) start();
    }
  }

  function onKeyUp(e) {
    if (e.code === 'ArrowUp' || e.code === 'KeyW') keys.up = false;
    if (e.code === 'ArrowDown' || e.code === 'KeyS') keys.down = false;
  }

  function onPointerMove(e) {
    pointerY = e.offsetY;
  }

  function onPointerDown(e) {
    e.preventDefault();
    pointerY = e.offsetY;
    start();
  }

  function onBlur() {
    keys.up = false;
    keys.down = false;
  }

  reset(now());
  window.addEventListener('keydown', onKeyDown);
  window.addEventListener('keyup', onKeyUp);
  window.addEventListener('blur', onBlur);
  canvas.addEventListener('pointermove', onPointerMove);
  canvas.addEventListener('pointerdown', onPointerDown);
  raf = nextFrame(frame);

  return {
    isRunning: () => state === 'running',
    destroy() {
      cancelAnimationFrame(raf);
      window.removeEventListener('keydown', onKeyDown);
      window.removeEventListener('keyup', onKeyUp);
      window.removeEventListener('blur', onBlur);
      canvas.removeEventListener('pointermove', onPointerMove);
      canvas.removeEventListener('pointerdown', onPointerDown);
    },
  };
}

let instance = null;

export default {
  id: 'pingpix',
  name: 'Pingpix',
  icon: 'pingpix',
  width: WIDTH,
  height: HEIGHT,
  guide: {
    goal: ['Each return is +1, each point is +5. You have three lives.', 'Her karşılama +1, her sayı +5. Üç canın var.'],
    hints: [
      {
        keys: ['up', 'down'],
        label: ['Move paddle', 'Raketi oynat'],
        detail: ['↑ and ↓ to move, W and S also work', 'Oynatmak için ↑ ve ↓, W ve S de olur'],
      },
      {
        keys: ['mouse'],
        label: ['Or mouse', 'Ya da fare'],
        detail: ['Or move the mouse over the court', 'İstersen fareyi sahada gezdir'],
      },
    ],
  },
  start(surface, api) {
    instance?.destroy();
    instance = createPingpix(surface, api);
  },
  isRunning: () => instance?.isRunning() ?? false,
  stop() {
    instance?.destroy();
    instance = null;
  },
};
