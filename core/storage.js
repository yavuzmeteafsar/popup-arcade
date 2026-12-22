const HIGHS = 'highScores';
const SETTINGS = 'settings';
const GUIDES = 'seenGuides';

export async function loadState() {
  const data = await chrome.storage.local.get([HIGHS, SETTINGS, GUIDES]);
  return {
    highs: data[HIGHS] ?? {},
    settings: { theme: 'system', language: 'system', ...data[SETTINGS] },
    seenGuides: new Set(data[GUIDES] ?? []),
  };
}

export function saveHighs(highs) {
  return chrome.storage.local.set({ [HIGHS]: highs });
}

export function saveSettings(settings) {
  return chrome.storage.local.set({ [SETTINGS]: settings });
}

export function saveSeenGuides(seen) {
  return chrome.storage.local.set({ [GUIDES]: [...seen] });
}
