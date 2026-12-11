# Data import tools

## 續日本百名城座標補齊

依 castleCon100.json 的地址，使用日本國土地理院地址搜尋服務補上經緯度。預設不會改動原始檔，而是輸出一份可檢查的 castleCon100.geocoded.json：

~~~sh
node Tools/geocode_castle_con100.mjs
~~~

確認輸出內容後，才覆蓋正式資料檔：

~~~sh
node Tools/geocode_castle_con100.mjs --apply
~~~

完成後再以你的 Firestore 匯入工具，依 id 更新 castles 集合即可。工具會保留既有座標、每筆請求間隔約 0.8 秒，並在結尾列出需要人工確認的城堡。每完成一筆都會儲存預覽與進度；若中斷，再次執行會自動接續。需要從正式 JSON 重跑時，加入 --reset。

## 續日本百名城介紹擷取

從日本100名城ガイド的續百名城頁面，擷取 div.article 內、基本資料標題前的介紹段落。預設僅建立 castleCon100.described.json：

~~~sh
node Tools/scrape_castle_con100_descriptions.mjs
~~~

檢查輸出後，以下指令才會寫回 castleCon100.json：

~~~sh
node Tools/scrape_castle_con100_descriptions.mjs --apply
~~~

工具只會填寫空白或「暫無歷史介紹」的項目，既有編輯不會覆蓋。擷取內容為日文原文；若要維持 App 的繁體中文體驗，建議在確認資料後再翻譯、潤飾，並保留 sourceURL 作為來源標示。

工具每完成一座城就儲存預覽檔與進度檔。若中斷，再次執行同一指令會接續使用該預覽檔；如要從正式 JSON 重新開始，加入 --reset：

~~~sh
node Tools/scrape_castle_con100_descriptions.mjs --reset
~~~

## Tabelog Ramen HOKKAIDO Hyakumeiten 2025

Run a preview first. It creates a report but leaves `ramenData.json` unchanged:

```sh
node Tools/import_tabelog_hokkaido_2025.mjs
```

After reviewing `Tools/reports/tabelog_ramen_hokkaido_2025_report.json`, apply the merge:

```sh
node Tools/import_tabelog_hokkaido_2025.mjs --apply
```

If Tabelog blocks detail-page requests, you can still safely update the 2025 award year for shops already in the catalogue. New shops are listed in the report instead of being created with incomplete data:

```sh
node Tools/import_tabelog_hokkaido_2025.mjs --apply --update-existing-only
```

If a long import is interrupted, continue in small batches. This example processes entries 16–30:

```sh
node Tools/import_tabelog_hokkaido_2025.mjs --apply --start 15 --limit 15
```

The importer compares canonical Tabelog URLs. Existing shops only receive `2025` in their `year` array; new shops are assigned an ID and added as `East` category records. Build the Debug app afterward and run **Ramen 100 → sync icon → 補齊座標並同步 Firestore** to geocode new shops and upload the revised catalogue to the `ramens` collection.

## 百名城雙週報

首頁的「百名城雙週報」讀取 `castle_news_issues`。每期一份文件，文件 ID 使用台灣日期
`YYYY-MM-DD`，文章用 `edition: "main"` 或 `"sequel"` 分頁。同一期可以重跑；
修正已發佈內容會保留最初發佈時間。請以 `Tools/castle_news.example.json` 為本期
JSON 範本。來源公告日與活動期間各有欄位，未知時省略。日期欄位使用
`YYYY-MM-DD`，活動日期以日本當地日期為準。每則文章的 ID 應可跨期沿用。

### 驗證、匯入及發佈

在專案根目錄使用 Node.js 22。下載現有雙週新聞排程提供的
`castle-news-YYYY-MM-DD.json`，將下方的 `issue.json` 換成下載的檔案路徑。
第一行只驗證內容。寫入前請執行 `npm ci --prefix functions` 安裝 Firebase Admin SDK，
並使用對目標 Firestore 專案具寫入權限的 Application Default Credentials。

~~~sh
node Tools/import_castle_news.cjs issue.json
node Tools/import_castle_news.cjs issue.json --project YOUR_PROJECT_ID --draft
node Tools/import_castle_news.cjs issue.json --project YOUR_PROJECT_ID --publish
~~~

上線前先將這次的規則合併並部署至目標專案。管理員可為測試帳號建立
`entitlements/{firebaseAuthUID}`，設定 Boolean `premium: true`。有期限時再填
Timestamp `expiresAt`。會員可讀取自己的權益，權益寫入由受信任後端管理。
正式付費流程應在伺服器驗證交易後管理這個文件。範例文章僅供測試，請在測試專案匯入。

排程有可靠新訊時會產出匯入檔。審閱後可直接使用 `--publish`，也可以先使用
`--draft` 存草稿，確認後以同一份 JSON 發佈。若本期沒有可靠新聞，App 會繼續顯示最近一期。
