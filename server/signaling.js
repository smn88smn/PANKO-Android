// WebSocket rendezvous/signaling relay only; game packets use WebRTC DataChannel.
const WebSocket = require("ws");
const wss = new WebSocket.Server({ port: process.env.PORT || 8787 });
const rooms = new Map();
const MAX_PENDING = 80;
function send(ws, data){ if(ws && ws.readyState===WebSocket.OPEN) ws.send(JSON.stringify(data)); }
function peerOf(room, ws){ return room.host===ws ? room.guest : room.host; }
wss.on("connection", ws => {
  ws.on("message", raw => {
    let m; try { m=JSON.parse(raw.toString()); } catch { return; }
    if(!m.room || typeof m.room!=="string" || m.room.length>32) return;
    if(m.type==="join"){
      let room=rooms.get(m.room);
      if(!room){room={host:null,guest:null,pending:[]};rooms.set(m.room,room);}
      if(m.role==="host"){
        if(room.host && room.host.readyState===WebSocket.OPEN) return send(ws,{type:"error",message:"room already hosted"});
        room.host=ws; ws.role="host";
      } else {
        if(!room.host || room.host.readyState!==WebSocket.OPEN) return send(ws,{type:"error",message:"host not found"});
        if(room.guest && room.guest.readyState===WebSocket.OPEN) return send(ws,{type:"error",message:"room full"});
        room.guest=ws; ws.role="guest";
      }
      ws.room=m.room; send(ws,{type:"joined",room:m.room,role:ws.role});
      if(room.host && room.guest){
        const queued=room.pending.splice(0);
        for(const item of queued) send(item.from==="host"?room.guest:room.host,item.data);
        if(ws.role==="guest") send(room.host,{type:"peer",room:m.room});
      }
      return;
    }
    const room=rooms.get(m.room); if(!room || !ws.role) return;
    const peer=peerOf(room,ws);
    if(peer && peer.readyState===WebSocket.OPEN) send(peer,m);
    else if(["offer","answer","candidate"].includes(m.type) && room.pending.length<MAX_PENDING)
      room.pending.push({from:ws.role,data:m});
  });
  ws.on("close",()=>{
    const r=rooms.get(ws.room); if(!r)return;
    if(r.host===ws)r.host=null;if(r.guest===ws)r.guest=null;
    if(!r.host&&!r.guest)rooms.delete(ws.room);
    else send(r.host||r.guest,{type:"peer-left",room:ws.room});
  });
});
console.log("PANKO signaling server on",process.env.PORT||8787);
