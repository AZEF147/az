// بيتأكد إن سيرفر الأوض بيوصّل بين اتنين
const URL = "wss://az-football-rooms.az-future-studio.workers.dev/room/" + Math.floor(10000 + Math.random() * 89999);
const open = (role) => new Promise((ok, no) => {
  const ws = new WebSocket(`${URL}?role=${role}`);
  ws.got = [];
  ws.onmessage = (e) => ws.got.push(e.data);
  ws.onopen = () => ok(ws);
  ws.onerror = () => no(new Error("cannot connect as " + role));
});
const wait = () => new Promise((r) => setTimeout(r, 1500));
const host = await open("host");
const guest = await open("guest");
guest.send("ping"); host.send("pong"); await wait();
console.log("host got", host.got, "guest got", guest.got);
const good = host.got.includes("ping") && guest.got.includes("pong");
guest.close(); await wait();
console.log("after leave", host.got.at(-1));
host.close();
if (!good) process.exit(1);
console.log("rooms server OK");
