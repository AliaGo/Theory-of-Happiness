#!/usr/bin/env node

/**
 * 續日本百名城座標補齊工具
 *
 * 預設只建立 castleCon100.geocoded.json，保留原始資料。
 * 確認結果後加上 --apply 才會覆蓋 castleCon100.json。
 */

import fs from "node:fs/promises";
import https from "node:https";
import path from "node:path";
import { fileURLToPath } from "node:url";

const toolDirectory = path.dirname(fileURLToPath(import.meta.url));
const projectDirectory = path.resolve(toolDirectory, "..");
const sourcePath = path.join(projectDirectory, "TOH", "Resourses", "Data", "castleCon100.json");
const previewPath = path.join(projectDirectory, "TOH", "Resourses", "Data", "castleCon100.geocoded.json");
const progressPath = path.join(projectDirectory, "TOH", "Resourses", "Data", "castleCon100.coordinate-progress.json");
const shouldApply = process.argv.includes("--apply");
const shouldResetPreview = process.argv.includes("--reset");
const requestDelayMs = 800;

const sleep = (milliseconds) => new Promise((resolve) => setTimeout(resolve, milliseconds));

function hasValidCoordinates(castle) {
  const { latitude, longitude } = castle.coordinates ?? {};
  return Number.isFinite(latitude) && Number.isFinite(longitude);
}

function addressCandidates(castle) {
  return [...new Set([
    castle.address,
    castle.officialLocation,
    castle.city && castle.name ? castle.city + castle.name : null
  ].filter((value) => typeof value === "string" && value.trim().length > 0))]
}

async function geocode(candidate) {
  const endpoint = new URL("https://msearch.gsi.go.jp/address-search/AddressSearch");
  endpoint.searchParams.set("q", candidate);

  const results = await requestJSON(endpoint);
  const [longitude, latitude] = results?.[0]?.geometry?.coordinates ?? [];
  if (!Number.isFinite(latitude) || !Number.isFinite(longitude)) return null;

  return { latitude, longitude };
}

function requestJSON(url) {
  return new Promise((resolve, reject) => {
    const request = https.get(url, {
      headers: { "User-Agent": "TOH-CastleCoordinateTool/1.0" }
    }, (response) => {
      let body = "";
      response.setEncoding("utf8");
      response.on("data", (chunk) => { body += chunk; });
      response.on("end", () => {
        if (response.statusCode < 200 || response.statusCode >= 300) {
          reject(new Error("地址服務回應 " + response.statusCode));
          return;
        }
        try {
          resolve(JSON.parse(body));
        } catch {
          reject(new Error("地址服務回傳了無法讀取的資料"));
        }
      });
    });
    request.on("error", reject);
    request.setTimeout(15_000, () => request.destroy(new Error("地址查詢逾時")));
  });
}

async function main() {
  if (shouldResetPreview) {
    await fs.rm(progressPath, { force: true });
  }

  let processedIds = new Set();
  try {
    const progress = JSON.parse(await fs.readFile(progressPath, "utf8"));
    processedIds = new Set(progress.processedIds ?? []);
  } catch {
    // 第一次執行時尚未建立進度檔。
  }
  const saveProgress = () => fs.writeFile(
    progressPath,
    JSON.stringify({ processedIds: [...processedIds] }, null, 2) + "\n"
  );

  let inputPath = sourcePath;
  if (!shouldResetPreview) {
    try {
      const [sourceInfo, previewInfo] = await Promise.all([fs.stat(sourcePath), fs.stat(previewPath)]);
      if (previewInfo.mtimeMs >= sourceInfo.mtimeMs) {
        inputPath = previewPath;
      }
    } catch {
      // 第一次執行時尚未建立預覽檔，直接使用正式資料。
    }
  }

  const castles = JSON.parse(await fs.readFile(inputPath, "utf8"));
  const failures = [];
  let updatedCount = 0;
  let preservedCount = 0;
  await fs.writeFile(previewPath, JSON.stringify(castles, null, 2) + "\n");

  for (const [index, castle] of castles.entries()) {
    const progress = "[" + (index + 1) + "/" + castles.length + "] " + castle.name;
    if (processedIds.has(castle.id)) {
      console.log(progress + "：已處理，略過");
      continue;
    }
    if (hasValidCoordinates(castle)) {
      preservedCount += 1;
      console.log(progress + "：保留既有座標");
      processedIds.add(castle.id);
      await saveProgress();
      continue;
    }

    let coordinate = null;
    for (const candidate of addressCandidates(castle)) {
      try {
        coordinate = await geocode(candidate);
      } catch {
        // 網路短暫失敗時改試下一個較短的地址。
      }
      if (coordinate) break;
      await sleep(requestDelayMs);
    }

    if (coordinate) {
      castle.coordinates = coordinate;
      updatedCount += 1;
      console.log(progress + "：" + coordinate.latitude + ", " + coordinate.longitude);
    } else {
      failures.push({ id: castle.id, name: castle.name, address: castle.address });
      console.log(progress + "：找不到座標");
    }

    processedIds.add(castle.id);
    await fs.writeFile(previewPath, JSON.stringify(castles, null, 2) + "\n");
    await saveProgress();
    await sleep(requestDelayMs);
  }

  const output = JSON.stringify(castles, null, 2) + "\n";
  await fs.writeFile(previewPath, output);

  if (shouldApply) {
    await fs.writeFile(sourcePath, output);
  }

  console.log("\n完成");
  console.log("新補座標：" + updatedCount + " 筆；保留既有：" + preservedCount + " 筆；需人工確認：" + failures.length + " 筆。");
  console.log("輸出檔：" + (shouldApply ? sourcePath : previewPath));
  if (failures.length) {
    console.log("需人工確認：");
    failures.forEach((castle) => console.log("- " + castle.id + " " + castle.name + "（" + castle.address + "）"));
  }
}

main().catch((error) => {
  console.error("座標補齊失敗：", error);
  process.exitCode = 1;
});
