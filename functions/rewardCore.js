"use strict";
const crypto = require("node:crypto");
const DAY_ZONE = "Asia/Taipei";
function dayKey(date) {
  const parts = new Intl.DateTimeFormat("en-CA", {timeZone: DAY_ZONE, year:"numeric",month:"2-digit",day:"2-digit"}).formatToParts(date);
  const value = type => parts.find(p => p.type === type).value;
  return `${value("year")}-${value("month")}-${value("day")}`;
}
function failure(code, message) { const error = new Error(message); error.code = code; return error; }
function parseSignedQuery(raw) {
  if (typeof raw !== "string" || raw.length > 16000) throw failure("invalid-argument", "Invalid callback");
  const start = raw.indexOf("&signature=");
  if (start < 1) throw failure("invalid-argument", "Missing signature");
  const data = raw.slice(0,start), tail = new URLSearchParams(raw.slice(start+1));
  const params = new URLSearchParams(data);
  if ([...tail.keys()].join(",") !== "signature,key_id") throw failure("invalid-argument", "Invalid signature fields");
  for (const key of params.keys()) if (params.getAll(key).length !== 1) throw failure("invalid-argument", "Duplicate fields");
  if ([...tail.keys()].some(k => params.has(k))) throw failure("invalid-argument", "Unsigned fields");
  return {data, signature:tail.get("signature"), keyId:tail.get("key_id"), params};
}
function verifyQuery(raw, publicKey) {
  const parsed = parseSignedQuery(raw);
  if (!parsed.signature || !/^[A-Za-z0-9_-]+={0,2}$/.test(parsed.signature) ||
      !crypto.verify("sha256",Buffer.from(parsed.data),publicKey,Buffer.from(parsed.signature,"base64url"))) {
    throw failure("permission-denied", "Invalid signature");
  }
  const p = parsed.params;
  const timestamp = Number(p.get("timestamp"));
  if (!Number.isSafeInteger(timestamp) || !p.get("transaction_id") || !p.get("user_id") || !p.get("custom_data") || !p.get("ad_unit")) {
    throw failure("invalid-argument", "Incomplete callback");
  }
  return {transactionId:p.get("transaction_id"), uid:p.get("user_id"), sessionId:p.get("custom_data"), adUnit:p.get("ad_unit"), timestamp};
}
function validUnit(actual, expected) {
  return typeof expected === "string" && (actual === expected || actual === expected.split("/").pop());
}
function createRewardService({db, clans, now = () => Date.now(), uuid = crypto.randomUUID}) {
  const sessionRef = id => {
    if (typeof id !== "string" || !/^[a-f0-9-]{36}$/.test(id)) throw failure("invalid-argument", "Invalid session");
    return db.collection("rewarded_ad_sessions").doc(id);
  };
  const slotRef = (uid,purpose,day) => db.doc(`users/${uid}/reward_state/${purpose === "dailyPoint" ? "daily_"+day : "clanChange"}`);
  async function prepare(uid, purpose, clanId, adUnit) {
    if (!["dailyPoint","clanChange"].includes(purpose)) throw failure("invalid-argument", "未知的廣告獎勵。");
    if (purpose === "clanChange" && !clans[clanId]) throw failure("invalid-argument", "請選擇有效的家族。");
    const createdAt=now(), day=dayKey(new Date(createdAt)), id=uuid();
    const ref=sessionRef(id), slot=slotRef(uid,purpose,day), user=db.doc(`users/${uid}`);
    await db.runTransaction(async tx => {
      const [u,s]=await Promise.all([tx.get(user),tx.get(slot)]);
      if (!u.exists) throw failure("failed-precondition", "請先完成個人資料。");
      if (purpose === "clanChange" && !u.data().samurai_clan) throw failure("failed-precondition", "首次選擇家族不需要廣告。");
      if (purpose === "clanChange" && u.data().samurai_clan === clans[clanId].name) throw failure("already-exists", "目前已屬於這個家族。");
      if (purpose === "dailyPoint" && s.data()?.status === "rewarded") throw failure("already-exists", "今天已領取 1 點，明天再來吧！");
      if (s.data()?.status === "pending" && s.data().expiresAt > createdAt) throw failure("already-exists", "前一次廣告仍在驗證中，請稍後確認。");
      const session={uid,purpose,clanId:purpose === "clanChange" ? clanId : null,day,status:"pending",createdAt,expiresAt:createdAt+60*60*1000,adUnit};
      tx.create(ref,session);
      tx.set(slot,{sessionId:id,status:"pending",expiresAt:session.expiresAt});
    });
    return {sessionId:id,adUnitId:adUnit};
  }
  async function cancel(uid,id) {
    const ref=sessionRef(id);
    await db.runTransaction(async tx=>{
      const s=await tx.get(ref);if(!s.exists || s.data().uid!==uid) throw failure("permission-denied","找不到廣告紀錄。");
      const data=s.data(),slot=slotRef(uid,data.purpose,data.day);const claim=await tx.get(slot);
      if(data.status!=="pending")return;
      tx.update(ref,{status:"cancelled"});
      if(claim.data()?.sessionId===id)tx.delete(slot);
    });return {cancelled:true};
  }
  async function status(uid,id) {
    const s=await sessionRef(id).get();if(!s.exists || s.data().uid!==uid)throw failure("permission-denied","找不到廣告紀錄。");
    const data=s.data();
    return {status:data.status === "pending" && now()>data.expiresAt ? "expired" : data.status,purpose:data.purpose,clanId:data.clanId};
  }
  async function dailyStatus(uid) {
    const slot=await slotRef(uid,"dailyPoint",dayKey(new Date(now()))).get(),data=slot.data();
    return {claimed:data?.status==="rewarded",pendingSessionId:data?.status==="pending" && data.expiresAt>now() ? data.sessionId : null};
  }
  // Standard interstitials have no Google SSV reward proof. This endpoint authenticates
  // and applies a server-bound family choice after the client's dismissal callback.
  // It never awards points or consumes the daily rewarded-ad allowance.
  async function completeClanChange(uid,id) {
    const ref=sessionRef(id);
    return db.runTransaction(async tx=>{
      const s=await tx.get(ref);
      if(!s.exists || s.data().uid!==uid || s.data().purpose!=="clanChange")throw failure("permission-denied","Invalid clan session");
      const data=s.data();if(data.status==="rewarded")return {changed:true};
      const slot=slotRef(uid,"clanChange",data.day),user=db.doc(`users/${uid}`);
      const [claim,u]=await Promise.all([tx.get(slot),tx.get(user)]);
      if(data.status!=="pending" || claim.data()?.sessionId!==id || !u.exists)throw failure("failed-precondition","這次家族變更已失效，請重新選擇。");
      const clan=clans[data.clanId];if(!clan)throw failure("failed-precondition","Invalid clan");
      tx.update(user,{samurai_clan:clan.name,kamon_name:clan.kamonName,onboarding_complete:true});
      tx.set(db.doc(`leaderboard_profiles/${uid}`),{nickname:u.data().userNickname ?? "攻城者",photoUrl:u.data().profile_image_path_url ?? "",samuraiClan:clan.name,kamonName:clan.kamonName,updatedAt:new Date(now())},{merge:true});
      tx.update(ref,{status:"rewarded",completedAt:now()});tx.set(slot,{sessionId:id,status:"rewarded",completedAt:now()});return {changed:true};
    });
  }
  async function reward(event) {
    const ref=sessionRef(event.sessionId);
    const receiptId=crypto.createHash("sha256").update(event.transactionId).digest("hex"),receipt=db.doc(`rewarded_ad_receipts/${receiptId}`);
    return db.runTransaction(async tx=>{
      const [s,r]=await Promise.all([tx.get(ref),tx.get(receipt)]);
      if(r.exists){if(r.data().sessionId!==event.sessionId || r.data().uid!==event.uid)throw failure("permission-denied","Receipt mismatch");return {duplicate:true};}
      if(!s.exists)throw failure("not-found","Unknown session");const data=s.data();
      if(data.purpose!=="dailyPoint")throw failure("permission-denied","Only rewarded daily points use SSV");
      if(data.uid!==event.uid || !validUnit(event.adUnit,data.adUnit))throw failure("permission-denied","Reward mismatch");
      if(data.status==="rewarded")return {duplicate:true};
      if(data.status!=="pending" || event.timestamp < data.createdAt-60000 || event.timestamp>data.expiresAt || event.timestamp>now()+5*60000)throw failure("failed-precondition","Invalid reward session");
      const slot=slotRef(data.uid,data.purpose,data.day),user=db.doc(`users/${data.uid}`);
      const [claim,u]=await Promise.all([tx.get(slot),tx.get(user)]);
      if(!u.exists || claim.data()?.sessionId!==event.sessionId || claim.data()?.status!=="pending")throw failure("failed-precondition","Reward already resolved");
      const points=u.data().points ?? 0;if(!Number.isSafeInteger(points) || points<0 || points>=Number.MAX_SAFE_INTEGER)throw failure("failed-precondition","Invalid balance");
      tx.update(user,{points:points+1});
      tx.update(ref,{status:"rewarded",transactionId:event.transactionId,rewardedAt:now()});
      tx.set(slot,{sessionId:event.sessionId,status:"rewarded",rewardedAt:now()});
      tx.create(receipt,{uid:data.uid,sessionId:event.sessionId,purpose:data.purpose,createdAt:now()});
      return {rewarded:true};
    });
  }
  return {prepare,cancel,status,dailyStatus,completeClanChange,reward};
}
module.exports={dayKey,parseSignedQuery,verifyQuery,validUnit,createRewardService};
