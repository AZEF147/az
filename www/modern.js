/* Depth design layer: fonts, glass, 3D tilt, parallax and scroll entrances. Loaded last so it wins the cascade. */
(() => {
  const RM = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const font = document.createElement('link');
  font.rel = 'stylesheet';
  font.href = 'https://fonts.googleapis.com/css2?family=Alexandria:wght@500;700;800&family=Readex+Pro:wght@300;400;500;600&display=swap';
  document.head.appendChild(font);

  const st = document.createElement('style');
  st.textContent = `
  :root{--display:'Alexandria','Reem Kufi','Segoe UI',Tahoma,sans-serif;--body:'Readex Pro','IBM Plex Sans Arabic','Segoe UI',Tahoma,sans-serif}
  h1,h2{letter-spacing:-.01em}
  .fx{position:fixed;inset:-12%;z-index:0;pointer-events:none;overflow:hidden;translate:calc(var(--px,0)*1px) calc(var(--py,0)*1px);transition:translate .35s ease-out}
  .fx i{position:absolute;display:block;border-radius:50%;filter:blur(60px);opacity:.34;animation:drift 18s ease-in-out infinite alternate}
  .fx i:nth-child(1){width:52vmax;height:52vmax;top:-14vmax;right:-10vmax;background:var(--glow,#1d5248);opacity:.9}
  .fx i:nth-child(2){width:34vmax;height:34vmax;bottom:-8vmax;left:-10vmax;background:var(--sky);animation-delay:-6s;opacity:.2}
  .fx i:nth-child(3){width:26vmax;height:26vmax;top:38%;left:42%;background:var(--yellow);animation-delay:-11s;opacity:.12}
  @keyframes drift{to{transform:translate(8vmax,6vmax) scale(1.18)}}
  .card{border:1px solid rgba(255,255,255,.14);border-radius:24px;background:linear-gradient(150deg,rgba(255,255,255,.11),rgba(255,255,255,.025) 45%,rgba(0,0,0,.12)),var(--board2);box-shadow:inset 0 1px 0 rgba(255,255,255,.18),0 2px 4px rgba(0,0,0,.25),0 18px 34px -16px rgba(0,0,0,.65);transform-style:preserve-3d;position:relative}
  .card.tilt{transform:perspective(900px) rotateX(var(--rx)) rotateY(var(--ry)) translateZ(6px);transition:transform .12s ease-out}
  .card.tilt::after{content:"";position:absolute;inset:0;border-radius:inherit;pointer-events:none;background:radial-gradient(220px circle at var(--mx) var(--my),rgba(255,255,255,.16),transparent 70%)}
  .btn{border-radius:16px;box-shadow:inset 0 1px 0 rgba(255,255,255,.45),0 5px 0 rgba(0,0,0,.28),0 12px 22px -10px rgba(0,0,0,.6);background-image:linear-gradient(180deg,rgba(255,255,255,.28),rgba(255,255,255,0) 55%);translate:0 0;transition:translate .1s,box-shadow .1s,transform .15s}
  .btn:active{translate:0 4px;box-shadow:inset 0 1px 0 rgba(255,255,255,.3),0 1px 0 rgba(0,0,0,.28)}
  .btn.ghost{background-color:rgba(255,255,255,.07);box-shadow:inset 0 1px 0 rgba(255,255,255,.16),0 4px 0 rgba(0,0,0,.2)}
  input,select,textarea{border-radius:14px!important}
  #tabs{background:color-mix(in srgb,var(--board3,#133a34) 72%,transparent);-webkit-backdrop-filter:blur(18px) saturate(1.6);backdrop-filter:blur(18px) saturate(1.6);border:1px solid rgba(255,255,255,.18);box-shadow:inset 0 1px 0 rgba(255,255,255,.2),0 18px 40px -8px rgba(0,0,0,.7)}
  #tabs button{border-width:1px}
  #tabs button.on{background:linear-gradient(180deg,#fff,var(--chalk));box-shadow:0 6px 16px -4px rgba(245,242,232,.45);transform:translateY(-2px) scale(1.04)}
  .mbox{animation:flip .45s cubic-bezier(.2,.8,.2,1) backwards}
  @keyframes flip{from{opacity:0;transform:perspective(900px) rotateX(-18deg) translateY(40px) scale(.94)}}
  .msg{box-shadow:0 8px 16px -10px rgba(0,0,0,.6);border-radius:18px}
  .brand>:first-child{box-shadow:0 8px 18px -4px rgba(0,0,0,.6),inset 0 0 12px rgba(244,197,66,.25);animation:coin 7s ease-in-out infinite}
  @keyframes coin{0%,82%,100%{transform:perspective(400px) rotateY(0)}92%{transform:perspective(400px) rotateY(360deg)}}
  .rise3d{animation:rise3d .55s cubic-bezier(.2,.8,.2,1) backwards}
  @keyframes rise3d{from{opacity:0;transform:perspective(900px) translateY(36px) rotateX(14deg) scale(.96)}}
  @media (prefers-reduced-motion:reduce){.fx i,.brand>:first-child,.rise3d,.mbox{animation:none!important}.card.tilt{transform:none}}
  `;
  document.body.appendChild(st);

  const fx = document.createElement('div');
  fx.className = 'fx'; fx.setAttribute('aria-hidden', 'true'); fx.innerHTML = '<i></i><i></i><i></i>';
  document.body.prepend(fx);
  if (RM) return;

  // parallax: pointer on desktop, gyroscope on phones
  const depth = (x, y) => { fx.style.setProperty('--px', (x * 34).toFixed(1)); fx.style.setProperty('--py', (y * 34).toFixed(1)); };
  addEventListener('pointermove', e => depth(e.clientX / innerWidth - .5, e.clientY / innerHeight - .5), { passive: true });
  addEventListener('deviceorientation', e => {
    if (e.gamma === null) return;
    const c = v => Math.max(-.5, Math.min(.5, v / 50));
    depth(c(e.gamma), c(e.beta - 45));
  });

  // 3D tilt, skipping cards you type in so text never wobbles
  let cur = null;
  const flat = () => { if (cur) { cur.classList.remove('tilt'); cur = null; } };
  const tilt = e => {
    const c = e.target.closest && e.target.closest('.card');
    if (!c || c.querySelector('input,textarea,select,#chat') || c.closest('.modal')) return flat();
    if (c !== cur) flat();
    const r = c.getBoundingClientRect(), x = (e.clientX - r.left) / r.width, y = (e.clientY - r.top) / r.height;
    const max = r.width > 500 ? 4 : 8;
    c.style.setProperty('--rx', ((.5 - y) * max).toFixed(2) + 'deg');
    c.style.setProperty('--ry', ((x - .5) * max).toFixed(2) + 'deg');
    c.style.setProperty('--mx', (x * 100) + '%'); c.style.setProperty('--my', (y * 100) + '%');
    c.classList.add('tilt'); cur = c;
  };
  addEventListener('pointermove', tilt, { passive: true });
  addEventListener('pointerdown', tilt, { passive: true });
  ['pointercancel', 'scroll'].forEach(n => addEventListener(n, flat, { passive: true }));
  addEventListener('pointerup', e => { if (e.pointerType !== 'mouse') flat(); });

  // cards rise into place as they scroll into view
  const io = new IntersectionObserver(list => {
    let i = 0;
    list.forEach(x => {
      if (!x.isIntersecting) return;
      const c = x.target; io.unobserve(c);
      c.style.animationDelay = (i++ * 70) + 'ms'; c.classList.add('rise3d');
      c.addEventListener('animationend', () => { c.classList.remove('rise3d'); c.style.animationDelay = ''; }, { once: true });
    });
  }, { threshold: .08 });
  const watch = n => { if (n.nodeType !== 1) return; if (n.matches('.card')) io.observe(n); n.querySelectorAll('.card').forEach(c => io.observe(c)); };
  watch(document.body);
  new MutationObserver(m => m.forEach(r => r.addedNodes.forEach(watch))).observe(document.querySelector('.app'), { childList: true, subtree: true });
})();
