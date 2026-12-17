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
    const notes = [
      { frequency: 784, start: 0, duration: 0.22 },
      { frequency: 988, start: 0.2, duration: 0.22 },
      { frequency: 1318.5, start: 0.4, duration: 0.32 },
    ];
    for (const note of notes) {
      const oscillator = audioContext.createOscillator();
      const gain = audioContext.createGain();
      oscillator.type = 'triangle';
      oscillator.frequency.setValueAtTime(note.frequency, now + note.start);
      gain.gain.setValueAtTime(0.0001, now + note.start);
      gain.gain.exponentialRampToValueAtTime(0.85, now + note.start + 0.025);
      gain.gain.setValueAtTime(0.85, now + note.start + note.duration * 0.55);
      gain.gain.exponentialRampToValueAtTime(0.0001, now + note.start + note.duration);
      oscillator.connect(gain);
      gain.connect(audioContext.destination);
      oscillator.start(now + note.start);
      oscillator.stop(now + note.start + note.duration + 0.01);
    }
  } catch {
    // Never let an unavailable sound interrupt notifications.
  }
}
