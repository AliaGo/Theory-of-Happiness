#!/usr/bin/env node

/**
 * 從日本100名城ガイド的續百名城分頁擷取城堡介紹。
 *
 * 預設只建立 castleCon100.described.json，保留原始資料。
 * 確認結果後加上 --apply 才會覆蓋 castleCon100.json。
 */

import fs from "node:fs/promises";
import https from "node:https";
import path from "node:path";
import { fileURLToPath } from "node:url";

const toolDirectory = path.dirname(fileURLToPath(import.meta.url));
const projectDirectory = path.resolve(toolDirectory, "..");
const sourcePath = path.join(projectDirectory, "TOH", "Resourses", "Data", "castleCon100.json");
const previewPath = path.join(projectDirectory, "TOH", "Resourses", "Data", "castleCon100.described.json");
const progressPath = path.join(projectDirectory, "TOH", "Resourses", "Data", "castleCon100.description-progress.json");
const shouldApply = process.argv.includes("--apply");
const shouldResetPreview = process.argv.includes("--reset");
const requestDelayMs = 1_200;

const sleep = (milliseconds) => new Promise((resolve) => setTimeout(resolve, milliseconds));

function needsDescription(castle) {
  return !castle.description || castle.description.trim() === "暫無歷史介紹";
}

function decodeEntities(value) {
  const named = {
    "&amp;": "&",
    "&lt;": "<",
    "&gt;": ">",
    "&quot;": "\"",
    "&#039;": "'",
    "&nbsp;": " "
  };

  return value
    .replace(/&(amp|lt|gt|quot|nbsp);|&#039;/g, (entity) => named[entity] ?? entity)
    .replace(/&#(\d+);/g, (_, code) => String.fromCodePoint(Number(code)))
    .replace(/&#x([0-9a-f]+);/gi, (_, code) => String.fromCodePoint(parseInt(code, 16)));
}

function plainText(html) {
  return decodeEntities(
    html
      .replace(/<br\s*\/?>/gi, "\n")
      .replace(/<[^>]+>/g, "")
      .replace(/\s+/g, " ")
      .trim()
  );
}

function extractDescription(html) {
  // 城堡頁的介紹都位於 div.article 內、第一個 h3 之前。
  const articleMatch = html.match(/<div[^>]+class=["'][^"']*\barticle\b[^"']*["'][^>]*>([\s\S]*)/i);
  if (!articleMatch) return null;

  const introduction = articleMatch[1].split(/<h3\b/i)[0];
  const paragraphs = [...introduction.matchAll(/<p\b[^>]*>([\s\S]*?)<\/p>/gi)]
    .map((match) => plainText(match[1]))
    .filter((text) => text.length >= 25);

  return paragraphs.length ? paragraphs.join("\n\n") : null;
}

function requestText(url) {
  return new Promise((resolve, reject) => {
    const request = https.get(url, {
      headers: {
        "User-Agent": "TOH-CastleDescriptionTool/1.0 (personal travel guide)",
        "Accept-Language": "ja,en;q=0.8"
      }
    }, (response) => {
      let body = "";
      response.setEncoding("utf8");
      response.on("data", (chunk) => { body += chunk; });
      response.on("end", () => {
        if (response.statusCode < 200 || response.statusCode >= 300) {
          reject(new Error("網站回應 " + response.statusCode));
          return;
        }
        resolve(body);
      });
    });
    request.on("error", reject);
    request.setTimeout(20_000, () => request.destroy(new Error("網站請求逾時")));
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
    if (!needsDescription(castle)) {
      preservedCount += 1;
      console.log(progress + "：保留既有介紹");
      processedIds.add(castle.id);
      await saveProgress();
      continue;
    }

    if (!castle.sourceURL) {
      failures.push({ id: castle.id, name: castle.name, reason: "缺少 sourceURL" });
      console.log(progress + "：缺少來源網址");
      processedIds.add(castle.id);
      await saveProgress();
      continue;
    }

    try {
      const description = extractDescription(await requestText(castle.sourceURL));
      if (!description) throw new Error("找不到 article 內的介紹段落");
      castle.description = description;
      updatedCount += 1;
      console.log(progress + "：已取得介紹");
    } catch (error) {
      failures.push({ id: castle.id, name: castle.name, reason: error.message });
      console.log(progress + "：擷取失敗（" + error.message + "）");
    }

    // 即使中斷也保留已完成的進度；下次會從預覽檔接續。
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
  console.log("新補介紹：" + updatedCount + " 筆；保留既有：" + preservedCount + " 筆；需人工確認：" + failures.length + " 筆。");
  console.log("輸出檔：" + (shouldApply ? sourcePath : previewPath));
  if (failures.length) {
    console.log("需人工確認：");
    failures.forEach((castle) => console.log("- " + castle.id + " " + castle.name + "（" + castle.reason + "）"));
  }
}

main().catch((error) => {
  console.error("城堡介紹擷取失敗：", error);
  process.exitCode = 1;
});
