// أوض اللعب أونلاين: السيرفر بينقل الرسايل بين صاحب الأوضة والضيف وبس
import { DurableObject } from "cloudflare:workers";

export class Room extends DurableObject {
  async fetch(request) {
    const role = new URL(request.url).searchParams.get("role");
    const open = (tag) => this.ctx.getWebSockets(tag).filter((s) => s.readyState === 1);
    if (role !== "host" && role !== "guest") return new Response("bad role", { status: 400 });
    if (open(role).length > 0) return new Response("taken", { status: 409 });
    if (role === "guest" && open("host").length === 0) return new Response("no room", { status: 404 });
    const [client, server] = Object.values(new WebSocketPair());
    this.ctx.acceptWebSocket(server, [role]);
    if (role === "guest") server.send(JSON.stringify({ t: "joined" }));
    return new Response(null, { status: 101, webSocket: client });
  }

  other(ws) {
    const mine = this.ctx.getTags(ws)[0];
    return this.ctx.getWebSockets(mine === "host" ? "guest" : "host");
  }

  webSocketMessage(ws, message) {
    if (typeof message !== "string" || message.length > 65536) return ws.close(1009, "too big");
    for (const peer of this.other(ws)) {
      try { peer.send(message); } catch {}
    }
  }

  webSocketClose(ws) {
    for (const peer of this.other(ws)) {
      try { peer.send(JSON.stringify({ t: "left" })); } catch {}
    }
    try { ws.close(1000); } catch {}
  }

  webSocketError(ws) { this.webSocketClose(ws); }
}

export default {
  async fetch(request, env) {
    const match = new URL(request.url).pathname.match(/^\/room\/(\d{5})$/);
    if (!match) return new Response("AZ FOOTBALL rooms");
    if (request.headers.get("Upgrade") !== "websocket") return new Response("websocket only", { status: 426 });
    return env.ROOMS.get(env.ROOMS.idFromName(match[1])).fetch(request);
  },
};
