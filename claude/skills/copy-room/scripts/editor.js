// Copy room editor. Injected by room.mjs after window.__ROOM. One string at a time: it is ringed on the page,
// its current text sits beside the new text with only the changed words marked, and Next moves on.
// Saves to the artifact db as before: edits/<key> = {key, values:{lang:text}, note, by, at}.
(() => {
  const R = window.__ROOM;
  const LANGS = R.langs;
  const legal = R.legal ? new RegExp(R.legal) : null;
  const docId = (k) => k.replace(/[^A-Za-z0-9_-]/g, '_');
  const orig = (k, l) => (R.copy[k] || {})[l] ?? '';
  const isRich = (k) => LANGS.some((l) => /<[a-z]/i.test(orig(k, l)));
  const edits = new Map();          // key -> {values, note, by, at}
  const timers = new Map();
  const doneKey = `copy-room:checked:${R.title}`;
  let checked = new Set();
  try { checked = new Set(JSON.parse(localStorage.getItem(doneKey) || '[]')); } catch {}
  let lang = R.primary, db = null, user = null, me = null, canWrite = false, selected = null, query = '', showNote = false, showInfo = false;

  for (const [k, v] of Object.entries(R.htmlAttrs || {})) if (k !== 'lang') document.documentElement.setAttribute(k, v);
  for (const [k, v] of Object.entries(R.bodyAttrs || {})) if (k === 'class') document.body.classList.add(...v.split(/\s+/).filter(Boolean)); else document.body.setAttribute(k, v);

  const el = (tag, props = {}, ...kids) => {
    const e = document.createElement(tag);
    for (const [k, v] of Object.entries(props)) {
      if (k === 'class') e.className = v; else if (k === 'text') e.textContent = v; else if (k === 'html') e.innerHTML = v;
      else if (k.startsWith('on')) e.addEventListener(k.slice(2), v);
      else if (v !== false && v != null) e.setAttribute(k, v === true ? '' : v);
    }
    for (const c of kids.flat()) if (c != null) e.append(c);
    return e;
  };
  const ICONS = {
    note: '<path d="M4 5h16v11H8l-4 4z"/>',
    info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.5v.5"/>',
    lang: '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3.5 3 14.5 0 18M12 3c-3 3.5-3 14.5 0 18"/>',
    undo: '<path d="M9 14 4 9l5-5"/><path d="M4 9h10a6 6 0 0 1 0 12h-3"/>',
    list: '<path d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01"/>',
    rules: '<path d="M5 4h11l3 3v13H5z"/><path d="M9 10h6M9 14h6"/>',
    close: '<path d="M6 6l12 12M18 6 6 18"/>',
  };
  const icon = (name) => el('span', { class: 'room-ico', 'aria-hidden': 'true', html: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${ICONS[name]}</svg>` });
  const iconBtn = (name, label, onclick, pressed) => el('button', { type: 'button', class: 'room-icon', 'aria-label': label, title: label, onclick, 'aria-pressed': pressed == null ? null : String(pressed) }, icon(name));

  const value = (k, l = lang) => { const ed = edits.get(k); return ed && typeof ed.values?.[l] === 'string' ? ed.values[l] : orig(k, l); };
  const changed = (k) => { const ed = edits.get(k); return !!ed && (LANGS.some((l) => value(k, l) !== orig(k, l)) || !!ed.note); };
  const words = (s) => { const t = document.createElement('template'); t.innerHTML = s; return t.content.textContent; };
  const escape = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

  // word diff: marks what the new text drops (in "Now") and what it adds (in "New")
  function diff(a, b) {
    const A = a.split(/(\s+)/), B = b.split(/(\s+)/);
    const n = A.length, m = B.length, L = Array.from({ length: n + 1 }, () => new Uint16Array(m + 1));
    for (let i = n - 1; i >= 0; i--) for (let j = m - 1; j >= 0; j--) L[i][j] = A[i] === B[j] ? L[i + 1][j + 1] + 1 : Math.max(L[i + 1][j], L[i][j + 1]);
    let i = 0, j = 0, now = '', next = '';
    while (i < n || j < m) {
      if (i < n && j < m && A[i] === B[j]) { now += escape(A[i]); next += escape(B[j]); i++; j++; }
      else if (j < m && (i === n || L[i][j + 1] >= L[i + 1][j])) { next += /^\s+$/.test(B[j]) ? escape(B[j]) : `<ins>${escape(B[j])}</ins>`; j++; }
      else { now += /^\s+$/.test(A[i]) ? escape(A[i]) : `<del>${escape(A[i])}</del>`; i++; }
    }
    return { now, next };
  }

  // markup from the db is untrusted: keep only the tags the original string uses
  function sanitize(k, html) {
    const allowed = new Set();
    for (const l of LANGS) for (const m of orig(k, l).matchAll(/<([a-z][a-z0-9-]*)/gi)) allowed.add(m[1].toLowerCase());
    const tpl = document.createElement('template');
    tpl.innerHTML = html;
    const walk = (node) => {
      for (const c of [...node.childNodes]) {
        if (c.nodeType === 1) {
          const t = c.tagName.toLowerCase();
          if (!allowed.has(t)) { c.replaceWith(document.createTextNode(c.textContent)); continue; }
          for (const a of [...c.attributes]) if (/^on/i.test(a.name) || /javascript:/i.test(a.value) || /^(src|href|srcdoc|style)$/i.test(a.name)) c.removeAttribute(a.name);
          walk(c);
        } else if (c.nodeType !== 3) c.remove();
      }
    };
    walk(tpl.content);
    return tpl.innerHTML;
  }

  // the order a reader meets the strings: on the page first, then the rest
  const order = (() => {
    const seen = [];
    for (const n of document.querySelectorAll('[data-copy], [data-copy-attr]')) {
      const ks = n.hasAttribute('data-copy') ? [n.dataset.copy] : n.getAttribute('data-copy-attr').split(';').map((p) => p.split('=')[1]);
      for (const k of ks) if (R.copy[k] && !seen.includes(k)) seen.push(k);
    }
    return [...seen, ...Object.keys(R.copy).filter((k) => !seen.includes(k))];
  })();
  const isDone = (k) => checked.has(k) || changed(k);
  const progress = () => order.filter(isDone).length;
  const markChecked = (k) => { checked.add(k); try { localStorage.setItem(doneKey, JSON.stringify([...checked])); } catch {} };

  // paint the page in the current language
  function paintKey(k) {
    for (const n of document.querySelectorAll(`[data-copy="${CSS.escape(k)}"]`)) {
      if (n === document.activeElement) continue;
      if (n.__orig === undefined) n.__orig = n.innerHTML;
      const v = value(k);
      if (lang === R.primary && v === orig(k, lang)) n.innerHTML = n.__orig;
      else if (n.hasAttribute('data-copy-html')) n.innerHTML = sanitize(k, v);
      else n.textContent = v;
      n.classList.toggle('room-changed', changed(k));
    }
    for (const n of document.querySelectorAll('[data-copy-attr]')) {
      for (const pair of n.getAttribute('data-copy-attr').split(';')) {
        const [attr, key] = pair.split('=');
        if (key === k) n.setAttribute(attr, value(k));
      }
    }
  }
  function paintAll() {
    document.documentElement.lang = R.htmlLang?.[lang] || lang;
    for (const k of Object.keys(R.copy)) paintKey(k);
    renderBar(); if (selected) renderPanel(); if (!list.hidden) renderList();
  }

  const bar = el('div', { class: 'room-ui room-bar', role: 'toolbar', 'aria-label': 'Copy room' });
  const panel = el('aside', { class: 'room-ui room-panel', hidden: true, 'aria-label': 'Edit text' });
  const list = el('div', { class: 'room-ui room-list', hidden: true, role: 'dialog', 'aria-label': 'All text' });
  const pop = el('div', { class: 'room-ui room-pop', hidden: true });
  const toast = el('div', { class: 'room-ui room-toast', role: 'status', 'aria-live': 'polite' });
  document.body.append(bar, panel, list, pop, toast);
  document.body.classList.add('room-on');
  const fill = (node, ...kids) => node.replaceChildren(...kids.flat().filter((c) => c != null && c !== false));
  const say = (msg) => { toast.textContent = msg; toast.classList.add('on'); clearTimeout(say.t); say.t = setTimeout(() => toast.classList.remove('on'), 1500); };

  const meter = () => {
    const done = progress(), all = order.length;
    return el('div', { class: 'room-meter', role: 'progressbar', 'aria-valuemin': '0', 'aria-valuemax': String(all), 'aria-valuenow': String(done), 'aria-label': `${done} of ${all} checked` },
      el('span', { class: 'room-count', text: `${done} of ${all}` }), el('span', { class: 'room-track' }, el('span', { class: 'room-fill', style: `width:${all ? (done / all) * 100 : 0}%` })));
  };
  function openPop(anchor, content) {
    if (!pop.hidden && pop.__anchor === anchor) { pop.hidden = true; return; }
    fill(pop, content); pop.__anchor = anchor; pop.hidden = false;
    const r = anchor.getBoundingClientRect();
    pop.style.top = `${r.bottom + 6}px`;
    pop.style.left = `${Math.max(8, Math.min(r.left, innerWidth - pop.offsetWidth - 8))}px`;
  }
  const langMenu = () => el('div', { class: 'room-menu', role: 'group', 'aria-label': 'Language' }, LANGS.map((l) =>
    el('button', { type: 'button', 'aria-pressed': String(l === lang), onclick: () => { lang = l; pop.hidden = true; paintAll(); }, text: R.langNames[l] || l.toUpperCase() })));
  const rulesBox = () => el('ul', { class: 'room-rules' }, R.rules.map((r) => el('li', { text: r })));

  function renderBar() {
    const next = order.find((k) => !isDone(k));
    const langBtn = iconBtn('lang', `Language: ${R.langNames[lang] || lang}`, (e) => openPop(e.currentTarget, langMenu()));
    langBtn.append(el('span', { class: 'room-icon-text', text: lang.toUpperCase() }));
    fill(bar, 
      el('strong', { class: 'room-title', text: R.title }),
      meter(),
      selected ? null : el('button', { type: 'button', class: 'room-primary', disabled: !next, onclick: () => next && go(next), text: progress() ? 'Carry on' : 'Start' }),
      el('div', { class: 'room-tools' },
        langBtn,
        iconBtn('list', 'All text', () => { list.hidden = !list.hidden; if (!list.hidden) renderList(); }),
        R.rules.length ? iconBtn('rules', 'Rules for the copy', (e) => openPop(e.currentTarget, rulesBox())) : null,
        el('span', { class: 'room-status', title: db ? (canWrite ? 'Changes save as you type' : 'Read only') : 'Connecting', 'data-state': db ? (canWrite ? 'live' : 'read') : 'wait' })));
  }

  // ---- choosing a string
  document.addEventListener('click', (ev) => {
    if (!pop.hidden && !ev.target.closest('.room-pop') && !ev.target.closest('.room-icon')) pop.hidden = true;
    if (ev.target.closest('.room-ui')) return;
    const a = ev.target.closest('a');
    if (a && !(a.getAttribute('href') || '').startsWith('#')) ev.preventDefault();
    const span = ev.target.closest('[data-copy]');
    if (span) { ev.preventDefault(); return select(span.dataset.copy, span); }
    const host = ev.target.closest('[data-copy-attr]');
    if (host) { ev.preventDefault(); return select(host.getAttribute('data-copy-attr').split(';')[0].split('=')[1], null); }
  }, true);
  document.addEventListener('keydown', (ev) => {
    if (ev.key === 'Escape') { if (!pop.hidden) pop.hidden = true; else if (!list.hidden) list.hidden = true; else close(); }
    if (ev.key === 'Enter' && (ev.metaKey || ev.ctrlKey) && selected) { ev.preventDefault(); next(); }
    const span = ev.target.closest?.('[data-copy]');
    if (span && ev.key === 'Enter' && !ev.metaKey && !ev.ctrlKey) { ev.preventDefault(); span.blur(); }
  });

  const onPageNode = (k) => document.querySelector(`[data-copy="${CSS.escape(k)}"]`);
  function go(k) {
    const n = onPageNode(k);
    if (n) n.scrollIntoView({ block: 'center', behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
    select(k, null);
  }
  function next() {
    if (!selected) return;
    markChecked(selected);
    const i = order.indexOf(selected);
    const k = [...order.slice(i + 1), ...order.slice(0, i)].find((x) => !isDone(x));
    if (k) go(k); else { close(); say('Every string is checked'); }
  }

  function select(k, span) {
    selected = k; showNote = !!edits.get(k)?.note; showInfo = false;
    document.querySelectorAll('.room-selected').forEach((n) => n.classList.remove('room-selected'));
    document.querySelectorAll(`[data-copy="${CSS.escape(k)}"]`).forEach((n) => n.classList.add('room-selected'));
    if (span && canWrite && span.hasAttribute('data-copy-html')) {
      // formatted text is typed on the page itself, so the words change and the formatting stays
      span.contentEditable = 'true';
      span.querySelectorAll('svg, img, br').forEach((n) => n.setAttribute('contenteditable', 'false'));
      span.focus();
      span.oninput = () => { setValue(k, lang, cleanHTML(span)); renderPanel(true); };
      span.onblur = () => { span.contentEditable = 'false'; paintKey(k); };
    }
    list.hidden = true;
    renderBar(); renderPanel();
    if (!span?.hasAttribute('data-copy-html')) panel.querySelector('.room-field textarea')?.focus();
  }
  function cleanHTML(span) {
    const c = span.cloneNode(true);
    c.querySelectorAll('[contenteditable]').forEach((n) => n.removeAttribute('contenteditable'));
    return sanitize(span.dataset.copy, c.innerHTML.replace(/&nbsp;/g, ' '));
  }
  function close() { selected = null; panel.hidden = true; document.querySelectorAll('.room-selected').forEach((n) => n.classList.remove('room-selected')); renderBar(); }

  function renderPanel(typing) {
    if (!selected) return;
    const k = selected;
    if (typing && panel.contains(document.activeElement)) { refreshMarks(); return; }
    const focusId = panel.contains(document.activeElement) ? document.activeElement.id : null;
    const rich = isRich(k);
    const onPage = !!onPageNode(k);
    const before = rich ? words(orig(k, lang)) : orig(k, lang);
    const after = rich ? words(value(k, lang)) : value(k, lang);
    const d = diff(before, after);

    const ta = el('textarea', { id: `room-new-${docId(k)}`, rows: '1', disabled: !canWrite || (rich && onPage), 'aria-label': `New text, ${R.langNames[lang] || lang}`, spellcheck: 'true', lang });
    ta.value = rich ? words(value(k, lang)) : value(k, lang);
    const mirror = el('div', { class: 'room-mirror', 'aria-hidden': 'true', html: d.next + '\u200b' });
    ta.addEventListener('input', () => { setValue(k, lang, ta.value); paintKey(k); refreshMarks(); });
    ta.addEventListener('scroll', () => { mirror.scrollTop = ta.scrollTop; });

    const tools = el('div', { class: 'room-tools' },
      changed(k) && canWrite ? iconBtn('undo', 'Put back the current text', () => undo(k)) : null,
      iconBtn('note', 'Leave a note', () => { showNote = !showNote; renderPanel(); if (showNote) panel.querySelector('.room-note')?.focus(); }, showNote),
      iconBtn('info', 'About this text', () => { showInfo = !showInfo; renderPanel(); }, showInfo),
      iconBtn('close', 'Close', close));
    const chips = el('div', { class: 'room-chips' },
      legal && legal.test(k) ? el('span', { class: 'room-chip legal', text: 'Required' }) : null,
      !onPage ? el('span', { class: 'room-chip', text: 'Not on this page' }) : null);
    const note = showNote ? el('textarea', { class: 'room-note', id: `room-note-${docId(k)}`, rows: '1', placeholder: 'What should change, if you would rather not type it', 'aria-label': 'Note', disabled: !canWrite }) : null;
    if (note) { note.value = edits.get(k)?.note || ''; note.addEventListener('input', () => setNote(k, note.value)); }
    const info = showInfo ? el('dl', { class: 'room-info' },
      el('dt', { text: 'Key' }), el('dd', {}, el('code', { text: k })),
      el('dt', { text: 'Length' }), el('dd', { text: `${before.length} → ${after.length} characters` }),
      rich ? el('dt', { text: 'Formatting' }) : null, rich ? el('dd', { text: onPage ? 'Type on the page; the formatting stays.' : 'Keep the tags; change the words between them.' }) : null) : null;

    const last = order.filter((x) => x !== k).every(isDone);
    panel.hidden = false;
    fill(panel, 
      el('div', { class: 'room-panel-head' }, chips, tools),
      el('div', { class: 'room-pair' },
        el('div', { class: 'room-side room-now' }, el('h2', { text: 'Now' }), el('p', { class: 'room-text', lang, html: d.now || '&nbsp;' })),
        el('div', { class: 'room-side room-next' }, el('h2', { text: 'New' }), el('div', { class: 'room-field' }, mirror, ta))),
      note, info,
      el('div', { class: 'room-panel-foot' }, meter(), el('button', { type: 'button', class: 'room-primary', onclick: next, text: last ? 'Done' : 'Next' })));
    if (edits.get(k)?.by) whoInto(panel, edits.get(k));
    if (focusId) { const f = document.getElementById(focusId); if (f) { f.focus(); if (f.setSelectionRange) f.setSelectionRange(f.value.length, f.value.length); } }

    function refreshMarks() {
      const now = rich ? words(orig(k, lang)) : orig(k, lang), nxt = rich ? words(value(k, lang)) : value(k, lang);
      const dd = diff(now, nxt);
      const m = panel.querySelector('.room-mirror'); if (m) m.innerHTML = dd.next + '\u200b';
      const p = panel.querySelector('.room-now .room-text'); if (p) p.innerHTML = dd.now || '&nbsp;';
      const head = panel.querySelector('.room-tools');
      if (head && changed(k) && !head.querySelector('[aria-label="Put back the current text"]') && canWrite) head.prepend(iconBtn('undo', 'Put back the current text', () => undo(k)));
      panel.querySelector('.room-panel-foot .room-meter')?.replaceWith(meter());
      bar.querySelector('.room-meter')?.replaceWith(meter());
    }
  }

  function renderList() {
    const focusId = list.contains(document.activeElement) ? document.activeElement.id : null;
    const search = el('input', { id: 'room-search', type: 'search', placeholder: 'Find text', value: query, 'aria-label': 'Find text' });
    search.addEventListener('input', () => { query = search.value.toLowerCase(); renderList(); });
    const rows = order.filter((k) => !query || (k + ' ' + LANGS.map((l) => words(value(k, l))).join(' ')).toLowerCase().includes(query)).map((k) =>
      el('button', { type: 'button', class: 'room-row' + (changed(k) ? ' is-changed' : '') + (isDone(k) ? ' is-done' : ''), onclick: () => go(k) },
        el('span', { class: 'room-row-text', lang, text: words(value(k)) || '\u2014' }),
        changed(k) ? el('span', { class: 'room-chip edited', text: 'Changed' }) : null));
    fill(list, 
      el('div', { class: 'room-list-head' }, el('h2', { text: 'All text' }), search, iconBtn('close', 'Close', () => { list.hidden = true; })),
      el('div', { class: 'room-list-body' }, rows));
    if (focusId) document.getElementById(focusId)?.focus();
  }
  async function whoInto(wrap, ed) {
    if (!user) return;
    try { const ps = await user.profiles([ed.by]); wrap.querySelector('.room-panel-head')?.after(el('p', { class: 'room-who', text: `Changed by ${(ps[ed.by] && ps[ed.by].name) || 'someone'}` })); } catch {}
  }

  // ---- saving
  function setValue(k, l, v) {
    const ed = edits.get(k) || { key: k, values: {}, note: '' };
    ed.values = { ...ed.values, [l]: v };
    edits.set(k, ed); queue(k);
  }
  function setNote(k, v) { const ed = edits.get(k) || { key: k, values: {}, note: '' }; ed.note = v; edits.set(k, ed); queue(k); }
  function undo(k) { edits.set(k, { key: k, values: {}, note: '' }); paintKey(k); queue(k); renderPanel(); renderBar(); if (!list.hidden) renderList(); }
  function queue(k) { clearTimeout(timers.get(k)); timers.set(k, setTimeout(() => save(k), 700)); }
  async function save(k) {
    timers.delete(k);
    if (!db || !canWrite) return;
    const ed = edits.get(k) || { values: {}, note: '' };
    const values = Object.fromEntries(LANGS.filter((l) => typeof ed.values?.[l] === 'string' && ed.values[l] !== orig(k, l)).map((l) => [l, ed.values[l]]));
    const ref = db.doc(`edits/${docId(k)}`);
    try {
      if (!Object.keys(values).length && !ed.note) await ref.delete();
      else await ref.set({ key: k, values, note: ed.note || '', by: me, at: Date.now() });
      say('Saved');
    } catch (e) { say("Couldn't save: " + (e?.code || 'error')); }
  }

  // ---- connect
  paintAll();
  (async () => {
    db = await window.claude?.use?.('db');
    user = await window.claude?.use?.('user');
    if (user) { try { const m = await user.me(); me = m?.id || null; } catch {} }
    canWrite = !!db;
    renderBar();
    if (selected) renderPanel();
    if (!db) { say('Read only: saving is not available here'); return; }
    db.collection('edits').onSnapshot((snap) => {
      const seen = new Set();
      for (const d of snap.docs) {
        const v = d.data();
        if (!v || typeof v.key !== 'string' || !R.copy[v.key] || typeof v.values !== 'object' || !v.values) continue;
        const values = Object.fromEntries(Object.entries(v.values).filter(([l, t]) => LANGS.includes(l) && typeof t === 'string'));
        seen.add(v.key);
        if (timers.has(v.key)) continue;           // our own unsaved typing wins until it saves
        edits.set(v.key, { key: v.key, values, note: typeof v.note === 'string' ? v.note : '', by: v.by, at: v.at });
        paintKey(v.key);
      }
      for (const k of [...edits.keys()]) if (!seen.has(k) && !timers.has(k)) { edits.delete(k); paintKey(k); }
      renderBar();
      if (selected && !panel.contains(document.activeElement)) renderPanel();
      if (!list.hidden && !list.contains(document.activeElement)) renderList();
    }, () => say('Lost the connection to the shared edits'));
  })();
})();
