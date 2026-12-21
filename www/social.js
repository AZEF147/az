/* Sabbora social layer: accounts, courses, library, group chat, live sessions.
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
  async function api(path, opt) {
    opt = opt || {};
    if (!API) throw new Error('السيرفر لسه مش متوصل بالتطبيق');
    let r;
    try {
      r = await fetch(API + '/api' + path, { method: opt.method || 'GET', headers: Object.assign({ 'content-type': 'application/json' }, token() ? { authorization: 'Bearer ' + token() } : {}), body: opt.body ? JSON.stringify(opt.body) : undefined });
    } catch (e) { throw new Error('مفيش اتصال بالإنترنت'); }
    const j = await r.json().catch(() => ({}));
    if (r.status === 401 && token()) { logout(true); }
    if (!r.ok) throw new Error(j.error || 'حصل خطأ');
    return j;
  }
  const money = n => (n ? fmt(n) + ' جنيه' : 'مجاني');
  const when = ts => new Date(ts).toLocaleString('ar-EG', { weekday: 'long', day: 'numeric', month: 'long', hour: 'numeric', minute: '2-digit' });
  const fv = f => Object.fromEntries(new FormData(f));
  const KIND = { book: 'كتاب', note: 'مذكرة', video: 'فيديو' };

  /* ---------- styles and panels ---------- */
  const st = document.createElement('style');
  st.textContent = `
  .acct{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
  .acct .btn{padding:6px 14px}
  .modal{position:fixed;inset:0;z-index:70;background:rgba(5,20,17,.78);display:grid;place-items:center;padding:16px;animation:rise .3s backwards}
  .mbox{position:relative;width:min(560px,100%);max-height:90vh;overflow:auto;background:var(--board2)}
  .mbox.wide{width:min(820px,100%)}
  .mclose{position:absolute;top:8px;inset-inline-end:8px}
  .course{text-align:start;display:grid;gap:6px;cursor:pointer;width:100%;font:inherit;color:inherit}
  .course:hover{border-color:var(--yellow);transform:translateY(-2px)}.course{transition:transform .2s,border-color .2s}
  .badge{display:inline-block;padding:2px 12px;border-radius:99px;font-size:.8rem;background:rgba(244,197,66,.18);color:var(--yellow)}
  .badge.free{background:rgba(123,224,176,.18);color:var(--mint)}
  .badge.warn{background:rgba(255,123,92,.18);color:var(--coral)}
  .lesson{display:flex;align-items:center;gap:10px;padding:10px 12px;border:1.5px solid var(--line);border-radius:14px;background:rgba(255,255,255,.04)}
  .lesson .nm{flex:1}
  .lock{opacity:.55}
  details.card summary{cursor:pointer;font:700 1.15rem var(--display)}
  details.card form{margin-top:12px}
  .fgrid{display:grid;gap:10px}
  .fgrid input,.fgrid textarea,.fgrid select{width:100%}
  .chat{display:flex;flex-direction:column;gap:8px;height:min(52vh,460px);overflow:auto;padding:10px;border:1.5px solid var(--line);border-radius:16px;background:rgba(0,0,0,.18)}
  .msg{max-width:82%;padding:8px 12px;border-radius:14px;background:rgba(255,255,255,.09);overflow-wrap:anywhere;white-space:pre-wrap}
  .msg b{display:block;font-size:.72rem;opacity:.7;font-weight:500}
  .msg.me{align-self:flex-end;background:var(--yellow);color:#14302a}
  .msg time{display:block;font-size:.65rem;opacity:.6}
  .code{font:700 1.4rem var(--display);letter-spacing:.2em;color:var(--yellow)}
  .noteview{white-space:pre-wrap;line-height:1.9}
  .tabs2{display:flex;gap:8px;flex-wrap:wrap}
  .tabs2 button{border:1.5px solid var(--line);background:none;padding:6px 16px;border-radius:99px;cursor:pointer}
  .tabs2 button.on{background:var(--chalk);color:#14302a}
  `;
  document.head.appendChild(st);
  const main = $('main');
  ['courses', 'library', 'groups', 'live'].forEach(id => {
    const s = document.createElement('section');
    s.className = 'panel'; s.id = 'p-' + id; main.appendChild(s);
  });
  [['courses', 'الكورسات'], ['library', 'المكتبة'], ['groups', 'المجموعات والشات'], ['live', 'بث مباشر']].forEach(t => { T.student.push(t); T.teacher.push(t); });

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
    ls.del('sab-token'); ls.del('sab-user'); stopChat(); view.course = null; view.group = null;
    renderAcct(); if (!silent) toast('اتسجل خروجك'); else toast('سجّل دخولك تاني');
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
    return o;
  }
  const closeModal = () => $$('.modal').forEach(m => m.remove());
  function authModal(mode) {
    const reg = mode === 'reg';
    const o = modal(`<h3>${reg ? 'حساب جديد' : 'دخول'}</h3><form id="f-auth" class="fgrid" data-mode="${reg ? 'reg' : 'login'}">
      ${reg ? '<input name="name" placeholder="اسمك" required maxlength="40" autocomplete="name" aria-label="اسمك">' : ''}
      <input name="email" type="email" placeholder="الإيميل" required autocomplete="email" aria-label="الإيميل">
      <input name="password" type="password" placeholder="كلمة السر (٦ حروف على الأقل)" required minlength="6" autocomplete="${reg ? 'new-password' : 'current-password'}" aria-label="كلمة السر">
      ${reg ? '<select name="role" aria-label="أنا"><option value="student">طالب</option><option value="teacher">مدرس</option></select>' : ''}
      <button class="btn">${reg ? 'اعمل الحساب' : 'ادخل'}</button></form>
      <p class="muted" style="margin-bottom:0">${reg ? 'عندك حساب؟' : 'مفيش حساب؟'} <a href="#" data-x="${reg ? 'login' : 'reg'}" style="color:var(--yellow)">${reg ? 'ادخل' : 'اعمل حساب جديد'}</a></p>`);
    const i = $('input', o); if (i) i.focus();
  }

  /* ---------- viewer (video / note) ---------- */
  function ytId(u) {
    const m = String(u).match(/(?:youtu\.be\/|youtube\.com\/(?:watch\?(?:.*&)?v=|embed\/|live\/|shorts\/))([\w-]{6,})/);
    return m ? m[1] : null;
  }
  function openViewer(title, url, body) {
    const id = url && ytId(url);
    let inner = `<h3>${esc(title)}</h3>`;
    if (id) inner += `<iframe src="https://www.youtube.com/embed/${id}?rel=0" title="${esc(title)}" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen style="width:100%;aspect-ratio:16/9;border:0;border-radius:14px;margin-top:10px"></iframe>`;
    if (url && !id) inner += `<p><a class="btn" href="${esc(url)}" target="_blank" rel="noopener">افتح الرابط</a></p>`;
    if (body) inner += `<div class="noteview">${esc(body)}</div>`;
    modal(inner, !!id);
  }

  /* ---------- state ---------- */
  const view = { course: null, group: null, kind: 'all' };
  let libItems = [], chat = { id: 0, last: 0, timer: 0 };
  const stopChat = () => { clearInterval(chat.timer); chat.timer = 0; };
  const active = id => P(id).classList.contains('on');

  /* ---------- courses ---------- */
  R.courses = async () => {
    const root = P('courses');
    if (!token()) { root.innerHTML = gate('الكورسات'); return; }
    if (view.course) return renderCourse(view.course);
    root.innerHTML = '<p class="muted">بحمّل الكورسات...</p>';
    try {
      const { courses } = await api('/courses');
      const u = user();
      const stat = c => c.teacher_id === u.id ? '<span class="badge">كورسك</span>' : c.my_status === 'approved' ? '<span class="badge free">مشترك</span>' : c.my_status === 'pending' ? '<span class="badge">قيد المراجعة</span>' : c.my_status === 'rejected' ? '<span class="badge warn">مرفوض</span>' : '';
      root.innerHTML = `<div class="stack">${u.role === 'teacher' ? `<details class="card"><summary>ضيف كورس جديد</summary><form id="f-course" class="fgrid"><input name="title" placeholder="اسم الكورس" required maxlength="80" aria-label="اسم الكورس"><textarea name="description" rows="3" placeholder="وصف الكورس" maxlength="800" aria-label="وصف الكورس"></textarea><input name="price" type="number" min="0" value="0" aria-label="السعر بالجنيه (صفر يعني مجاني)" placeholder="السعر بالجنيه (٠ = مجاني)"><textarea name="pay_info" rows="2" placeholder="طريقة الدفع للكورس المدفوع: رقم محفظة أو حساب" maxlength="300" aria-label="طريقة الدفع"></textarea><button class="btn">اعمل الكورس</button></form></details>` : ''}
      <div class="grid">${courses.map(c => `<button class="card course" data-x="oc" data-id="${c.id}"><div class="row between"><b style="font:700 1.2rem var(--display)">${esc(c.title)}</b><span class="badge ${c.price ? '' : 'free'}">${money(c.price)}</span></div><span class="muted">${esc(c.teacher)} · ${fmt(c.lessons)} درس</span><span>${esc(c.description).slice(0, 110)}</span>${stat(c)}</button>`).join('') || '<div class="card muted">لسه مفيش كورسات.</div>'}</div></div>`;
    } catch (e) { root.innerHTML = errCard(e); }
  };
  async function renderCourse(id) {
    const root = P('courses');
    root.innerHTML = '<p class="muted">بحمّل الكورس...</p>';
    try {
      const d = await api('/courses/' + id), c = d.course, u = user();
      const lessons = d.lessons.map((l, i) => `<div class="lesson ${l.url ? '' : 'lock'}"><span class="badge">${fmt(i + 1)}</span><span class="nm">${esc(l.title)}</span>${l.url ? `<button class="btn" data-x="play" data-url="${esc(l.url)}" data-t="${esc(l.title)}">شغّل</button>` : '<span class="muted">مقفول</span>'}</div>`).join('') || '<p class="muted">لسه مفيش دروس.</p>';
      const pay = !d.access ? `<div class="card"><h3>اشترك في الكورس</h3><p>السعر <b>${money(c.price)}</b>. حوّل المبلغ على:</p><p class="card" style="background:rgba(0,0,0,.2)">${esc(c.pay_info)}</p>${d.my_status === 'pending' ? '<p><span class="badge">طلبك قيد المراجعة عند المدرس</span></p>' : `${d.my_status === 'rejected' ? '<p><span class="badge warn">الطلب السابق اترفض، ابعت تاني</span></p>' : ''}<form id="f-enroll" class="fgrid" data-id="${c.id}"><input name="note" required maxlength="200" placeholder="رقم عملية التحويل أو اسم صاحب المحفظة" aria-label="بيانات التحويل"><button class="btn">ابعت طلب الاشتراك</button></form>`}</div>` : '';
      const mine = d.mine ? `<div class="card stack"><h3>إدارة الكورس</h3><form id="f-lesson" class="fgrid" data-id="${c.id}"><input name="title" required maxlength="80" placeholder="عنوان الدرس" aria-label="عنوان الدرس"><input name="url" type="url" required placeholder="رابط الفيديو (يوتيوب أو أي رابط)" aria-label="رابط الدرس"><button class="btn">ضيف الدرس</button></form><h3>طلبات الاشتراك (${fmt(d.requests.length)})</h3>${d.requests.map(r => `<div class="lesson"><span class="nm"><b>${esc(r.name)}</b><br><small class="muted">${esc(r.note)}</small></span><button class="btn good" data-x="appr" data-id="${r.id}">اقبل</button><button class="btn warn" data-x="rej" data-id="${r.id}">ارفض</button></div>`).join('') || '<p class="muted">مفيش طلبات جديدة.</p>'}</div>` : '';
      root.innerHTML = `<div class="stack"><div class="row"><button class="btn ghost" data-x="cb">رجوع</button></div><div class="card stack"><div class="row between"><h2>${esc(c.title)}</h2><span class="badge ${c.price ? '' : 'free'}">${money(c.price)}</span></div><p class="muted" style="margin:0">${esc(c.teacher)}</p><p style="margin:0;white-space:pre-wrap">${esc(c.description)}</p></div>${pay}<div class="card stack"><h3>الدروس</h3>${lessons}</div>${mine}</div>`;
    } catch (e) { root.innerHTML = `<div class="row"><button class="btn ghost" data-x="cb">رجوع</button></div>` + errCard(e); }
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
      <details class="card"><summary>ضيف للمكتبة</summary><form id="f-lib" class="fgrid"><select name="kind" aria-label="النوع"><option value="book">كتاب</option><option value="note">مذكرة</option><option value="video">فيديو</option></select><input name="title" required maxlength="100" placeholder="العنوان" aria-label="العنوان"><input name="subject" maxlength="30" placeholder="المادة (اختياري)" aria-label="المادة"><input name="url" type="url" placeholder="الرابط (جوجل درايف، يوتيوب، أي رابط)" aria-label="الرابط"><textarea name="body" rows="4" maxlength="6000" placeholder="أو اكتب المذكرة هنا (للمذكرات بس)" aria-label="نص المذكرة"></textarea><button class="btn">ضيف</button></form></details>
      <div class="grid">${items.map(i => `<div class="card stack"><div class="row between"><span class="badge ${i.kind === 'video' ? '' : 'free'}">${KIND[i.kind]}</span>${i.subject ? `<span class="chip">${esc(i.subject)}</span>` : ''}</div><b style="font:700 1.15rem var(--display)">${esc(i.title)}</b><small class="muted">${esc(i.author)}</small><div class="row"><button class="btn" data-x="lopen" data-id="${i.id}">${i.kind === 'video' ? 'شغّل' : i.kind === 'book' ? 'افتح الكتاب' : 'اقرا'}</button>${i.user_id === u.id ? `<button class="btn ghost" data-x="ldel" data-id="${i.id}">امسح</button>` : ''}</div></div>`).join('') || '<div class="card muted">لسه مفيش حاجة هنا. ضيف أول واحدة.</div>'}</div></div>`;
    } catch (e) { root.innerHTML = errCard(e); }
  };

  /* ---------- groups + chat ---------- */
  R.groups = async () => {
    const root = P('groups');
    stopChat();
    if (!token()) { root.innerHTML = gate('المجموعات والشات'); return; }
    if (view.group) return renderChat(view.group);
    root.innerHTML = '<p class="muted">بحمّل المجموعات...</p>';
    try {
      const { groups } = await api('/groups'), u = user();
      root.innerHTML = `<div class="stack">${u.role === 'teacher' ? '<form id="f-group" class="card row"><input name="name" required maxlength="50" placeholder="اسم المجموعة الجديدة" style="flex:1;min-width:180px" aria-label="اسم المجموعة"><button class="btn">اعمل مجموعة</button></form>' : ''}<form id="f-join" class="card row"><input name="code" required maxlength="12" placeholder="كود الانضمام" style="flex:1;min-width:140px;text-transform:uppercase" aria-label="كود الانضمام"><button class="btn ghost">انضم</button></form>
      <div class="grid">${groups.map(g => `<button class="card course" data-x="og" data-id="${g.id}" data-n="${esc(g.name)}" data-c="${esc(g.code || '')}"><b style="font:700 1.2rem var(--display)">${esc(g.name)}</b><span class="muted">${esc(g.owner_name)} · ${fmt(g.members)} عضو</span>${g.code ? `<span>الكود: <span class="code">${esc(g.code)}</span></span>` : ''}</button>`).join('') || '<div class="card muted">لسه مفيش مجموعات. انضم بكود من مدرسك.</div>'}</div></div>`;
    } catch (e) { root.innerHTML = errCard(e); }
  };
  function renderChat(g) {
    const root = P('groups');
    root.innerHTML = `<div class="stack"><div class="row between"><button class="btn ghost" data-x="gb">رجوع</button><h2>${esc(g.name)}</h2>${g.code ? `<span>الكود <span class="code">${esc(g.code)}</span></span>` : ''}</div><div class="chat" id="chat" aria-live="polite"></div><form id="f-msg" class="row"><input name="text" required maxlength="1000" autocomplete="off" placeholder="اكتب رسالة..." style="flex:1;min-width:0" aria-label="الرسالة"><button class="btn">ابعت</button></form></div>`;
    chat = { id: g.id, last: 0, timer: 0 };
    pull(true);
    chat.timer = setInterval(() => { if (!active('groups') || document.hidden) { if (!active('groups')) stopChat(); return; } pull(false); }, 3000);
  }
  async function pull(first) {
    const box = $('#chat'); if (!box) return;
    const gid = chat.id;
    try {
      const { messages } = await api(`/groups/${gid}/messages?after=${chat.last}`);
      if (gid !== chat.id || !messages.length) { if (first && !messages.length) box.innerHTML = '<p class="muted" style="text-align:center">ابدأ الكلام!</p>'; return; }
      if (first) box.innerHTML = '';
      const near = box.scrollHeight - box.scrollTop - box.clientHeight < 80, me = user().id;
      messages.forEach(m => {
        chat.last = Math.max(chat.last, m.id);
        const d = document.createElement('div');
        d.className = 'msg' + (m.user_id === me ? ' me' : '');
        d.innerHTML = `<b>${esc(m.name)}</b>${esc(m.text)}<time>${new Date(m.created_at).toLocaleTimeString('ar-EG', { hour: 'numeric', minute: '2-digit' })}</time>`;
        box.appendChild(d);
      });
      if (first || near) box.scrollTop = box.scrollHeight;
    } catch (e) { if (first) box.innerHTML = `<p class="muted">${esc(e.message)}</p>`; }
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

  /* ---------- events ---------- */
  const refresh = () => show(S.tab[S.role]);
  const busy = async (fn) => { try { await fn(); } catch (e) { toast(e.message); } };
  document.addEventListener('click', e => {
    const b = e.target.closest('[data-x]'); if (!b) return;
    const d = b.dataset;
    if (b.tagName === 'A') e.preventDefault();
    busy(async () => {
      switch (d.x) {
        case 'auth': case 'login': authModal('login'); break;
        case 'reg': authModal('reg'); break;
        case 'mx': closeModal(); break;
        case 'logout': logout(); break;
        case 'retry': refresh(); break;
        case 'oc': view.course = +d.id; refresh(); break;
        case 'cb': view.course = null; refresh(); break;
        case 'play': openViewer(d.t, d.url); break;
        case 'appr': case 'rej': await api('/courses/enrollments/' + d.id + '/' + (d.x === 'appr' ? 'approve' : 'reject'), { method: 'POST', body: {} }); toast(d.x === 'appr' ? 'اتقبل الطلب' : 'اترفض الطلب'); renderCourse(view.course); break;
        case 'lk': view.kind = d.k; refresh(); break;
        case 'lopen': { const i = libItems.find(x => x.id === +d.id); if (i) openViewer(i.title, i.url, i.body); break; }
        case 'ldel': await api('/library/' + d.id, { method: 'DELETE' }); toast('اتمسح'); refresh(); break;
        case 'og': view.group = { id: +d.id, name: d.n, code: d.c }; refresh(); break;
        case 'gb': view.group = null; refresh(); break;
        case 'ldel2': await api('/live/' + d.id, { method: 'DELETE' }); toast('اتمسح'); refresh(); break;
      }
    });
  });
  document.addEventListener('keydown', e => { if (e.key === 'Escape') closeModal(); });
  document.addEventListener('submit', e => {
    const f = e.target; if (!f.id || !f.id.startsWith('f-')) return;
    e.preventDefault();
    const v = fv(f);
    busy(async () => {
      switch (f.id) {
        case 'f-auth': {
          const r = await api('/' + (f.dataset.mode === 'reg' ? 'register' : 'login'), { method: 'POST', body: v });
          ls.set('sab-token', r.token); ls.set('sab-user', JSON.stringify(r.user));
          S.role = r.user.role; save(); closeModal(); renderAcct(); toast('أهلاً يا ' + r.user.name); boot(); break;
        }
        case 'f-course': await api('/courses', { method: 'POST', body: { ...v, price: +v.price || 0 } }); toast('اتعمل الكورس'); refresh(); break;
        case 'f-lesson': await api('/courses/' + f.dataset.id + '/lessons', { method: 'POST', body: v }); toast('اتضاف الدرس'); renderCourse(view.course); break;
        case 'f-enroll': { const r = await api('/courses/' + f.dataset.id + '/enroll', { method: 'POST', body: v }); toast(r.status === 'approved' ? 'اتفعّل الكورس' : 'اتبعت الطلب للمدرس'); renderCourse(view.course); break; }
        case 'f-lib': await api('/library', { method: 'POST', body: v }); toast('اتضاف للمكتبة'); refresh(); break;
        case 'f-group': { const r = await api('/groups', { method: 'POST', body: v }); toast('كود المجموعة: ' + r.code); refresh(); break; }
        case 'f-join': { const r = await api('/groups/join', { method: 'POST', body: v }); toast('انضميت لمجموعة ' + r.name); refresh(); break; }
        case 'f-msg': { const t = v.text; f.reset(); await api(`/groups/${chat.id}/messages`, { method: 'POST', body: { text: t } }); await pull(false); break; }
        case 'f-live': { const at = new Date(v.starts).getTime(); await api('/live', { method: 'POST', body: { title: v.title, url: v.url, starts_at: at, group_id: v.group_id || null } }); toast('اتجدول البث'); refresh(); break; }
      }
    });
  });

  if (user() && token()) S.role = user().role;
  renderAcct();
};
