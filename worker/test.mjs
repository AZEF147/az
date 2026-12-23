// Local end-to-end test: runs the Worker against an in-memory SQLite shaped like D1.
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import worker from './src/index.js';

const db = new DatabaseSync(':memory:');
db.exec(readFileSync(new URL('./schema.sql', import.meta.url), 'utf8'));
const D1 = {
  prepare(sql) {
    let args = [];
    const st = db.prepare(sql);
    const o = {
      bind(...a) { args = a; return o; },
      async first() { return st.get(...args) ?? null; },
      async all() { return { results: st.all(...args) }; },
      async run() { const r = st.run(...args); return { meta: { last_row_id: Number(r.lastInsertRowid), changes: r.changes } }; }
    };
    return o;
  }
};
const env = { DB: D1, SECRET: 'test-secret' };
const call = async (method, path, body, token) => {
  const r = await worker.fetch(new Request('https://x.test' + path, { method, headers: { 'content-type': 'application/json', ...(token ? { authorization: 'Bearer ' + token } : {}) }, body: body ? JSON.stringify(body) : undefined }), env);
  return { s: r.status, j: await r.json() };
};
const ok = async (...a) => { const r = await call(...a); assert.equal(r.s, 200, JSON.stringify(r.j)); return r.j; };

const t = await ok('POST', '/api/register', { name: 'أ. وليد', email: 'T@x.com', password: 'secret1', role: 'teacher' });
const s = await ok('POST', '/api/register', { name: 'منة', email: 's@x.com', password: 'secret2', role: 'student' });
assert.equal((await call('POST', '/api/register', { name: 'x', email: 't@x.com', password: 'secret1' })).s, 409);
assert.equal((await call('POST', '/api/login', { email: 's@x.com', password: 'wrong' })).s, 401);
const login = await ok('POST', '/api/login', { email: 's@x.com', password: 'secret2' });
assert.ok(login.token);
assert.equal((await call('GET', '/api/me')).s, 401);
assert.equal((await call('GET', '/api/me', null, 'bad.token')).s, 401);
assert.equal((await ok('GET', '/api/me', null, s.token)).user.name, 'منة');

// groups + chat
assert.equal((await call('POST', '/api/groups', { name: 'g' }, s.token)).s, 403);
const g = await ok('POST', '/api/groups', { name: 'تانية ثانوي', }, t.token);
assert.equal(g.code.length, 6);
assert.equal((await call('GET', `/api/groups/${g.id}/messages`, null, s.token)).s, 403);
assert.equal((await call('POST', '/api/groups/join', { code: 'NOPE00' }, s.token)).s, 404);
await ok('POST', '/api/groups/join', { code: g.code.toLowerCase() }, s.token);
const gl = await ok('GET', '/api/groups', null, s.token);
assert.equal(gl.groups[0].members, 2); assert.equal(gl.groups[0].code, undefined);
assert.equal((await ok('GET', '/api/groups', null, t.token)).groups[0].code, g.code);
const m1 = await ok('POST', `/api/groups/${g.id}/messages`, { text: 'أهلا بالجميع' }, t.token);
await ok('POST', `/api/groups/${g.id}/messages`, { text: 'أهلا يا مستر' }, s.token);
let ms = (await ok('GET', `/api/groups/${g.id}/messages`, null, s.token)).messages;
assert.deepEqual(ms.map(x => x.text), ['أهلا بالجميع', 'أهلا يا مستر']);
ms = (await ok('GET', `/api/groups/${g.id}/messages?after=${m1.id}`, null, s.token)).messages;
assert.equal(ms.length, 1); assert.equal(ms[0].name, 'منة');

// courses: free + paid + approval flow
assert.equal((await call('POST', '/api/courses', { title: 'x' }, s.token)).s, 403);
assert.equal((await call('POST', '/api/courses', { title: 'مدفوع', price: 200 }, t.token)).s, 400);
const free = await ok('POST', '/api/courses', { title: 'مجاني', description: 'd' }, t.token);
const paid = await ok('POST', '/api/courses', { title: 'مدفوع', price: 250, pay_info: 'فودافون كاش 010xxxxxxxx' }, t.token);
await ok('POST', `/api/courses/${free.id}/lessons`, { title: 'درس ١', url: 'https://youtu.be/abc' }, t.token);
await ok('POST', `/api/courses/${paid.id}/lessons`, { title: 'درس مدفوع', url: 'https://youtu.be/secret' }, t.token);
assert.equal((await call('POST', `/api/courses/${paid.id}/lessons`, { title: 'x', url: 'https://a.b' }, s.token)).s, 403);
assert.equal((await call('POST', `/api/courses/${paid.id}/lessons`, { title: 'x', url: 'javascript:alert(1)' }, t.token)).s, 400);
let d = await ok('GET', `/api/courses/${free.id}`, null, s.token);
assert.equal(d.access, true); assert.equal(d.lessons[0].url, 'https://youtu.be/abc');
d = await ok('GET', `/api/courses/${paid.id}`, null, s.token);
assert.equal(d.access, false); assert.equal(d.lessons[0].url, undefined); assert.ok(d.course.pay_info);
assert.equal((await call('POST', `/api/courses/${paid.id}/enroll`, {}, s.token)).s, 400);
assert.equal((await ok('POST', `/api/courses/${paid.id}/enroll`, { note: 'تحويل من منة' }, s.token)).status, 'pending');
d = await ok('GET', `/api/courses/${paid.id}`, null, t.token);
assert.equal(d.requests.length, 1);
assert.equal((await call('POST', `/api/courses/enrollments/${d.requests[0].id}/approve`, {}, s.token)).s, 404);
await ok('POST', `/api/courses/enrollments/${d.requests[0].id}/approve`, {}, t.token);
d = await ok('GET', `/api/courses/${paid.id}`, null, s.token);
assert.equal(d.access, true); assert.equal(d.lessons[0].url, 'https://youtu.be/secret');
assert.equal((await ok('POST', `/api/courses/${free.id}/enroll`, {}, s.token)).status, 'approved');
const cl = (await ok('GET', '/api/courses', null, s.token)).courses;
assert.equal(cl.length, 2); assert.equal(cl.find(c => c.id === paid.id).my_status, 'approved');

// library
const n = await ok('POST', '/api/library', { kind: 'note', title: 'ملخص', body: 'نص المذكرة' }, s.token);
await ok('POST', '/api/library', { kind: 'book', title: 'كتاب', url: 'https://example.com/b.pdf', subject: 'علوم' }, t.token);
assert.equal((await call('POST', '/api/library', { kind: 'video', title: 'v' }, t.token)).s, 400);
assert.equal((await ok('GET', '/api/library?kind=book', null, s.token)).items.length, 1);
assert.equal((await ok('GET', '/api/library', null, s.token)).items.length, 2);
assert.equal((await call('DELETE', `/api/library/${n.id}`, null, t.token)).s, 404);
await ok('DELETE', `/api/library/${n.id}`, null, s.token);

// live
const soon = Date.now() + 3600e3;
assert.equal((await call('POST', '/api/live', { title: 'x', url: 'https://a.b/c', starts_at: soon }, s.token)).s, 403);
await ok('POST', '/api/live', { title: 'بث عام', url: 'https://youtube.com/live/x', starts_at: soon }, t.token);
await ok('POST', '/api/live', { title: 'بث المجموعة', url: 'https://zoom.us/j/1', starts_at: soon + 1, group_id: g.id }, t.token);
const outsider = await ok('POST', '/api/register', { name: 'برا', email: 'o@x.com', password: 'secret3' });
assert.equal((await ok('GET', '/api/live', null, outsider.token)).sessions.length, 1);
assert.equal((await ok('GET', '/api/live', null, s.token)).sessions.length, 2);

// ---------- v2: config, files, chat images/replies/forward ----------
assert.deepEqual(await ok('GET', '/api/config'), { r2: false, google: '', teacher_code: false });
const png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';
const img = await ok('POST', '/api/files', { name: 'a.png', mime: 'image/png', data: png }, s.token);
assert.equal(img.storage, 'd1');
const dat = await ok('GET', `/api/files/${img.key}/data`, null, s.token);
assert.equal(dat.data, png); assert.equal(dat.mime, 'image/png');
assert.equal((await call('GET', `/api/files/${img.key}/data`)).s, 401);
assert.equal((await call('GET', `/api/files/${img.key}/data?t=${s.token}`)).s, 401); // long-lived token not accepted in the URL
const ft = (await ok('GET', '/api/ftoken', null, s.token)).t;
const rawImg = await worker.fetch(new Request(`https://x.test/api/files/${img.key}?t=${ft}`), env);
assert.equal(rawImg.status, 200); assert.equal(rawImg.headers.get('content-type'), 'image/png');
assert.equal(Buffer.from(await rawImg.arrayBuffer()).toString('base64'), png);
assert.equal((await call('GET', `/api/me?t=${ft}`)).s, 200); // short token also identifies the user
assert.equal((await call('POST', '/api/files', { name: 'v.mp4', mime: 'video/mp4', data: png }, s.token)).s, 400);
assert.equal((await call('POST', '/api/files', { name: 'x.exe', mime: 'application/x-msdownload', data: png }, s.token)).s, 400);
assert.equal((await call('POST', '/api/files', { name: 'a.png', mime: 'image/png', data: 'not base64!!' }, s.token)).s, 400);
assert.equal((await call('POST', '/api/files', { name: 'big.png', mime: 'image/png', data: 'A'.repeat(1900000) }, s.token)).s, 400);
const pdf = await ok('POST', '/api/files', { name: 'مذكرة.pdf', mime: 'application/pdf', data: png }, t.token);
const rawNoR2 = await worker.fetch(new Request('https://x.test/api/files?name=v.mp4', { method: 'POST', headers: { 'content-type': 'video/mp4', 'content-length': '5', authorization: 'Bearer ' + t.token }, body: 'hello' }), env);
assert.equal(rawNoR2.status, 501);

// R2-enabled env: video upload and direct download
const store = new Map();
const env2 = { ...env, FILES: { async put(k, body) { store.set(k, Buffer.from(await new Response(body).arrayBuffer())); }, async get(k) { const b = store.get(k); return b ? { body: b, range: undefined } : null; } } };
const rawOk = await worker.fetch(new Request('https://x.test/api/files?name=%D9%81%D9%8A%D8%AF%D9%8A%D9%88.mp4', { method: 'POST', headers: { 'content-type': 'video/mp4', 'content-length': '5', authorization: 'Bearer ' + t.token }, body: 'hello' }), env2);
assert.equal(rawOk.status, 200);
const vid = await rawOk.json(); assert.equal(vid.storage, 'r2');
const dl = await worker.fetch(new Request(`https://x.test/api/files/${vid.key}?t=${ft}`), env2);
assert.equal(dl.status, 200); assert.equal(await dl.text(), 'hello'); assert.equal(dl.headers.get('content-type'), 'video/mp4');
assert.equal((await (await worker.fetch(new Request('https://x.test/api/config'), env2)).json()).r2, true);
assert.equal((await worker.fetch(new Request('https://x.test/api/files?name=a.exe', { method: 'POST', headers: { 'content-type': 'application/x-msdownload', 'content-length': '5', authorization: 'Bearer ' + t.token }, body: 'hello' }), env2)).status, 400);

// chat: image message, reply, forward
const sImg = await ok('POST', '/api/files', { name: 'p.png', mime: 'image/png', data: png }, s.token);
const im = await ok('POST', `/api/groups/${g.id}/messages`, { file_key: sImg.key }, s.token);
assert.equal((await call('POST', `/api/groups/${g.id}/messages`, { file_key: pdf.key }, t.token)).s, 400);
assert.equal((await call('POST', `/api/groups/${g.id}/messages`, { file_key: sImg.key }, t.token)).s, 400);
const rp = await ok('POST', `/api/groups/${g.id}/messages`, { text: 'شكرا', reply_to: im.id }, t.token);
ms = (await ok('GET', `/api/groups/${g.id}/messages`, null, s.token)).messages;
const imgMsg = ms.find(x => x.id === im.id), repMsg = ms.find(x => x.id === rp.id);
assert.equal(imgMsg.file.mime, 'image/png'); assert.equal(imgMsg.file.key, sImg.key);
assert.equal(repMsg.reply.id, im.id); assert.equal(repMsg.reply.name, 'منة'); assert.equal(repMsg.reply.text, 'صورة');
const g2 = await ok('POST', '/api/groups', { name: 'مجموعة تانية' }, t.token);
await ok('POST', '/api/groups/join', { code: g2.code }, s.token);
const fw = await ok('POST', `/api/groups/${g2.id}/messages`, { forward_of: m1.id }, s.token);
const g2m = (await ok('GET', `/api/groups/${g2.id}/messages`, null, t.token)).messages;
assert.equal(g2m[0].text, 'أهلا بالجميع'); assert.equal(g2m[0].fwd_from, 'أ. وليد'); assert.equal(g2m[0].user_id, s.user.id);
const fw2 = await ok('POST', `/api/groups/${g2.id}/messages`, { forward_of: im.id }, s.token);
assert.equal((await ok('GET', `/api/groups/${g2.id}/messages`, null, t.token)).messages[1].file.key, sImg.key);
assert.equal((await call('POST', `/api/groups/${g2.id}/messages`, { forward_of: m1.id }, outsider.token)).s, 403);
const g3 = await ok('POST', '/api/groups', { name: 'سرية' }, t.token);
const secret = await ok('POST', `/api/groups/${g3.id}/messages`, { text: 'سر' }, t.token);
assert.equal((await call('POST', `/api/groups/${g2.id}/messages`, { forward_of: secret.id }, s.token)).s, 404);

// assignments
assert.equal((await call('POST', `/api/groups/${g.id}/assignments`, { title: 'x', due_at: soon }, s.token)).s, 403);
const asg = await ok('POST', `/api/groups/${g.id}/assignments`, { title: 'واجب ١', description: 'حل ص ١٠', due_at: Date.now() + 864e5 }, t.token);
assert.equal((await call('POST', `/api/assignments/${asg.id}/submit`, { text: 'x' }, outsider.token)).s, 404);
assert.equal((await call('POST', `/api/assignments/${asg.id}/submit`, {}, s.token)).s, 400);
assert.equal((await ok('POST', `/api/assignments/${asg.id}/submit`, { text: 'الحل', file_key: pdf.key.length ? undefined : 1 }, s.token)).late, false);
let al = await ok('GET', `/api/groups/${g.id}/assignments`, null, s.token);
assert.equal(al.owner, false); assert.equal(al.assignments[0].my_text, 'الحل'); assert.equal(al.assignments[0].my_grade, null);
assert.equal((await call('GET', `/api/assignments/${asg.id}/submissions`, null, s.token)).s, 403);
const subs = (await ok('GET', `/api/assignments/${asg.id}/submissions`, null, t.token)).submissions;
assert.equal(subs.length, 1); assert.equal(subs[0].name, 'منة');
assert.equal((await call('POST', `/api/submissions/${subs[0].id}/grade`, { grade: 90 }, s.token)).s, 404);
assert.equal((await call('POST', `/api/submissions/${subs[0].id}/grade`, { grade: 101 }, t.token)).s, 400);
await ok('POST', `/api/submissions/${subs[0].id}/grade`, { grade: 90, feedback: 'ممتاز' }, t.token);
al = await ok('GET', `/api/groups/${g.id}/assignments`, null, s.token);
assert.equal(al.assignments[0].my_grade, 90); assert.equal(al.assignments[0].my_feedback, 'ممتاز');
assert.equal((await ok('GET', `/api/groups/${g.id}/assignments`, null, t.token)).assignments[0].submitted, 1);

// polls
assert.equal((await call('POST', `/api/groups/${g.id}/polls`, { question: 'q', options: ['a', 'b'] }, s.token)).s, 403);
assert.equal((await call('POST', `/api/groups/${g.id}/polls`, { question: 'q', options: ['a'] }, t.token)).s, 400);
const pl = await ok('POST', `/api/groups/${g.id}/polls`, { question: 'ميعاد المراجعة؟', options: ['السبت', 'الأحد', 'الاتنين'] }, t.token);
await ok('POST', `/api/polls/${pl.id}/vote`, { choice: 1 }, s.token);
await ok('POST', `/api/polls/${pl.id}/vote`, { choice: 2 }, s.token);
await ok('POST', `/api/polls/${pl.id}/vote`, { choice: 2 }, t.token);
assert.equal((await call('POST', `/api/polls/${pl.id}/vote`, { choice: 5 }, s.token)).s, 400);
assert.equal((await call('POST', `/api/polls/${pl.id}/vote`, { choice: 0 }, outsider.token)).s, 404);
const pls = (await ok('GET', `/api/groups/${g.id}/polls`, null, s.token)).polls;
assert.deepEqual(pls[0].counts, [0, 0, 2]); assert.equal(pls[0].my, 2);

// lesson file + progress
const lf = await ok('POST', `/api/courses/${paid.id}/lessons`, { title: 'ملف PDF', file_key: pdf.key }, t.token);
assert.equal((await call('POST', `/api/courses/${paid.id}/lessons`, { title: 'x', file_key: sImg.key }, t.token)).s, 400);
d = await ok('GET', `/api/courses/${paid.id}`, null, s.token);
assert.equal(d.lessons.length, 2); assert.equal(d.lessons[1].file.mime, 'application/pdf');
assert.equal((await call('POST', `/api/courses/${paid.id}/lessons/${lf.id}/done`, {}, outsider.token)).s, 403);
await ok('POST', `/api/courses/${paid.id}/lessons/${lf.id}/done`, {}, s.token);
d = await ok('GET', `/api/courses/${paid.id}`, null, s.token);
assert.deepEqual(d.done, [lf.id]);
assert.equal((await ok('GET', '/api/courses', null, s.token)).courses.find(c => c.id === paid.id).done, 1);
await ok('POST', `/api/courses/${paid.id}/lessons/${lf.id}/done`, { done: false }, s.token);
assert.deepEqual((await ok('GET', `/api/courses/${paid.id}`, null, s.token)).done, []);

// library with uploaded file
await ok('POST', '/api/library', { kind: 'book', title: 'كتاب مرفوع', file_key: pdf.key }, t.token);
const lib = (await ok('GET', '/api/library?kind=book', null, s.token)).items;
assert.equal(lib.find(x => x.title === 'كتاب مرفوع').file.name, 'مذكرة.pdf');
assert.equal((await call('POST', '/api/library', { kind: 'book', title: 'x', file_key: pdf.key }, s.token)).s, 400);

// profile
const pr = await ok('POST', '/api/me', { name: 'منة علي', avatar_key: sImg.key }, s.token);
assert.equal(pr.user.name, 'منة علي'); assert.equal(pr.user.avatar_key, sImg.key);
assert.equal((await call('POST', '/api/me', { avatar_key: pdf.key }, s.token)).s, 400);
assert.equal((await ok('GET', '/api/me', null, s.token)).user.avatar_key, sImg.key);

// google sign-in
assert.equal((await call('POST', '/api/google', { credential: 'x' })).s, 501);
const genv = { ...env, GOOGLE_CLIENT_ID: 'cid.apps.googleusercontent.com' };
const realFetch = globalThis.fetch;
globalThis.fetch = async u => { const q = new URL(u).searchParams.get('id_token'); const good = { aud: 'cid.apps.googleusercontent.com', email: 'Gu@gmail.com', email_verified: 'true', sub: 'g123', name: 'Google User' }; if (q === 'good') return new Response(JSON.stringify(good)); if (q === 'badaud') return new Response(JSON.stringify({ ...good, aud: 'other' })); if (q === 'unverified') return new Response(JSON.stringify({ ...good, email_verified: 'false' })); return new Response('{}', { status: 400 }); };
const gcall = async (cred, role) => { const r = await worker.fetch(new Request('https://x.test/api/google', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ credential: cred, role }) }), genv); return { s: r.status, j: await r.json() }; };
const g1 = await gcall('good', 'teacher');
assert.equal(g1.s, 200); assert.equal(g1.j.user.email, 'gu@gmail.com'); assert.equal(g1.j.user.role, 'teacher');
const g1b = await gcall('good'); assert.equal(g1b.j.user.id, g1.j.user.id);
assert.equal((await gcall('badaud')).s, 401); assert.equal((await gcall('unverified')).s, 401); assert.equal((await gcall('junk')).s, 401);
assert.equal((await call('POST', '/api/login', { email: 'gu@gmail.com', password: 'anything1' })).s, 401);
globalThis.fetch = realFetch;
assert.equal((await ok('GET', '/api/me', null, g1.j.token)).user.name, 'Google User');

// legacy hash format still verifies (v1 users had 100000-iteration hashes without a prefix)
{
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const k = await crypto.subtle.importKey('raw', new TextEncoder().encode('legacy12'), 'PBKDF2', false, ['deriveBits']);
  const bits = new Uint8Array(await crypto.subtle.deriveBits({ name: 'PBKDF2', hash: 'SHA-256', salt, iterations: 100000 }, k, 256));
  const tob64 = u => Buffer.from(u).toString('base64url');
  db.prepare("INSERT INTO users(name,email,salt,hash,role,created_at) VALUES('قديم','old@x.com',?,?,'student',1)").run(tob64(salt), tob64(bits));
  assert.equal((await call('POST', '/api/login', { email: 'old@x.com', password: 'legacy12' })).s, 200);
}

// v3: teacher code, password change/reset, deletions
{
  env.TEACHER_CODE = 'ABC123';
  assert.equal((await call('POST', '/api/register', { name: 'x', email: 'no@x.com', password: 'secret9', role: 'teacher' })).s, 403);
  const t3 = await ok('POST', '/api/register', { name: 'مدرس', email: 't3@x.com', password: 'secret9', role: 'teacher', teacher_code: 'abc123' });
  const s3 = await ok('POST', '/api/register', { name: 'طالب', email: 's3@x.com', password: 'secret9' });
  assert.equal((await ok('GET', '/api/config')).teacher_code, true);
  const g = await ok('POST', '/api/groups', { name: 'ج' }, t3.token);
  await ok('POST', '/api/groups/join', { code: g.code }, s3.token);
  const a = await ok('POST', `/api/groups/${g.id}/messages`, { text: 'من المدرس' }, t3.token);
  const b = await ok('POST', `/api/groups/${g.id}/messages`, { text: 'من الطالب', reply_to: a.id }, s3.token);
  assert.equal((await call('DELETE', `/api/groups/${g.id}/messages/${a.id}`, null, s3.token)).s, 403);
  await ok('DELETE', `/api/groups/${g.id}/messages/${a.id}`, null, t3.token);
  const list = await ok('GET', `/api/groups/${g.id}/messages`, null, s3.token);
  assert.deepEqual(list.gone, [a.id]); assert.equal(list.messages.length, 1); assert.equal(list.messages[0].reply.text, 'رسالة محذوفة');
  assert.equal((await call('POST', `/api/groups/${g.id}/messages`, { forward_of: a.id }, s3.token)).s, 404);
  await ok('DELETE', `/api/groups/${g.id}/messages/${b.id}`, null, s3.token);
  assert.equal((await call('GET', `/api/groups/${g.id}/members`, null, s3.token)).s, 403);
  const mem = (await ok('GET', `/api/groups/${g.id}/members`, null, t3.token)).members;
  await new Promise(r => setTimeout(r, 5));
  const rs = await ok('POST', `/api/groups/${g.id}/members/${mem[0].id}/reset`, {}, t3.token);
  assert.equal((await call('GET', '/api/me', null, s3.token)).s, 401);
  const n = await ok('POST', '/api/login', { email: 's3@x.com', password: rs.password });
  assert.equal((await call('POST', '/api/password', { old: 'wrong1', password: 'newpass1' }, n.token)).s, 403);
  await new Promise(r => setTimeout(r, 5));
  const ch = await ok('POST', '/api/password', { old: rs.password, password: 'newpass1' }, n.token);
  await ok('GET', '/api/me', null, ch.token);
  assert.equal((await call('GET', '/api/me', null, n.token)).s, 401);
  const png = Buffer.from('fakepng').toString('base64');
  const f = await ok('POST', '/api/files', { name: 'a.png', mime: 'image/png', data: png }, t3.token);
  const c = await ok('POST', '/api/courses', { title: 'ك', price: 0 }, t3.token);
  const l = await ok('POST', `/api/courses/${c.id}/lessons`, { title: 'د', file_key: f.key }, t3.token);
  await ok('DELETE', `/api/courses/${c.id}/lessons/${l.id}`, null, t3.token);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM files WHERE key=?').get(f.key).n, 0);
}

console.log('ALL TESTS PASSED');
