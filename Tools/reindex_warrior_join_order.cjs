// 預設僅預覽。--apply 才重排會員編號並建立計數器；--backup 必須指定新備份檔。
const fs = require("fs");
const path = require("path");
const { createRequire } = require("module");
const importer = "/Users/User/Downloads/firestore-import-json-master";
const admin = createRequire(path.join(importer, "index.js"));
const { initializeApp, cert } = admin("firebase-admin/app");
const { getFirestore } = admin("firebase-admin/firestore");
const key = importerRequireKey();
function importerRequireKey() {
  const serviceAccount = require(path.join(importer, "serviceAccountKey.json"));
  if (serviceAccount.project_id !== "theoryofhappiness2024") throw new Error("Firebase 專案不符，已停止。");
  return serviceAccount;
}
initializeApp({ credential: cert(key), projectId: key.project_id });
const db = getFirestore();
const counter = db.doc("app_counters/warrior_join_order");
const args = process.argv.slice(2);
const apply = args.includes("--apply");
function ordered(snapshot) {
  const users = snapshot.docs.map((doc) => {
    const data = doc.data();
    if (!data.date_created || typeof data.date_created.toMillis !== "function") {
      throw new Error("存在缺少有效加入日期的會員，已停止；請人工檢查。");
    }
    return { ref: doc.ref, uid: doc.id, joined: data.date_created.toMillis(), oldRanking: data.ranking ?? null };
  });
  return users.sort((a, b) => a.joined - b.joined || a.uid.localeCompare(b.uid));
}
async function main() {
  const users = ordered(await db.collection("users").get());
  if (users.length === 0 || users.length > 400) throw new Error("會員數不在安全範圍內，已停止。");
  const counterSnapshot = await counter.get();
  if (counterSnapshot.exists) throw new Error("序號計數器已存在；避免重編，已停止。");
  console.log("預覽：依 date_created 由早至晚排列，共 " + users.length + " 位；同一時間以帳號 ID 決定順序。");
  if (!apply) { console.log("未寫入資料。確認後可加 --apply --backup <新備份檔路徑>。"); return; }
  const backupIndex = args.indexOf("--backup");
  const backupPath = backupIndex >= 0 ? args[backupIndex + 1] : null;
  if (!backupPath || backupPath.startsWith("--")) throw new Error("請使用 --backup 指定尚不存在的備份檔路徑。");
  fs.writeFileSync(backupPath, JSON.stringify({
    projectId: key.project_id,
    capturedAt: new Date().toISOString(),
    users: users.map((user) => ({ uid: user.uid, dateCreatedMillis: user.joined, ranking: user.oldRanking }))
  }, null, 2), { flag: "wx", mode: 0o600 });
  await db.runTransaction(async (tx) => {
    const [currentSnapshot, currentCounter] = await Promise.all([
      tx.get(db.collection("users")), tx.get(counter)
    ]);
    if (currentCounter.exists) throw new Error("序號計數器已存在，已停止。");
    const current = ordered(currentSnapshot);
    if (current.length !== users.length || current.some((user, i) =>
      user.uid !== users[i].uid || user.joined !== users[i].joined || user.oldRanking !== users[i].oldRanking)) {
      throw new Error("會員資料在預覽或備份後已變動，請重新檢查再執行。");
    }
    current.forEach((user, i) => tx.update(user.ref, { ranking: i + 1 }));
    tx.create(counter, { ready: true, lastNumber: current.length, lastUserId: "" });
  });
  console.log("已完成 " + users.length + " 位會員重編及計數器初始化；備份已保存至 " + backupPath);
}
main().catch((error) => { console.error("處理失敗：" + error.message); process.exitCode = 1; });
