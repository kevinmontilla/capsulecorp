// Fin del descanso: pantalla encendida, pitido y notificación si la app no se ve.
window.restAlarm = (function () {
  let wanted = false, lock = null, audio = null;

  async function acquire() {
    if (!wanted || lock || !('wakeLock' in navigator) || document.hidden) return;
    try {
      lock = await navigator.wakeLock.request('screen');
      lock.addEventListener('release', () => { lock = null; });
      if (!wanted) lock.release();
    } catch (_) { /* Batería baja o sin permiso: se sigue sin bloqueo. */ }
  }
  // El navegador lo suelta al ocultar la página; se recupera al volver.
  document.addEventListener('visibilitychange', acquire);

  // El sonido solo se permite si nace de un toque.
  document.addEventListener('pointerdown', () => {
    try {
      audio = audio || new (window.AudioContext || window.webkitAudioContext)();
      if (audio.state === 'suspended') audio.resume();
    } catch (_) {}
  }, { passive: true });

  const worker = (message) => {
    const sw = navigator.serviceWorker && navigator.serviceWorker.controller;
    if (sw) sw.postMessage(message);
  };

  return {
    keepAwake(on) {
      wanted = on;
      if (on) acquire(); else if (lock) lock.release();
    },
    askPermission() {
      if ('Notification' in window && Notification.permission === 'default') {
        Notification.requestPermission();
      }
    },
    schedule(at) {
      if ('Notification' in window && Notification.permission === 'granted') {
        worker({ type: 'rest', at });
      }
    },
    cancel() { worker({ type: 'rest-cancel' }); },
    beep() {
      if (navigator.vibrate) navigator.vibrate([200, 90, 200]);
      if (!audio) return;
      [0, 0.18, 0.36].forEach((delay, i) => {
        const osc = audio.createOscillator(), gain = audio.createGain();
        const t = audio.currentTime + delay;
        osc.frequency.value = i === 2 ? 1320 : 880;
        gain.gain.setValueAtTime(0.0001, t);
        gain.gain.exponentialRampToValueAtTime(0.25, t + 0.02);
        gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.15);
        osc.connect(gain).connect(audio.destination);
        osc.start(t);
        osc.stop(t + 0.17);
      });
    },
  };
})();
