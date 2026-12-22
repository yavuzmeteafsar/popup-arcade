import { el, pixelButton, pixelLabel } from './dom.js';
import { phrase, t } from './i18n.js';
import { keySVG } from './keys.js';

function keys(names) {
  const row = el('span', 'keys');
  row.append(...names.map((name) => keySVG(name)));
  return row;
}

export function hintStrip(guide) {
  return guide.hints
    .filter((hint) => !hint.cardOnly)
    .map((hint) => {
      const cell = el('div', 'hint');
      cell.setAttribute('role', 'listitem');
      cell.setAttribute('aria-label', phrase(hint.detail));
      const label = el('span', 'hint-label', phrase(hint.label));
      label.setAttribute('aria-hidden', 'true');
      cell.append(keys(hint.keys), label);
      return cell;
    });
}

export function guideCard(guide, onClose) {
  const card = el('div', 'card');
  const heading = el('h2', 'card-title');
  heading.append(pixelLabel(t('howToPlay'), 3));
  const list = el('ul', 'card-hints');
  list.append(
    ...guide.hints.map((hint) => {
      const item = el('li', 'card-hint');
      const text = el('div', 'card-text');
      text.append(el('strong', '', phrase(hint.label)), el('span', '', phrase(hint.detail)));
      item.append(keys(hint.keys), text);
      return item;
    }),
  );
  card.append(heading, el('p', 'card-goal', phrase(guide.goal)), list);
  if (guide.credit) card.append(el('p', 'card-note', phrase(guide.credit)));
  card.append(pixelButton(t('gotIt'), onClose, 'is-on'));
  return card;
}

export function resumeCard(onClose) {
  const card = el('div', 'card card-small');
  const heading = el('h2', 'card-title');
  heading.append(pixelLabel(t('paused'), 3));
  card.append(heading, pixelButton(t('spaceToResume'), onClose, 'is-on'));
  return card;
}
