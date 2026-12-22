import { games, upcoming } from './core/registry.js';
import { loadState, saveHighs, saveSeenGuides, saveSettings } from './core/storage.js';
import { pauseClock, resumeClock } from './core/clock.js';
import { el } from './core/dom.js';
import { guideCard, hintStrip, resumeCard } from './core/guide.js';
import { phrase, t } from './core/i18n.js';
import { applySettings, onSystemThemeChange, settingsCard } from './core/settings.js';
import { ICONS, gridToSVG, textGrid, wordmark } from './core/pixels.js';

const $ = (id) => document.getElementById(id);
const menuView = $('menu');
const gameView = $('game-view');
const gameList = $('game-list');
const titleEl = $('game-title');
const scoreEl = $('score');
const highEl = $('high');
const controlsEl = $('controls');
const canvas = $('canvas');
const overlay = $('overlay');

const { highs, settings, seenGuides } = await loadState();
let closeOverlay = null;
let activeGame = null;
let saveTimer = null;

const format = (game, value) => {
  if (value == null) return '—';
  return game.format ? game.format(value) : String(value);
};

const isBetter = (game, value, current) => {
  if (current == null) return true;
  return game.scoreOrder === 'asc' ? value < current : value > current;
};

function flushSave() {
  clearTimeout(saveTimer);
  saveTimer = null;
  return saveHighs(highs);
}

function scheduleSave() {
  if (saveTimer) return;
  saveTimer = setTimeout(flushSave, 500);
}

function openOverlay(card, onClose) {
  overlay.replaceChildren(card);
  overlay.hidden = false;
  menuView.inert = true;
  gameView.inert = true;
  closeOverlay = onClose;
  card.querySelector('.pixel-button.is-on:last-child')?.focus();
}

function hideOverlay() {
  overlay.hidden = true;
  overlay.replaceChildren();
  menuView.inert = false;
  gameView.inert = false;
  closeOverlay = null;
}

function renderLabels() {
  $('subtitle').textContent = t('selectGame');
  $('back').textContent = `← ${t('menu')}`;
  $('score-label').textContent = t('score');
  $('high-label').textContent = t('best');
  for (const [id, label] of [['open-settings', t('settings')], ['open-guide', t('howToPlay')]]) {
    $(id).title = label;
    $(id).setAttribute('aria-label', label);
  }
}

function openSettings() {
  const show = () => openOverlay(settingsCard(settings, change, close), close);
  const close = () => {
    hideOverlay();
    $('open-settings').focus();
  };
  const change = (next) => {
    const focused = document.activeElement?.dataset.focus;
    Object.assign(settings, next);
    saveSettings(settings);
    applySettings(settings);
    renderLabels();
    renderMenu();
    show();
    overlay.querySelector(`[data-focus="${focused}"]`)?.focus();
  };
  show();
}

function openGuide() {
  const game = activeGame;
  const running = game.isRunning?.() ?? false;
  pauseClock();
  const play = () => {
    hideOverlay();
    resumeClock();
    canvas.focus();
  };
  openOverlay(
    guideCard(game.guide, () => closeOverlay()),
    () => {
      if (!seenGuides.has(game.id)) {
        seenGuides.add(game.id);
        saveSeenGuides(seenGuides);
      }
      if (running) openOverlay(resumeCard(() => closeOverlay()), play);
      else play();
    },
  );
}

const DECORATIONS = [
  { icon: 'sparkle', left: 18, top: 14, twinkle: 0 },
  { icon: 'coin', left: 70, top: 58, twinkle: null },
  { icon: 'star', left: 130, top: 18, twinkle: null },
  { icon: 'sparkle', left: 112, top: 84, twinkle: 0.8 },
  { icon: 'heart', left: 22, top: 92, twinkle: null },
];

function renderHero() {
  $('brand').replaceChildren(gridToSVG(wordmark('stacked'), 3, 'Popup Arcade'));
  for (const side of ['left', 'right']) {
    const container = $(`deco-${side}`);
    const items = DECORATIONS.map((d) => {
      const svg = gridToSVG(ICONS[d.icon], 3);
      svg.style.top = `${d.top}px`;
      svg.style[side] = `${d.left}px`;
      if (d.twinkle != null) {
        svg.classList.add('twinkle');
        svg.style.animationDelay = `${side === 'left' ? d.twinkle : d.twinkle + 0.4}s`;
      }
      return svg;
    });
    container.replaceChildren(...items);
  }
}

function showView(view, direction) {
  const other = view === menuView ? gameView : menuView;
  other.hidden = true;
  view.hidden = false;
  view.classList.remove('enter-forward', 'enter-back');
  void view.offsetWidth;
  view.classList.add(direction === 'forward' ? 'enter-forward' : 'enter-back');
}

function bestLabel(game) {
  if (game.modes) {
    const parts = game.modes.map((m) => [phrase(m.label), highs[`${game.id}:${m.id}`]]);
    if (parts.every(([, v]) => v == null)) return t('noRecord');
    return parts.map(([label, v]) => `${label} ${format(game, v)}`).join(' · ');
  }
  const best = highs[game.id];
  return best == null ? t('noRecord') : `${t('best')} ${format(game, best)}`;
}

function renderMenu() {
  const cards = games.map((game) => {
    const card = el('button', 'game-card');
    card.type = 'button';
    card.setAttribute('aria-label', game.name);
    card.append(gridToSVG(ICONS[game.icon], 3), gridToSVG(textGrid(game.name), 2), el('span', 'best', bestLabel(game)));
    card.addEventListener('click', () => openGame(game));
    return card;
  });
  const soon = upcoming.map((game) => {
    const card = el('div', 'game-card is-soon');
    card.setAttribute('aria-label', `${game.name} (${t('comingSoon')})`);
    card.append(gridToSVG(ICONS[game.icon], 3), gridToSVG(textGrid(game.name), 2), el('span', 'best', t('comingSoon')));
    return card;
  });
  gameList.replaceChildren(...cards, ...soon);
}

function setupCanvas(width, height) {
  const dpr = window.devicePixelRatio || 1;
  canvas.width = Math.round(width * dpr);
  canvas.height = Math.round(height * dpr);
  canvas.style.width = `${width}px`;
  canvas.style.height = `${height}px`;
  const ctx = canvas.getContext('2d');
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  return ctx;
}

function createApi(game) {
  let mode = null;
  const key = () => (mode ? `${game.id}:${mode}` : game.id);
  const refreshHigh = () => {
    highEl.textContent = format(game, highs[key()]);
  };

  refreshHigh();
  scoreEl.textContent = format(game, 0);

  return {
    setMode(next) {
      mode = next;
      refreshHigh();
    },
    getHigh() {
      return highs[key()] ?? null;
    },
    setScore(value) {
      scoreEl.textContent = format(game, value);
    },
    submit(value) {
      if (!isBetter(game, value, highs[key()])) return false;
      highs[key()] = value;
      refreshHigh();
      scheduleSave();
      return true;
    },
    flush: flushSave,
  };
}

function openGame(game) {
  showView(gameView, 'forward');
  titleEl.replaceChildren(gridToSVG(textGrid(game.name), 2, game.name));
  controlsEl.replaceChildren(...hintStrip(game.guide));
  const ctx = setupCanvas(game.width, game.height);
  activeGame = game;
  game.start({ canvas, ctx, width: game.width, height: game.height }, createApi(game));
  canvas.focus();
  if (!seenGuides.has(game.id)) openGuide();
}

function closeGame() {
  activeGame?.stop();
  resumeClock();
  activeGame = null;
  flushSave();
  renderMenu();
  showView(menuView, 'back');
}

$('back').addEventListener('click', closeGame);
$('open-settings').addEventListener('click', openSettings);
$('open-guide').addEventListener('click', openGuide);
overlay.addEventListener('pointerdown', (e) => {
  if (e.target === overlay) closeOverlay?.();
});

window.addEventListener(
  'keydown',
  (e) => {
    if (!closeOverlay) return;
    e.stopImmediatePropagation();
    const onControl = e.target.closest?.('.choices, a');
    const confirm = (e.code === 'Space' || e.code === 'Enter') && !onControl;
    if (e.code !== 'Escape' && !confirm) return;
    e.preventDefault();
    if (!e.repeat) closeOverlay();
  },
  true,
);

document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'hidden') flushSave();
});

onSystemThemeChange(() => applySettings(settings));
applySettings(settings);
$('open-settings').append(gridToSVG(ICONS.gear, 2));
$('open-guide').append(gridToSVG(textGrid('?'), 2));
renderLabels();
renderHero();
renderMenu();
