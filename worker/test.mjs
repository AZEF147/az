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
console.log('ALL TESTS PASSED');
