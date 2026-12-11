#!/usr/bin/env node
/**
 * Imports the Tabelog Ramen HOKKAIDO Hyakumeiten 2025 list into ramenData.json.
 *
 * Default is a dry run. Use --apply only after checking the generated report.
 * The script intentionally requests one page at a time and waits between requests.
 */

import fs from "node:fs/promises";
import path from "node:path";
import https from "node:https";
import zlib from "node:zlib";
import { fileURLToPath } from "node:url";

const scriptDirectory = path.dirname(fileURLToPath(import.meta.url));
const projectDirectory = path.resolve(scriptDirectory, "..");
const dataPath = path.join(projectDirectory, "TOH", "Resourses", "Data", "ramenData.json");
const reportDirectory = path.join(scriptDirectory, "reports");
const sourceURL = "https://award.tabelog.com/hyakumeiten/ramen_hokkaido";
const awardYear = 2025;
const applyChanges = process.argv.includes("--apply");
const updateExistingOnly = process.argv.includes("--update-existing-only");
const requestDelayMilliseconds = 1_300;

function integerArgument(name, fallback) {
    const index = process.argv.indexOf(name);
    if (index < 0) return fallback;
    const value = Number.parseInt(process.argv[index + 1], 10);
    return Number.isInteger(value) && value >= 0 ? value : fallback;
}

const startIndex = integerArgument("--start", 0);
const requestedLimit = integerArgument("--limit", 100);

const sleep = (milliseconds) => new Promise((resolve) => setTimeout(resolve, milliseconds));

function request(url, redirectCount = 0) {
    return new Promise((resolve, reject) => {
        const request = https.get(url, {
            headers: {
                "User-Agent": "TOH-data-importer/1.0 (personal catalogue update)",
                "Accept": "text/html,application/xhtml+xml",
                "Accept-Language": "ja,en;q=0.8",
                "Accept-Encoding": "gzip, deflate, br"
            }
        }, (response) => {
            const statusCode = response.statusCode ?? 0;
            if ([301, 302, 303, 307, 308].includes(statusCode) && response.headers.location && redirectCount < 4) {
                response.resume();
                resolve(request(new URL(response.headers.location, url).toString(), redirectCount + 1));
                return;
            }
            if (statusCode < 200 || statusCode >= 300) {
                response.resume();
                reject(new Error(`HTTP ${statusCode} for ${url}`));
                return;
            }

            let stream = response;
            const encoding = response.headers["content-encoding"];
            if (encoding === "gzip") stream = response.pipe(zlib.createGunzip());
            if (encoding === "deflate") stream = response.pipe(zlib.createInflate());
            if (encoding === "br") stream = response.pipe(zlib.createBrotliDecompress());

            const chunks = [];
            stream.on("data", (chunk) => chunks.push(chunk));
            stream.on("end", () => resolve(Buffer.concat(chunks).toString("utf8")));
            stream.on("error", reject);
        });
        request.setTimeout(25_000, () => request.destroy(new Error(`Timed out for ${url}`)));
        request.on("error", reject);
    });
}

function decodeHTML(text = "") {
    return text
        .replace(/<br\s*\/?>/gi, " ")
        .replace(/<[^>]+>/g, " ")
        .replace(/&nbsp;/gi, " ")
        .replace(/&amp;/gi, "&")
        .replace(/&quot;/gi, "\"")
        .replace(/&#39;|&apos;/gi, "'")
        .replace(/&lt;/gi, "<")
        .replace(/&gt;/gi, ">")
        .replace(/\s+/g, " ")
        .trim();
}

function metaContent(html, property) {
    const escapedProperty = property.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    const patterns = [
        new RegExp(`<meta[^>]+(?:property|name)=["']${escapedProperty}["'][^>]+content=["']([^"']*)["'][^>]*>`, "i"),
        new RegExp(`<meta[^>]+content=["']([^"']*)["'][^>]+(?:property|name)=["']${escapedProperty}["'][^>]*>`, "i")
    ];
    for (const pattern of patterns) {
        const match = html.match(pattern);
        if (match) return decodeHTML(match[1]);
    }
    return "";
}

function tableValue(html, label) {
    const escapedLabel = label.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    const match = html.match(new RegExp(`<th[^>]*>\\s*${escapedLabel}[\\s\\S]*?<\\/th>[\\s\\S]*?<td[^>]*>([\\s\\S]*?)<\\/td>`, "i"));
    return match ? decodeHTML(match[1]) : "";
}

function jsonLDRestaurant(html) {
    const matches = html.matchAll(/<script[^>]+type=["']application\/ld\+json["'][^>]*>([\s\S]*?)<\/script>/gi);
    for (const match of matches) {
        try {
            const candidates = [JSON.parse(match[1])].flatMap((value) => value?.["@graph"] ?? value);
            const restaurant = candidates.find((value) => {
                const type = value?.["@type"];
                return type === "Restaurant" || (Array.isArray(type) && type.includes("Restaurant"));
            });
            if (restaurant) return restaurant;
        } catch {
            // Tabelog can include non-standard JSON-LD blocks; try the next one.
        }
    }
    return {};
}

function normaliseURL(url) {
    try {
        const parsed = new URL(url);
        return `${parsed.origin}${parsed.pathname.replace(/\/+$/, "")}`.toLowerCase();
    } catch {
        return url.replace(/\/+$/, "").toLowerCase();
    }
}

function cityFromAddress(address) {
    const place = address.replace(/^北海道/, "");
    return place.match(/^(.+?[市町村])/u)?.[1] ?? "北海道";
}

function extractAwardURLs(html) {
    const urls = new Set();
    const expression = /(?:https?:\/\/tabelog\.com)?(\/hokkaido\/A\d+\/A\d+\/\d+\/?)/gi;
    for (const match of html.matchAll(expression)) {
        urls.add(`https://tabelog.com${match[1]}`);
    }
    return [...urls];
}

function toNumber(value) {
    const number = Number(String(value ?? "").replace(/[^\d.]/g, ""));
    return Number.isFinite(number) ? number : 0;
}

function toRestaurant(html, url) {
    const restaurant = jsonLDRestaurant(html);
    const aggregateRating = restaurant.aggregateRating ?? {};
    const address = restaurant.address ?? {};
    const image = Array.isArray(restaurant.image) ? restaurant.image[0] : restaurant.image;
    const title = metaContent(html, "og:title").replace(/\s*\|\s*食べログ.*$/u, "");
    const name = decodeHTML(restaurant.name ?? title).replace(/\s*（.*?）$/u, "");
    const streetAddress = typeof address === "string" ? address : address.streetAddress;
    const fullAddress = decodeHTML(streetAddress ?? tableValue(html, "住所"));
    const station = tableValue(html, "最寄り駅");
    const openingHours = tableValue(html, "営業時間");
    const imageURL = image ?? metaContent(html, "og:image");

    return {
        name,
        city: cityFromAddress(fullAddress),
        station,
        address: fullAddress,
        isFeatured: false,
        isFavorite: false,
        year: [awardYear],
        rating: toNumber(aggregateRating.ratingValue),
        review: String(toNumber(aggregateRating.reviewCount)),
        open: openingHours,
        url,
        imageName: name,
        imageURL: imageURL ? [imageURL] : [],
        category: "East"
    };
}

function mergeAwardYear(years) {
    return [...new Set([...(Array.isArray(years) ? years : []), awardYear])].sort((left, right) => left - right);
}

async function main() {
    const existingRamens = JSON.parse(await fs.readFile(dataPath, "utf8"));
    const byURL = new Map(existingRamens.filter((ramen) => ramen.url).map((ramen) => [normaliseURL(ramen.url), ramen]));
    let nextID = Math.max(...existingRamens.map((ramen) => ramen.id)) + 1;

    console.log("Reading the 2025 Hokkaido award list…");
    const awardPage = await request(sourceURL);
    const urls = extractAwardURLs(awardPage);
    if (urls.length !== 100) {
        throw new Error(`Expected 100 award entries, found ${urls.length}. No data was changed.`);
    }

    const selectedURLs = urls.slice(startIndex, startIndex + requestedLimit);
    const report = {
        sourceURL,
        awardYear,
        generatedAt: new Date().toISOString(),
        dryRun: !applyChanges,
        mode: updateExistingOnly ? "update-existing-only" : "full-import",
        totalAwardEntries: urls.length,
        startIndex,
        processedEntries: selectedURLs.length,
        updatedExisting: [],
        addedNew: [],
        skipped: []
    };

    for (const [offset, url] of selectedURLs.entries()) {
        const index = startIndex + offset;
        const existing = byURL.get(normaliseURL(url));
        if (existing) {
            const before = Array.isArray(existing.year) ? [...existing.year] : [];
            existing.year = mergeAwardYear(existing.year);
            if (before.join(",") !== existing.year.join(",")) {
                report.updatedExisting.push({ id: existing.id, name: existing.name, year: existing.year, url });
            }
            console.log(`[${index + 1}/100] Existing: ${existing.name}`);
            continue;
        }

        if (updateExistingOnly) {
            report.skipped.push({ url, reason: "New award entry: details need a permitted data source before creating a record." });
            continue;
        }

        console.log(`[${index + 1}/100] Reading: ${url}`);
        try {
            const detailPage = await request(url);
            const ramen = toRestaurant(detailPage, url);
            if (!ramen.name || !ramen.address) {
                report.skipped.push({ url, reason: "The detail page did not expose a usable name or address." });
            } else {
                ramen.id = nextID++;
                existingRamens.push(ramen);
                byURL.set(normaliseURL(url), ramen);
                report.addedNew.push({ id: ramen.id, name: ramen.name, address: ramen.address, url });
            }
        } catch (error) {
            report.skipped.push({ url, reason: error.message });
        }
        await sleep(requestDelayMilliseconds);
    }

    const range = `${startIndex + 1}-${startIndex + selectedURLs.length}`;
    const reportPath = path.join(reportDirectory, `tabelog_ramen_hokkaido_2025_${range}_report.json`);
    await fs.mkdir(reportDirectory, { recursive: true });
    await fs.writeFile(reportPath, `${JSON.stringify(report, null, 2)}\n`);

    if (applyChanges) {
        await fs.writeFile(dataPath, `${JSON.stringify(existingRamens, null, 2)}\n`);
    }

    console.log(`\n${applyChanges ? "Updated" : "Dry run only; did not update"} ramenData.json`);
    console.log(`Existing stores updated: ${report.updatedExisting.length}`);
    console.log(`New stores added: ${report.addedNew.length}`);
    console.log(`Skipped for review: ${report.skipped.length}`);
    console.log(`Report: ${reportPath}`);
}

main().catch((error) => {
    console.error(`Import failed: ${error.message}`);
    process.exitCode = 1;
});
