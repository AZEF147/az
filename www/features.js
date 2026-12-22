/* Sabbora local features: XP and levels, badges, quiz from cards, notes board, exam countdown,
   weekly timetable and colour themes. All data stays on the device (inside the app's saved state). */
window.SABBORA_EXT2 = function (A) {
  const { S, save, T, R, P, esc, fmt, toast, $, $$, uid, burstAt, today } = A;

  /* ---------- styles + panel ---------- */
  const st = document.createElement('style');
  st.textContent = `
  .xpchip{border:1.5px solid var(--yellow);background:rgba(244,197,66,.12);color:var(--yellow);border-radius:99px;padding:4px 14px;cursor:pointer;font-weight:600}
  .xpbar{height:14px;border-radius:9px;background:rgba(255,255,255,.1);overflow:hidden}
  .xpbar i{display:block;height:100%;width:0;background:linear-gradient(90deg,var(--yellow),var(--coral));border-radius:9px;transition:width 1s cubic-bezier(.2,.8,.2,1)}
  .bgrid{display:grid;grid-template-columns:repeat(auto-fit,minmax(130px,1fr));gap:10px}
  .badge2{display:grid;justify-items:center;text-align:center;gap:2px;padding:12px 8px;border:1.5px dashed var(--line);border-radius:16px;font-size:.85rem}
  .badge2 b{font:700 1.6rem var(--display);color:var(--dim)}
  .badge2.on{border-style:solid;border-color:var(--yellow);background:rgba(244,197,66,.1)}.badge2.on b{color:var(--yellow)}
  .badge2:not(.on){opacity:.55}
  .qopt{display:block;width:100%;text-align:start;margin-top:8px;padding:12px 14px;border:1.5px solid var(--line);border-radius:14px;background:rgba(255,255,255,.05);cursor:pointer;transition:background .2s,transform .15s}
  .qopt:hover{transform:translateX(-3px)}
  .qopt.ok{background:rgba(123,224,176,.25);border-color:var(--mint)}.qopt.bad{background:rgba(255,123,92,.25);border-color:var(--coral)}
  .sticky{padding:14px;border-radius:6px 16px 8px 14px;color:#2b2a20;display:grid;gap:6px;box-shadow:0 6px 0 rgba(0,0,0,.18);animation:rise .35s backwards;position:relative}
  .sticky h4{margin:0;font:700 1.15rem var(--display)}.sticky p{margin:0;white-space:pre-wrap;overflow-wrap:anywhere}
  .sticky .row{gap:6px}.sticky button{border:0;background:rgba(0,0,0,.12);border-radius:8px;padding:2px 10px;cursor:pointer}
  .swatch{width:30px;height:30px;border-radius:50%;border:2.5px solid transparent;cursor:pointer;padding:0}
  .swatch.on{border-color:var(--chalk)}
  .days{display:flex;gap:6px;flex-wrap:wrap}
  .days button{border:1.5px solid var(--line);background:none;padding:6px 14px;border-radius:12px;cursor:pointer}
  .days button.on{background:var(--chalk);color:#14302a}.days button.today:not(.on){border-color:var(--yellow);color:var(--yellow)}
  .cd{display:flex;align-items:center;gap:12px;padding:12px 14px;border:1.5px solid var(--line);border-radius:16px;background:rgba(255,255,255,.04)}
  .cd .n{font:700 2rem var(--display);min-width:3ch;text-align:center;color:var(--mint)}.cd.soon .n{color:var(--yellow)}.cd.near .n{color:var(--coral)}
  .tt{display:flex;align-items:center;gap:12px;padding:10px 12px;border:1.5px solid var(--line);border-radius:14px;background:rgba(255,255,255,.04)}
  .tt time{font:700 1.1rem var(--display);color:var(--yellow);min-width:6ch}
  .themes{display:grid;grid-template-columns:repeat(auto-fit,minmax(140px,1fr));gap:10px}
  .theme{border:2px solid var(--line);border-radius:16px;padding:10px;cursor:pointer;background:none;display:grid;gap:6px;justify-items:center}
  .theme i{display:block;width:100%;height:46px;border-radius:10px}.theme.on{border-color:var(--yellow)}
  `;
  document.head.appendChild(st);
  const sec = document.createElement('section');
  sec.className = 'panel'; sec.id = 'p-tools'; $('main').appendChild(sec);
  const at = T.student.findIndex(x => x[0] === 'me');
  [T.student, T.teacher].forEach(L => { const i = L.findIndex(x => x[0] === 'me'); L.splice(i < 0 ? L.length : i, 0, ['tools', 'أدواتي']); });

  /* ---------- XP, levels, badges ---------- */
  S.xp = S.xp || { total: 0, c: {}, badges: [] };
  const need = lv => 40 * (lv - 1) * (lv - 1);
  const level = x => Math.floor(Math.sqrt(x / 40)) + 1;
  const BADGES = [
    ['first', 'أول خطوة', 'خلّصت أول مهمة', x => (x.c.tasks || 0) >= 1],
    ['org', 'منظّم', '١٠ مهام خلصت', x => (x.c.tasks || 0) >= 10],
    ['focus', 'مركّز', '٦٠ دقيقة تركيز', x => (x.c.focus || 0) >= 60],
    ['cards', 'حافظ', '٢٠ كارت اتعرفوا', x => (x.c.cards || 0) >= 20],
    ['quiz', 'نجم الاختبار', 'اختبار بدرجة كاملة', x => (x.c.perfect || 0) >= 1],
    ['lvl5', 'مستوى ٥', 'وصلت للمستوى ٥', x => level(x.total) >= 5],
    ['stu', 'مثابر', 'سلّمت واجب', x => (x.c.assign || 0) >= 1],
    ['cert', 'خريج', 'خلّصت كورس', x => (x.c.cert || 0) >= 1]
  ];
  function chip() { const b = $('#xpchip'); if (b) b.textContent = 'مستوى ' + fmt(level(S.xp.total)) + ' · ' + fmt(S.xp.total) + ' نقطة'; }
  window.SABXP = {
    add(n, key, inc) {
      const x = S.xp, before = level(x.total);
      x.total += Math.max(0, Math.round(n || 0));
      if (key) x.c[key] = (x.c[key] || 0) + (inc === undefined ? 1 : inc);
      const after = level(x.total);
      BADGES.forEach(([id, name, , test]) => { if (!x.badges.includes(id) && test(x)) { x.badges.push(id); toast('شارة جديدة: ' + name); } });
      if (after > before) { toast('ارتقيت للمستوى ' + fmt(after) + '!'); burstAt($('#xpchip'), 60); }
      save(); chip();
    },
    html() {
      const x = S.xp, lv = level(x.total), lo = need(lv), hi = need(lv + 1), pct = Math.round((x.total - lo) / (hi - lo) * 100);
      return `<div class="stack"><div class="row between"><h3 style="margin:0">المستوى ${fmt(lv)}</h3><span class="muted">${fmt(x.total)} نقطة · الجاي عند ${fmt(hi)}</span></div><div class="xpbar"><i style="width:${pct}%"></i></div><div class="bgrid">${BADGES.map(([id, name, desc]) => `<div class="badge2 ${x.badges.includes(id) ? 'on' : ''}"><b>${x.badges.includes(id) ? '★' : '☆'}</b><span>${name}</span><small class="muted">${desc}</small></div>`).join('')}</div></div>`;
    }
  };
  const top = $('.top'), cb = document.createElement('button');
  cb.className = 'xpchip'; cb.id = 'xpchip'; cb.dataset.go = 'me'; cb.setAttribute('aria-label', 'مستواك');
  top.insertBefore(cb, $('#acct') || $('.role')); chip();

  /* ---------- themes ---------- */
  const THEMES = [
    ['green', 'سبورة خضراء', '#0f2e28', '#16413a', '#133a34', '#1d5248'],
    ['blue', 'سبورة زرقاء', '#0e2236', '#163350', '#122b44', '#1f4a73'],
    ['plum', 'بنفسجي', '#26112e', '#37193f', '#2f1537', '#5a2a68'],
    ['coal', 'فحمي', '#1a1d21', '#252a30', '#20252a', '#3a424b'],
    ['brown', 'خشبي', '#2b1d14', '#3d2a1d', '#33231a', '#5e4130']
  ];
  function applyTheme() {
    const t = THEMES.find(x => x[0] === S.theme) || THEMES[0], r = document.documentElement.style;
    r.setProperty('--board', t[2]); r.setProperty('--board2', t[3]); r.setProperty('--board3', t[4]); r.setProperty('--glow', t[5]);
  }
  applyTheme();

  /* ---------- tools hub ---------- */
  const TABS = [['quiz', 'اختبار من كروتك'], ['notes', 'دفتري'], ['exams', 'الامتحانات'], ['tt', 'جدول الحصص'], ['theme', 'الشكل']];
  let quiz = null;
  R.tools = () => {
    const k = S.toolTab || 'quiz';
    P('tools').innerHTML = `<div class="stack"><div class="days" role="group" aria-label="الأدوات">${TABS.map(([id, l]) => `<button data-f="tab" data-k="${id}" class="${k === id ? 'on' : ''}">${l}</button>`).join('')}</div><div id="tbody"></div></div>`;
    ({ quiz: rQuiz, notes: rNotes, exams: rExams, tt: rTT, theme: rTheme })[k]();
  };

  /* quiz */
  function startQuiz() {
    const cs = S.cards.slice();
    for (let i = cs.length - 1; i > 0; i--) { const j = Math.random() * (i + 1) | 0;[cs[i], cs[j]] = [cs[j], cs[i]]; }
    const qs = cs.slice(0, 10).map(c => {
      const others = S.cards.filter(o => o.id !== c.id && o.a !== c.a).map(o => o.a);
      for (let i = others.length - 1; i > 0; i--) { const j = Math.random() * (i + 1) | 0;[others[i], others[j]] = [others[j], others[i]]; }
      const opts = [c.a, ...others.slice(0, 3)];
      for (let i = opts.length - 1; i > 0; i--) { const j = Math.random() * (i + 1) | 0;[opts[i], opts[j]] = [opts[j], opts[i]]; }
      return { q: c.q, a: c.a, opts };
    });
    quiz = { qs, i: 0, score: 0, done: false, picked: null };
  }
  function rQuiz() {
    const b = $('#tbody');
    if (S.cards.length < 2) { b.innerHTML = '<div class="card muted">ضيف كارتين على الأقل في "كروت المراجعة" عشان الاختبار يشتغل.</div>'; return; }
    if (!quiz) { b.innerHTML = `<div class="card stack"><h3>اختبار سريع من كروتك</h3><p class="muted" style="margin:0">لحد ١٠ أسئلة اختيار من متعدد مبنية على كروتك. كل إجابة صح بنقطتين.</p><div class="row"><button class="btn" data-f="qstart">ابدأ الاختبار</button></div></div>`; return; }
    if (quiz.done) {
      const pct = Math.round(quiz.score / quiz.qs.length * 100);
      b.innerHTML = `<div class="card stat"><h3>نتيجتك</h3><div class="big">${fmt(quiz.score)} / ${fmt(quiz.qs.length)}</div><p class="muted">${pct >= 80 ? 'ممتاز! كمّل كده.' : pct >= 50 ? 'كويس، راجع الغلطات وجرّب تاني.' : 'مفيش مشكلة، راجع الكروت وارجع.'}</p><button class="btn" data-f="qstart">اختبار جديد</button></div>`;
      return;
    }
    const q = quiz.qs[quiz.i];
    b.innerHTML = `<div class="card"><div class="row between"><span class="muted">سؤال ${fmt(quiz.i + 1)} من ${fmt(quiz.qs.length)}</span><span class="badge">${fmt(quiz.score)} صح</span></div><div class="bar" style="margin:10px 0"><i id="qb" style="width:${quiz.i / quiz.qs.length * 100}%"></i></div><h3 style="font-size:1.5rem">${esc(q.q)}</h3>${q.opts.map((o, i) => `<button class="qopt ${quiz.picked === null ? '' : o === q.a ? 'ok' : quiz.picked === i ? 'bad' : ''}" data-f="qpick" data-i="${i}" ${quiz.picked === null ? '' : 'disabled'}>${esc(o)}</button>`).join('')}${quiz.picked === null ? '' : `<div class="row" style="margin-top:12px"><button class="btn" data-f="qnext">${quiz.i + 1 === quiz.qs.length ? 'شوف النتيجة' : 'السؤال الجاي'}</button></div>`}</div>`;
  }

  /* notes */
  const NC = ['#f4e58a', '#a9e5c8', '#9fd3f5', '#f5b5a3', '#d9c2f0'];
  let noteEdit = null, noteColor = NC[0];
  function rNotes() {
    S.notes = S.notes || [];
    const e = S.notes.find(n => n.id === noteEdit);
    const list = S.notes.slice().sort((a, b) => (b.pin ? 1 : 0) - (a.pin ? 1 : 0) || b.ts - a.ts);
    $('#tbody').innerHTML = `<div class="stack"><form id="f-note" class="card fgrid"><input name="t" required maxlength="60" placeholder="عنوان الملاحظة" value="${esc(e ? e.t : '')}" aria-label="العنوان"><textarea name="b" rows="3" maxlength="1500" placeholder="اكتب هنا..." aria-label="الملاحظة">${esc(e ? e.b : '')}</textarea><div class="row">${NC.map(c => `<button type="button" class="swatch ${c === (e ? e.c : noteColor) ? 'on' : ''}" data-f="ncol" data-c="${c}" style="background:${c}" aria-label="لون"></button>`).join('')}<button class="btn" style="margin-inline-start:auto">${e ? 'احفظ التعديل' : 'ضيف ملاحظة'}</button></div></form>
    <div class="grid">${list.map((n, i) => `<div class="sticky" data-id="${n.id}" style="background:${n.c};animation-delay:${Math.min(i, 8) * 40}ms"><h4>${n.pin ? '● ' : ''}${esc(n.t)}</h4><p>${esc(n.b)}</p><div class="row"><button data-f="npin">${n.pin ? 'شيل التثبيت' : 'ثبّت'}</button><button data-f="nedit">عدّل</button><button data-f="ndel">امسح</button></div></div>`).join('') || '<div class="card muted">دفترك فاضي. اكتب أول ملاحظة.</div>'}</div></div>`;
  }

  /* exams */
  const dstart = () => { const d = new Date(); d.setHours(0, 0, 0, 0); return d.getTime(); };
  function rExams() {
    S.exams = S.exams || [];
    const L = S.exams.map(x => ({ ...x, days: Math.round((new Date(x.date + 'T00:00:00').getTime() - dstart()) / 864e5) })).filter(x => x.days >= -3).sort((a, b) => a.days - b.days);
    $('#tbody').innerHTML = `<div class="stack"><form id="f-exam" class="card row"><input name="name" required maxlength="60" placeholder="اسم الامتحان" style="flex:1;min-width:150px" aria-label="اسم الامتحان"><input name="date" type="date" required aria-label="التاريخ"><button class="btn">ضيف</button></form>${L.map(x => `<div class="cd ${x.days <= 3 ? 'near' : x.days <= 7 ? 'soon' : ''}" data-id="${x.id}"><div class="n">${x.days < 0 ? '✓' : fmt(x.days)}</div><div style="flex:1"><b>${esc(x.name)}</b><br><small class="muted">${x.days < 0 ? 'خلص' : x.days === 0 ? 'النهارده!' : x.days === 1 ? 'بكرة' : 'يوم باقي'} · ${new Date(x.date + 'T00:00:00').toLocaleDateString('ar-EG', { weekday: 'long', day: 'numeric', month: 'long' })}</small></div><button class="x" data-f="xdel" aria-label="امسح">×</button></div>`).join('') || '<div class="card muted">مفيش امتحانات. ضيف أول واحد وهيبدأ العدّاد.</div>'}</div>`;
  }

  /* timetable */
  const DAYS = [['sat', 'السبت'], ['sun', 'الأحد'], ['mon', 'الاتنين'], ['tue', 'التلات'], ['wed', 'الأربع'], ['thu', 'الخميس'], ['fri', 'الجمعة']];
  const todayId = () => ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'][new Date().getDay()];
  let ttDay = todayId();
  function rTT() {
    S.tt = S.tt || {};
    const L = (S.tt[ttDay] || []).slice().sort((a, b) => a.time.localeCompare(b.time));
    $('#tbody').innerHTML = `<div class="stack"><div class="days" role="group" aria-label="اليوم">${DAYS.map(([id, l]) => `<button data-f="tday" data-k="${id}" class="${ttDay === id ? 'on' : ''} ${todayId() === id ? 'today' : ''}">${l}</button>`).join('')}</div><form id="f-tt" class="card row"><input name="time" type="time" required aria-label="الوقت"><input name="subject" required maxlength="40" placeholder="المادة" style="flex:1;min-width:120px" aria-label="المادة"><input name="place" maxlength="30" placeholder="المكان (اختياري)" aria-label="المكان"><button class="btn">ضيف حصة</button></form>${L.map(x => `<div class="tt" data-id="${x.id}"><time>${esc(x.time)}</time><div style="flex:1"><b>${esc(x.subject)}</b>${x.place ? `<br><small class="muted">${esc(x.place)}</small>` : ''}</div><button class="x" data-f="tdel" aria-label="امسح">×</button></div>`).join('') || '<div class="card muted">مفيش حصص في اليوم ده.</div>'}</div>`;
  }

  /* themes */
  function rTheme() {
    $('#tbody').innerHTML = `<div class="card stack"><h3>شكل التطبيق</h3><div class="themes">${THEMES.map(t => `<button class="theme ${(S.theme || 'green') === t[0] ? 'on' : ''}" data-f="theme" data-k="${t[0]}"><i style="background:linear-gradient(160deg,${t[3]},${t[4]});border:2px solid ${t[5]}"></i><span>${t[1]}</span></button>`).join('')}</div></div>`;
  }

  /* ---------- events ---------- */
  document.addEventListener('click', e => {
    const b = e.target.closest('[data-f]'); if (!b) return;
    const d = b.dataset, id = (b.closest('[data-id]') || {}).dataset ? b.closest('[data-id]').dataset.id : null;
    switch (d.f) {
      case 'tab': S.toolTab = d.k; save(); R.tools(); break;
      case 'qstart': startQuiz(); rQuiz(); break;
      case 'qpick': {
        const q = quiz.qs[quiz.i], i = +d.i; quiz.picked = i;
        if (q.opts[i] === q.a) { quiz.score++; burstAt(b, 20); }
        rQuiz(); break;
      }
      case 'qnext': {
        quiz.i++; quiz.picked = null;
        if (quiz.i >= quiz.qs.length) {
          quiz.done = true; window.SABXP.add(quiz.score * 2, 'quizzes', 1);
          if (quiz.score === quiz.qs.length) { window.SABXP.add(10, 'perfect', 1); burstAt(b, 90); }
        }
        rQuiz(); break;
      }
      case 'ncol': noteColor = d.c; { const f = $('#f-note'); const e2 = S.notes.find(n => n.id === noteEdit); if (e2) e2.c = d.c; $$('.swatch', f).forEach(s => s.classList.toggle('on', s.dataset.c === d.c)); } break;
      case 'npin': { const n = S.notes.find(x => x.id === id); n.pin = !n.pin; save(); rNotes(); break; }
      case 'nedit': noteEdit = id; rNotes(); $('#f-note [name=t]').focus(); break;
      case 'ndel': S.notes = S.notes.filter(x => x.id !== id); if (noteEdit === id) noteEdit = null; save(); rNotes(); break;
      case 'xdel': S.exams = S.exams.filter(x => x.id !== id); save(); rExams(); break;
      case 'tday': ttDay = d.k; rTT(); break;
      case 'tdel': S.tt[ttDay] = S.tt[ttDay].filter(x => x.id !== id); save(); rTT(); break;
      case 'theme': S.theme = d.k; save(); applyTheme(); rTheme(); break;
    }
  });
  document.addEventListener('submit', e => {
    const f = e.target;
    if (f.id === 'f-note') {
      e.preventDefault();
      const t = f.elements.t.value.trim(), body = f.elements.b.value.trim(); if (!t) return;
      const ex = S.notes.find(n => n.id === noteEdit);
      if (ex) { ex.t = t; ex.b = body; ex.ts = Date.now(); } else S.notes.push({ id: uid(), t, b: body, c: noteColor, pin: false, ts: Date.now() });
      noteEdit = null; save(); rNotes(); toast('اتحفظت الملاحظة');
    } else if (f.id === 'f-exam') {
      e.preventDefault(); S.exams.push({ id: uid(), name: f.elements.name.value.trim(), date: f.elements.date.value }); save(); rExams(); toast('العدّاد اشتغل');
    } else if (f.id === 'f-tt') {
      e.preventDefault(); (S.tt[ttDay] = S.tt[ttDay] || []).push({ id: uid(), time: f.elements.time.value, subject: f.elements.subject.value.trim(), place: f.elements.place.value.trim() }); save(); rTT();
    }
  });
};
