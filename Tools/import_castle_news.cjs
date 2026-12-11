const { isDeepStrictEqual } = require('node:util');
const { readFileSync } = require('node:fs');

function check(condition, message) {
  if (!condition) throw new Error(message);
}

function record(value, field) {
  check(value && typeof value === 'object' && !Array.isArray(value), `${field} must be an object`);
  return value;
}

function text(value, field, limit = 240) {
  check(typeof value === 'string' && value.trim().length > 0 && value.length <= limit,
    `${field} must be non-empty text up to ${limit} characters`);
  return value.trim();
}

function date(value, field) {
  check(typeof value === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(value), `${field} must be YYYY-MM-DD`);
  const parsed = new Date(value);
  check(!Number.isNaN(parsed.valueOf()) && parsed.toISOString().slice(0, 10) === value,
    `${field} must be a real calendar date`);
  return value;
}

function optional(value, parse, field) {
  return value == null ? null : parse(value, field);
}

function source(value, field) {
  const input = record(value, field);
  const url = new URL(text(input.url, `${field}.url`, 2048));
  check(['https:', 'http:'].includes(url.protocol) && !url.username && !url.password,
    `${field}.url must be a public web link`);
  return { label: text(input.label, `${field}.label`), url: url.href };
}

function article(value, index) {
  const field = `articles[${index}]`;
  const input = record(value, field);
  check(['main', 'sequel'].includes(input.edition), `${field}.edition must be main or sequel`);
  const min = input.edition === 'main' ? 1 : 101;
  check(Number.isInteger(input.castleNumber) && input.castleNumber >= min && input.castleNumber < min + 100,
    `${field}.castleNumber does not match its edition`);
  check(Array.isArray(input.paragraphs) && input.paragraphs.length >= 1 && input.paragraphs.length <= 8,
    `${field}.paragraphs must contain 1–8 paragraphs`);
  check(Array.isArray(input.sources) && input.sources.length >= 1 && input.sources.length <= 8,
    `${field}.sources must contain 1–8 links`);

  const eventStartOn = optional(input.eventStartOn, date, `${field}.eventStartOn`);
  const eventEndOn = optional(input.eventEndOn, date, `${field}.eventEndOn`);
  check(!eventStartOn || !eventEndOn || eventStartOn <= eventEndOn,
    `${field} event start must precede its end`);

  return {
    id: text(input.id, `${field}.id`),
    edition: input.edition,
    castleNumber: input.castleNumber,
    castleName: text(input.castleName, `${field}.castleName`),
    category: text(input.category, `${field}.category`),
    title: text(input.title, `${field}.title`),
    paragraphs: input.paragraphs.map((p, i) => text(p, `${field}.paragraphs[${i}]`, 2000)),
    sourcePublishedOn: optional(input.sourcePublishedOn, date, `${field}.sourcePublishedOn`),
    eventStartOn,
    eventEndOn,
    visitTip: optional(input.visitTip, (tip, key) => text(tip, key, 1200), `${field}.visitTip`),
    sources: input.sources.map((link, i) => source(link, `${field}.sources[${i}]`)),
  };
}

function parseIssue(value) {
  const input = record(value, 'issue');
  const issueId = date(input.issueId, 'issueId');
  check(input.schemaVersion === 1, 'schemaVersion must be 1');
  const coverageStart = date(input.coverageStart, 'coverageStart');
  const coverageEnd = date(input.coverageEnd, 'coverageEnd');
  check(coverageStart <= coverageEnd && coverageEnd <= issueId,
    'coverage dates must be in order and end on or before the issue date');
  check(Array.isArray(input.articles) && input.articles.length >= 1 && input.articles.length <= 20,
    'articles must contain 1–20 entries');
  const articles = input.articles.map(article);
  const ids = new Set(articles.map(({ id }) => id));
  check(ids.size === articles.length, 'article IDs must be unique within an issue');
  const featuredArticleId = optional(input.featuredArticleId, text, 'featuredArticleId');
  check(!featuredArticleId || ids.has(featuredArticleId), 'featuredArticleId must match an article');
  const payload = {
    schemaVersion: 1,
    title: text(input.title, 'title'),
    intro: text(input.intro, 'intro', 2000),
    coverageStart,
    coverageEnd,
    featuredArticleId,
    articles,
  };
  check(Buffer.byteLength(JSON.stringify(payload)) < 700_000, 'issue exceeds size limit');
  return { issueId, payload };
}

async function run() {
  const [file, ...args] = process.argv.slice(2);
  const usage = 'Usage: node Tools/import_castle_news.cjs ISSUE.json [--project PROJECT_ID --draft|--publish]';
  check(file && !file.startsWith('-'), usage);
  check(args.length === 0 || (args.length === 3 && args[0] === '--project'
    && /^[a-z][a-z0-9-]+$/.test(args[1]) && ['--draft', '--publish'].includes(args[2])), usage);

  const { issueId, payload } = parseIssue(JSON.parse(readFileSync(file, 'utf8')));
  const path = `castle_news_issues/${issueId}`;
  if (args.length === 0) {
    console.log(`Validated ${path} (${payload.articles.length} articles). No write performed.`);
    return;
  }

  const [, projectId, mode] = args;
  const { initializeApp, applicationDefault } = require('../functions/node_modules/firebase-admin/app');
  const { getFirestore, FieldValue } = require('../functions/node_modules/firebase-admin/firestore');
  const db = getFirestore(initializeApp({ projectId, credential: applicationDefault() }));
  const reference = db.doc(path);
  const status = mode === '--publish' ? 'published' : 'draft';
  const result = await db.runTransaction(async (transaction) => {
    const current = (await transaction.get(reference)).data();
    check(status === 'published' || current?.status !== 'published',
      'This issue is already published. Use --publish to update it without unpublishing.');
    const previousPayload = Object.fromEntries(Object.keys(payload).map(key => [key, current?.[key]]));
    if (current?.status === status && isDeepStrictEqual(previousPayload, payload)) return 'Unchanged';

    const record = { ...payload, status, updatedAt: FieldValue.serverTimestamp() };
    if (status === 'published') {
      record.publishedAt = current?.publishedAt ?? FieldValue.serverTimestamp();
    }
    transaction.set(reference, record);
    return status === 'published' ? 'Published' : 'Saved draft';
  });
  console.log(`${result} ${projectId}/${path}`);
}

run().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
