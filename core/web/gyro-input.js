/* Local-only motion input for Glutkern. No sensor events leave this page. */
(() => {
  const panel = document.getElementById('gyro-options');
  const menuButton = document.getElementById('gyro-menu');
  const launch = document.getElementById('gyro-launch');
  const button = document.getElementById('gyro-toggle');
  const status = document.getElementById('gyro-status');
  const slider = document.getElementById('gyro-gain');
  const value = document.getElementById('gyro-value');
  const invertY = document.getElementById('gyro-invert');
  const close = document.getElementById('gyro-close');
  const paint = (node,key) => window.GlutLanguage?.bind(node,'web.'+key);
  const format = locale => { value.value=pref.gain.toFixed(1).replace('.',locale==='en'?'.':',')+'×'; };
  const storage = 'glutkern-gyro-v1';
  const base = {gain: 1.1, invert: false};
  let pref = {...base};
  try {
    const saved = JSON.parse(localStorage.getItem(storage));
    if (Number.isFinite(saved?.gain) && saved.gain >= .4 && saved.gain <= 3) pref.gain = saved.gain;
    if (typeof saved?.invert === 'boolean') pref.invert = saved.invert;
  } catch {}
  slider.value = pref.gain;
  invertY.checked = pref.invert;
  const refreshSetting = () => {
    pref = {gain: Number(slider.value), invert: invertY.checked};
    format(window.GlutLanguage?.locale);
    try { localStorage.setItem(storage, JSON.stringify(pref)); } catch {}
  };
  refreshSetting();
  slider.addEventListener('input', refreshSetting);
  invertY.addEventListener('change', refreshSetting);
  let enabled = false, active = false, menu = false, isRunning = false, sawSample = false, timeout;
  let last = 0, prevAngle = null, yaw = 0, pitch = 0, sy = 0, sx = 0;
  const clear = () => { last = 0; prevAngle = null; yaw = pitch = sy = sx = 0; };
  const clamp = (n, lo, hi) => Math.max(lo, Math.min(hi, n));
  const readAngle = () => {
    const angle = screen.orientation?.angle ?? window.orientation ?? 0;
    return ((Math.round(angle / 90) * 90 % 360) + 360) % 360;
  };
  const deadzone = n => Math.sign(n) * Math.max(0, Math.abs(n) - .55);
  const onMotion = e => {
    if (!enabled || document.hidden) return;
    const r = e.rotationRate;
    if (!r || !Number.isFinite(r.alpha) || !Number.isFinite(r.beta)) return;
    if (!sawSample) {
      sawSample = true; clearTimeout(timeout);
      paint(status, 'active');
    }
    if (!active) return;
    const t = performance.now(), angle = readAngle(), dt = (t - last) / 1000;
    if (last === 0 || angle !== prevAngle || dt > .085 || dt <= 0) {
      clear(); last = t; prevAngle = angle; return;
    }
    last = t;
    // DeviceMotionEvent.rotationRate names X/Y/Z alpha/beta/gamma.
    // These are NOT the Z/X/Y Euler-angle names of DeviceOrientationEvent.
    // Rotate device X/Y into display coordinates; rotation about the normal is roll.
    // Display-to-device orientation must be inverted for device-to-display motion.
    // 2.5.3's positive turn reversed both directions in landscape on the iPhone.
    const rad = -angle * Math.PI / 180, c = Math.cos(rad), s = Math.sin(rad);
    const localX = r.alpha * c + r.beta * s;
    const localY = r.beta * c - r.alpha * s;
    const a = 1 - Math.exp(-dt / .016);
    sx += (deadzone(localX) - sx) * a;
    sy += (deadzone(localY) - sy) * a;
    const gain = Math.PI / 180 * dt * pref.gain;
    yaw = clamp(yaw + sy * gain, -.28, .28);
    pitch = clamp(pitch + sx * gain * (pref.invert ? -1 : 1), -.28, .28);
  };
  function disable(message = 'disabled') {
    enabled = false; clear(); clearTimeout(timeout);
    window.removeEventListener('devicemotion', onMotion);
    paint(button, 'on');
    button.setAttribute('aria-pressed', 'false');
    paint(status,message);
  }
  button.addEventListener('click', async () => {
    if (enabled) { disable(); return; }
    button.disabled = true;
    try {
      const EventType = window.DeviceMotionEvent;
      if (!window.isSecureContext || !EventType) {
        disable('noGyro');
        return;
      }
      // Safari requires this call during a real tap, before any async work.
      if (typeof EventType.requestPermission === 'function' &&
          await EventType.requestPermission() !== 'granted') {
        disable('denied');
        return;
      }
      enabled = true; sawSample = false; clear();
      paint(button, 'off');
      button.setAttribute('aria-pressed', 'true');
      paint(status, 'wait');
      window.addEventListener('devicemotion', onMotion, {passive: true});
      timeout = setTimeout(() => {
        if (!sawSample && !document.hidden) paint(status, 'noData');
      }, 2400);
    } catch { disable('motion'); }
    finally { button.disabled = false; }
  });
  document.addEventListener('visibilitychange', clear);
  window.addEventListener('blur', clear);
  window.addEventListener('orientationchange', clear);
  screen.orientation?.addEventListener?.('change', clear);
  function closePanel() {
    panel.classList.remove('floating');
    launch.appendChild(panel);
    if (isRunning) document.getElementById('canvas').focus({preventScroll: true});
  }
  close.addEventListener('click', closePanel);
  menuButton.addEventListener('click', () => {
    if (panel.classList.contains('floating')) { closePanel(); return; }
    document.querySelector('.stage').appendChild(panel);
    panel.classList.add('floating');
  });
  function syncMenu() {
    menuButton.hidden = !(menu && isRunning);
    if (menuButton.hidden && panel.classList.contains('floating')) closePanel();
  }
  const out = {yaw: 0, pitch: 0};
  window.GlutGyro = {
    refreshLocale: format,
    setRunning(v) { isRunning = !!v; if (!v) { active = false; clear(); } syncMenu(); },
    setMenu(v) { menu = !!v; if (menu) { active = false; clear(); } syncMenu(); },
    reset() { active = false; clear(); },
    // The physics step owns gating. Input is additive, not a virtual stick.
    sample(allowed) {
      const next = enabled && !!allowed && !menu && !document.hidden;
      if (active !== next) { active = next; clear(); }
      if (!active || performance.now() - last > 90) yaw = pitch = 0;
      out.yaw = yaw; out.pitch = pitch;
      yaw = pitch = 0;
      return out;
    }
  };
})();
