import { gridToSVG, overhang, textGrid } from './pixels.js';
import { getLanguage, pixelCase } from './i18n.js';

export function el(tag, className, text) {
  const node = document.createElement(tag);
  node.className = className;
  if (text != null) node.textContent = text;
  return node;
}

export function pixelLabel(text, scale = 2, language = getLanguage()) {
  const grid = textGrid(language === 'en' ? text : pixelCase(text));
  const svg = gridToSVG(grid, scale, text);
  svg.style.marginBlock = `${-overhang(grid) * scale}px`;
  return svg;
}

export function pixelButton(label, onClick, className = '', language = undefined) {
  const button = el('button', `pixel-button ${className}`.trim());
  button.type = 'button';
  button.append(pixelLabel(label, 2, language));
  button.addEventListener('click', onClick);
  return button;
}
