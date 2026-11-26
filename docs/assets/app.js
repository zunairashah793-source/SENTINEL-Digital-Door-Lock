(() => {
  'use strict';

  const STATE = {
    0: { code: '000', name: 'READY', short: 'READY', description: 'Initial operating state. The controller waits for a submit request.' },
    1: { code: '001', name: 'FIRST FAILURE', short: 'FIRST FAILURE', description: 'One incorrect password submission has been recorded. A correct password can still grant access.' },
    2: { code: '010', name: 'SECOND FAILURE', short: 'SECOND FAILURE', description: 'Two consecutive incorrect submissions have been recorded. A third incorrect submission enters LOCKOUT.' },
    3: { code: '011', name: 'LOCKOUT', short: 'LOCKOUT', description: 'Normal password submissions are ignored. Administrator reset is required to return to READY.' },
    4: { code: '100', name: 'ACCESS GRANTED', short: 'ACCESS GRANTED', description: 'The credential was accepted. The controller remains in this state until RELOCK is asserted.' }
  };

  const $ = (id) => document.getElementById(id);
  const els = {
    password: $('passwordInput'), submit: $('submitInput'), admin: $('adminInput'), relock: $('relockInput'),
    matchChip: $('matchChip'), nextCode: $('nextCode'), nextName: $('nextName'), nextReason: $('nextReason'),
    d2: $('d2Value'), d1: $('d1Value'), d0: $('d0Value'), clockLamp: $('clockLamp'), clockText: $('clockText'),
    q2: $('q2Value'), q1: $('q1Value'), q0: $('q0Value'), activeDecoder: $('activeDecoder'),
    outUnlock: $('outUnlock'), outWarning: $('outWarning'), outLockout: $('outLockout'),
    lampUnlock: $('lampUnlock'), lampWarning: $('lampWarning'), lampLockout: $('lampLockout'),
    consoleUnlock: $('consoleUnlock'), consoleWarning: $('consoleWarning'), consoleLockout: $('consoleLockout'),
    overviewCode: $('overviewCode'), overviewName: $('overviewName'), overviewDetail: $('overviewDetail'), overviewBits: $('overviewBits'),
    traceBody: $('traceBody'), waveform: $('waveform'), toast: $('toast')
  };

  let currentState = 0;
  let events = [];
  let clockHigh = false;
  let toastTimer = null;

  function bit(value, position) { return (value >> position) & 1; }
  function bits(value) { return STATE[value]?.code || value.toString(2).padStart(3, '0'); }
  function decoder(value) { return value <= 4 ? `S${value}` : 'NONE · UNUSED CODE'; }
  function matchValue() { return els.password.value === '1011' ? 1 : 0; }
  function controls() { return { V: els.submit.checked ? 1 : 0, M: matchValue(), A: els.admin.checked ? 1 : 0, R: els.relock.checked ? 1 : 0 }; }

  // Exact Boolean next-state equations used by the documented SENTINEL design.
  function calculateNext(state, c) {
    const s = [0, 1, 2, 3, 4].map(n => state === n ? 1 : 0);
    const d2 = ((s[0] || s[1] || s[2]) && c.V && c.M) || (s[4] && !c.R) ? 1 : 0;
    const d1 = (s[1] && c.V && !c.M) || (s[2] && (!c.V || !c.M)) || (s[3] && !c.A) ? 1 : 0;
    const d0 = (((s[0] || s[2]) && c.V && !c.M) || (s[1] && !c.V) || (s[3] && !c.A)) ? 1 : 0;
    const value = (d2 << 2) | (d1 << 1) | d0;
    return { value, d2, d1, d0 };
  }

  function stateOutputs(state) {
    return { unlock: state === 4 ? 1 : 0, warning: (state === 1 || state === 2) ? 1 : 0, lockout: state === 3 ? 1 : 0 };
  }

  function nextReason(state, c, next) {
    if (state > 4) return 'Unused state code: all decoded states are LOW, so D = 000.';
    if (state <= 2 && !c.V) return 'SUBMIT is LOW: the controller holds its current state.';
    if (state <= 2 && c.V && c.M) return 'Correct password submitted from an eligible state: ACCESS GRANTED.';
    if (state <= 2 && c.V && !c.M) return 'Incorrect password submitted: advance to the next failure state.';
    if (state === 3 && !c.A) return 'LOCKOUT persists because ADMIN_RESET is LOW.';
    if (state === 3 && c.A) return 'ADMIN_RESET is HIGH: return to READY at the rising edge.';
    if (state === 4 && !c.R) return 'RELOCK is LOW: keep ACCESS GRANTED active.';
    if (state === 4 && c.R) return 'RELOCK is HIGH: return to READY at the rising edge.';
    return `Next-state calculation produces ${bits(next.value)}.`;
  }

  function setClock(high) {
    clockHigh = high;
    els.clockLamp.classList.toggle('high', high);
    els.clockText.textContent = high ? 'HIGH' : 'LOW';
  }

  function render() {
    const c = controls();
    const m = c.M;
    const next = calculateNext(currentState, c);
    const q = bits(currentState);
    const out = stateOutputs(currentState);
    const name = STATE[currentState]?.name || 'UNUSED CODE';

    els.matchChip.textContent = `MATCH · ${m}`;
    els.matchChip.classList.toggle('bad', !m);
    els.nextCode.textContent = bits(next.value);
    els.nextName.textContent = STATE[next.value]?.name || 'UNUSED CODE';
    els.nextReason.textContent = nextReason(currentState, c, next);
    els.d2.textContent = next.d2; els.d1.textContent = next.d1; els.d0.textContent = next.d0;
    els.q2.textContent = bit(currentState, 2); els.q1.textContent = bit(currentState, 1); els.q0.textContent = bit(currentState, 0);
    els.activeDecoder.textContent = decoder(currentState);
    els.outUnlock.textContent = out.unlock ? 'HIGH' : 'LOW';
    els.outWarning.textContent = out.warning ? 'HIGH' : 'LOW';
    els.outLockout.textContent = out.lockout ? 'HIGH' : 'LOW';
    els.lampUnlock.classList.toggle('on', !!out.unlock);
    els.lampWarning.classList.toggle('warning-on', !!out.warning);
    els.lampLockout.classList.toggle('lock-on', !!out.lockout);
    els.consoleUnlock.classList.toggle('on', !!out.unlock);
    els.consoleWarning.classList.toggle('on', !!out.warning);
    els.consoleLockout.classList.toggle('on', !!out.lockout);
    els.consoleUnlock.querySelector('strong').textContent = out.unlock;
    els.consoleWarning.querySelector('strong').textContent = out.warning;
    els.consoleLockout.querySelector('strong').textContent = out.lockout;

    els.overviewCode.textContent = q;
    els.overviewName.textContent = name;
    els.overviewDetail.textContent = STATE[currentState]?.description || 'Unused code; the next rising edge returns the register to READY.';
    els.overviewBits.innerHTML = `<span>Q2 <b>${bit(currentState,2)}</b></span><span>Q1 <b>${bit(currentState,1)}</b></span><span>Q0 <b>${bit(currentState,0)}</b></span>`;

    document.querySelectorAll('[data-state-node]').forEach(node => node.classList.toggle('active', Number(node.dataset.stateNode) === currentState));
    const stateText = STATE[currentState] ? `S${currentState} — ${STATE[currentState].name}` : `UNUSED — ${q}`;
    $('detailState').textContent = stateText;
    $('detailDescription').textContent = STATE[currentState]?.description || 'This code is not assigned to a named state. The next-state logic returns 000 at the next rising edge.';
    $('detailOutputs').innerHTML = `<span>UNLOCK ${out.unlock}</span><span>WARNING ${out.warning}</span><span>LOCKOUT ${out.lockout}</span>`;
  }

  function toast(message) {
    els.toast.textContent = message;
    els.toast.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => els.toast.classList.remove('show'), 2500);
  }

  function addEvent(type, before, next, c, result) {
    events.unshift({ id: events.length ? events[0].id + 1 : 1, type, before: bits(before), d: bits(next), after: bits(currentState), c: { ...c }, result, state: currentState });
    events = events.slice(0, 12);
    renderTrace();
  }

  function renderTrace() {
    if (!events.length) {
      els.traceBody.innerHTML = '<tr class="empty-row"><td colspan="6">No events recorded. Open Live Console to begin a test.</td></tr>';
      els.waveform.innerHTML = '<div class="wave-empty">Clocked events will appear here as a compact state trace.</div>';
      return;
    }
    els.traceBody.innerHTML = events.map((e, i) => `<tr><td>${events.length - i}</td><td>${e.type}</td><td>V${e.c.V} · M${e.c.M} · A${e.c.A} · R${e.c.R}</td><td>${e.before}</td><td>D ${e.d} / Q ${e.after}</td><td>${e.result}</td></tr>`).join('');
    const tracks = [
      ['STATE Q', events.map(e => e.after)],
      ['SUBMIT V', events.map(e => String(e.c.V))],
      ['MATCH M', events.map(e => String(e.c.M))],
      ['ADMIN A', events.map(e => String(e.c.A))],
      ['RELOCK R', events.map(e => String(e.c.R))]
    ];
    els.waveform.innerHTML = tracks.map(([label, values]) => `<div class="wave-track"><span class="wave-name">${label}</span><div class="wave-cells">${values.map(value => `<span class="wave-cell ${value !== '0' ? 'high' : ''}">${value}</span>`).join('')}</div></div>`).join('');
  }

  function applyRisingEdge() {
    if (clockHigh) { toast('Return the clock to LOW before the next rising edge.'); return; }
    const c = controls();
    const before = currentState;
    const result = calculateNext(before, c);
    setClock(true);
    currentState = result.value;
    addEvent('RISING EDGE', before, result.value, c, `${decoder(currentState)} active`);
    render();
    toast(`Clock edge captured D = ${bits(result.value)}; Q is now ${bits(currentState)}.`);
    // Display the edge briefly; the model ends the pulse LOW, matching a one-edge test action.
    setTimeout(() => setClock(false), 260);
    // SUBMIT is treated as a one-cycle request in this test bench to reduce accidental double counting.
    if (els.submit.checked) els.submit.checked = false;
    render();
  }

  function powerOnReset() {
    const before = currentState;
    const c = controls();
    currentState = 0;
    els.submit.checked = false;
    els.admin.checked = false;
    els.relock.checked = false;
    setClock(false);
    addEvent('ASYNC POR', before, 0, { ...c, V: 0, A: 0, R: 0 }, 'Register cleared to READY');
    render();
    toast('POR asserted: register asynchronously cleared to 000.');
  }

  function switchView(name) {
    document.querySelectorAll('.view').forEach(view => view.classList.toggle('active', view.id === `view-${name}`));
    document.querySelectorAll('.nav-item').forEach(btn => btn.classList.toggle('active', btn.dataset.view === name));
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }

  document.querySelectorAll('.nav-item').forEach(btn => btn.addEventListener('click', () => switchView(btn.dataset.view)));
  document.querySelectorAll('[data-go]').forEach(btn => btn.addEventListener('click', () => switchView(btn.dataset.go)));
  ['passwordInput','submitInput','adminInput','relockInput'].forEach(id => $(id).addEventListener('input', render));
  $('clockButton').addEventListener('click', applyRisingEdge);
  $('porButton').addEventListener('click', powerOnReset);
  $('clearTrace').addEventListener('click', () => { events = []; renderTrace(); toast('Trace history cleared. State register unchanged.'); });
  $('themeButton').addEventListener('click', () => { document.body.classList.toggle('light'); toast(document.body.classList.contains('light') ? 'Light theme enabled.' : 'Dark theme enabled.'); });

  function inspectState(node) {
    const n = Number(node.dataset.stateNode);
    const d = STATE[n];
    $('detailState').textContent = `S${n} — ${d.name}`;
    $('detailDescription').textContent = d.description;
    const o = stateOutputs(n);
    $('detailOutputs').innerHTML = `<span>UNLOCK ${o.unlock}</span><span>WARNING ${o.warning}</span><span>LOCKOUT ${o.lockout}</span>`;
    toast(`Selected S${n}: ${d.name}. Current live state is unchanged.`);
  }
  document.querySelectorAll('[data-state-node]').forEach(node => {
    node.addEventListener('click', () => inspectState(node));
    node.addEventListener('keydown', e => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); inspectState(node); } });
  });

  render();
  renderTrace();
})();
