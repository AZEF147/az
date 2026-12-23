/* Sabbora social layer: accounts (email + Google), courses with progress and certificate, library,
   groups (chat with images, replies, forwarding; assignments; polls), live sessions, profile, uploads.
   Loaded before the main script; the main script calls window.SABBORA_EXT(api) once. */
window.SABBORA_EXT = function (A) {
  const { S, save, T, R, P, esc, fmt, toast, boot, $, $$ } = A;
  const API = String(window.SABBORA_API || '').replace(/\/$/, '');
  const ls = {
    get(k) { try { return localStorage.getItem(k); } catch (e) { return null; } },
    set(k, v) { try { localStorage.setItem(k, v); } catch (e) {} },
    del(k) { try { localStorage.removeItem(k); } catch (e) {} }
  };
  const token = () => ls.get('sab-token');
  const user = () => { try { return JSON.parse(ls.get('sab-user') || 'null'); } catch (e) { return null; } };
  let cfg = { r2: false, google: '' };
  async function api(path, opt) {
    opt = opt || {};
    if (!API) throw new Error('السيرفر لسه مش متوصل بالتطبيق');
    let r;
    try {
      r = await fetch(API + '/api' + path, { method: opt.method || 'GET', headers: Object.assign({ 'content-type': 'application/json' }, token() ? { authorization: 'Bearer ' + token() } : {}), body: opt.body ? JSON.stringify(opt.body) : undefined });
    } catch (e) { throw new Error('مفيش اتصال بالإنترنت'); }
    const j = await r.json().catch(() => ({}));
    if (r.status === 401 && token() && !/\/(login|register|google)$/.test(path)) { logout(true); }
    if (!r.ok) throw new Error(j.error || 'حصل خطأ');
    return j;
  }
  const money = n => (n ? fmt(n) + ' جنيه' : 'مجاني');
  const when = ts => new Date(ts).toLocaleString('ar-EG', { weekday: 'long', day: 'numeric', month: 'long', hour: 'numeric', minute: '2-digit' });
  const fv = f => Object.fromEntries(new FormData(f));
  const KIND = { book: 'كتاب', note: 'مذكرة', video: 'فيديو' };
  const xp = (n, k, c) => { try { window.SABXP && window.SABXP.add(n, k, c); } catch (e) {} };
  const initial = n => esc((n || '؟').trim().charAt(0));

  /* ---------- files: upload and display ---------- */
  let ft = { t: '', exp: 0 };
  async function ftok() {
    if (ft.t && Date.now() < ft.exp) return ft.t;
    const r = await api('/ftoken');
    ft = { t: r.t, exp: Date.now() + 50 * 60000 };
    return ft.t;
  }
  const furl = key => API + '/api/files/' + key + '?t=' + ft.t;
  async function hydrate(root) {
    const els = $$('[data-fk]', root); if (!els.length) return;
    try { await ftok(); } catch (e) { return; }
    els.forEach(el => { const u = furl(el.dataset.fk); if (el.tagName === 'A') el.href = u; else el.src = u; });
  }
  const pick = accept => new Promise(res => { const i = document.createElement('input'); i.type = 'file'; i.accept = accept || ''; i.onchange = () => res(i.files[0] || null); i.click(); });
  async function toBitmap(file) {
    if (window.createImageBitmap) { try { return await createImageBitmap(file); } catch (e) {} }
    return new Promise((res, rej) => { const im = new Image(); im.onload = () => res(im); im.onerror = () => rej(new Error('الصورة مش مفهومة')); im.src = URL.createObjectURL(file); });
  }
  async function compress(file) {
    const bmp = await toBitmap(file), w0 = bmp.width, h0 = bmp.height;
    let max = 1280, q = 0.82, blob;
    for (let k = 0; k < 6; k++) {
      const sc = Math.min(1, max / Math.max(w0, h0)), c = document.createElement('canvas');
      c.width = Math.max(1, Math.round(w0 * sc)); c.height = Math.max(1, Math.round(h0 * sc));
      const x = c.getContext('2d'); x.fillStyle = '#fff'; x.fillRect(0, 0, c.width, c.height); x.drawImage(bmp, 0, 0, c.width, c.height);
      blob = await new Promise(r => c.toBlob(r, 'image/jpeg', q));
      if (blob && blob.size <= 950000) break;
      max *= 0.8; q = Math.max(0.5, q - 0.07);
    }
    return blob;
  }
  const toB64 = blob => new Promise(r => { const fr = new FileReader(); fr.onload = () => r(String(fr.result).split(',')[1]); fr.readAsDataURL(blob); });
  async function upload(file) {
    let blob = file, name = file.name || 'file', mime = file.type || '';
    if (/^image\//.test(mime) && mime !== 'image/gif') { blob = await compress(file); mime = 'image/jpeg'; name = name.replace(/\.\w+$/, '') + '.jpg'; }
    if (/^(video|audio)\//.test(mime) && !cfg.r2) throw new Error('رفع الفيديو محتاج تفعيل التخزين على السيرفر. حط رابط الفيديو دلوقتي.');
    toast('بنرفع الملف...');
    if (cfg.r2 && (blob.size > 900000 || !/^image\//.test(mime))) {
      let r;
      try { r = await fetch(API + '/api/files?name=' + encodeURIComponent(name), { method: 'POST', headers: { 'content-type': mime, authorization: 'Bearer ' + token() }, body: blob }); } catch (e) { throw new Error('مفيش اتصال بالإنترنت'); }
      const j = await r.json().catch(() => ({}));
      if (!r.ok) throw new Error(j.error || 'فشل الرفع');
      return j;
    }
    if (blob.size > 1300000) throw new Error('الملف كبير. الحد دلوقتي حوالي ١٫٣ ميجا.');
    return api('/files', { method: 'POST', body: { name, mime, data: await toB64(blob) } });
  }
  const chipFile = f => (f ? `<span class="badge free">${esc(f.name)}</span>` : '');

  /* ---------- styles and panels ---------- */
  const st = document.createElement('style');
  st.textContent = `
  .acct{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
  .acct .btn{padding:6px 14px}
  .modal{position:fixed;inset:0;z-index:70;background:rgba(5,20,17,.78);display:grid;place-items:center;padding:16px;animation:rise .3s backwards}
  .mbox{position:relative;width:min(560px,100%);max-height:90vh;overflow:auto;background:var(--board2)}
  .mbox.wide{width:min(820px,100%)}
  .mclose{position:absolute;top:8px;inset-inline-end:8px}
  .course{text-align:start;display:grid;gap:6px;cursor:pointer;width:100%;font:inherit;color:inherit;transition:transform .2s,border-color .2s}
  .course:hover{border-color:var(--yellow);transform:translateY(-2px)}
  .badge{display:inline-block;padding:2px 12px;border-radius:99px;font-size:.8rem;background:rgba(244,197,66,.18);color:var(--yellow)}
  .badge.free{background:rgba(123,224,176,.18);color:var(--mint)}
  .badge.warn{background:rgba(255,123,92,.18);color:var(--coral)}
  .lesson{display:flex;align-items:center;gap:10px;padding:10px 12px;border:1.5px solid var(--line);border-radius:14px;background:rgba(255,255,255,.04)}
  .lesson .nm{flex:1}.lock{opacity:.55}
  .ldone{width:30px;height:30px;border:2px solid var(--chalk);border-radius:9px 5px 10px 6px;background:none;cursor:pointer;color:var(--mint);font-size:1.1rem;line-height:1}
  .lesson.done .nm{color:var(--dim);text-decoration:line-through;text-decoration-color:var(--coral)}
  details.card summary{cursor:pointer;font:700 1.15rem var(--display)}
  details.card form{margin-top:12px}
  .fgrid{display:grid;gap:10px}
  .fgrid input,.fgrid textarea,.fgrid select{width:100%}
  .chat{display:flex;flex-direction:column;gap:8px;height:min(52vh,460px);overflow:auto;padding:10px;border:1.5px solid var(--line);border-radius:16px;background:rgba(0,0,0,.18)}
  .msg{max-width:84%;padding:8px 12px;border-radius:14px;background:rgba(255,255,255,.09);overflow-wrap:anywhere;white-space:pre-wrap;display:grid;gap:4px;transition:box-shadow .3s}
  .msg>b{font-size:.72rem;opacity:.75;font-weight:500}
  .msg.me{align-self:flex-end;background:var(--yellow);color:#14302a}
  .msg.flash{box-shadow:0 0 0 3px var(--sky)}
  .msg time{font-size:.65rem;opacity:.6}
  .msg .fwd{font-size:.72rem;opacity:.7;font-style:italic}
  .quote{border-inline-start:3px solid var(--sky);padding:2px 8px;background:rgba(0,0,0,.14);border-radius:6px;font-size:.8rem;cursor:pointer}
  .quote b{display:block;font-size:.7rem;opacity:.8}
  .mimg{max-width:100%;max-height:260px;border-radius:10px;cursor:zoom-in;background:rgba(0,0,0,.2);min-height:40px}
  .macts{display:flex;gap:6px}.macts button{border:0;background:rgba(0,0,0,.15);color:inherit;border-radius:8px;padding:1px 10px;cursor:pointer;font-size:.72rem}
  .rbar{display:flex;align-items:center;gap:8px;padding:6px 12px;border-inline-start:3px solid var(--yellow);background:rgba(255,255,255,.07);border-radius:8px;font-size:.85rem}
  .rbar span{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
  .code{font:700 1.4rem var(--display);letter-spacing:.2em;color:var(--yellow)}
  .noteview{white-space:pre-wrap;line-height:1.9}
  .tabs2{display:flex;gap:8px;flex-wrap:wrap}
  .tabs2 button{border:1.5px solid var(--line);background:none;padding:6px 16px;border-radius:99px;cursor:pointer}
  .tabs2 button.on{background:var(--chalk);color:#14302a}
  .avatar{width:96px;height:96px;border-radius:50%;object-fit:cover;border:3px solid var(--yellow);background:var(--board);display:grid;place-items:center;font:700 2.6rem var(--display);color:var(--yellow)}
  .popt{display:grid;gap:4px;width:100%;text-align:start;padding:10px 12px;border:1.5px solid var(--line);border-radius:12px;background:rgba(255,255,255,.04);cursor:pointer;margin-top:8px;color:inherit;font:inherit}
  .popt.on{border-color:var(--yellow)}
  .gsep{display:flex;align-items:center;gap:10px;color:var(--dim);font-size:.85rem}.gsep:before,.gsep:after{content:"";flex:1;border-top:1.5px dashed var(--line)}
  `;
  document.head.appendChild(st);
  const main = $('main');
  ['courses', 'library', 'groups', 'live', 'me'].forEach(id => {
    const s = document.createElement('section');
    s.className = 'panel'; s.id = 'p-' + id; main.appendChild(s);
  });
  [['courses', 'الكورسات'], ['library', 'المكتبة'], ['groups', 'المجموعات والشات'], ['live', 'بث مباشر'], ['me', 'حسابي']].forEach(t => { T.student.push(t); T.teacher.push(t); });

  /* ---------- account ---------- */
  const acct = document.createElement('div');
  acct.className = 'acct'; acct.id = 'acct';
  $('.top').insertBefore(acct, $('.role'));
  function renderAcct() {
    const u = user(), logged = !!(u && token());
    acct.innerHTML = logged ? `<span class="muted">${esc(u.name)} · ${u.role === 'teacher' ? 'مدرس' : 'طالب'}</span><button class="btn ghost" data-x="logout">خروج</button>` : `<button class="btn ghost" data-x="auth">دخول / حساب جديد</button>`;
    $('.role').style.display = logged ? 'none' : '';
  }
  function logout(silent) {
    ls.del('sab-token'); ls.del('sab-user'); ft = { t: '', exp: 0 }; stopChat(); view.course = null; view.group = null;
    renderAcct(); toast(silent ? 'سجّل دخولك تاني' : 'اتسجل خروجك');
    show(S.tab[S.role]);
  }
  const show = tab => A.show(tab);
  const gate = what => `<div class="card stack"><h3>سجّل دخولك الأول</h3><p class="muted" style="margin:0">${what} محتاجة حساب عشان تتزامن بينك وبين المدرسين والطلاب التانيين.</p><div class="row"><button class="btn" data-x="auth">دخول / حساب جديد</button></div></div>`;
  const errCard = e => `<div class="card"><h3>حصلت مشكلة</h3><p class="muted">${esc(e.message)}</p><button class="btn ghost" data-x="retry">جرّب تاني</button></div>`;
  function modal(html, wide) {
    closeModal();
    const o = document.createElement('div');
    o.className = 'modal';
    o.innerHTML = `<div class="card mbox${wide ? ' wide' : ''}" role="dialog" aria-modal="true"><button class="x mclose" data-x="mx" aria-label="اقفل">×</button>${html}</div>`;
    document.body.appendChild(o);
    hydrate(o);
    return o;
  }
  const closeModal = () => $$('.modal').forEach(m => m.remove());
  function loginDone(r) {
    ls.set('sab-token', r.token); ls.set('sab-user', JSON.stringify(r.user)); ft = { t: '', exp: 0 };
    S.role = r.user.role; save(); closeModal(); renderAcct(); toast('أهلاً يا ' + r.user.name); boot();
  }
  async function googleLogin(cred) {
    const sel = $('#g-role');
    loginDone(await api('/google', { method: 'POST', body: { credential: cred, role: sel ? sel.value : 'student', teacher_code: ($('#g-code') || {}).value } }));
  }
  let gisLoaded = null;
  function loadGis() {
    if (window.google && window.google.accounts) return Promise.resolve();
    return gisLoaded || (gisLoaded = new Promise((res, rej) => { const s = document.createElement('script'); s.src = 'https://accounts.google.com/gsi/client'; s.async = true; s.onload = res; s.onerror = () => rej(new Error('مش قادر أحمّل جوجل')); document.head.appendChild(s); }));
  }
  const nativeGoogle = () => window.Capacitor && window.Capacitor.isNativePlatform && window.Capacitor.isNativePlatform() && window.Capacitor.Plugins && window.Capacitor.Plugins.GoogleAuth;
  function authModal(mode) {
    const reg = mode === 'reg';
    const o = modal(`<h3>${reg ? 'حساب جديد' : 'دخول'}</h3><form id="f-auth" class="fgrid" data-mode="${reg ? 'reg' : 'login'}">
      ${reg ? '<input name="name" placeholder="اسمك" required maxlength="40" autocomplete="name" aria-label="اسمك">' : ''}
      <input name="email" type="email" placeholder="الإيميل" required autocomplete="email" aria-label="الإيميل">
      <input name="password" type="password" placeholder="كلمة السر (٦ حروف على الأقل)" required minlength="6" autocomplete="${reg ? 'new-password' : 'current-password'}" aria-label="كلمة السر">
      ${reg ? '<select name="role" aria-label="أنا"><option value="student">طالب</option><option value="teacher">مدرس</option></select>' : ''}
      ${reg && cfg.teacher_code ? '<input name="teacher_code" data-tcode placeholder="كود المدرس" maxlength="40" autocomplete="off" aria-label="كود المدرس" hidden>' : ''}
      <button class="btn">${reg ? 'اعمل الحساب' : 'ادخل'}</button></form>
      <div class="gsep" style="margin:14px 0">أو</div>
      <div id="gbox" class="fgrid"><label class="muted">لو حسابك جديد سجّل كـ <select id="g-role" aria-label="النوع"><option value="student">طالب</option><option value="teacher">مدرس</option></select></label>
      ${cfg.google && cfg.teacher_code ? '<input id="g-code" data-gcode placeholder="كود المدرس" maxlength="40" autocomplete="off" aria-label="كود المدرس لجوجل" hidden>' : ''}
      ${cfg.google ? (nativeGoogle() ? '<button class="btn ghost" data-x="gnative">الدخول بجوجل</button>' : '<div id="gbtn" style="min-height:44px"></div>') : '<p class="muted" style="margin:0">الدخول بجوجل لسه مش متفعّل على السيرفر.</p>'}</div>
      <p class="muted" style="margin-bottom:0">${reg ? 'عندك حساب؟' : 'مفيش حساب؟'} <a href="#" data-x="${reg ? 'login' : 'reg'}" style="color:var(--yellow)">${reg ? 'ادخل' : 'اعمل حساب جديد'}</a></p>`);
    const i = $('input', o); if (i) i.focus();
    if (cfg.google && !nativeGoogle()) {
      loadGis().then(() => {
        window.google.accounts.id.initialize({ client_id: cfg.google, callback: r => busy(() => googleLogin(r.credential)) });
        const b = $('#gbtn'); if (b) window.google.accounts.id.renderButton(b, { theme: 'filled_black', size: 'large', text: 'continue_with', locale: 'ar', width: 280 });
      }).catch(() => { const b = $('#gbtn'); if (b) b.textContent = 'مش قادر أحمّل زر جوجل. اتأكد من النت.'; });
    }
  }

  document.addEventListener('change', e => {
    const n = e.target.matches('#f-auth [name=role]') ? '[data-tcode]' : e.target.id === 'g-role' ? '[data-gcode]' : '';
    const i = n && $(n); if (i) i.hidden = e.target.value !== 'teacher';
  });

  /* ---------- viewer ---------- */
  function ytId(u) {
    const m = String(u).match(/(?:youtu\.be\/|youtube\.com\/(?:watch\?(?:.*&)?v=|embed\/|live\/|shorts\/))([\w-]{6,})/);
    return m ? m[1] : null;
  }
  function openViewer(title, o) {
    o = o || {};
    const id = o.url && ytId(o.url), f = o.file;
    let inner = `<h3>${esc(title)}</h3>`;
    if (id) inner += `<iframe src="https://www.youtube.com/embed/${id}?rel=0" title="${esc(title)}" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen style="width:100%;aspect-ratio:16/9;border:0;border-radius:14px;margin-top:10px"></iframe>`;
    if (o.url && !id) inner += `<p><a class="btn" href="${esc(o.url)}" target="_blank" rel="noopener">افتح الرابط</a></p>`;
    if (f) {
      if (/^image\//.test(f.mime)) inner += `<img data-fk="${f.key}" alt="${esc(f.name)}" style="width:100%;border-radius:12px;margin-top:10px">`;
      else if (/^video\//.test(f.mime)) inner += `<video data-fk="${f.key}" controls playsinline style="width:100%;border-radius:12px;margin-top:10px"></video>`;
      else if (/^audio\//.test(f.mime)) inner += `<audio data-fk="${f.key}" controls style="width:100%;margin-top:10px"></audio>`;
      else inner += `<p><a class="btn" data-fk="${f.key}" target="_blank" rel="noopener">افتح ${esc(f.name)}</a></p>`;
    }
    if (o.body) inner += `<div class="noteview">${esc(o.body)}</div>`;
    modal(inner, !!(id || (f && /^(video|image)\//.test(f.mime))));
  }

  /* ---------- state ---------- */
  const view = { course: null, group: null, gtab: 'chat', kind: 'all', lessonFile: null, libFile: null, subFile: null };
  let libItems = [], chat = { id: 0, last: 0, timer: 0, msgs: new Map(), reply: null, pend: null }, workCache = [];
  const stopChat = () => { clearInterval(chat.timer); chat.timer = 0; };
  const active = id => P(id).classList.contains('on');
  const html = (root, h) => { root.innerHTML = h; hydrate(root); };

  /* ---------- courses ---------- */
  R.courses = async () => {
    const root = P('courses');
    if (!token()) { root.innerHTML = gate('الكورسات'); return; }
    if (view.course) return renderCourse(view.course);
    root.innerHTML = '<p class="muted">بحمّل الكورسات...</p>';
    try {
      const { courses } = await api('/courses');
      const u = user();
      const stat = c => c.teacher_id === u.id ? '<span class="badge">كورسك</span>' : c.my_status === 'approved' ? `<span class="badge free">مشترك${c.lessons ? ' · ' + fmt(Math.round(c.done / c.lessons * 100)) + '٪' : ''}</span>` : c.my_status === 'pending' ? '<span class="badge">قيد المراجعة</span>' : c.my_status === 'rejected' ? '<span class="badge warn">مرفوض</span>' : '';
      root.innerHTML = `<div class="stack">${u.role === 'teacher' ? `<details class="card"><summary>ضيف كورس جديد</summary><form id="f-course" class="fgrid"><input name="title" placeholder="اسم الكورس" required maxlength="80" aria-label="اسم الكورس"><textarea name="description" rows="3" placeholder="وصف الكورس" maxlength="800" aria-label="وصف الكورس"></textarea><input name="price" type="number" min="0" value="0" aria-label="السعر بالجنيه (صفر يعني مجاني)" placeholder="السعر بالجنيه (٠ = مجاني)"><textarea name="pay_info" rows="2" placeholder="طريقة الدفع للكورس المدفوع: رقم محفظة أو حساب" maxlength="300" aria-label="طريقة الدفع"></textarea><button class="btn">اعمل الكورس</button></form></details>` : ''}
      <div class="grid">${courses.map(c => `<button class="card course" data-x="oc" data-id="${c.id}"><div class="row between"><b style="font:700 1.2rem var(--display)">${esc(c.title)}</b><span class="badge ${c.price ? '' : 'free'}">${money(c.price)}</span></div><span class="muted">${esc(c.teacher)} · ${fmt(c.lessons)} درس</span><span>${esc(c.description).slice(0, 110)}</span>${stat(c)}</button>`).join('') || '<div class="card muted">لسه مفيش كورسات.</div>'}</div></div>`;
    } catch (e) { root.innerHTML = errCard(e); }
  };
  let lastCourse = null;
  async function renderCourse(id) {
    const root = P('courses');
    root.innerHTML = '<p class="muted">بحمّل الكورس...</p>';
    try {
      const d = await api('/courses/' + id), c = d.course; lastCourse = d;
      const done = new Set(d.done), total = d.lessons.length, nd = d.lessons.filter(l => done.has(l.id)).length;
      const lessons = d.lessons.map((l, i) => {
        const has = l.url || l.file;
        return `<div class="lesson ${has ? '' : 'lock'} ${done.has(l.id) ? 'done' : ''}" data-id="${l.id}"><span class="badge">${fmt(i + 1)}</span><span class="nm">${esc(l.title)}</span>${has ? `<button class="btn" data-x="play" data-i="${i}">${l.file && !/^(video|audio)\//.test(l.file.mime) ? 'افتح' : 'شغّل'}</button>${d.mine ? '<button class="btn ghost" data-x="lsdel">مسح</button>' : ''}${d.mine ? '' : `<button class="ldone" data-x="ld" aria-pressed="${done.has(l.id)}" aria-label="علّم الدرس كمخلّص">${done.has(l.id) ? '✓' : ''}</button>`}` : '<span class="muted">مقفول</span>'}</div>`;
      }).join('') || '<p class="muted">لسه مفيش دروس.</p>';
      const prog = d.access && !d.mine && total ? `<div class="stack"><div class="row between"><span>تقدمك: ${fmt(nd)} من ${fmt(total)}</span><span class="badge ${nd === total ? 'free' : ''}">${fmt(Math.round(nd / total * 100))}٪</span></div><div class="bar"><i style="width:${nd / total * 100}%"></i></div>${nd === total ? '<div class="row"><button class="btn" data-x="cert">شهادة إتمام الكورس</button></div>' : ''}</div>` : '';
      const pay = !d.access ? `<div class="card"><h3>اشترك في الكورس</h3><p>السعر <b>${money(c.price)}</b>. حوّل المبلغ على:</p><p class="card" style="background:rgba(0,0,0,.2)">${esc(c.pay_info)}</p>${d.my_status === 'pending' ? '<p><span class="badge">طلبك قيد المراجعة عند المدرس</span></p>' : `${d.my_status === 'rejected' ? '<p><span class="badge warn">الطلب السابق اترفض، ابعت تاني</span></p>' : ''}<form id="f-enroll" class="fgrid" data-id="${c.id}"><input name="note" required maxlength="200" placeholder="رقم عملية التحويل أو اسم صاحب المحفظة" aria-label="بيانات التحويل"><button class="btn">ابعت طلب الاشتراك</button></form>`}</div>` : '';
      const mine = d.mine ? `<div class="card stack"><h3>إدارة الكورس</h3><form id="f-lesson" class="fgrid" data-id="${c.id}"><input name="title" required maxlength="80" placeholder="عنوان الدرس" aria-label="عنوان الدرس"><input name="url" type="url" placeholder="رابط الفيديو (يوتيوب أو أي رابط)" aria-label="رابط الدرس"><div class="row"><button type="button" class="btn ghost" data-x="lfile">ارفع ملف للدرس</button><span id="lf-chip">${chipFile(view.lessonFile)}</span></div><button class="btn">ضيف الدرس</button></form><h3>طلبات الاشتراك (${fmt(d.requests.length)})</h3>${d.requests.map(r => `<div class="lesson"><span class="nm"><b>${esc(r.name)}</b><br><small class="muted">${esc(r.note)}</small></span><button class="btn good" data-x="appr" data-id="${r.id}">اقبل</button><button class="btn warn" data-x="rej" data-id="${r.id}">ارفض</button></div>`).join('') || '<p class="muted">مفيش طلبات جديدة.</p>'}</div>` : '';
      root.innerHTML = `<div class="stack"><div class="row"><button class="btn ghost" data-x="cb">رجوع</button></div><div class="card stack"><div class="row between"><h2>${esc(c.title)}</h2><span class="badge ${c.price ? '' : 'free'}">${money(c.price)}</span></div><p class="muted" style="margin:0">${esc(c.teacher)}</p><p style="margin:0;white-space:pre-wrap">${esc(c.description)}</p>${prog}</div>${pay}<div class="card stack"><h3>الدروس</h3>${lessons}</div>${mine}</div>`;
    } catch (e) { root.innerHTML = `<div class="row"><button class="btn ghost" data-x="cb">رجوع</button></div>` + errCard(e); }
  }
  function certificate(course, name) {
    const c = document.createElement('canvas'); c.width = 1400; c.height = 990;
    const x = c.getContext('2d'), dir = 'rtl';
    x.direction = dir; x.textAlign = 'center';
    const g = x.createLinearGradient(0, 0, 1400, 990); g.addColorStop(0, '#0f2e28'); g.addColorStop(1, '#16413a');
    x.fillStyle = g; x.fillRect(0, 0, 1400, 990);
    x.strokeStyle = '#f4c542'; x.lineWidth = 10; x.strokeRect(40, 40, 1320, 910);
    x.lineWidth = 2; x.strokeRect(62, 62, 1276, 866);
    x.fillStyle = '#f4c542'; x.font = '700 84px "Reem Kufi", "Segoe UI", Tahoma, sans-serif'; x.fillText('شهادة إتمام', 700, 220);
    x.fillStyle = '#f5f2e8'; x.font = '500 40px "IBM Plex Sans Arabic", "Segoe UI", Tahoma, sans-serif'; x.fillText('تشهد منصة سبورة بأن', 700, 340);
    x.fillStyle = '#f4c542'; x.font = '700 78px "Reem Kufi", "Segoe UI", Tahoma, sans-serif'; x.fillText(name, 700, 460);
    x.fillStyle = '#f5f2e8'; x.font = '500 40px "IBM Plex Sans Arabic", "Segoe UI", Tahoma, sans-serif'; x.fillText('أتمّ بنجاح كورس', 700, 570);
    x.fillStyle = '#7be0b0'; x.font = '700 62px "Reem Kufi", "Segoe UI", Tahoma, sans-serif'; x.fillText(course, 700, 670);
    x.fillStyle = '#b4c7be'; x.font = '400 32px "IBM Plex Sans Arabic", "Segoe UI", Tahoma, sans-serif';
    x.fillText(new Date().toLocaleDateString('ar-EG', { day: 'numeric', month: 'long', year: 'numeric' }), 700, 780);
    x.fillStyle = '#f4c542'; x.font = '700 40px "Reem Kufi", sans-serif'; x.fillText('AZ Future Studio', 700, 880);
    return c.toDataURL('image/png');
  }

  /* ---------- library ---------- */
  R.library = async () => {
    const root = P('library');
    if (!token()) { root.innerHTML = gate('المكتبة'); return; }
    root.innerHTML = '<p class="muted">بحمّل المكتبة...</p>';
    try {
      const { items } = await api('/library' + (view.kind !== 'all' ? '?kind=' + view.kind : ''));
      libItems = items; const u = user();
      const tabs = [['all', 'الكل'], ['book', 'كتب'], ['note', 'مذكرات'], ['video', 'فيديوهات']];
      root.innerHTML = `<div class="stack"><div class="tabs2" role="group" aria-label="النوع">${tabs.map(([k, l]) => `<button data-x="lk" data-k="${k}" class="${view.kind === k ? 'on' : ''}">${l}</button>`).join('')}</div>
      <details class="card"><summary>ضيف للمكتبة</summary><form id="f-lib" class="fgrid"><select name="kind" aria-label="النوع"><option value="book">كتاب</option><option value="note">مذكرة</option><option value="video">فيديو</option></select><input name="title" required maxlength="100" placeholder="العنوان" aria-label="العنوان"><input name="subject" maxlength="30" placeholder="المادة (اختياري)" aria-label="المادة"><input name="url" type="url" placeholder="الرابط (جوجل درايف، يوتيوب، أي رابط)" aria-label="الرابط"><div class="row"><button type="button" class="btn ghost" data-x="libfile">ارفع ملف أو صورة</button><span id="lib-chip">${chipFile(view.libFile)}</span></div><textarea name="body" rows="4" maxlength="6000" placeholder="أو اكتب المذكرة هنا (للمذكرات بس)" aria-label="نص المذكرة"></textarea><button class="btn">ضيف</button></form></details>
      <div class="grid">${items.map(i => `<div class="card stack"><div class="row between"><span class="badge ${i.kind === 'video' ? '' : 'free'}">${KIND[i.kind]}</span>${i.subject ? `<span class="chip">${esc(i.subject)}</span>` : ''}</div><b style="font:700 1.15rem var(--display)">${esc(i.title)}</b><small class="muted">${esc(i.author)}${i.file ? ' · ' + esc(i.file.name) : ''}</small><div class="row"><button class="btn" data-x="lopen" data-id="${i.id}">${i.kind === 'video' ? 'شغّل' : i.kind === 'book' ? 'افتح الكتاب' : 'اقرا'}</button>${i.user_id === u.id ? `<button class="btn ghost" data-x="ldel" data-id="${i.id}">امسح</button>` : ''}</div></div>`).join('') || '<div class="card muted">لسه مفيش حاجة هنا. ضيف أول واحدة.</div>'}</div></div>`;
    } catch (e) { root.innerHTML = errCard(e); }
  };

  /* ---------- groups: list, chat, assignments, polls ---------- */
  R.groups = async () => {
    const root = P('groups');
    stopChat();
    if (!token()) { root.innerHTML = gate('المجموعات والشات'); return; }
    if (view.group) return renderGroup();
    root.innerHTML = '<p class="muted">بحمّل المجموعات...</p>';
    try {
      const { groups } = await api('/groups'), u = user();
      root.innerHTML = `<div class="stack">${u.role === 'teacher' ? '<form id="f-group" class="card row"><input name="name" required maxlength="50" placeholder="اسم المجموعة الجديدة" style="flex:1;min-width:180px" aria-label="اسم المجموعة"><button class="btn">اعمل مجموعة</button></form>' : ''}<form id="f-join" class="card row"><input name="code" required maxlength="12" placeholder="كود الانضمام" style="flex:1;min-width:140px;text-transform:uppercase" aria-label="كود الانضمام"><button class="btn ghost">انضم</button></form>
      <div class="grid">${groups.map(g => `<button class="card course" data-x="og" data-id="${g.id}" data-n="${esc(g.name)}" data-c="${esc(g.code || '')}" data-o="${g.code ? 1 : ''}"><b style="font:700 1.2rem var(--display)">${esc(g.name)}</b><span class="muted">${esc(g.owner_name)} · ${fmt(g.members)} عضو</span>${g.code ? `<span>الكود: <span class="code">${esc(g.code)}</span></span>` : ''}</button>`).join('') || '<div class="card muted">لسه مفيش مجموعات. انضم بكود من مدرسك.</div>'}</div></div>`;
    } catch (e) { root.innerHTML = errCard(e); }
  };
  function renderGroup() {
    const g = view.group, root = P('groups');
    const tabs = [['chat', 'الشات'], ['work', 'الواجبات'], ['polls', 'الاستطلاعات']];
    root.innerHTML = `<div class="stack"><div class="row between"><button class="btn ghost" data-x="gb">رجوع</button><h2>${esc(g.name)}</h2>${g.owner ? '<button class="btn ghost" data-x="members">الأعضاء</button>' : ''}${g.code ? `<span>الكود <span class="code">${esc(g.code)}</span></span>` : ''}</div><div class="tabs2" role="group" aria-label="القسم">${tabs.map(([k, l]) => `<button data-x="gt" data-k="${k}" class="${view.gtab === k ? 'on' : ''}">${l}</button>`).join('')}</div><div id="gbody"></div></div>`;
    ({ chat: renderChat, work: renderWork, polls: renderPolls })[view.gtab]();
  }
  function renderChat() {
    const g = view.group;
    $('#gbody').innerHTML = `<div class="stack"><div class="chat" id="chat" aria-live="polite"></div><div id="rbar" class="rbar" hidden></div><form id="f-msg" class="row"><button type="button" class="btn ghost" data-x="attach" aria-label="ارفع صورة">صورة</button><input name="text" maxlength="1000" autocomplete="off" placeholder="اكتب رسالة..." style="flex:1;min-width:0" aria-label="الرسالة"><button class="btn">ابعت</button></form></div>`;
    chat = { id: g.id, last: 0, timer: 0, msgs: new Map(), reply: null, pend: null };
    pull(true);
    chat.timer = setInterval(() => { if (!active('groups') || view.gtab !== 'chat') { stopChat(); return; } if (!document.hidden) pull(false); }, 3000);
  }
  function composerBar() {
    const b = $('#rbar'); if (!b) return;
    const parts = [];
    if (chat.reply) parts.push(`<div class="rbar"><span>رد على <b>${esc(chat.reply.name)}</b>: ${esc(chat.reply.text || 'صورة')}</span><button class="x" data-x="rcancel" aria-label="الغي الرد">×</button></div>`);
    if (chat.pend) parts.push(`<div class="rbar"><span>صورة جاهزة للإرسال: ${esc(chat.pend.name)}</span><button class="x" data-x="pcancel" aria-label="شيل الصورة">×</button></div>`);
    b.hidden = !parts.length; b.innerHTML = parts.join('');
  }
  function msgHtml(m, me) {
    return `<div class="msg ${m.user_id === me ? 'me' : ''}" data-mid="${m.id}"><b>${esc(m.name)}</b>${m.fwd_from ? `<small class="fwd">محوّلة من ${esc(m.fwd_from)}</small>` : ''}${m.reply ? `<div class="quote" data-x="jump" data-id="${m.reply.id}"><b>${esc(m.reply.name)}</b>${esc(m.reply.text)}</div>` : ''}${m.file ? `<img class="mimg" data-fk="${m.file.key}" data-x="zoom" data-n="${esc(m.file.name)}" alt="صورة">` : ''}${m.text ? `<span>${esc(m.text)}</span>` : ''}<time>${new Date(m.created_at).toLocaleTimeString('ar-EG', { hour: 'numeric', minute: '2-digit' })}</time><span class="macts"><button data-x="rp" data-id="${m.id}">رد</button><button data-x="fw" data-id="${m.id}">تحويل</button>${m.user_id === me || (view.group && view.group.owner) ? `<button data-x="mdel" data-id="${m.id}">مسح</button>` : ''}</span></div>`;
  }
  function dropMsg(id) {
    const el = $(`#chat [data-mid="${id}"]`); if (el) el.remove();
    chat.msgs.delete(id);
    document.querySelectorAll(`#chat .quote[data-id="${id}"]`).forEach(q => { q.lastChild.textContent = 'رسالة محذوفة'; });
  }
  // asks for a second tap before destructive actions
  const sure = b => { if (b.dataset.sure) return true; const t = b.textContent; b.dataset.sure = '1'; b.textContent = 'متأكد؟'; setTimeout(() => { delete b.dataset.sure; b.textContent = t; }, 3000); return false; };
  async function pull(first) {
    const box = $('#chat'); if (!box) return;
    const gid = chat.id;
    try {
      const { messages, gone = [] } = await api(`/groups/${gid}/messages?after=${chat.last}`);
      if (gid !== chat.id || !$('#chat')) return;
      gone.forEach(dropMsg);
      if (!messages.length) { if (first) box.innerHTML = '<p class="muted" style="text-align:center">ابدأ الكلام!</p>'; return; }
      if (first) box.innerHTML = '';
      const near = box.scrollHeight - box.scrollTop - box.clientHeight < 80, me = user().id;
      messages.forEach(m => { chat.last = Math.max(chat.last, m.id); chat.msgs.set(m.id, m); box.insertAdjacentHTML('beforeend', msgHtml(m, me)); });
      hydrate(box);
      if (first || near) { box.scrollTop = box.scrollHeight; setTimeout(() => { box.scrollTop = box.scrollHeight; }, 400); }
    } catch (e) { if (first) box.innerHTML = `<p class="muted">${esc(e.message)}</p>`; }
  }
  async function renderWork() {
    const g = view.group, body = $('#gbody');
    body.innerHTML = '<p class="muted">بحمّل الواجبات...</p>';
    try {
      const { owner, assignments } = await api(`/groups/${g.id}/assignments`);
      workCache = assignments;
      body.innerHTML = `<div class="stack">${owner ? `<details class="card"><summary>واجب جديد</summary><form id="f-asg" class="fgrid"><input name="title" required maxlength="80" placeholder="عنوان الواجب" aria-label="عنوان الواجب"><textarea name="description" rows="3" maxlength="800" placeholder="التفاصيل" aria-label="التفاصيل"></textarea><label class="muted">آخر ميعاد <input name="due" type="datetime-local" required aria-label="آخر ميعاد"></label><button class="btn">ابعت الواجب للمجموعة</button></form></details>` : ''}
      ${assignments.map(a => { const late = a.due_at < Date.now(); return `<div class="card stack" data-id="${a.id}"><div class="row between"><b style="font:700 1.2rem var(--display)">${esc(a.title)}</b><span class="badge ${late ? 'warn' : ''}">${late ? 'خلص ميعاده' : 'لحد ' + when(a.due_at)}</span></div><p style="margin:0;white-space:pre-wrap">${esc(a.description)}</p>${owner ? `<div class="row"><span class="muted">سلّم ${fmt(a.submitted)}</span><button class="btn" data-x="subs">شوف التسليمات</button></div>` : `${a.my_text !== null || a.my_file ? `<div class="row"><span class="badge free">اتسلّم</span>${a.my_grade !== null ? `<span class="badge">الدرجة ${fmt(a.my_grade)} / ١٠٠</span>${a.my_feedback ? `<span class="muted">${esc(a.my_feedback)}</span>` : ''}` : '<span class="muted">مستني التصحيح</span>'}</div>` : ''}<div class="row"><button class="btn ${a.my_text !== null ? 'ghost' : ''}" data-x="submit">${a.my_text !== null ? 'عدّل التسليم' : 'سلّم الواجب'}</button></div>`}</div>`; }).join('') || '<div class="card muted">مفيش واجبات لسه.</div>'}</div>`;
    } catch (e) { body.innerHTML = errCard(e); }
  }
  async function renderPolls() {
    const g = view.group, body = $('#gbody');
    body.innerHTML = '<p class="muted">بحمّل الاستطلاعات...</p>';
    try {
      const { polls } = await api(`/groups/${g.id}/polls`);
      body.innerHTML = `<div class="stack">${g.owner ? `<details class="card"><summary>استطلاع جديد</summary><form id="f-poll" class="fgrid"><input name="question" required maxlength="120" placeholder="السؤال" aria-label="السؤال"><textarea name="options" rows="4" required placeholder="كل خيار في سطر (٢ لـ ٦ خيارات)" aria-label="الخيارات"></textarea><button class="btn">انشر الاستطلاع</button></form></details>` : ''}
      ${polls.map(p => { const tot = p.counts.reduce((a, b) => a + b, 0); return `<div class="card" data-id="${p.id}"><h3>${esc(p.question)}</h3>${p.options.map((o, i) => `<button class="popt ${p.my === i ? 'on' : ''}" data-x="vote" data-i="${i}"><span class="row between"><span>${esc(o)}</span><b>${fmt(p.counts[i])}</b></span><span class="bar"><i style="width:${tot ? p.counts[i] / tot * 100 : 0}%"></i></span></button>`).join('')}<small class="muted">${fmt(tot)} صوت</small></div>`; }).join('') || '<div class="card muted">مفيش استطلاعات لسه.</div>'}</div>`;
      $$('#gbody .bar i').forEach(i => { const w = i.style.width; i.style.width = '0'; void i.offsetWidth; i.style.width = w; });
    } catch (e) { body.innerHTML = errCard(e); }
  }

  /* ---------- live ---------- */
  R.live = async () => {
    const root = P('live');
    if (!token()) { root.innerHTML = gate('البث المباشر'); return; }
    root.innerHTML = '<p class="muted">بحمّل مواعيد البث...</p>';
    try {
      const { sessions } = await api('/live'), u = user();
      let groups = [];
      if (u.role === 'teacher') groups = (await api('/groups')).groups.filter(g => g.code);
      const now = Date.now();
      root.innerHTML = `<div class="stack">${u.role === 'teacher' ? `<details class="card"><summary>جدول بث جديد</summary><form id="f-live" class="fgrid"><input name="title" required maxlength="80" placeholder="عنوان الحصة" aria-label="عنوان الحصة"><input name="url" type="url" required placeholder="رابط البث (يوتيوب لايف، زووم، ميت...)" aria-label="رابط البث"><input name="starts" type="datetime-local" required aria-label="ميعاد البث"><select name="group_id" aria-label="لمين"><option value="">لكل الطلاب</option>${groups.map(g => `<option value="${g.id}">مجموعة ${esc(g.name)} بس</option>`).join('')}</select><button class="btn">جدول البث</button></form></details>` : ''}
      <div class="grid">${sessions.map(s => { const live = s.starts_at <= now + 10 * 60000; return `<div class="card stack"><div class="row between"><b style="font:700 1.2rem var(--display)">${esc(s.title)}</b><span class="badge ${live ? 'warn' : ''}">${live ? 'دلوقتي' : 'قريب'}</span></div><span class="muted">${esc(s.teacher)}${s.group_name ? ' · ' + esc(s.group_name) : ''}</span><span>${when(s.starts_at)}</span><div class="row"><a class="btn" href="${esc(s.url)}" target="_blank" rel="noopener">ادخل البث</a>${s.user_id === u.id ? `<button class="btn ghost" data-x="ldel2" data-id="${s.id}">امسح</button>` : ''}</div></div>`; }).join('') || '<div class="card muted">مفيش بث متجدول دلوقتي.</div>'}</div></div>`;
    } catch (e) { root.innerHTML = errCard(e); }
  };

  /* ---------- profile ---------- */
  R.me = () => {
    const u = user(), logged = !!(u && token()), root = P('me');
    html(root, `<div class="stack">${logged ? `<div class="card row" style="gap:18px">${u.avatar_key ? `<img class="avatar" data-fk="${u.avatar_key}" alt="صورتك">` : `<div class="avatar">${initial(u.name)}</div>`}<div class="stack" style="flex:1;min-width:200px"><form id="f-profile" class="row"><input name="name" value="${esc(u.name)}" required maxlength="40" aria-label="اسمك" style="flex:1;min-width:120px"><button class="btn ghost">احفظ الاسم</button></form><span class="muted">${esc(u.email)} · ${u.role === 'teacher' ? 'مدرس' : 'طالب'}</span><div class="row"><button class="btn" data-x="avatar">غيّر الصورة</button><button class="btn ghost" data-x="logout">خروج</button></div></div></div><details class="card"><summary>تغيير كلمة السر</summary><form id="f-pass" class="fgrid"><input name="old" type="password" required placeholder="كلمة السر الحالية" autocomplete="current-password" aria-label="كلمة السر الحالية"><input name="password" type="password" required minlength="6" placeholder="كلمة السر الجديدة" autocomplete="new-password" aria-label="كلمة السر الجديدة"><button class="btn">غيّر</button></form></details>` : gate('صورتك الشخصية ومزامنة حسابك')}<div class="card">${window.SABXP ? window.SABXP.html() : ''}</div></div>`);
  };

  /* ---------- events ---------- */
  const refresh = () => show(S.tab[S.role]);
  const busy = async fn => { try { await fn(); } catch (e) { toast(e.message); } };
  const sendMsg = async (body) => { await api(`/groups/${chat.id}/messages`, { method: 'POST', body }); await pull(false); };
  document.addEventListener('click', e => {
    const b = e.target.closest('[data-x]'); if (!b) return;
    const d = b.dataset;
    if (b.tagName === 'A' && !b.target) e.preventDefault();
    busy(async () => {
      switch (d.x) {
        case 'auth': case 'login': authModal('login'); break;
        case 'reg': authModal('reg'); break;
        case 'gnative': {
          const GA = window.Capacitor.Plugins.GoogleAuth;
          try { await GA.initialize({ clientId: cfg.google, scopes: ['profile', 'email'], grantOfflineAccess: false }); } catch (x) {}
          const r = await GA.signIn(); await googleLogin(r.authentication.idToken); break;
        }
        case 'mx': closeModal(); break;
        case 'mdel': if (!sure(b)) break; await api(`/groups/${chat.id}/messages/${d.id}`, { method: 'DELETE' }); dropMsg(+d.id); toast('اتمسحت'); break;
        case 'lsdel': { if (!sure(b)) break; await api(`/courses/${view.course}/lessons/${b.closest('[data-id]').dataset.id}`, { method: 'DELETE' }); toast('اتمسح الدرس'); renderCourse(view.course); break; }
        case 'members': {
          const { members } = await api(`/groups/${view.group.id}/members`);
          modal(`<h3>أعضاء المجموعة (${fmt(members.length)})</h3><div class="stack">${members.map(x => `<div class="card row between"><b>${esc(x.name)}</b>${x.role === 'student' ? `<button class="btn ghost" data-x="preset" data-id="${x.id}">كلمة سر جديدة</button>` : '<span class="badge">مدرس</span>'}</div>`).join('') || '<p class="muted">لسه محدش انضم.</p>'}</div><div id="newpw"></div>`, true); break;
        }
        case 'preset': {
          if (!sure(b)) break;
          const name = b.parentElement.querySelector('b').textContent;
          const r = await api(`/groups/${view.group.id}/members/${d.id}/reset`, { method: 'POST', body: {} });
          $('#newpw').innerHTML = `<div class="card stack" style="margin-top:10px"><span>كلمة السر الجديدة لـ <b>${esc(name)}</b>:</span><span class="code" dir="ltr">${esc(r.password)}</span><span class="muted">ابعتهاله بشكل خاص، وخليه يغيّرها من «حسابي».</span></div>`;
          $('#newpw').scrollIntoView({ block: 'nearest' }); break;
        }
        case 'logout': logout(); break;
        case 'retry': refresh(); break;
        case 'oc': view.course = +d.id; view.lessonFile = null; refresh(); break;
        case 'cb': view.course = null; refresh(); break;
        case 'play': { const l = lastCourse.lessons[+d.i]; openViewer(l.title, { url: l.url, file: l.file }); break; }
        case 'ld': {
          const li = b.closest('[data-id]'), on = !li.classList.contains('done');
          await api(`/courses/${view.course}/lessons/${li.dataset.id}/done`, { method: 'POST', body: { done: on } });
          if (on) xp(15, 'lessons', 1);
          renderCourse(view.course); break;
        }
        case 'cert': {
          const u = user(), img = certificate(lastCourse.course.title, u.name);
          S.certs = S.certs || [];
          if (!S.certs.includes(view.course)) { S.certs.push(view.course); save(); xp(100, 'cert', 1); A.burstAt(b, 90); }
          modal(`<h3>مبروك!</h3><img src="${img}" alt="شهادة إتمام ${esc(lastCourse.course.title)}" style="width:100%;border-radius:12px"><p class="muted">اضغط مطولًا على الصورة عشان تحفظها.</p>`, true); break;
        }
        case 'lfile': { const f = await pick('video/*,application/pdf,image/*,.doc,.docx,.ppt,.pptx,.txt'); if (!f) break; view.lessonFile = await upload(f); $('#lf-chip').innerHTML = chipFile(view.lessonFile); toast('اترفع الملف'); break; }
        case 'libfile': { const f = await pick('video/*,application/pdf,image/*,.doc,.docx,.ppt,.pptx,.txt'); if (!f) break; view.libFile = await upload(f); $('#lib-chip').innerHTML = chipFile(view.libFile); toast('اترفع الملف'); break; }
        case 'appr': case 'rej': await api('/courses/enrollments/' + d.id + '/' + (d.x === 'appr' ? 'approve' : 'reject'), { method: 'POST', body: {} }); toast(d.x === 'appr' ? 'اتقبل الطلب' : 'اترفض الطلب'); renderCourse(view.course); break;
        case 'lk': view.kind = d.k; refresh(); break;
        case 'lopen': { const i = libItems.find(x => x.id === +d.id); if (i) openViewer(i.title, { url: i.url, file: i.file, body: i.body }); break; }
        case 'ldel': await api('/library/' + d.id, { method: 'DELETE' }); toast('اتمسح'); refresh(); break;
        case 'og': view.group = { id: +d.id, name: d.n, code: d.c, owner: !!d.o }; view.gtab = 'chat'; refresh(); break;
        case 'gb': view.group = null; stopChat(); refresh(); break;
        case 'gt': view.gtab = d.k; stopChat(); renderGroup(); break;
        case 'attach': {
          const f = await pick('image/*'); if (!f) break;
          if (!/^image\//.test(f.type)) throw new Error('الشات بيقبل صور بس');
          chat.pend = await upload(f); composerBar(); break;
        }
        case 'pcancel': chat.pend = null; composerBar(); break;
        case 'rcancel': chat.reply = null; composerBar(); break;
        case 'rp': { const m = chat.msgs.get(+d.id); chat.reply = { id: m.id, name: m.name, text: m.text.slice(0, 60) }; composerBar(); $('#f-msg [name=text]').focus(); break; }
        case 'jump': { const el = $(`#chat [data-mid="${d.id}"]`); if (el) { el.scrollIntoView({ block: 'center', behavior: 'smooth' }); el.classList.add('flash'); setTimeout(() => el.classList.remove('flash'), 1400); } else toast('الرسالة دي أقدم من اللي ظاهر'); break; }
        case 'zoom': openViewer(d.n || 'صورة', { file: { key: d.fk || b.dataset.fk, mime: 'image/jpeg', name: d.n || 'صورة' } }); break;
        case 'fw': {
          const { groups } = await api('/groups');
          modal(`<h3>حوّل الرسالة لـ</h3><div class="stack" data-src="${d.id}">${groups.map(g => `<button class="popt" data-x="fwto" data-id="${g.id}" data-n="${esc(g.name)}">${esc(g.name)}</button>`).join('') || '<p class="muted">مفيش مجموعات.</p>'}</div>`); break;
        }
        case 'fwto': {
          const src = +b.parentElement.dataset.src;
          await api(`/groups/${d.id}/messages`, { method: 'POST', body: { forward_of: src } });
          closeModal(); toast('اتحوّلت لمجموعة ' + d.n); if (+d.id === chat.id) await pull(false); break;
        }
        case 'subs': {
          const id = b.closest('[data-id]').dataset.id, { submissions } = await api(`/assignments/${id}/submissions`);
          modal(`<h3>التسليمات (${fmt(submissions.length)})</h3><div class="stack">${submissions.map(s => `<form class="card fgrid" data-fm="grade" data-id="${s.id}"><div class="row between"><b>${esc(s.name)}</b>${s.late ? '<span class="badge warn">متأخر</span>' : ''}</div><p style="margin:0;white-space:pre-wrap">${esc(s.text)}</p>${s.file ? `<a class="btn ghost" data-fk="${s.file.key}" target="_blank" rel="noopener">افتح ${esc(s.file.name)}</a>` : ''}<div class="row"><input name="grade" type="number" min="0" max="100" required value="${s.grade === null ? '' : s.grade}" placeholder="الدرجة" aria-label="الدرجة"><input name="feedback" maxlength="300" value="${esc(s.feedback)}" placeholder="تعليق" style="flex:1;min-width:100px" aria-label="تعليق"><button class="btn">احفظ</button></div></form>`).join('') || '<p class="muted">لسه محدش سلّم.</p>'}</div>`, true); break;
        }
        case 'submit': { view.subFile = null; const a = workCache.find(x => x.id === +b.closest('[data-id]').dataset.id);
          modal(`<h3>${esc(a.title)}</h3><form id="f-submit" class="fgrid" data-id="${a.id}"><textarea name="text" rows="5" maxlength="2000" placeholder="اكتب إجابتك" aria-label="إجابتك">${esc(a.my_text || '')}</textarea><div class="row"><button type="button" class="btn ghost" data-x="subfile">ارفع صورة أو ملف</button><span id="sub-chip"></span></div><button class="btn">سلّم</button></form>`); break; }
        case 'subfile': { const f = await pick('image/*,application/pdf,.doc,.docx,.txt'); if (!f) break; view.subFile = await upload(f); $('#sub-chip').innerHTML = chipFile(view.subFile); break; }
        case 'vote': { const id = b.closest('[data-id]').dataset.id; await api(`/polls/${id}/vote`, { method: 'POST', body: { choice: +d.i } }); renderPolls(); break; }
        case 'ldel2': await api('/live/' + d.id, { method: 'DELETE' }); toast('اتمسح'); refresh(); break;
        case 'avatar': { const f = await pick('image/*'); if (!f) break; const up = await upload(f); const r = await api('/me', { method: 'POST', body: { avatar_key: up.key } }); ls.set('sab-user', JSON.stringify(Object.assign(user(), r.user))); toast('اتغيّرت الصورة'); R.me(); break; }
      }
    });
  });
  document.addEventListener('keydown', e => { if (e.key === 'Escape') closeModal(); });
  document.addEventListener('submit', e => {
    const f = e.target; if (!(f.id && f.id.startsWith('f-')) && f.dataset.fm !== 'grade') return;
    e.preventDefault();
    const v = fv(f);
    busy(async () => {
      if (f.dataset.fm === 'grade') { await api(`/submissions/${f.dataset.id}/grade`, { method: 'POST', body: { grade: v.grade, feedback: v.feedback } }); toast('اتحفظت الدرجة'); return; }
      switch (f.id) {
        case 'f-auth': loginDone(await api('/' + (f.dataset.mode === 'reg' ? 'register' : 'login'), { method: 'POST', body: v })); break;
        case 'f-course': await api('/courses', { method: 'POST', body: { ...v, price: +v.price || 0 } }); toast('اتعمل الكورس'); refresh(); break;
        case 'f-lesson': await api('/courses/' + f.dataset.id + '/lessons', { method: 'POST', body: { title: v.title, url: v.url, file_key: view.lessonFile ? view.lessonFile.key : '' } }); view.lessonFile = null; toast('اتضاف الدرس'); renderCourse(view.course); break;
        case 'f-enroll': { const r = await api('/courses/' + f.dataset.id + '/enroll', { method: 'POST', body: v }); toast(r.status === 'approved' ? 'اتفعّل الكورس' : 'اتبعت الطلب للمدرس'); renderCourse(view.course); break; }
        case 'f-lib': await api('/library', { method: 'POST', body: { ...v, file_key: view.libFile ? view.libFile.key : '' } }); view.libFile = null; toast('اتضاف للمكتبة'); refresh(); break;
        case 'f-group': { const r = await api('/groups', { method: 'POST', body: v }); toast('كود المجموعة: ' + r.code); refresh(); break; }
        case 'f-join': { const r = await api('/groups/join', { method: 'POST', body: v }); toast('انضميت لمجموعة ' + r.name); refresh(); break; }
        case 'f-msg': {
          const text = (v.text || '').trim();
          if (!text && !chat.pend) return;
          const body = { text, file_key: chat.pend ? chat.pend.key : undefined, reply_to: chat.reply ? chat.reply.id : undefined };
          f.reset(); chat.pend = null; chat.reply = null; composerBar();
          await sendMsg(body); break;
        }
        case 'f-asg': await api(`/groups/${view.group.id}/assignments`, { method: 'POST', body: { title: v.title, description: v.description, due_at: new Date(v.due).getTime() } }); toast('اتبعت الواجب'); renderWork(); break;
        case 'f-submit': { const r = await api(`/assignments/${f.dataset.id}/submit`, { method: 'POST', body: { text: v.text, file_key: view.subFile ? view.subFile.key : '' } }); closeModal(); toast(r.late ? 'اتسلّم (متأخر)' : 'اتسلّم الواجب'); if (!r.late) xp(20, 'assign', 1); else xp(8, 'assign', 1); renderWork(); break; }
        case 'f-poll': await api(`/groups/${view.group.id}/polls`, { method: 'POST', body: { question: v.question, options: v.options.split('\n') } }); toast('اتنشر الاستطلاع'); renderPolls(); break;
        case 'f-live': { const at = new Date(v.starts).getTime(); await api('/live', { method: 'POST', body: { title: v.title, url: v.url, starts_at: at, group_id: v.group_id || null } }); toast('اتجدول البث'); refresh(); break; }
        case 'f-pass': { const r = await api('/password', { method: 'POST', body: v }); ls.set('sab-token', r.token); ft = { t: '', exp: 0 }; f.reset(); toast('اتغيّرت كلمة السر'); break; }
        case 'f-profile': { const r = await api('/me', { method: 'POST', body: { name: v.name } }); ls.set('sab-user', JSON.stringify(Object.assign(user(), r.user))); renderAcct(); toast('اتحفظ الاسم'); break; }
      }
    });
  });

  if (user() && token()) S.role = user().role;
  renderAcct();
  if (API) fetch(API + '/api/config').then(r => r.json()).then(c => { cfg = c; }).catch(() => {});
};
