const TEXT = {
  selectGame: ['Select a game', 'Bir oyun seç'],
  menu: ['Menu', 'Menü'],
  score: ['Score', 'Skor'],
  best: ['Best', 'Rekor'],
  noRecord: ['No record yet', 'Henüz rekor yok'],
  comingSoon: ['Coming soon', 'Yakında'],
  settings: ['Settings', 'Ayarlar'],
  theme: ['Theme', 'Tema'],
  language: ['Language', 'Dil'],
  system: ['System', 'Sistem'],
  light: ['Light', 'Açık'],
  dark: ['Dark', 'Koyu'],
  privacy: ['Privacy policy', 'Gizlilik politikası'],
  support: ['Support', 'Destek'],
  version: ['Version', 'Sürüm'],
  done: ['Done', 'Bitti'],
  license: [
    "© 2026 Yavuz Mete Afşar. All rights reserved. Noughtline's game logic is based on MIT-licensed work by Irmak Önder.",
    "© 2026 Yavuz Mete Afşar. Tüm hakları saklıdır. Noughtline'ın oyun mantığı, Irmak Önder'in MIT lisanslı çalışmasına dayanır.",
  ],
  howToPlay: ['How to play', 'Nasıl oynanır'],
  gotIt: ['Got it', 'Tamam'],
  paused: ['Paused', 'Duraklatıldı'],
  spaceToResume: ['Space to resume', 'Devam için Space'],
  spaceToStart: ['Press space to start', 'Başlamak için Space'],
  spaceToRestart: ['Space to restart', 'Tekrar için Space'],
  pToResume: ['P to resume', 'Devam için P'],
  boom: ['Boom! Space to retry', 'Boom! Tekrar için Space'],
  nextRound: ['Click for next round', 'Sonraki tur için tıkla'],
  playAgain: ['Click to play again', 'Tekrar için tıkla'],
  newHighScore: ['New high score!', 'Yeni rekor!'],
  newBest: ['New best!', 'Yeni rekor!'],
  cleared: ['Cleared!', 'Temizlendi!'],
  gameOver: ['Game over', 'Oyun bitti'],
  crash: ['Crash', 'Çarptın'],
  hold: ['Hold', 'Sakla'],
  next: ['Next', 'Sıradaki'],
  level: ['Level', 'Seviye'],
  lines: ['Lines', 'Satır'],
  you: ['You', 'Sen'],
  lives: ['Lives', 'Can'],
  streak: ['Streak', 'Seri'],
  streakOver: ['Streak over', 'Seri bitti'],
  round: ['Round', 'Tur'],
  draws: ['Draws', 'Berabere'],
  draw: ['Draw', 'Berabere'],
  youWin: ['You win', 'Kazandın'],
  cpuWins: ['CPU wins', 'CPU kazandı'],
  yourTurn: ['Your turn', 'Sıra sende'],
  winPoints: ['win', 'galip'],
  drawPoints: ['draw', 'eşit'],
  twoPlayers: ['2P', '2K'],
  wins: ['{mark} wins', '{mark} kazandı'],
  toPlay: ['{mark} to play', 'Sıra: {mark}'],
};

export const MODE_NAMES = {
  easy: ['Easy', 'Kolay'],
  normal: ['Normal', 'Normal'],
  hard: ['Hard', 'Zor'],
};

let language = 'en';

export function preferredLanguage(tag) {
  return /^tr(-|_|$)/i.test(tag ?? '') ? 'tr' : 'en';
}

export function setLanguage(next) {
  language = next;
}

export function getLanguage() {
  return language;
}

export function phrase(pair) {
  return language === 'tr' ? pair[1] : pair[0];
}

export function t(key, values = {}) {
  return phrase(TEXT[key]).replace(/\{(\w+)\}/g, (_, name) => values[name]);
}

export function pixelCase(text) {
  return language === 'tr' ? text.replaceAll('i', 'İ') : text;
}

export function px(key, values) {
  return pixelCase(t(key, values));
}
