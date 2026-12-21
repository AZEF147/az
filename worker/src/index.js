// Sabbora API: Cloudflare Worker + D1. Auth: PBKDF2 passwords, HMAC-signed bearer tokens.
const H = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'content-type,authorization',
  'access-control-allow-methods': 'GET,POST,DELETE,OPTIONS',
  'access-control-max-age': '86400'
};
const J = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { ...H, 'content-type': 'application/json;charset=utf-8' } });
const E = (m, s = 400) => J({ error: m }, s);
const enc = new TextEncoder(), dec = new TextDecoder();
const b64 = u => { let s = ''; for (const c of u) s += String.fromCharCode(c); return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, ''); };
const unb64 = s => { s = s.replace(/-/g, '+').replace(/_/g, '/'); while (s.length % 4) s += '='; return Uint8Array.from(atob(s), c => c.charCodeAt(0)); };
const same = (a, b) => { if (a.length !== b.length) return false; let r = 0; for (let i = 0; i < a.length; i++) r |= a.charCodeAt(i) ^ b.charCodeAt(i); return r === 0; };
const str = (v, max) => (typeof v === 'string' ? v.trim().slice(0, max) : '');
const isUrl = u => /^https?:\/\/[^\s]+$/i.test(u);
const num = v => { const n = Math.floor(Number(v)); return Number.isFinite(n) ? n : 0; };

async function hmac(env, data) {
  const k = await crypto.subtle.importKey('raw', enc.encode(env.SECRET), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return b64(new Uint8Array(await crypto.subtle.sign('HMAC', k, enc.encode(data))));
}
async function pbk(pw, salt) {
  const k = await crypto.subtle.importKey('raw', enc.encode(pw), 'PBKDF2', false, ['deriveBits']);
  return b64(new Uint8Array(await crypto.subtle.deriveBits({ name: 'PBKDF2', hash: 'SHA-256', salt, iterations: 100000 }, k, 256)));
}
async function mkToken(env, uid) {
  const p = b64(enc.encode(JSON.stringify({ u: uid, e: Date.now() + 30 * 864e5 })));
  return p + '.' + await hmac(env, p);
}
async function auth(req, env) {
  const t = (req.headers.get('authorization') || '').slice(7);
  const [p, s] = t.split('.');
  if (!p || !s || !same(await hmac(env, p), s)) return null;
  let d; try { d = JSON.parse(dec.decode(unb64(p))); } catch { return null; }
  if (!d.e || d.e < Date.now()) return null;
  return env.DB.prepare('SELECT id,name,email,role FROM users WHERE id=?').bind(d.u).first();
}
const isMember = async (DB, gid, uid) => !!(await DB.prepare('SELECT 1 FROM members WHERE group_id=? AND user_id=?').bind(gid, uid).first());
const CODE = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const mkCode = () => Array.from(crypto.getRandomValues(new Uint8Array(6)), b => CODE[b % CODE.length]).join('');

export default {
  async fetch(req, env) {
    if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: H });
    const url = new URL(req.url);
    if (!url.pathname.startsWith('/api/')) return J({ ok: true, name: 'sabbora-api' });
    if (!env.SECRET) return E('السيرفر لسه مش متظبط', 500);
    try {
      return await route(req, env, url, url.pathname.slice(5).split('/').filter(Boolean));
    } catch (e) {
      console.error(e);
      return E('حصلت مشكلة في السيرفر', 500);
    }
  }
};

async function route(req, env, url, p) {
  const m = req.method, DB = env.DB, now = Date.now();
  let body = {};
  if (m === 'POST') { try { body = await req.json(); } catch { body = {}; } if (!body || typeof body !== 'object') body = {}; }

  if (p[0] === 'register' && m === 'POST') {
    const name = str(body.name, 40), email = str(body.email, 80).toLowerCase(), pw = typeof body.password === 'string' ? body.password : '';
    const role = body.role === 'teacher' ? 'teacher' : 'student';
    if (!name || !/^\S+@\S+\.\S+$/.test(email) || pw.length < 6 || pw.length > 100) return E('اكتب الاسم وإيميل صحيح وكلمة سر ٦ حروف على الأقل');
    if (await DB.prepare('SELECT 1 FROM users WHERE email=?').bind(email).first()) return E('الإيميل ده مسجل قبل كده', 409);
    const salt = crypto.getRandomValues(new Uint8Array(16));
    const r = await DB.prepare('INSERT INTO users(name,email,salt,hash,role,created_at) VALUES(?,?,?,?,?,?)').bind(name, email, b64(salt), await pbk(pw, salt), role, now).run();
    const id = r.meta.last_row_id;
    return J({ token: await mkToken(env, id), user: { id, name, email, role } });
  }
  if (p[0] === 'login' && m === 'POST') {
    const email = str(body.email, 80).toLowerCase(), pw = typeof body.password === 'string' ? body.password : '';
    const u = await DB.prepare('SELECT * FROM users WHERE email=?').bind(email).first();
    if (!u || !same(await pbk(pw, unb64(u.salt)), u.hash)) return E('الإيميل أو كلمة السر غلط', 401);
    return J({ token: await mkToken(env, u.id), user: { id: u.id, name: u.name, email: u.email, role: u.role } });
  }

  const me = await auth(req, env);
  if (!me) return E('سجّل دخولك الأول', 401);
  const teacher = me.role === 'teacher';

  if (p[0] === 'me' && m === 'GET') return J({ user: me });

  /* ---- groups + chat ---- */
  if (p[0] === 'groups') {
    if (p.length === 1 && m === 'GET') {
      const { results } = await DB.prepare('SELECT g.id,g.name,g.code,g.owner_id,u.name AS owner_name,(SELECT COUNT(*) FROM members WHERE group_id=g.id) AS members FROM study_groups g JOIN members mm ON mm.group_id=g.id AND mm.user_id=?1 JOIN users u ON u.id=g.owner_id ORDER BY g.id DESC').bind(me.id).all();
      return J({ groups: results.map(g => ({ ...g, code: g.owner_id === me.id ? g.code : undefined })) });
    }
    if (p.length === 1 && m === 'POST') {
      if (!teacher) return E('إنشاء المجموعات للمدرسين بس', 403);
      const name = str(body.name, 50);
      if (!name) return E('اكتب اسم المجموعة');
      for (let i = 0; i < 6; i++) {
        const code = mkCode();
        try {
          const r = await DB.prepare('INSERT INTO study_groups(name,code,owner_id,created_at) VALUES(?,?,?,?)').bind(name, code, me.id, now).run();
          await DB.prepare('INSERT INTO members(group_id,user_id) VALUES(?,?)').bind(r.meta.last_row_id, me.id).run();
          return J({ id: r.meta.last_row_id, name, code });
        } catch (e) { if (!/UNIQUE/i.test(String(e))) throw e; }
      }
      return E('جرّب تاني', 500);
    }
    if (p[1] === 'join' && m === 'POST') {
      const g = await DB.prepare('SELECT id,name FROM study_groups WHERE code=?').bind(str(body.code, 12).toUpperCase()).first();
      if (!g) return E('الكود ده مش موجود', 404);
      await DB.prepare('INSERT OR IGNORE INTO members(group_id,user_id) VALUES(?,?)').bind(g.id, me.id).run();
      return J({ id: g.id, name: g.name });
    }
    const gid = num(p[1]);
    if (gid && p[2] === 'messages') {
      if (!(await isMember(DB, gid, me.id))) return E('انت مش في المجموعة دي', 403);
      if (m === 'GET') {
        const after = num(url.searchParams.get('after'));
        const q = 'SELECT m.id,m.text,m.created_at,m.user_id,u.name FROM messages m JOIN users u ON u.id=m.user_id WHERE m.group_id=?1 AND m.id>?2 ';
        const { results } = after > 0
          ? await DB.prepare(q + 'ORDER BY m.id ASC LIMIT 100').bind(gid, after).all()
          : await DB.prepare(q + 'ORDER BY m.id DESC LIMIT 50').bind(gid, 0).all();
        return J({ messages: after > 0 ? results : results.reverse() });
      }
      if (m === 'POST') {
        const text = str(body.text, 1000);
        if (!text) return E('اكتب رسالة');
        const r = await DB.prepare('INSERT INTO messages(group_id,user_id,text,created_at) VALUES(?,?,?,?)').bind(gid, me.id, text, now).run();
        return J({ id: r.meta.last_row_id });
      }
    }
  }

  /* ---- courses ---- */
  if (p[0] === 'courses') {
    if (p.length === 1 && m === 'GET') {
      const { results } = await DB.prepare('SELECT c.id,c.title,c.description,c.price,c.teacher_id,u.name AS teacher,(SELECT COUNT(*) FROM lessons l WHERE l.course_id=c.id) AS lessons,(SELECT status FROM enrollments e WHERE e.course_id=c.id AND e.user_id=?1) AS my_status FROM courses c JOIN users u ON u.id=c.teacher_id ORDER BY c.id DESC LIMIT 100').bind(me.id).all();
      return J({ courses: results });
    }
    if (p.length === 1 && m === 'POST') {
      if (!teacher) return E('إضافة الكورسات للمدرسين بس', 403);
      const title = str(body.title, 80), price = Math.max(0, Math.min(100000, num(body.price)));
      if (!title) return E('اكتب اسم الكورس');
      if (price > 0 && !str(body.pay_info, 300)) return E('اكتب طريقة الدفع للكورس المدفوع (رقم محفظة أو حساب)');
      const r = await DB.prepare('INSERT INTO courses(title,description,price,pay_info,teacher_id,created_at) VALUES(?,?,?,?,?,?)').bind(title, str(body.description, 800), price, str(body.pay_info, 300), me.id, now).run();
      return J({ id: r.meta.last_row_id });
    }
    if (p[1] === 'enrollments' && p[3] && m === 'POST') {
      const eid = num(p[2]), act = p[3];
      if (act !== 'approve' && act !== 'reject') return E('مش موجود', 404);
      const r = await DB.prepare('UPDATE enrollments SET status=?1 WHERE id=?2 AND course_id IN (SELECT id FROM courses WHERE teacher_id=?3)').bind(act === 'approve' ? 'approved' : 'rejected', eid, me.id).run();
      return r.meta.changes ? J({ ok: true }) : E('مش موجود', 404);
    }
    const cid = num(p[1]);
    if (cid) {
      const c = await DB.prepare('SELECT c.*,u.name AS teacher FROM courses c JOIN users u ON u.id=c.teacher_id WHERE c.id=?').bind(cid).first();
      if (!c) return E('الكورس مش موجود', 404);
      const mine = c.teacher_id === me.id;
      const en = await DB.prepare('SELECT id,status FROM enrollments WHERE course_id=? AND user_id=?').bind(cid, me.id).first();
      const access = c.price === 0 || mine || en?.status === 'approved';
      if (p.length === 2 && m === 'GET') {
        const { results } = await DB.prepare('SELECT id,title,url FROM lessons WHERE course_id=? ORDER BY pos,id').bind(cid).all();
        const out = { course: { id: c.id, title: c.title, description: c.description, price: c.price, pay_info: c.pay_info, teacher: c.teacher, teacher_id: c.teacher_id }, mine, access, my_status: en?.status || null, lessons: results.map(l => access ? l : { id: l.id, title: l.title }) };
        if (mine) out.requests = (await DB.prepare("SELECT e.id,e.status,e.note,e.created_at,u.name FROM enrollments e JOIN users u ON u.id=e.user_id WHERE e.course_id=? AND e.status='pending' ORDER BY e.id").bind(cid).all()).results;
        return J(out);
      }
      if (p[2] === 'lessons' && m === 'POST') {
        if (!mine) return E('الكورس مش بتاعك', 403);
        const title = str(body.title, 80), u = str(body.url, 500);
        if (!title || !isUrl(u)) return E('اكتب عنوان الدرس ورابط صحيح يبدأ بـ http');
        const pos = (await DB.prepare('SELECT COUNT(*) AS n FROM lessons WHERE course_id=?').bind(cid).first()).n;
        const r = await DB.prepare('INSERT INTO lessons(course_id,title,url,pos) VALUES(?,?,?,?)').bind(cid, title, u, pos).run();
        return J({ id: r.meta.last_row_id });
      }
      if (p[2] === 'enroll' && m === 'POST') {
        if (mine) return E('ده كورسك', 400);
        if (en?.status === 'approved') return J({ status: 'approved' });
        const status = c.price === 0 ? 'approved' : 'pending';
        const note = str(body.note, 200);
        if (c.price > 0 && !note) return E('اكتب رقم عملية التحويل أو اسم صاحب المحفظة');
        await DB.prepare('INSERT INTO enrollments(course_id,user_id,status,note,created_at) VALUES(?1,?2,?3,?4,?5) ON CONFLICT(course_id,user_id) DO UPDATE SET status=?3,note=?4,created_at=?5').bind(cid, me.id, status, note, now).run();
        return J({ status });
      }
    }
  }

  /* ---- library: books, notes, videos ---- */
  if (p[0] === 'library') {
    if (p.length === 1 && m === 'GET') {
      const kind = ['book', 'note', 'video'].includes(url.searchParams.get('kind')) ? url.searchParams.get('kind') : null;
      const { results } = await DB.prepare('SELECT l.id,l.kind,l.title,l.subject,l.url,l.body,l.user_id,l.created_at,u.name AS author FROM library l JOIN users u ON u.id=l.user_id WHERE (?1 IS NULL OR l.kind=?1) ORDER BY l.id DESC LIMIT 100').bind(kind).all();
      return J({ items: results });
    }
    if (p.length === 1 && m === 'POST') {
      const kind = ['book', 'note', 'video'].includes(body.kind) ? body.kind : '';
      const title = str(body.title, 100), u = str(body.url, 500), text = str(body.body, 6000);
      if (!kind || !title) return E('اختار النوع واكتب العنوان');
      if (u && !isUrl(u)) return E('الرابط لازم يبدأ بـ http');
      if (kind !== 'note' && !u) return E('الكتب والفيديوهات محتاجة رابط');
      if (kind === 'note' && !u && !text) return E('اكتب المذكرة أو حط رابطها');
      const r = await DB.prepare('INSERT INTO library(kind,title,subject,url,body,user_id,created_at) VALUES(?,?,?,?,?,?,?)').bind(kind, title, str(body.subject, 30), u, text, me.id, now).run();
      return J({ id: r.meta.last_row_id });
    }
    if (p.length === 2 && m === 'DELETE') {
      const r = await DB.prepare('DELETE FROM library WHERE id=? AND user_id=?').bind(num(p[1]), me.id).run();
      return r.meta.changes ? J({ ok: true }) : E('مش موجود', 404);
    }
  }

  /* ---- live sessions (external stream links) ---- */
  if (p[0] === 'live') {
    if (p.length === 1 && m === 'GET') {
      const { results } = await DB.prepare('SELECT l.id,l.title,l.url,l.starts_at,l.group_id,l.user_id,u.name AS teacher,g.name AS group_name FROM live l JOIN users u ON u.id=l.user_id LEFT JOIN study_groups g ON g.id=l.group_id WHERE l.starts_at>?2 AND (l.group_id IS NULL OR l.user_id=?1 OR EXISTS(SELECT 1 FROM members mm WHERE mm.group_id=l.group_id AND mm.user_id=?1)) ORDER BY l.starts_at ASC LIMIT 50').bind(me.id, now - 6 * 36e5).all();
      return J({ sessions: results });
    }
    if (p.length === 1 && m === 'POST') {
      if (!teacher) return E('البث للمدرسين بس', 403);
      const title = str(body.title, 80), u = str(body.url, 500), at = num(body.starts_at), gid = num(body.group_id) || null;
      if (!title || !isUrl(u) || !at) return E('اكتب العنوان ورابط البث وميعاده');
      if (gid && !(await DB.prepare('SELECT 1 FROM study_groups WHERE id=? AND owner_id=?').bind(gid, me.id).first())) return E('المجموعة دي مش بتاعتك', 403);
      const r = await DB.prepare('INSERT INTO live(title,url,starts_at,group_id,user_id,created_at) VALUES(?,?,?,?,?,?)').bind(title, u, at, gid, me.id, now).run();
      return J({ id: r.meta.last_row_id });
    }
    if (p.length === 2 && m === 'DELETE') {
      const r = await DB.prepare('DELETE FROM live WHERE id=? AND user_id=?').bind(num(p[1]), me.id).run();
      return r.meta.changes ? J({ ok: true }) : E('مش موجود', 404);
    }
  }

  return E('مش موجود', 404);
}
