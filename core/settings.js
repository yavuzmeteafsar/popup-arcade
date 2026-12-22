import { el, pixelButton, pixelLabel } from './dom.js';
import { preferredLanguage, setLanguage, t } from './i18n.js';

const PRIVACY_URL = 'https://yavuzmeteafsar.github.io/popup-arcade/privacy.html';
const SUPPORT_URL = 'https://github.com/yavuzmeteafsar/popup-arcade/issues';
const darkQuery = matchMedia('(prefers-color-scheme: dark)');

export function applySettings(settings) {
  const system = darkQuery.matches ? 'dark' : 'light';
  const root = document.documentElement;
  root.dataset.theme = settings.theme === 'system' ? system : settings.theme;
  const language = settings.language === 'system' ? preferredLanguage(chrome.i18n.getUILanguage()) : settings.language;
  setLanguage(language);
  root.lang = language;
}

export function onSystemThemeChange(callback) {
  darkQuery.addEventListener('change', callback);
}

function choices(name, title, options, current, onSelect) {
  const group = el('div', 'setting');
  const row = el('div', 'choices');
  row.setAttribute('role', 'group');
  row.setAttribute('aria-label', title);
  row.append(
    ...options.map(([value, label, language]) => {
      const button = pixelButton(label, () => onSelect(value), value === current ? 'is-on' : '', language);
      button.dataset.focus = `${name}:${value}`;
      button.setAttribute('aria-pressed', String(value === current));
      return button;
    }),
  );
  group.append(el('span', 'setting-name', title), row);
  return group;
}

function link(label, url) {
  const node = el('a', 'link', label);
  node.href = url;
  node.target = '_blank';
  node.rel = 'noopener';
  return node;
}

export function settingsCard(settings, onChange, onClose) {
  const card = el('div', 'card');
  const heading = el('h2', 'card-title');
  heading.append(pixelLabel(t('settings'), 3));
  const links = el('p', 'card-links');
  links.append(
    link(t('privacy'), PRIVACY_URL),
    link(t('support'), SUPPORT_URL),
    el('span', '', `${t('version')} ${chrome.runtime.getManifest().version}`),
  );
  card.append(
    heading,
    choices('theme', t('theme'), [['system', t('system')], ['light', t('light')], ['dark', t('dark')]], settings.theme, (theme) => onChange({ theme })),
    choices('language', t('language'), [['system', t('system')], ['en', 'English', 'en'], ['tr', 'Türkçe']], settings.language, (language) => onChange({ language })),
    links,
    el('p', 'card-note', t('license')),
    pixelButton(t('done'), onClose, 'is-on'),
  );
  return card;
}
