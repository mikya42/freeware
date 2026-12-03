# Team Card Checklist

![Team Card Checklist screenshot](./screenshot.png)

[Download Team-Card-Checklist.zip](./Team-Card-Checklist.zip?raw=true)

## 1987 Topps Baseball

Open **Team-Card-Checklist.html**, enter **1987**, choose **Baseball**, enter **Topps**, and click **Import Checklist**. The 792 numbered cards load offline with the teams listed by [SetChaser](https://setchaser.app/checklists/1987-topps-baseball). Cards that have no team listed appear in their own group. Use the same browser and app location to keep your checkmarks.

## Try the included Fleer set

Open **Team-Card-Checklist.html**. Enter **1986** and **Fleer**, select **Basketball**, and click **Import Checklist**. The included set contains all 11 Fleer basketball stickers. Expand a team and click the checkbox next to a player. The team and set totals update immediately. The app remembers checkmarks in the same browser and app location.

The starter set's card numbers and player names can be verified against [PSA](https://www.psacard.com/priceguide/basketball-card-values/1986-fleer-stickers/1719) and its team assignments against [TCDB](https://www.tcdb.com/Checklist.cfm/sid/2068/1986-87-Fleer---Stickers).

## Import more sets

Online import uses [Trading Card API](https://tradingcardapi.com/) and requires an active API token. Its catalog determines which sets and team assignments are available.

1. Double-click **Start Checklist.command** on a Mac with Python 3 installed. If needed, run the script from Terminal with `bash` and the path to the script.
2. On first launch, enter your Trading Card API key in the hidden Terminal prompt. After the first successful online import, the launcher saves it in macOS Keychain and loads it automatically on later launches. Your browser opens the app at `http://127.0.0.1:8766/` when that port is free. If it is busy, the launcher prints and opens a free port. Each port has separate browser storage. Quit the old checklist server and relaunch to use the usual address and see any existing checkmarks there.
3. Enter the year and manufacturer, choose the sport, and click **Import Checklist**. If several sets match, the largest listed base set opens first. Pick other matching sets from **Checklists**.
4. Leave the Terminal window open while importing. Saved checklists can be reopened from the same browser and address. Use the same app location for consistent progress. The standalone file and localhost use separate browser storage.

Online imports use the provider's published API. The app does not scrape TCDB. Cards without a cataloged team appear under **No team listed**.

## If the API rejects your key

Use the full live key from the [Trading Card API dashboard instructions](https://tradingcardapi.com/docs/getting-started/authentication). The live subscriber key starts with `tc_live_`. A masked value, staging key, or TCDB password cannot authenticate. If you only see a masked value, regenerate the key and copy it when displayed. Regeneration immediately revokes the old key, including in any other app that uses it. Stop the launcher with Control+C. To replace a saved key, type `bash ` in Terminal, drag **Start Checklist.command** into the Terminal window, then append ` --replace-key` and press Return. The saved key changes after a successful online import. Never send the key in chat.

## Edit in PanelScript Studio

Open **PanelScript-Studio-Checklist.html** (or visit `/PanelScript-Studio-Checklist.html` on the address printed by the launcher). **Open .panel** loads **Team-Card-Checklist.panel** if needed. Use **Design** to edit and **Run app** to interact with the checklist.
