import { drawGrid, drawText, textWidth } from '../core/pixels.js';
import { palette, strokeRect, drawMessage } from '../core/canvas-ui.js';
import { nextFrame, now } from '../core/clock.js';
import { MODE_NAMES, phrase, pixelCase, px } from '../core/i18n.js';

const WIDTH = 600;
const HEIGHT = 340;
const CELL = 88;
const BOARD = CELL * 3;
const BOARD_X = (WIDTH - BOARD) / 2;
const BOARD_Y = 54;
const LINE = 4;
const CPU_DELAY = 380;
const RESTART_DELAY = 350;
const RANDOM_CHANCE = { easy: 1, normal: 0.25, hard: 0 };
const POINTS = {
  easy: { win: 1, draw: 0 },
  normal: { win: 3, draw: 1 },
  hard: { win: 5, draw: 3 },
};

const X_MARK = [
  '##.....##',
  '###...###',
  '.###.###.',
  '..#####..',
  '...###...',
  '..#####..',
  '.###.###.',
  '###...###',
  '##.....##',
];

const O_MARK = [
  '..#####..',
  '.#######.',
  '###...###',
  '##.....##',
  '##.....##',
  '##.....##',
  '###...###',
  '.#######.',
  '..#####..',
];

const TABS = [
  { mode: '2p', label: () => px('twoPlayers'), x: 16, w: 52 },
  { mode: 'easy', label: () => pixelCase(phrase(MODE_NAMES.easy)), x: 76, w: 68 },
  { mode: 'normal', label: () => pixelCase(phrase(MODE_NAMES.normal)), x: 152, w: 88 },
  { mode: 'hard', label: () => pixelCase(phrase(MODE_NAMES.hard)), x: 248, w: 68 },
];
const TAB_Y = 10;
const TAB_H = 26;

const LINES = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8],
  [0, 3, 6], [1, 4, 7], [2, 5, 8],
  [0, 4, 8], [2, 4, 6],
];

const KEY_CELLS = {
  Digit1: 0, Digit2: 1, Digit3: 2, Digit4: 3, Digit5: 4, Digit6: 5, Digit7: 6, Digit8: 7, Digit9: 8,
  Numpad7: 0, Numpad8: 1, Numpad9: 2, Numpad4: 3, Numpad5: 4, Numpad6: 5, Numpad1: 6, Numpad2: 7, Numpad3: 8,
};

export function findWin(board) {
  for (const line of LINES) {
    const [a, b, c] = line;
    if (board[a] && board[a] === board[b] && board[a] === board[c]) return { mark: board[a], line };
  }
  return null;
}

export function minimax(board, cpu, human, isCpuTurn, depth = 0) {
  const win = findWin(board);
  if (win) return win.mark === cpu ? 10 - depth : depth - 10;
  if (board.every(Boolean)) return 0;
  let best = isCpuTurn ? -Infinity : Infinity;
  for (let i = 0; i < 9; i++) {
    if (board[i]) continue;
    board[i] = isCpuTurn ? cpu : human;
    const score = minimax(board, cpu, human, !isCpuTurn, depth + 1);
    board[i] = null;
    best = isCpuTurn ? Math.max(best, score) : Math.min(best, score);
  }
  return best;
}

export function bestMoves(board, cpu, human) {
  let best = -Infinity;
  let moves = [];
  for (let i = 0; i < 9; i++) {
    if (board[i]) continue;
    board[i] = cpu;
    const score = minimax(board, cpu, human, false, 1);
    board[i] = null;
    if (score > best) {
      best = score;
      moves = [i];
    } else if (score === best) {
      moves.push(i);
    }
  }
  return moves;
}

export function chooseMove(board, mode, cpu = 'O', human = 'X', random = Math.random) {
  const free = board.map((v, i) => (v ? null : i)).filter((i) => i != null);
  if (!free.length) return null;
  const pick = (list) => list[Math.floor(random() * list.length)];
  if (random() < RANDOM_CHANCE[mode]) return pick(free);
  return pick(bestMoves(board, cpu, human));
}

let lastMode = 'normal';

function createNoughtline({ canvas, ctx }, api) {
  const colors = palette();
  let mode = lastMode;
  let board;
  let turn;
  let phase;
  let round = 0;
  let score = 0;
  let record = false;
  let result = null;
  let endAt = 0;
  let cpuAt = 0;
  let cursor = 4;
  let hover = null;
  let tally = { X: 0, O: 0, draw: 0 };
  let raf = 0;

  const vsCpu = () => mode !== '2p';

  function startRound() {
    board = Array(9).fill(null);
    result = null;
    turn = round % 2 === 0 ? 'X' : 'O';
    phase = 'playing';
    if (vsCpu() && turn === 'O') cpuAt = now() + CPU_DELAY;
  }

  function newSession(next = mode) {
    mode = next;
    lastMode = next;
    round = 0;
    score = 0;
    record = false;
    tally = { X: 0, O: 0, draw: 0 };
    api.setMode(vsCpu() ? mode : null);
    api.setScore(0);
    startRound();
  }

  function finishRound(win) {
    phase = 'roundEnd';
    endAt = now();
    result = win ? { mark: win.mark, line: win.line } : { mark: null, line: [] };
    if (!vsCpu()) {
      if (win) tally[win.mark] += 1;
      else tally.draw += 1;
      return;
    }
    if (win && win.mark === 'O') {
      phase = 'over';
      api.flush();
      return;
    }
    const gained = win ? POINTS[mode].win : POINTS[mode].draw;
    result.gained = gained;
    if (gained > 0) {
      score += gained;
      api.setScore(score);
      if (api.submit(score)) record = true;
    }
  }

  function place(i) {
    if (phase !== 'playing' || board[i]) return false;
    board[i] = turn;
    const win = findWin(board);
    if (win || board.every(Boolean)) {
      finishRound(win);
      return true;
    }
    turn = turn === 'X' ? 'O' : 'X';
    if (vsCpu() && turn === 'O') cpuAt = now() + CPU_DELAY;
    return true;
  }

  function humanMove(i) {
    if (phase !== 'playing') return;
    if (vsCpu() && turn !== 'X') return;
    place(i);
  }

  function advance() {
    if (now() - endAt < RESTART_DELAY) return;
    if (phase === 'roundEnd') {
      round += 1;
      startRound();
    } else if (phase === 'over') {
      newSession(mode);
    }
  }

  function cellAt(x, y) {
    const c = Math.floor((x - BOARD_X) / CELL);
    const r = Math.floor((y - BOARD_Y) / CELL);
    if (c < 0 || r < 0 || c > 2 || r > 2) return null;
    return r * 3 + c;
  }

  function tabAt(x, y) {
    return TABS.find((t) => x >= t.x && x < t.x + t.w && y >= TAB_Y && y < TAB_Y + TAB_H) ?? null;
  }

  function update(t) {
    if (phase === 'playing' && vsCpu() && turn === 'O' && t >= cpuAt) {
      place(chooseMove(board, mode));
    }
  }

  function drawTabs() {
    for (const tab of TABS) {
      const active = tab.mode === mode;
      ctx.fillStyle = colors.ink;
      if (active) ctx.fillRect(tab.x, TAB_Y, tab.w, TAB_H);
      else strokeRect(ctx, tab.x, TAB_Y, tab.w, TAB_H);
      ctx.fillStyle = active ? colors.bg : colors.ink;
      drawText(ctx, tab.label(), tab.x + tab.w / 2, TAB_Y + 6, 2);
    }
  }

  function statusText(t) {
    if (phase === 'over') return px('streakOver');
    if (phase === 'roundEnd') {
      if (!result.mark) return px('draw');
      if (!vsCpu()) return px('wins', { mark: result.mark });
      return px('youWin');
    }
    if (!vsCpu()) return px('toPlay', { mark: turn });
    return turn === 'X' ? px('yourTurn') : Math.floor(t / 300) % 2 ? 'CPU' : 'CPU.';
  }

  function drawBoard(t) {
    ctx.fillStyle = colors.ink;
    for (let k = 1; k < 3; k++) {
      ctx.fillRect(BOARD_X + k * CELL - LINE / 2, BOARD_Y + 6, LINE, BOARD - 12);
      ctx.fillRect(BOARD_X + 6, BOARD_Y + k * CELL - LINE / 2, BOARD - 12, LINE);
    }
    const winning = new Set(result?.line ?? []);
    const blinkOff = Math.floor(t / 250) % 2 === 1;
    for (let i = 0; i < 9; i++) {
      const x = BOARD_X + (i % 3) * CELL;
      const y = BOARD_Y + Math.floor(i / 3) * CELL;
      const mark = board[i];
      if (mark) {
        if (winning.has(i) && blinkOff && phase !== 'playing') continue;
        ctx.fillStyle = phase === 'over' && !winning.has(i) ? colors.soft : colors.ink;
        drawGrid(ctx, mark === 'X' ? X_MARK : O_MARK, x + 12, y + 12, 7);
      } else if (phase === 'playing' && (!vsCpu() || turn === 'X') && (hover === i || (hover == null && cursor === i))) {
        ctx.fillStyle = colors.soft;
        drawGrid(ctx, turn === 'X' ? X_MARK : O_MARK, x + 12, y + 12, 7);
      }
    }
  }

  function drawSide() {
    ctx.fillStyle = colors.ink;
    if (vsCpu()) {
      drawText(ctx, px('streak'), 84, 80, 2);
      drawText(ctx, String(score), 84, 100, 4);
      drawText(ctx, px('round'), 84, 160, 2);
      drawText(ctx, String(round + 1), 84, 180, 3);
      const rows = [
        { label: px('you'), mark: X_MARK, active: turn === 'X' },
        { label: 'CPU', mark: O_MARK, active: turn === 'O' },
      ];
      rows.forEach((row, k) => {
        const y = 80 + k * 70;
        if (row.active && phase === 'playing') strokeRect(ctx, 450, y - 10, 134, 56);
        drawGrid(ctx, row.mark, 464, y, 4);
        drawText(ctx, row.label, 512, y + 11, 2, 'left');
      });
      ctx.fillStyle = colors.soft;
      drawText(ctx, `+${POINTS[mode].win} ${px('winPoints')}`, 517, 230, 2);
      if (POINTS[mode].draw) drawText(ctx, `+${POINTS[mode].draw} ${px('drawPoints')}`, 517, 252, 2);
    } else {
      const rows = [
        { label: String(tally.X), mark: X_MARK, active: turn === 'X' },
        { label: String(tally.O), mark: O_MARK, active: turn === 'O' },
      ];
      rows.forEach((row, k) => {
        const y = 80 + k * 70;
        if (row.active && phase === 'playing') strokeRect(ctx, 450, y - 10, 134, 56);
        drawGrid(ctx, row.mark, 464, y, 4);
        drawText(ctx, row.label, 512, y + 8, 3, 'left');
      });
      drawText(ctx, px('draws'), 84, 80, 2);
      drawText(ctx, String(tally.draw), 84, 100, 4);
    }
  }

  function draw(t) {
    ctx.clearRect(0, 0, WIDTH, HEIGHT);
    drawTabs();
    ctx.fillStyle = colors.ink;
    drawText(ctx, statusText(t), WIDTH - 16, TAB_Y + 6, 2, 'right');
    drawBoard(t);
    drawSide();
    if (phase === 'roundEnd') {
      const lines = [];
      if (result.gained) lines.push({ text: `+${result.gained}` });
      if (record && vsCpu()) lines.push({ text: px('newHighScore'), blink: true });
      lines.push({ text: px('nextRound') });
      const title = !result.mark ? px('draw') : vsCpu() ? px('youWin') : px('wins', { mark: result.mark });
      drawMessage(ctx, colors, { cx: WIDTH / 2, top: 110, title, lines, t });
    } else if (phase === 'over') {
      const lines = [{ text: `${px('streak')} ${score}` }];
      if (record) lines.push({ text: px('newHighScore'), blink: true });
      lines.push({ text: px('playAgain') });
      drawMessage(ctx, colors, { cx: WIDTH / 2, top: 110, title: px('cpuWins'), lines, t });
    }
  }

  function frame(t) {
    update(t);
    draw(t);
    raf = nextFrame(frame);
  }

  function onPointerDown(e) {
    const x = e.offsetX;
    const y = e.offsetY;
    const tab = tabAt(x, y);
    if (tab) {
      if (tab.mode !== mode) newSession(tab.mode);
      return;
    }
    if (phase === 'roundEnd' || phase === 'over') {
      advance();
      return;
    }
    const i = cellAt(x, y);
    if (i != null) {
      cursor = i;
      humanMove(i);
    }
  }

  function onPointerMove(e) {
    hover = cellAt(e.offsetX, e.offsetY);
  }

  function onPointerLeave() {
    hover = null;
  }

  function onKeyDown(e) {
    if (e.code in KEY_CELLS) {
      e.preventDefault();
      if (phase === 'playing') {
        cursor = KEY_CELLS[e.code];
        humanMove(cursor);
      }
      return;
    }
    const moves = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -3, ArrowDown: 3 };
    if (e.code in moves) {
      e.preventDefault();
      hover = null;
      const d = moves[e.code];
      const col = cursor % 3;
      if ((d === -1 && col === 0) || (d === 1 && col === 2)) return;
      const next = cursor + d;
      if (next >= 0 && next < 9) cursor = next;
      return;
    }
    if (e.code === 'Space' || e.code === 'Enter') {
      e.preventDefault();
      if (e.repeat) return;
      if (phase === 'playing') humanMove(cursor);
      else advance();
      return;
    }
    if (e.code === 'KeyR') {
      e.preventDefault();
      newSession(mode);
    }
  }

  newSession(mode);
  canvas.addEventListener('pointerdown', onPointerDown);
  canvas.addEventListener('pointermove', onPointerMove);
  canvas.addEventListener('pointerleave', onPointerLeave);
  window.addEventListener('keydown', onKeyDown);
  raf = nextFrame(frame);

  return {
    destroy() {
      cancelAnimationFrame(raf);
      canvas.removeEventListener('pointerdown', onPointerDown);
      canvas.removeEventListener('pointermove', onPointerMove);
      canvas.removeEventListener('pointerleave', onPointerLeave);
      window.removeEventListener('keydown', onKeyDown);
    },
  };
}

let instance = null;

export default {
  id: 'noughtline',
  name: 'Noughtline',
  icon: 'noughtline',
  width: WIDTH,
  height: HEIGHT,
  modes: [
    { id: 'easy', label: MODE_NAMES.easy },
    { id: 'normal', label: MODE_NAMES.normal },
    { id: 'hard', label: MODE_NAMES.hard },
  ],
  guide: {
    goal: ['Get three in a row. One CPU win ends your streak.', 'Üçünü yan yana getir. CPU bir kez kazanırsa serin biter.'],
    hints: [
      {
        keys: ['mouseLeft', '1-9'],
        label: ['Place', 'Yerleştir'],
        detail: ['Click an empty square or press 1-9', 'Boş kareye tıkla ya da 1-9 tuşlarına bas'],
      },
      {
        keys: ['arrows', 'space'],
        label: ['Arrows', 'Oklar'],
        detail: ['Or choose with the arrow keys and place with Space', 'İstersen ok tuşlarıyla seç, Space ile yerleştir'],
        cardOnly: true,
      },
      {
        keys: ['R'],
        label: ['Restart', 'Yeniden'],
        detail: ['R to restart your streak', 'Seriyi baştan başlatmak için R'],
      },
    ],
    credit: [
      "Noughtline's game logic is based on MIT-licensed work by Irmak Önder.",
      "Noughtline'ın oyun mantığı, Irmak Önder'in MIT lisanslı çalışmasına dayanır.",
    ],
  },
  start(surface, api) {
    instance?.destroy();
    instance = createNoughtline(surface, api);
  },
  stop() {
    instance?.destroy();
    instance = null;
  },
};
