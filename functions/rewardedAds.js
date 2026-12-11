"use strict";
const {onCall,onRequest,HttpsError}=require("firebase-functions/v2/https");
const {getFirestore}=require("firebase-admin/firestore");
const {logger}=require("firebase-functions");
const {parseSignedQuery,verifyQuery,createRewardService}=require("./rewardCore");
const clans=require("./rewardClans.json");
const db=getFirestore(),service=createRewardService({db,clans});
const region="asia-east1";
function authenticated(request){if(!request.auth || request.auth.token.firebase?.sign_in_provider==="anonymous")throw new HttpsError("unauthenticated","請先登入後再觀看獎勵廣告。");return request.auth.uid;}
function callable(handler){return onCall({region,maxInstances:5},async request=>{try{return await handler(request,authenticated(request));}catch(error){if(error instanceof HttpsError)throw error;throw new HttpsError(["invalid-argument","permission-denied","failed-precondition","already-exists","not-found"].includes(error.code)?error.code:"internal",error.code?error.message:"處理失敗，請稍後再試。");}});}
exports.prepareRewardedAd=callable(async(request,uid)=>{
 const config=(await db.doc("app_config/rewarded_ads").get()).data();
 if(!config?.enabled)throw new HttpsError("failed-precondition","獎勵廣告尚未開放，請稍後再試。");
 const unit=request.data?.purpose==="clanChange"?config.clanUnitId:config.dailyUnitId;
 if(typeof unit!=="string" || !/^ca-app-pub-\d{16}\/\d{10}$/.test(unit) || unit.startsWith("ca-app-pub-3940256099942544/"))throw new HttpsError("failed-precondition","廣告設定尚未完成。");
 return service.prepare(uid,request.data?.purpose,request.data?.clanId,unit);
});
exports.completeInterstitialClanChange=callable((request,uid)=>service.completeClanChange(uid,request.data?.sessionId));
exports.rewardedAdStatus=callable((request,uid)=>service.status(uid,request.data?.sessionId));
exports.rewardedAdDailyStatus=callable((request,uid)=>service.dailyStatus(uid));
exports.cancelRewardedAd=callable((request,uid)=>service.cancel(uid,request.data?.sessionId));
let cachedKeys,cachedAt=0,refresh;
async function keyFor(id){
 if(cachedKeys?.has(id) && Date.now()-cachedAt<12*3600000)return cachedKeys.get(id);
 if(!refresh)refresh=(async()=>{const response=await fetch("https://www.gstatic.com/admob/reward/verifier-keys.json",{signal:AbortSignal.timeout(10000)});if(!response.ok)throw Error("Key server unavailable");const body=await response.json();const keys=new Map((body.keys||[]).filter(k=>k.pem && k.keyId!==undefined).map(k=>[String(k.keyId),k.pem]));if(!keys.size)throw Error("No verifier keys");cachedKeys=keys;cachedAt=Date.now();})().finally(()=>{refresh=null;});
 await refresh;if(!cachedKeys.has(id))throw Object.assign(Error("Unknown signing key"),{code:"permission-denied"});return cachedKeys.get(id);
}
exports.admobRewardCallback=onRequest({region,maxInstances:5,invoker:"public"},async(req,res)=>{
 if(req.method!=="GET"){res.status(405).send("GET required");return;}
 try{
  const raw=req.originalUrl.split("?").slice(1).join("?"),parsed=parseSignedQuery(raw);
  const event=verifyQuery(raw,await keyFor(parsed.keyId));
  // AdMob's console can validate the signed endpoint without granting a real reward.
  if(event.uid === "admob-console-test" && event.sessionId === "admob-console-test") {
    res.status(200).send("Verification test OK; no reward issued");return;
  }
  await service.reward(event);res.status(200).send("OK");
 }catch(error){logger.warn("Reward callback rejected",{code:error.code||"unavailable"});res.status(error.code?400:503).send("Verification failed");}
});
