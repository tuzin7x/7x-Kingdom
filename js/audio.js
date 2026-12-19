// 7x Kingdom — sons e música gerados com Web Audio (sem arquivos de áudio)
(function () {
  let ac = null, master = null, sfxBus = null, musBus = null, musicOn = false, timer = null;
  const on = k => !G.S || !G.S.settings || G.S.settings[k] !== false;

  function ctx() {
    if (ac) return ac;
    const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return null;
    ac = new AC();
    master = ac.createGain(); master.gain.value = 0.8; master.connect(ac.destination);
    sfxBus = ac.createGain(); sfxBus.gain.value = 0.55; sfxBus.connect(master);
    musBus = ac.createGain(); musBus.gain.value = 0.0; musBus.connect(master);
    return ac;
  }
  // o navegador só libera áudio depois de um toque
  addEventListener('pointerdown', () => { const c = ctx(); if (c && c.state === 'suspended') c.resume(); G.music(); }, { passive: true });

  function tone(f, t, d, type, vol, bus, slide) {
    const o = ac.createOscillator(), g = ac.createGain();
    o.type = type || 'sine'; o.frequency.setValueAtTime(f, t);
    if (slide) o.frequency.exponentialRampToValueAtTime(slide, t + d);
    g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol || 0.3, t + 0.01); g.gain.exponentialRampToValueAtTime(0.0001, t + d);
    o.connect(g); g.connect(bus || sfxBus); o.start(t); o.stop(t + d + 0.02);
  }
  let noiseBuf = null;
  function noise(t, d, vol, bus, freq, q) {
    if (!noiseBuf) { noiseBuf = ac.createBuffer(1, ac.sampleRate, ac.sampleRate); const a = noiseBuf.getChannelData(0); for (let i = 0; i < a.length; i++) a[i] = Math.random() * 2 - 1; }
    const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain();
    s.buffer = noiseBuf; f.type = 'bandpass'; f.frequency.value = freq || 1800; f.Q.value = q || 0.8;
    g.gain.setValueAtTime(vol || 0.3, t); g.gain.exponentialRampToValueAtTime(0.0001, t + d);
    s.connect(f); f.connect(g); g.connect(bus || sfxBus); s.start(t); s.stop(t + d + 0.02);
  }
  const SFX = {
    click: t => tone(620, t, 0.05, 'square', 0.08),
    open: t => tone(420, t, 0.07, 'triangle', 0.1, null, 560),
    coin: t => { tone(988, t, 0.09, 'square', 0.12); tone(1319, t + 0.07, 0.16, 'square', 0.12); },
    build: t => { for (let i = 0; i < 3; i++) { noise(t + i * 0.12, 0.08, 0.35, null, 2400, 2); tone(180, t + i * 0.12, 0.06, 'square', 0.12); } },
    train: t => { for (let i = 0; i < 4; i++) noise(t + i * 0.09, 0.06, 0.3, null, 900, 1.2); },
    march: t => { [392, 523, 659].forEach((f, i) => tone(f, t + i * 0.1, 0.18, 'sawtooth', 0.09)); },
    done: t => { tone(659, t, 0.12, 'triangle', 0.18); tone(880, t + 0.1, 0.22, 'triangle', 0.18); },
    reward: t => { [523, 659, 784, 1047].forEach((f, i) => tone(f, t + i * 0.08, 0.25, 'triangle', 0.16)); },
    alarm: t => { for (let i = 0; i < 3; i++) tone(880, t + i * 0.22, 0.16, 'sawtooth', 0.12, null, 620); },
    battle: t => { noise(t, 0.5, 0.6, null, 120, 0.7); noise(t + 0.15, 0.4, 0.45, null, 300, 0.7); tone(70, t, 0.4, 'sine', 0.4, null, 40); },
    win: t => { [392, 494, 587, 784].forEach((f, i) => tone(f, t + i * 0.12, 0.35, 'sawtooth', 0.09)); },
    lose: t => { [392, 349, 311, 262].forEach((f, i) => tone(f, t + i * 0.16, 0.35, 'triangle', 0.14)); },
    recruit: t => { [523, 784, 1047].forEach((f, i) => tone(f, t + i * 0.09, 0.3, 'triangle', 0.15)); },
    legend: t => { [523, 659, 784, 1047, 1319, 1568].forEach((f, i) => tone(f, t + i * 0.08, 0.5, 'triangle', 0.13)); noise(t + 0.45, 0.6, 0.2, null, 6000, 0.5); },
  };
  G.sfx = function (name) {
    if (!on('sound')) return;
    const c = ctx(); if (!c || c.state !== 'running' || !SFX[name]) return;
    SFX[name](c.currentTime + 0.01);
  };

  // ---------- música: marcha militar em ré menor (caixa, baixo e metais) ----------
  const BPM = 96, STEP = 60 / BPM / 4; // semicolcheia
  const BASS = [38, 38, 45, 45, 41, 41, 45, 45, 38, 38, 46, 46, 43, 43, 45, 45]; // por tempo (MIDI)
  const MEL = [62, 0, 62, 64, 65, 0, 65, 67, 69, 0, 67, 65, 64, 0, 62, 0, 65, 0, 65, 67, 69, 0, 70, 69, 67, 0, 65, 64, 62, 0, 0, 0];
  const SNARE = [1, 0, 0, 0, 1, 0, 1, 1, 1, 0, 0, 0, 1, 1, 1, 1];
  const mf = m => 440 * Math.pow(2, (m - 69) / 12);
  let step = 0, next = 0;
  function schedule() {
    while (next < ac.currentTime + 0.25) {
      const bar = Math.floor(step / 16) % 8, s16 = step % 16, beat = Math.floor(step / 4);
      if (SNARE[s16]) noise(next, s16 % 4 ? 0.06 : 0.12, s16 % 4 ? 0.12 : 0.22, musBus, 2200, 0.9);
      if (s16 % 8 === 0) { tone(55, next, 0.25, 'sine', 0.35, musBus, 40); }
      if (s16 % 4 === 0) tone(mf(BASS[beat % 16]), next, STEP * 3.5, 'triangle', 0.16, musBus);
      if (bar >= 2 && s16 % 2 === 0) { const n = MEL[(step / 2) % 32]; if (n) { tone(mf(n), next, STEP * 1.8, 'sawtooth', 0.045, musBus); tone(mf(n) * 2, next, STEP * 1.2, 'square', 0.015, musBus); } }
      next += STEP; step++;
    }
  }
  G.music = function () {
    const want = on('music');
    const c = ctx(); if (!c || c.state !== 'running') return;
    if (want && !musicOn) {
      musicOn = true; next = c.currentTime + 0.1;
      musBus.gain.cancelScheduledValues(c.currentTime); musBus.gain.setTargetAtTime(0.32, c.currentTime, 1.2);
      timer = setInterval(schedule, 90);
    } else if (!want && musicOn) {
      musicOn = false; musBus.gain.setTargetAtTime(0, c.currentTime, 0.2);
      setTimeout(() => { if (!musicOn) clearInterval(timer); }, 600);
    }
  };
  document.addEventListener('visibilitychange', () => { if (!ac) return; if (document.hidden) ac.suspend(); else ac.resume(); });
})();
