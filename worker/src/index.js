// Sabbora API v2: Cloudflare Worker + D1 (+ optional R2 binding named FILES for large files and video).
// Auth: PBKDF2 passwords or Google ID token, HMAC-signed bearer tokens.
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
const rkey = () => Array.from(crypto.getRandomValues(new Uint8Array(12)), b => b.toString(16).padStart(2, '0')).join('');
const IMG = /^image\/(jpeg|png|webp|gif)$/;
const DOC = new Set(['application/pdf', 'text/plain', 'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/vnd.ms-powerpoint', 'application/vnd.openxmlformats-officedocument.presentationml.presentation']);
const BIG = /^(video\/(mp4|webm|quicktime)|audio\/(mpeg|mp4))$/;
const okMime = (m, r2) => IMG.test(m) || DOC.has(m) || (r2 && BIG.test(m));

async function hmac(env, data) {
  const k = await crypto.subtle.importKey('raw', enc.encode(env.SECRET), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return b64(new Uint8Array(await crypto.subtle.sign('HMAC', k, enc.encode(data))));
}
async function pbk(pw, salt, iterations) {
  const k = await crypto.subtle.importKey('raw', enc.encode(pw), 'PBKDF2', false, ['deriveBits']);
  return b64(new Uint8Array(await crypto.subtle.deriveBits({ name: 'PBKDF2', hash: 'SHA-256', salt, iterations }, k, 256)));
}
// Stored as "<iterations>$<hash>". Iterations default to 20000 to fit the Workers free CPU limit; set PBKDF2_ITER=100000 on a paid plan.
const hashPw = async (env, pw, salt) => { const it = num(env.PBKDF2_ITER) || 20000; return it + '$' + await pbk(pw, salt, it); };
const checkPw = async (pw, salt, stored) => { const [it, h] = stored.includes('$') ? stored.split('$') : ['100000', stored]; return same(await pbk(pw, salt, num(it)), h); };
async function mkToken(env, uid, short) {
  const p = b64(enc.encode(JSON.stringify(short ? { u: uid, e: Date.now() + 36e5, f: 1 } : { u: uid, e: Date.now() + 30 * 864e5 })));
  return p + '.' + await hmac(env, p);
}
async function auth(req, env, url) {
  const hdr = (req.headers.get('authorization') || '').slice(7);
  const t = hdr || url.searchParams.get('t') || '';
  const [p, s] = t.split('.');
  if (!p || !s || !same(await hmac(env, p), s)) return null;
  let d; try { d = JSON.parse(dec.decode(unb64(p))); } catch { return null; }
  if (!d.e || d.e < Date.now()) return null;
  if (!hdr && d.f !== 1) return null; // tokens in the URL must be the short-lived file kind
  const u = await env.DB.prepare('SELECT id,name,email,role,avatar_key,pw_at FROM users WHERE id=?').bind(d.u).first();
  // tokens issued before the last password change stop working
  if (!u || d.e - (d.f ? 36e5 : 30 * 864e5) < (u.pw_at || 0)) return null;
  return u;
}
const isMember = async (DB, gid, uid) => !!(await DB.prepare('SELECT 1 FROM members WHERE group_id=? AND user_id=?').bind(gid, uid).first());
const isOwner = async (DB, gid, uid) => !!(await DB.prepare('SELECT 1 FROM study_groups WHERE id=? AND owner_id=?').bind(gid, uid).first());
const CODE = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const mkCode = () => Array.from(crypto.getRandomValues(new Uint8Array(6)), b => CODE[b % CODE.length]).join('');
const teacherOk = (env, code) => !env.TEACHER_CODE || same(str(code, 40).toUpperCase(), String(env.TEACHER_CODE).toUpperCase());
const NO_CODE = 'كود المدرس غلط. اطلبه من إدارة التطبيق';
async function dropFile(env, key) {
  if (!key) return;
  const used = await env.DB.prepare('SELECT 1 FROM messages WHERE file_key=?1 UNION ALL SELECT 1 FROM lessons WHERE file_key=?1 UNION ALL SELECT 1 FROM library WHERE file_key=?1 UNION ALL SELECT 1 FROM submissions WHERE file_key=?1 UNION ALL SELECT 1 FROM users WHERE avatar_key=?1 LIMIT 1').bind(key).first();
  if (used) return;
  const f = await env.DB.prepare('SELECT storage FROM files WHERE key=?').bind(key).first();
  if (f && f.storage === 'r2' && env.FILES) await env.FILES.delete(key);
  await env.DB.prepare('DELETE FROM files WHERE key=?').bind(key).run();
}
const userOut = u => ({ id: u.id, name: u.name, email: u.email, role: u.role, avatar_key: u.avatar_key || '' });
const fileOut = (key, name, mime, storage) => (key ? { key, name, mime, storage } : null);

export default {
  async fetch(req, env) {
    if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: H });
    const url = new URL(req.url);
    if (!url.pathname.startsWith('/api/')) return J({ ok: true, name: 'sabbora-api', version: 2 });
    if (!env.SECRET) return E('السيرفر لسه مش متظبط', 500);
    try {
      return await route(req, env, url, url.pathname.slice(5).split('/').filter(Boolean));
    } catch (e) {
      console.error(e);
      return E('حصلت مشكلة في السيرفر', 500);
    }
  }
};

async function ownFile(DB, key, uid, imageOnly) {
  if (!key) return true;
  const f = await DB.prepare('SELECT mime FROM files WHERE key=? AND user_id=?').bind(key, uid).first();
  return !!f && (!imageOnly || IMG.test(f.mime));
}

async function route(req, env, url, p) {
  const m = req.method, DB = env.DB, now = Date.now();
  const ct = req.headers.get('content-type') || '';
  let body = {};
  if (m === 'POST' && ct.includes('json')) { try { body = await req.json(); } catch { body = {}; } if (!body || typeof body !== 'object') body = {}; }

  if (p[0] === 'config' && m === 'GET') return J({ r2: !!env.FILES, google: env.GOOGLE_CLIENT_ID || '', teacher_code: !!env.TEACHER_CODE });

  if (p[0] === 'register' && m === 'POST') {
    const name = str(body.name, 40), email = str(body.email, 80).toLowerCase(), pw = typeof body.password === 'string' ? body.password : '';
    const role = body.role === 'teacher' ? 'teacher' : 'student';
    if (!name || !/^\S+@\S+\.\S+$/.test(email) || pw.length < 6 || pw.length > 100) return E('اكتب الاسم وإيميل صحيح وكلمة سر ٦ حروف على الأقل');
    if (role === 'teacher' && !teacherOk(env, body.teacher_code)) return E(NO_CODE, 403);
    if (await DB.prepare('SELECT 1 FROM users WHERE email=?').bind(email).first()) return E('الإيميل ده مسجل قبل كده', 409);
    const salt = crypto.getRandomValues(new Uint8Array(16));
    const r = await DB.prepare('INSERT INTO users(name,email,salt,hash,role,created_at) VALUES(?,?,?,?,?,?)').bind(name, email, b64(salt), await hashPw(env, pw, salt), role, now).run();
    const id = r.meta.last_row_id;
    return J({ token: await mkToken(env, id), user: { id, name, email, role, avatar_key: '' } });
  }
  if (p[0] === 'login' && m === 'POST') {
    const email = str(body.email, 80).toLowerCase(), pw = typeof body.password === 'string' ? body.password : '';
    const u = await DB.prepare('SELECT * FROM users WHERE email=?').bind(email).first();
    if (!u || !(await checkPw(pw, unb64(u.salt), u.hash))) return E('الإيميل أو كلمة السر غلط', 401);
    return J({ token: await mkToken(env, u.id), user: userOut(u) });
  }
  if (p[0] === 'google' && m === 'POST') {
    if (!env.GOOGLE_CLIENT_ID) return E('تسجيل جوجل لسه مش متفعّل على السيرفر', 501);
    const cred = str(body.credential, 4000);
    if (!cred) return E('مفيش بيانات من جوجل');
    const r = await fetch('https://oauth2.googleapis.com/tokeninfo?id_token=' + encodeURIComponent(cred));
    const g = r.ok ? await r.json() : null;
    if (!g || g.aud !== env.GOOGLE_CLIENT_ID || String(g.email_verified) !== 'true' || !g.email || !g.sub) return E('تسجيل جوجل فشل، جرّب تاني', 401);
    const email = String(g.email).toLowerCase();
    let u = await DB.prepare('SELECT * FROM users WHERE google_sub=? OR email=?').bind(g.sub, email).first();
    if (!u) {
      const role = body.role === 'teacher' ? 'teacher' : 'student';
      if (role === 'teacher' && !teacherOk(env, body.teacher_code)) return E(NO_CODE, 403);
      const salt = crypto.getRandomValues(new Uint8Array(16));
      const rr = await DB.prepare('INSERT INTO users(name,email,salt,hash,role,google_sub,created_at) VALUES(?,?,?,?,?,?,?)').bind(str(g.name, 40) || email.split('@')[0], email, b64(salt), '1$' + rkey(), role, g.sub, now).run();
      u = await DB.prepare('SELECT * FROM users WHERE id=?').bind(rr.meta.last_row_id).first();
    } else if (!u.google_sub) {
      await DB.prepare('UPDATE users SET google_sub=? WHERE id=?').bind(g.sub, u.id).run();
    }
    return J({ token: await mkToken(env, u.id), user: userOut(u) });
  }

  const me = await auth(req, env, url);
  if (!me) return E('سجّل دخولك الأول', 401);
  const teacher = me.role === 'teacher';

  /* ---- profile ---- */
  if (p[0] === 'ftoken' && m === 'GET') return J({ t: await mkToken(env, me.id, true), ttl: 3600 });

  if (p[0] === 'me') {
    if (m === 'GET') return J({ user: userOut(me) });
    if (m === 'POST') {
      const name = str(body.name, 40) || me.name;
      let av = me.avatar_key;
      if (typeof body.avatar_key === 'string') {
        if (body.avatar_key && !(await ownFile(DB, body.avatar_key, me.id, true))) return E('الصورة مش صالحة');
        av = body.avatar_key;
      }
      await DB.prepare('UPDATE users SET name=?,avatar_key=? WHERE id=?').bind(name, av, me.id).run();
      return J({ user: userOut({ ...me, name, avatar_key: av }) });
    }
  }

  if (p[0] === 'password' && m === 'POST') {
    const old = typeof body.old === 'string' ? body.old : '', pw = typeof body.password === 'string' ? body.password : '';
    if (pw.length < 6 || pw.length > 100) return E('كلمة السر الجديدة ٦ حروف على الأقل');
    const u = await DB.prepare('SELECT salt,hash FROM users WHERE id=?').bind(me.id).first();
    if (!(await checkPw(old, unb64(u.salt), u.hash))) return E('كلمة السر الحالية غلط', 403);
    const salt = crypto.getRandomValues(new Uint8Array(16));
    await DB.prepare('UPDATE users SET salt=?,hash=?,pw_at=? WHERE id=?').bind(b64(salt), await hashPw(env, pw, salt), now, me.id).run();
    return J({ token: await mkToken(env, me.id) });
  }

  /* ---- files ---- */
  if (p[0] === 'files') {
    if (p.length === 1 && m === 'POST') {
      let key = rkey(), name, mime, size, storage, data = null;
      if (ct.includes('json')) {
        name = str(body.name, 100); mime = str(body.mime, 100);
        data = typeof body.data === 'string' ? body.data : '';
        if (!name || !okMime(mime, false)) return E('نوع الملف ده مش مدعوم');
        if (!data || data.length > 1800000 || !/^[A-Za-z0-9+/=]+$/.test(data)) return E('الملف كبير، الحد حوالي ١٫٣ ميجا');
        size = Math.floor(data.length * 3 / 4); storage = 'd1';
      } else {
        if (!env.FILES) return E('رفع الفيديو والملفات الكبيرة لسه مش متفعّل على السيرفر', 501);
        name = str(url.searchParams.get('name'), 100); mime = ct.split(';')[0].trim();
        size = num(req.headers.get('content-length'));
        if (!name || !okMime(mime, true)) return E('نوع الملف ده مش مدعوم');
        if (!size || size > 100 * 1024 * 1024) return E('الحد الأقصى للملف ١٠٠ ميجا');
        await env.FILES.put(key, req.body, { httpMetadata: { contentType: mime } });
        storage = 'r2';
      }
      await DB.prepare('INSERT INTO files(key,user_id,name,mime,size,storage,data,created_at) VALUES(?,?,?,?,?,?,?,?)').bind(key, me.id, name, mime, size, storage, data, now).run();
      return J({ key, name, mime, size, storage });
    }
    if (p.length >= 2 && m === 'GET') {
      const f = await DB.prepare('SELECT key,name,mime,size,storage,data FROM files WHERE key=?').bind(p[1]).first();
      if (!f) return E('الملف مش موجود', 404);
      if (p[2] === 'data') {
        if (f.storage !== 'd1') return E('استخدم الرابط المباشر', 400);
        return J({ name: f.name, mime: f.mime, data: f.data });
      }
      const disp = { 'content-disposition': IMG.test(f.mime) || f.mime === 'application/pdf' || f.mime.startsWith('video/') ? 'inline' : "attachment; filename*=UTF-8''" + encodeURIComponent(f.name) };
      if (f.storage === 'd1') {
        const bin = atob(f.data), u = new Uint8Array(bin.length);
        for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i);
        return new Response(u, { headers: { ...H, ...disp, 'content-type': f.mime, 'cache-control': 'private, max-age=3600' } });
      }
      if (!env.FILES) return E('التخزين مش متفعّل', 501);
      const o = await env.FILES.get(f.key, { range: req.headers });
      if (!o) return E('الملف مش موجود', 404);
      const h = new Headers({ ...H, ...disp, 'content-type': f.mime, 'accept-ranges': 'bytes', 'cache-control': 'private, max-age=3600' });
      let status = 200;
      if (req.headers.get('range') && o.range) {
        const off = o.range.offset ?? 0, len = o.range.length ?? (f.size - off);
        h.set('content-range', `bytes ${off}-${off + len - 1}/${f.size}`); status = 206;
      }
      return new Response(o.body, { status, headers: h });
    }
  }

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
    if (gid && p[2]) {
      if (!(await isMember(DB, gid, me.id))) return E('انت مش في المجموعة دي', 403);
      const owner = await isOwner(DB, gid, me.id);

      if (p[2] === 'members') {
        if (!owner) return E('للمدرس صاحب المجموعة بس', 403);
        if (m === 'GET' && p.length === 3) {
          const { results } = await DB.prepare('SELECT u.id,u.name,u.role FROM members mm JOIN users u ON u.id=mm.user_id WHERE mm.group_id=? AND u.id<>? ORDER BY u.name').bind(gid, me.id).all();
          return J({ members: results });
        }
        if (m === 'POST' && p.length === 5 && p[4] === 'reset') {
          const u = await DB.prepare("SELECT u.id FROM members mm JOIN users u ON u.id=mm.user_id WHERE mm.group_id=? AND u.id=? AND u.role='student'").bind(gid, num(p[3])).first();
          if (!u) return E('الطالب مش في المجموعة', 404);
          const pw = mkCode() + mkCode().slice(0, 2), salt = crypto.getRandomValues(new Uint8Array(16));
          await DB.prepare('UPDATE users SET salt=?,hash=?,pw_at=? WHERE id=?').bind(b64(salt), await hashPw(env, pw, salt), now, u.id).run();
          return J({ password: pw });
        }
      }
      if (p[2] === 'messages') {
        if (m === 'DELETE' && p.length === 4) {
          const x = await DB.prepare('SELECT user_id,file_key FROM messages WHERE id=? AND group_id=? AND deleted=0').bind(num(p[3]), gid).first();
          if (!x) return E('الرسالة مش موجودة', 404);
          if (x.user_id !== me.id && !owner) return E('مش مسموح تمسح الرسالة دي', 403);
          await DB.prepare("UPDATE messages SET deleted=1,text='',file_key=NULL WHERE id=?").bind(num(p[3])).run();
          await dropFile(env, x.file_key);
          return J({ ok: true });
        }
        if (m === 'GET') {
          const after = num(url.searchParams.get('after'));
          const q = 'SELECT m.id,m.text,m.created_at,m.user_id,m.reply_to,m.fwd_from,m.file_key,u.name,u.avatar_key,r.text AS r_text,r.deleted AS r_deleted,r.file_key AS r_file,ru.name AS r_name,f.name AS f_name,f.mime AS f_mime,f.storage AS f_storage FROM messages m JOIN users u ON u.id=m.user_id LEFT JOIN messages r ON r.id=m.reply_to AND r.group_id=m.group_id LEFT JOIN users ru ON ru.id=r.user_id LEFT JOIN files f ON f.key=m.file_key WHERE m.group_id=?1 AND m.id>?2 AND m.deleted=0 ';
          const { results } = after > 0
            ? await DB.prepare(q + 'ORDER BY m.id ASC LIMIT 100').bind(gid, after).all()
            : await DB.prepare(q + 'ORDER BY m.id DESC LIMIT 50').bind(gid, 0).all();
          const rows = after > 0 ? results : results.reverse();
          const { results: gone } = await DB.prepare('SELECT id FROM messages WHERE group_id=? AND deleted=1 ORDER BY id DESC LIMIT 300').bind(gid).all();
          return J({ gone: gone.map(x => x.id), messages: rows.map(x => ({ id: x.id, text: x.text, created_at: x.created_at, user_id: x.user_id, name: x.name, avatar_key: x.avatar_key || '', fwd_from: x.fwd_from || null, file: fileOut(x.file_key, x.f_name, x.f_mime, x.f_storage), reply: x.reply_to && x.r_name ? { id: x.reply_to, name: x.r_name, text: x.r_deleted ? 'رسالة محذوفة' : (x.r_text || '').slice(0, 80) || (x.r_file ? 'صورة' : '') } : null })) });
        }
        if (m === 'POST') {
          let text = str(body.text, 1000), fileKey = str(body.file_key, 40), fwd = null, reply = num(body.reply_to) || null;
          if (body.forward_of) {
            const src = await DB.prepare('SELECT m.text,m.file_key,m.fwd_from,m.group_id,u.name FROM messages m JOIN users u ON u.id=m.user_id WHERE m.id=? AND m.deleted=0').bind(num(body.forward_of)).first();
            if (!src || !(await isMember(DB, src.group_id, me.id))) return E('الرسالة مش موجودة', 404);
            text = src.text; fileKey = src.file_key || ''; fwd = src.fwd_from || src.name; reply = null;
          } else {
            if (!text && !fileKey) return E('اكتب رسالة أو ابعت صورة');
            if (fileKey && !(await ownFile(DB, fileKey, me.id, true))) return E('الشات بيقبل صور بس');
            if (reply && !(await DB.prepare('SELECT 1 FROM messages WHERE id=? AND group_id=?').bind(reply, gid).first())) reply = null;
          }
          const r = await DB.prepare('INSERT INTO messages(group_id,user_id,text,created_at,reply_to,file_key,fwd_from) VALUES(?,?,?,?,?,?,?)').bind(gid, me.id, text, now, reply, fileKey || null, fwd).run();
          return J({ id: r.meta.last_row_id });
        }
      }

      if (p[2] === 'assignments') {
        if (m === 'GET') {
          const { results } = await DB.prepare('SELECT a.id,a.title,a.description,a.due_at,a.created_at,(SELECT COUNT(*) FROM submissions s WHERE s.assignment_id=a.id) AS submitted,s.text AS my_text,s.file_key AS my_file,s.grade AS my_grade,s.feedback AS my_feedback FROM assignments a LEFT JOIN submissions s ON s.assignment_id=a.id AND s.user_id=?2 WHERE a.group_id=?1 ORDER BY a.due_at DESC LIMIT 50').bind(gid, me.id).all();
          return J({ owner, assignments: results });
        }
        if (m === 'POST') {
          if (!owner) return E('الواجبات للمدرس صاحب المجموعة', 403);
          const title = str(body.title, 80), due = num(body.due_at);
          if (!title || !due) return E('اكتب عنوان الواجب وميعاد التسليم');
          const r = await DB.prepare('INSERT INTO assignments(group_id,title,description,due_at,user_id,created_at) VALUES(?,?,?,?,?,?)').bind(gid, title, str(body.description, 800), due, me.id, now).run();
          return J({ id: r.meta.last_row_id });
        }
      }

      if (p[2] === 'polls') {
        if (m === 'GET') {
          const { results } = await DB.prepare('SELECT p.id,p.question,p.options,p.user_id,(SELECT choice FROM poll_votes v WHERE v.poll_id=p.id AND v.user_id=?2) AS my FROM polls p WHERE p.group_id=?1 ORDER BY p.id DESC LIMIT 20').bind(gid, me.id).all();
          const out = [];
          for (const x of results) {
            const options = JSON.parse(x.options);
            const counts = options.map(() => 0);
            const { results: vs } = await DB.prepare('SELECT choice,COUNT(*) AS n FROM poll_votes WHERE poll_id=? GROUP BY choice').bind(x.id).all();
            vs.forEach(v => { if (counts[v.choice] !== undefined) counts[v.choice] = v.n; });
            out.push({ id: x.id, question: x.question, options, counts, my: x.my, mine: x.user_id === me.id });
          }
          return J({ polls: out });
        }
        if (m === 'POST') {
          if (!owner) return E('الاستطلاعات للمدرس صاحب المجموعة', 403);
          const question = str(body.question, 120), options = (Array.isArray(body.options) ? body.options : []).map(o => str(o, 60)).filter(Boolean).slice(0, 6);
          if (!question || options.length < 2) return E('اكتب سؤال وخيارين على الأقل');
          const r = await DB.prepare('INSERT INTO polls(group_id,question,options,user_id,created_at) VALUES(?,?,?,?,?)').bind(gid, question, JSON.stringify(options), me.id, now).run();
          return J({ id: r.meta.last_row_id });
        }
      }
    }
  }

  /* ---- polls vote, assignments submit/grade ---- */
  if (p[0] === 'polls' && p[2] === 'vote' && m === 'POST') {
    const pl = await DB.prepare('SELECT id,group_id,options FROM polls WHERE id=?').bind(num(p[1])).first();
    if (!pl || !(await isMember(DB, pl.group_id, me.id))) return E('الاستطلاع مش موجود', 404);
    const c = num(body.choice);
    if (c < 0 || c >= JSON.parse(pl.options).length) return E('خيار مش صحيح');
    await DB.prepare('INSERT INTO poll_votes(poll_id,user_id,choice) VALUES(?1,?2,?3) ON CONFLICT(poll_id,user_id) DO UPDATE SET choice=?3').bind(pl.id, me.id, c).run();
    return J({ ok: true });
  }
  if (p[0] === 'assignments') {
    const a = await DB.prepare('SELECT id,group_id,due_at FROM assignments WHERE id=?').bind(num(p[1])).first();
    if (!a || !(await isMember(DB, a.group_id, me.id))) return E('الواجب مش موجود', 404);
    const owner = await isOwner(DB, a.group_id, me.id);
    if (p[2] === 'submit' && m === 'POST') {
      if (owner) return E('ده واجبك انت', 400);
      const text = str(body.text, 2000), fk = str(body.file_key, 40);
      if (!text && !fk) return E('اكتب إجابتك أو ارفع ملف');
      if (fk && !(await ownFile(DB, fk, me.id, false))) return E('الملف مش صالح');
      await DB.prepare('INSERT INTO submissions(assignment_id,user_id,text,file_key,created_at) VALUES(?1,?2,?3,?4,?5) ON CONFLICT(assignment_id,user_id) DO UPDATE SET text=?3,file_key=?4,created_at=?5,grade=NULL,feedback=\'\'').bind(a.id, me.id, text, fk, now).run();
      return J({ ok: true, late: now > a.due_at });
    }
    if (p[2] === 'submissions' && m === 'GET') {
      if (!owner) return E('للمدرس بس', 403);
      const { results } = await DB.prepare('SELECT s.id,s.text,s.file_key,s.grade,s.feedback,s.created_at,u.name,f.name AS f_name,f.mime AS f_mime,f.storage AS f_storage FROM submissions s JOIN users u ON u.id=s.user_id LEFT JOIN files f ON f.key=s.file_key WHERE s.assignment_id=? ORDER BY s.id').bind(a.id).all();
      return J({ submissions: results.map(s => ({ id: s.id, name: s.name, text: s.text, grade: s.grade, feedback: s.feedback, created_at: s.created_at, late: s.created_at > a.due_at, file: fileOut(s.file_key, s.f_name, s.f_mime, s.f_storage) })) });
    }
  }
  if (p[0] === 'submissions' && p[2] === 'grade' && m === 'POST') {
    const grade = num(body.grade);
    if (body.grade === '' || body.grade === null || grade < 0 || grade > 100) return E('الدرجة من ٠ لـ ١٠٠');
    const r = await DB.prepare('UPDATE submissions SET grade=?1,feedback=?2 WHERE id=?3 AND assignment_id IN (SELECT a.id FROM assignments a WHERE a.user_id=?4)').bind(grade, str(body.feedback, 300), num(p[1]), me.id).run();
    return r.meta.changes ? J({ ok: true }) : E('مش موجود', 404);
  }

  /* ---- courses ---- */
  if (p[0] === 'courses') {
    if (p.length === 1 && m === 'GET') {
      const { results } = await DB.prepare('SELECT c.id,c.title,c.description,c.price,c.teacher_id,u.name AS teacher,(SELECT COUNT(*) FROM lessons l WHERE l.course_id=c.id) AS lessons,(SELECT COUNT(*) FROM progress pg JOIN lessons l2 ON l2.id=pg.lesson_id WHERE l2.course_id=c.id AND pg.user_id=?1) AS done,(SELECT status FROM enrollments e WHERE e.course_id=c.id AND e.user_id=?1) AS my_status FROM courses c JOIN users u ON u.id=c.teacher_id ORDER BY c.id DESC LIMIT 100').bind(me.id).all();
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
        const { results } = await DB.prepare('SELECT l.id,l.title,l.url,l.file_key,f.name AS f_name,f.mime AS f_mime,f.storage AS f_storage FROM lessons l LEFT JOIN files f ON f.key=l.file_key AND l.file_key<>\'\' WHERE l.course_id=? ORDER BY l.pos,l.id').bind(cid).all();
        const { results: dn } = await DB.prepare('SELECT pg.lesson_id FROM progress pg JOIN lessons l ON l.id=pg.lesson_id WHERE l.course_id=? AND pg.user_id=?').bind(cid, me.id).all();
        const out = { course: { id: c.id, title: c.title, description: c.description, price: c.price, pay_info: c.pay_info, teacher: c.teacher, teacher_id: c.teacher_id }, mine, access, my_status: en?.status || null, done: dn.map(x => x.lesson_id), lessons: results.map(l => access ? { id: l.id, title: l.title, url: l.url || undefined, file: fileOut(l.file_key, l.f_name, l.f_mime, l.f_storage) || undefined } : { id: l.id, title: l.title }) };
        if (mine) out.requests = (await DB.prepare("SELECT e.id,e.status,e.note,e.created_at,u.name FROM enrollments e JOIN users u ON u.id=e.user_id WHERE e.course_id=? AND e.status='pending' ORDER BY e.id").bind(cid).all()).results;
        return J(out);
      }
      if (p[2] === 'lessons' && p.length === 4 && m === 'DELETE') {
        if (!mine) return E('الكورس مش بتاعك', 403);
        const l = await DB.prepare('SELECT id,file_key FROM lessons WHERE id=? AND course_id=?').bind(num(p[3]), cid).first();
        if (!l) return E('الدرس مش موجود', 404);
        await DB.prepare('DELETE FROM lessons WHERE id=?').bind(l.id).run();
        await DB.prepare('DELETE FROM progress WHERE lesson_id=?').bind(l.id).run();
        await dropFile(env, l.file_key);
        return J({ ok: true });
      }
      if (p[2] === 'lessons' && p.length === 3 && m === 'POST') {
        if (!mine) return E('الكورس مش بتاعك', 403);
        const title = str(body.title, 80), u = str(body.url, 500), fk = str(body.file_key, 40);
        if (!title || (!isUrl(u) && !fk)) return E('اكتب عنوان الدرس ورابط صحيح يبدأ بـ http أو ارفع ملف');
        if (fk && !(await ownFile(DB, fk, me.id, false))) return E('الملف مش صالح');
        const pos = (await DB.prepare('SELECT COUNT(*) AS n FROM lessons WHERE course_id=?').bind(cid).first()).n;
        const r = await DB.prepare('INSERT INTO lessons(course_id,title,url,pos,file_key) VALUES(?,?,?,?,?)').bind(cid, title, isUrl(u) ? u : '', pos, fk).run();
        return J({ id: r.meta.last_row_id });
      }
      if (p[2] === 'lessons' && p.length === 5 && p[4] === 'done' && m === 'POST') {
        if (!access) return E('اشترك في الكورس الأول', 403);
        const lid = num(p[3]);
        if (!(await DB.prepare('SELECT 1 FROM lessons WHERE id=? AND course_id=?').bind(lid, cid).first())) return E('الدرس مش موجود', 404);
        if (body.done === false) await DB.prepare('DELETE FROM progress WHERE user_id=? AND lesson_id=?').bind(me.id, lid).run();
        else await DB.prepare('INSERT OR IGNORE INTO progress(user_id,lesson_id) VALUES(?,?)').bind(me.id, lid).run();
        return J({ ok: true });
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

  /* ---- library: books, notes, videos (link, text or uploaded file) ---- */
  if (p[0] === 'library') {
    if (p.length === 1 && m === 'GET') {
      const kind = ['book', 'note', 'video'].includes(url.searchParams.get('kind')) ? url.searchParams.get('kind') : null;
      const { results } = await DB.prepare('SELECT l.id,l.kind,l.title,l.subject,l.url,l.body,l.file_key,l.user_id,l.created_at,u.name AS author,f.name AS f_name,f.mime AS f_mime,f.storage AS f_storage FROM library l JOIN users u ON u.id=l.user_id LEFT JOIN files f ON f.key=l.file_key AND l.file_key<>\'\' WHERE (?1 IS NULL OR l.kind=?1) ORDER BY l.id DESC LIMIT 100').bind(kind).all();
      return J({ items: results.map(l => ({ id: l.id, kind: l.kind, title: l.title, subject: l.subject, url: l.url, body: l.body, user_id: l.user_id, created_at: l.created_at, author: l.author, file: fileOut(l.file_key, l.f_name, l.f_mime, l.f_storage) })) });
    }
    if (p.length === 1 && m === 'POST') {
      const kind = ['book', 'note', 'video'].includes(body.kind) ? body.kind : '';
      const title = str(body.title, 100), u = str(body.url, 500), text = str(body.body, 6000), fk = str(body.file_key, 40);
      if (!kind || !title) return E('اختار النوع واكتب العنوان');
      if (u && !isUrl(u)) return E('الرابط لازم يبدأ بـ http');
      if (fk && !(await ownFile(DB, fk, me.id, false))) return E('الملف مش صالح');
      if (kind !== 'note' && !u && !fk) return E('الكتب والفيديوهات محتاجة رابط أو ملف');
      if (kind === 'note' && !u && !text && !fk) return E('اكتب المذكرة أو حط رابطها أو ارفع ملف');
      const r = await DB.prepare('INSERT INTO library(kind,title,subject,url,body,file_key,user_id,created_at) VALUES(?,?,?,?,?,?,?,?)').bind(kind, title, str(body.subject, 30), u, text, fk, me.id, now).run();
      return J({ id: r.meta.last_row_id });
    }
    if (p.length === 2 && m === 'DELETE') {
      const it = await DB.prepare('SELECT file_key FROM library WHERE id=? AND user_id=?').bind(num(p[1]), me.id).first();
      if (!it) return E('مش موجود', 404);
      await DB.prepare('DELETE FROM library WHERE id=?').bind(num(p[1])).run();
      await dropFile(env, it.file_key);
      return J({ ok: true });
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
      if (gid && !(await isOwner(DB, gid, me.id))) return E('المجموعة دي مش بتاعتك', 403);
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
