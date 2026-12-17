let audioContext: AudioContext | null = null;
let unlockInstalled = false;

function unlockAudio() {
  if (typeof window === 'undefined' || !window.AudioContext) return;
  try {
    audioContext ??= new window.AudioContext();
    if (audioContext.state === 'suspended') void audioContext.resume();
  } catch {
    // Audio may be unavailable or blocked by the browser.
  }
}

function installAudioUnlock() {
  if (unlockInstalled || typeof window === 'undefined') return;
  unlockInstalled = true;
  const unlock = () => unlockAudio();
  window.addEventListener('pointerdown', unlock, { passive: true });
  window.addEventListener('touchstart', unlock, { passive: true });
  window.addEventListener('keydown', unlock);
}

installAudioUnlock();

export function playNotificationChime() {
  installAudioUnlock();
  if (!audioContext || audioContext.state !== 'running') return;

  try {
    const now = audioContext.currentTime;
    const oscillator = audioContext.createOscillator();
    const gain = audioContext.createGain();
    oscillator.type = 'sine';
    oscillator.frequency.setValueAtTime(784, now);
    oscillator.frequency.setValueAtTime(1046.5, now + 0.12);
    oscillator.frequency.setValueAtTime(1318.5, now + 0.24);
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.exponentialRampToValueAtTime(0.52, now + 0.02);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.48);
    oscillator.connect(gain);
    gain.connect(audioContext.destination);
    oscillator.start(now);
    oscillator.stop(now + 0.49);
  } catch {
    // Never let an unavailable sound interrupt notifications.
  }
}
