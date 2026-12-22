let offset = 0;
let pausedAt = null;

export function now() {
  return (pausedAt ?? performance.now()) - offset;
}

export function nextFrame(callback) {
  return requestAnimationFrame(() => callback(now()));
}

export function pauseClock() {
  pausedAt ??= performance.now();
}

export function resumeClock() {
  if (pausedAt == null) return;
  offset += performance.now() - pausedAt;
  pausedAt = null;
}
