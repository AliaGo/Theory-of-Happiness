// 測試資料只寫入 castles_test_continued。預設預覽；加 --apply 才上傳。
const path = require("path");
const fs = require("fs");
const importerDir = "/Users/User/Downloads/firestore-import-json-master";
const dataPath = path.join(__dirname, "../TOH/Resourses/Data/castleCon100.json");
const data = JSON.parse(fs.readFileSync(dataPath, "utf8"));
const ids = data.map((castle) => castle.id);
if (data.length !== 100 || new Set(ids).size !== 100 ||
    ids.some((id) => !Number.isInteger(id) || id < 101 || id > 200) ||
    data.some((castle) => castle.isPublished !== false || castle.castleSeries !== "continued")) {
  throw new Error("資料不符合續百名城測試條件，已停止。");
}
console.log("目標：castles_test_continued，100 筆（101～200），未公開。");
if (!process.argv.includes("--apply")) {
  console.log("預覽完成；要上傳請加 --apply。");
  process.exit(0);
}
const { createRequire } = require("module");
const importerRequire = createRequire(path.join(importerDir, "index.js"));
const { initializeApp, cert } = importerRequire("firebase-admin/app");
const { getFirestore } = importerRequire("firebase-admin/firestore");
const serviceAccount = require(path.join(importerDir, "serviceAccountKey.json"));
if (serviceAccount.project_id !== "theoryofhappiness2024") {
  throw new Error("Firebase 專案不是預期的 theoryofhappiness2024，已停止。");
}
initializeApp({ credential: cert(serviceAccount), projectId: serviceAccount.project_id });
async function main() {
  const db = getFirestore();
  const collection = db.collection("castles_test_continued");
  const refs = data.map((castle) => collection.doc(String(castle.id)));
  const existing = await db.getAll(...refs);
  const conflicts = existing.filter((snapshot) => snapshot.exists).map((snapshot) => snapshot.id);
  if (conflicts.length) throw new Error("測試集合已有資料，為避免覆蓋而停止：" + conflicts.join(", "));
  const batch = db.batch();
  data.forEach((castle, index) => batch.create(refs[index], castle));
  await batch.commit();
  console.log("完成：已建立 100 筆續百名城測試資料。");
}
main().catch((error) => { console.error("匯入失敗：", error.message); process.exitCode = 1; });
