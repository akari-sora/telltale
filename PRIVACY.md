# Telltale 隱私權政策

最後更新：2026 年 12 月 3 日

## 一句話版本

**Telltale 本身不收集資料，也不會主動上傳資料。** 沒有帳號、沒有廣告、沒有分析、
沒有當機回報服務。一般發行版只會連到你設定的 ELM327 轉接器，或你在支援 USB 主機模式的 Android 手機或平板上開啟 ECU 工作室後，透過 USB 選定的 OpenPort 2.0 轉接器。
推薦轉接器連結只有在你點下去時，才會交給系統開啟蝦皮或瀏覽器。

---

## 我們收集哪些資料

<!-- claim: CLAIM-DEVELOPER-NO-COLLECTION -->
**沒有。**

Telltale 不會收集個人資料，也不會把任何資料傳送到我們或第三方的伺服器。
我們沒有伺服器。Telltale 本身不收集資料，也不會主動上傳資料。

## App 在你裝置上儲存哪些東西

<!-- claim: CLAIM-LOCAL-STORAGE-PARTITION -->
下表列出 App 在裝置上使用的資料、存放位置及用途。

| 內容 | 分區與位置 | 為什麼 |
|---|---|---|
| 你的車輛設定（排氣量、車重、風阻係數與逐欄來源等） | `SharedPreferences` | 推算馬力與油耗需要；來源資訊用來避免把預設值說成官方規格 |
| 你自訂的 PID 定義 | `SharedPreferences` | 這是你寫的東西 |
| 上次使用的轉接器與 Wi-Fi 位址 | `SharedPreferences` | 下次不用再找一遍 |
| 介面設定（深色／淺色、儀表樣式） | `SharedPreferences` | 記住你的選擇 |
| 診斷紀錄（最後一次連線快照） | `Documents/last-session.log` | 連不上時可以匯出給人看 |
| 遙測工作階段歷史 | `Documents/telltale-telemetry/` | 本機重播、檢視時間軸，或手動匯出 CSV／JSON |
| 分享暫存檔案與租約紀錄 | `Caches/telltale-app-shares/` | 匯出時供系統分享面板讀取之暫存副本 |
| ECU 工作室開關 | `SharedPreferences` | 預設關閉。你在設定中確認開啟後，App 會記住選擇。iOS、macOS、Windows 與 Linux 也可使用離線 ROM 工作區與模擬器。關閉開關後，已匯出的檔案與模擬器紀錄仍會保留。 |
| ECU 工作室的工作階段資料 | 記憶體 | 車輛識別資料（含 VIN）只供目前連線使用。SSM 取樣與 ROM 編輯內容只保留在記憶體中。App 結束時，未匯出的內容就會消失。 |
| SSM 紀錄（CSV） | `Documents/ecu_studio/logs/` | 只有按下「匯出」才會寫入相對時間與所選訊號的讀值。檔名含匯出時的 UTC 時間。CSV 沒有 VIN 欄位，只有勾選後才會加入 ECU ID。App 會先寫完私有暫存檔，再將它重新命名，完成的 CSV 才會出現在清單中。 |
| 中斷匯出的 CSV 暫存檔 | 紀錄資料夾下的 `.pending-*/data` | 暫存檔也可能含有你選擇加入的 ECU ID。下次匯出時，App 會依自己的紀錄清除中斷的暫存檔。這份紀錄只記載暫存檔的路徑。沒有紀錄可核對的舊檔會保留。 |
| ROM 映像檔與 JSON 資訊清單 | `Documents/ecu_studio/exports/` | 你確認匯出後，App 會先在這個資料夾的暫存子資料夾寫入新的映像檔與資訊清單，並保留你開啟的原檔。清單只列出經核對相符的映像檔與資訊清單。資訊清單記錄映像檔與原始映像檔的 SHA-256 雜湊、匯出時間與工具名稱。在 Windows 與 Linux 上，`Documents` 是你的使用者文件資料夾。按「複製完整雜湊值」會將所開啟映像檔的 SHA-256 放到系統剪貼簿。 |
| 中斷匯出的 ROM 檔案 | 匯出資料夾下的 `.staging/` | 中斷時可能留下映像檔與資訊清單。下次匯出時，App 只會嘗試完成或清理暫存資料夾中有該次匯出有效紀錄的作業。未記載的項目會保留。 |
| 選取的 ROM、資訊清單與定義檔的暫存副本 | Android：`Caches/file_picker/`。iOS：App 暫存目錄。 | Android 只會嘗試刪除選檔器傳回、且位於該次選檔快取資料夾內的檔案，包括傳回後未讀取的檔案。選檔失敗或只傳回部分檔案時，未傳回的快取副本留待系統清理。iOS 選檔器會把副本放在共用的暫存目錄，由系統清理。兩個平台都會保留原檔。 |
| 模擬器的紀錄與檢查點 | App 支援目錄下的 `ecu-studio-simulator/` | 重新開啟 App 後仍可讀取紀錄中的工作階段編號、時間、步驟、目標與映像檔雜湊，以及復原進度。檢查點保存模擬快閃記憶體內容、完整性雜湊值與燒錄模式。資料夾外的標記用來辨識紀錄是否遺失。「重設模擬」會清除已結束演練的目前紀錄、檢查點與復原步驟紀錄。這些檔案不含實車資料。 |
| 模擬器封存紀錄 | App 支援目錄下的 `ecu-studio-simulator/archive-{UTC}-{session-id}/` | 演練中斷後須先進行模擬復原。如果已無可用的復原方式，你可以確認「封存模擬紀錄並重新開始」。封存會保留原紀錄，以及當時存在的檢查點、復原步驟紀錄和待處理檔案。最後一筆紀錄包含你的封存操作、工作階段編號、序號與 UTC 時間。之後重設模擬仍會保留封存檔。 |

<!-- claim: CLAIM-DIAGNOSTIC-RAW-BYTES -->
**診斷紀錄**會記錄 App 與 ELM327 轉接器之間往返的原始位元組，包括車輛回報的 VIN 與故障碼。App 只在 Documents/last-session.log 保留最近一次 ELM327 連線的本機快照。ECU 工作室與 OpenPort 的通訊不會寫入這份紀錄。只有你按下「匯出」時，App 才會把紀錄交給你選擇的其他 App。

<!-- claim: CLAIM-TELEMETRY-NDJSON -->
**遙測工作階段**記錄行車時的數值時間軸（`.ndjson` 格式），儲存於本機 Documents/telltale-telemetry/ 目錄。
你可以在 App 的遙測紀錄中檢視、手動刪除單筆紀錄，或匯出為 CSV／JSON 檔案。匯出時，結構化欄位會自動排除車輛識別碼（VIN）、GPS 定位座標與使用者帳號；但請注意，自訂訊號名稱、公式、單位與備註是由使用者自行編寫，將依原文保留在匯出檔案中，不會進行自動文字遮蔽。

<!-- claim: CLAIM-SHARE-CACHE-LIFECYCLE -->
**分享暫存檔案**存放於 App 快取目錄（`telltale-app-shares/`）。暫存檔於匯出產生時標記
15 分鐘可清理與 24 小時到期時間戳記。App 於每次啟動及進入分享流程時會檢查並清理過期租約；
這是本機啟動時的維護程序，非作業系統背景排程保證。

<!-- claim: CLAIM-USER-CONTROLLED-SHARE -->
**使用者主動分享與匯出**：App 透過系統分享面板提供五種正式匯出（原始診斷紀錄、復原診斷紀錄、遙測 CSV、
遙測 JSON、PID CSV）。所有分享均須由使用者主動觸發，未操作前零外傳（零 handoff）。
檔案交給系統分享面板後，接收端 App 如何處理依該 App 政策辦理。在 Telltale 內刪除本機檔案，
無法召回或刪除已交付給外部 App 的副本。

在 ECU 工作室的匯出清單中，Android 與 iOS 的「儲存副本」會開啟系統對話框，一次另存一個檔案。Android 會先檢查目的文件。已有內容或無法檢查的文件會保留原狀。如果 App 嘗試寫入原本為空的文件，但寫入出錯或讀回的長度、SHA-256 雜湊不符，App 只會嘗試刪除該次寫入的文件。你選擇的既有空白文件也適用這項清理規則。取消、無法寫入或清理失敗時，目的地可能留有空白或不完整的文件。Android 顯示成功，表示內容已寫入並讀回確認相同。

在 iOS 上，App 會把檔案交給選定的位置，對話框結束後只會嘗試清理這次另存時自行建立的暫存資料夾。App 無法在目的地讀回確認。在這兩個平台上，雲端服務提供者可能仍在將副本上傳。Windows 與 Linux 可直接在使用者文件資料夾中管理匯出檔。Windows、Linux 與 macOS 都沒有「儲存副本」功能。

在清單中確認刪除一份 SSM 紀錄會移除該 CSV。確認刪除 ROM 匯出檔中的任一檔案會一併移除映像檔與資訊清單。另存到其他位置的副本會保留。

<!-- claim: CLAIM-OS-BACKUP-BEHAVIOR -->
Android、iOS 或 macOS 的作業系統備份可能依你的裝置與雲端備份設定，複製 Documents、SharedPreferences 與 App 支援目錄中的資料。中斷匯出的 CSV 暫存檔與模擬器封存檔都可能納入備份。系統通常會排除快取與系統暫存目錄。清除 App 儲存空間會移除其中的本機檔案。在 Android 解除安裝 App，或在 iOS 刪除 App 及其資料，也會移除這些本機副本。先前建立的雲端或裝置間移轉（D2D）備份仍可能保留。若不希望備份這些資料，請在裝置設定中停用 Telltale 或整台裝置的備份。

## 網路連線

<!-- claim: CLAIM-NETWORK-ADAPTER-ONLY -->
Telltale 需要 `INTERNET` 權限，用以對使用者設定之 Wi-Fi 型 ELM327 轉接器端點（通常為區域網路位址如
`192.168.0.10:35000`）建立 TCP Socket 連線。App 沒有內建開發者資料收集或遙測上傳服務；轉接器連線目的地由使用者自行設定，Android 系統並無更細緻之權限以限制 Socket 僅能連線至特定私網位址。

只有啟用測試旗標的 Android `rig` 測試版本，才會透過 TCP 連到模擬 OpenPort（預設為 `127.0.0.1:35100`）。使用該轉接器匯出的 CSV 會在第一行標明模擬來源。Google Play 發行版沒有這項連線。

<!-- claim: CLAIM-EXTERNAL-AFFILIATE-LINKS -->
連線與設定頁的推薦轉接器是維護者的推廣分潤連結：只有你點下去時，系統才會開啟蝦皮或瀏覽器，
站台政策歸該賣場。點擊外部連結時絕不附加車輛 VIN、診斷紀錄、裝置識別碼或任何個人資料。
其餘功能可以在飛航模式下（開著藍牙）完整使用。

官方車型目錄與字型等資源已完整打包於 App 內，安裝在手機上的 App 採完全離線運作，不會在執行階段發送聯網查詢或下載目錄。僅有開發維護者於開發機上執行的目錄更新工具（`tool/update_us_vehicle_catalog.py`）會自公開政府機關來源下載公開車型資料，與使用者手機上的 App 完全隔離。

## 權限說明

<!-- claim: CLAIM-PERMISSIONS-MINIMAL -->
| 權限 | 用途 |
|---|---|
| `BLUETOOTH_CONNECT` | 連線到已配對的 ELM327 轉接器 |
| `BLUETOOTH_SCAN` | 搜尋尚未配對的 BLE 轉接器（宣告 `neverForLocation`） |
| `BLUETOOTH` / `BLUETOOTH_ADMIN` | Android 11 以下的等效權限 |
| `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` | **僅限 Android 11 以下**（`maxSdkVersion="30"`）。舊版 Android 把 BLE 掃描歸在位置權限底下，這是系統規定，不是我們要你的位置。App 不讀取、不儲存、不傳送任何位置資訊 |
| `INTERNET` / `ACCESS_NETWORK_STATE` | 連線 Wi-Fi 型轉接器（見上） |
| `android.hardware.usb.host`（選用硬體功能） | 在支援 USB 主機模式的 Android 手機或平板上，ECU 工作室透過 USB 連接你選定的 OpenPort 2.0。需要授權時，Android 會顯示該裝置的 USB 存取提示。 |
| `CAR_SPEED` | 支援 Android Auto 的 `field` 版本可在獲得授權後，讀取車輛回報的車速。 |
| `FOREGROUND_SERVICE`、`FOREGROUND_SERVICE_CONNECTED_DEVICE`、`POST_NOTIFICATIONS`、`WAKE_LOCK`、`CHANGE_NETWORK_STATE` | `field` 版本為 Android Auto 投影宣告這些權限，涵蓋已連線裝置的前景服務、通知、保持裝置喚醒及變更網路狀態。 |

`BLUETOOTH_ADVERTISE` 在本 App 的資訊清單中以 `tools:node="remove"` 明確移除。這個 App
只當客戶端 —— 它連到轉接器，從不讓手機自己變成可被發現的裝置。移除而非單純不寫，是因為
Android 的資訊清單以聯集合併：只要任何一個相依套件宣告了它，不寫就等於預設帶上。
（2026-08-18 實測合併後的資訊清單：目前沒有任何相依套件宣告它，所以這是保險而不是修正。）

## 第三方服務

<!-- claim: CLAIM-NO-THIRD-PARTY-SDKS -->
**沒有。** App 沒有整合任何分析、廣告、當機回報或行銷 SDK。你可以在
[原始碼](https://gitlab.com/aa22396584/telltale) 的 `pubspec.yaml` 裡自行確認相依套件清單。

## 兒童

本 App 不針對兒童設計，也不會在知情的情況下收集兒童資料 —— 事實上它不收集
任何人的資料。

## 付費與退款

Google Play 處理所有付款。我們看不到你的付款資訊。退款依 Google Play 的政策辦理。

## 開放原始碼

<!-- claim: CLAIM-OPEN-SOURCE-VERIFIABLE -->
Telltale 以 GPL-3.0 授權開放原始碼。本政策所述的每一項，你都可以在
[原始碼](https://gitlab.com/aa22396584/telltale) 中自行驗證 —— 這比任何一份隱私權
政策的文字都更值得相信。

## 變更

本政策若有變更，會更新本頁的日期並在 GitHub 的版本紀錄中留下完整差異。

## 聯絡

有疑問請開 issue：https://gitlab.com/aa22396584/telltale/-/issues

---

# Telltale Privacy Policy

Last updated: 3 December 2026

## In one sentence

**Telltale itself collects nothing and proactively uploads nothing.** There are
no accounts, ads, analytics, or crash reporting. The public app connects only to the ELM327 adapter you configure or, if you enable ECU Studio on an Android phone or tablet with USB host support, to the OpenPort 2.0 adapter you select over USB. Recommended-adapter
links open Shopee or a browser only after you tap them.

## What we collect

<!-- claim: CLAIM-DEVELOPER-NO-COLLECTION -->
**Nothing.** Telltale collects nothing and does not collect personal data, and does not send any data
to our servers or to third parties. We have no servers.

## What the app stores on your device

<!-- claim: CLAIM-LOCAL-STORAGE-PARTITION -->
The table shows which data the app uses on your device, where it is kept and why.

| What | Partition & Location | Why |
|---|---|---|
| Your vehicle profile (displacement, mass, drag coefficient, and the per-field source of each) | `SharedPreferences` | Estimating power and fuel use needs them; the source references exist so a default is never presented as a manufacturer specification |
| Your custom PID definitions | `SharedPreferences` | You wrote them |
| The last adapter and Wi-Fi address used | `SharedPreferences` | So you do not have to find it again |
| Interface preferences (dark/light, gauge skin) | `SharedPreferences` | To remember what you chose |
| The diagnostic transcript (most recent session snapshot) | `Documents/last-session.log` | So you can export it for someone to read when a connection fails |
| Telemetry session history | `Documents/telltale-telemetry/` | For local replay, timeline inspection, or manual export to CSV/JSON |
| Share cache staging & lease ledger | `Caches/telltale-app-shares/` | Temporary staging copies read by system share sheet during export |
| ECU Studio switch | `SharedPreferences` | Off by default. The app remembers your choice after you confirm it in Settings. The offline ROM workspace and simulator are also available on iOS, macOS, Windows and Linux. Turning the switch off keeps exported files and simulator history. |
| ECU Studio session data | Memory | Vehicle identity, including the VIN, is used only for the current connection. SSM samples and ROM edits are kept only in memory. When the app closes, anything you have not exported is lost. |
| SSM logs (CSV) | `Documents/ecu_studio/logs/` | Only Export writes elapsed time and readings for the signals you selected. The file name carries the export time in UTC. The CSV has no VIN field and includes the ECU ID only if you tick the box. The app finishes writing a private temporary file, then renames it so the complete CSV appears in the list. |
| Temporary CSV from an interrupted export | `.pending-*/data` under the logs folder | The temporary file can also contain the ECU ID you chose to include. On the next export, the app removes interrupted files identified by its ownership receipt. The receipt records only the staging path. Older files without a matching receipt are kept. |
| ROM images and JSON manifests | `Documents/ecu_studio/exports/` | Confirming Export writes a new image and manifest to a staging subfolder and preserves the file you opened. The export list shows only images verified against their manifests. The manifest records the image and parent SHA-256 hashes, export time and tool name. On Windows and Linux, `Documents` is your user Documents folder. Copy the full hash puts the opened image’s SHA-256 on the system clipboard. |
| ROM files from an interrupted export | `.staging/` under the export folder | An interruption can leave the image and manifest behind. On the next export, the app attempts to finish or clean up only saves whose staging folder contains its valid transaction record. Unrecorded items stay in place. |
| Temporary copies of selected ROM, manifest and definition files | Android `Caches/file_picker/` and the iOS app temporary directory | Android attempts to delete only files the picker returns from a per-pick cache folder, including files discarded before reading. If a pick fails or returns only some files, the system can clear the other cached copies. On iOS, the picker leaves input copies in the shared temporary directory for the system to clear. Both platforms preserve the originals. |
| Simulator history and checkpoint | `ecu-studio-simulator/` under Application Support | The journal survives relaunch and records session IDs, times, steps, target and image hashes, and recovery progress. The checkpoint stores simulated flash contents, an integrity hash and programming mode. A marker outside the folder helps detect missing history. Reset simulation clears the active history, checkpoint and recovery recipe log of a finished rehearsal. These files contain no data from a real vehicle. |
| Simulator archives | `ecu-studio-simulator/archive-{UTC}-{session-id}/` under Application Support | An interrupted rehearsal first requires simulated recovery. If no recovery path is available, you can confirm Archive simulated history and start over. The archive keeps the original journal and any checkpoint, recovery recipe log and pending files present at the time. Its final record gives your archive action, the session ID, sequence number and UTC time. Later resets keep the archive. |

<!-- claim: CLAIM-DIAGNOSTIC-RAW-BYTES -->
The **diagnostic transcript** records raw bytes exchanged with the ELM327 adapter, including the VIN and fault codes the vehicle reports. Documents/last-session.log holds only the most recent ELM327 session snapshot on your device. ECU Studio’s OpenPort traffic is excluded. Only pressing Export hands the transcript to another app you choose.

<!-- claim: CLAIM-TELEMETRY-NDJSON -->
**Telemetry sessions** store numerical signal timeseries (`.ndjson` format) in local Documents/telltale-telemetry/ storage.
You can review sessions in the app, delete individual records, or export CSV/JSON files where structured fields exclude VIN, GPS coordinates, and user accounts; please note that user-authored signal names, equations, units, and notes are preserved in the export as written without automatic text redaction.

<!-- claim: CLAIM-SHARE-CACHE-LIFECYCLE -->
**Share staging artifacts** reside in the application cache directory (`telltale-app-shares/`). Staged files
carry 15-minute cleanup-eligible and 24-hour cleanup-due timestamps upon creation. The app audits and purges eligible staging files upon startup and during share flow entry; this is a local app startup routine, not an OS background daemon guarantee.

<!-- claim: CLAIM-USER-CONTROLLED-SHARE -->
**User-initiated export and sharing**: The system share sheet handles five formal export types (raw transcript, recovered transcript, telemetry CSV, telemetry JSON, PID CSV). All exports require explicit user initiation, with zero pre-action handoff. Once handed to the system share sheet, data is governed by the recipient app's policies. Deleting files locally within Telltale cannot recall or erase copies already delivered to external apps.

In ECU Studio’s export list, Save a copy opens a system dialog on Android and iOS for one file at a time. Android checks the destination first. It leaves a document untouched if it already holds data or cannot be checked. If a write to an initially empty document throws an error, or the length or SHA-256 fails to match on read-back, the app attempts to delete only the document it tried to write. This also applies if you selected an existing empty document. Cancellation, a refused write or failed cleanup may leave an empty or incomplete document. Android reports success when the contents have been written and read back unchanged.

On iOS the app hands the file to the chosen destination and attempts to remove only the temporary folder it created for this save when the dialog ends. It cannot read the destination back. On either platform a cloud provider may still be uploading the copy. On Windows and Linux you can manage exports in your user Documents folder. Save a copy is unavailable on Windows, Linux and macOS.

Confirming deletion of an SSM log removes that CSV. Confirming deletion of either file in a ROM export removes both the image and its manifest. Copies saved elsewhere remain.

<!-- claim: CLAIM-OS-BACKUP-BEHAVIOR -->
Android, iOS, or macOS system backup may copy data in Documents, SharedPreferences and Application Support according to your device and cloud-backup settings. Temporary CSVs from interrupted exports and simulator archives are eligible for backup. The OS typically excludes its cache and temporary directories. Clearing app storage removes the local files it contains. Uninstalling the app on Android or deleting the app and its data on iOS also removes those local copies. Earlier cloud or device-to-device (D2D) backups may persist. Disable backup for Telltale or the device in system settings if you do not want this data backed up.

## Network access

<!-- claim: CLAIM-NETWORK-ADAPTER-ONLY -->
The `INTERNET` permission is used to establish a TCP socket connection to a user-configured Wi-Fi ELM327 adapter endpoint (typically a local network address like `192.168.0.10:35000`). The app has no built-in developer data collection or telemetry upload services; adapter connection destination endpoints depend on user settings, as Android has no narrower permission to restrict socket operations strictly to local subnets.

Only the Android `rig` test build with the test flag enabled can connect to a simulated OpenPort over TCP (default `127.0.0.1:35100`). CSVs from that adapter identify the simulated source on the first line. The Google Play build has no such connection.

<!-- claim: CLAIM-EXTERNAL-AFFILIATE-LINKS -->
Recommended-adapter links on Connect and Settings are maintainer affiliate listings:
they open Shopee or a browser only after you tap them, and that store's policy applies
there. Clicking external links never appends VIN, telemetry, device identifiers, or personal data. Everything else works fully in aeroplane mode with Bluetooth on.

The official vehicle catalog and fonts are bundled directly with the app; the installed mobile app operates strictly offline without issuing network queries or downloading catalogs at runtime. Only the maintainer's source-update tool (`tool/update_us_vehicle_catalog.py`) running on developer machines downloads public official catalog data, completely isolated from user devices.

## Permissions

<!-- claim: CLAIM-PERMISSIONS-MINIMAL -->
| Permission | What it is for |
|---|---|
| `BLUETOOTH_CONNECT` | Connecting to a paired ELM327 adapter |
| `BLUETOOTH_SCAN` | Finding an unpaired BLE adapter (declared `neverForLocation`) |
| `BLUETOOTH` / `BLUETOOTH_ADMIN` | The equivalents on Android 11 and below |
| `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` | **Android 11 and below only** (`maxSdkVersion="30"`). Older Android files BLE scanning under the location permission. That is the system's rule, not us asking where you are: the app never reads, stores or transmits any location. |
| `INTERNET` / `ACCESS_NETWORK_STATE` | Reaching a Wi-Fi adapter (see above) |
| `android.hardware.usb.host` (optional hardware feature) | On Android phones or tablets with USB host support, ECU Studio connects to the OpenPort 2.0 you select over USB. Android prompts for USB access to that device when permission is needed. |
| `CAR_SPEED` | The `field` build with Android Auto support can read vehicle-reported speed when permission is granted. |
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_CONNECTED_DEVICE`, `POST_NOTIFICATIONS`, `WAKE_LOCK`, `CHANGE_NETWORK_STATE` | The `field` build declares these permissions for Android Auto projection. They cover the connected-device foreground service, notifications, keeping the device awake and changing network state. |

`BLUETOOTH_ADVERTISE` is explicitly removed from this app's manifest with
`tools:node="remove"`. This app is a client — it connects to an adapter and never
makes your phone discoverable. Removed rather than merely omitted, because Android
merges manifests by union: one dependency declaring it would be enough to ship it.
(Checked against the merged manifest on 2026-08-18: no current dependency declares
it, so this is insurance rather than a correction.)

## Third-party services

<!-- claim: CLAIM-NO-THIRD-PARTY-SDKS -->
None. No analytics, advertising, crash reporting or marketing SDKs. You can
verify this yourself in `pubspec.yaml` in the [source](https://gitlab.com/aa22396584/telltale).

## Children

This app is not directed at children and does not knowingly collect data from
them — in fact it collects data from no one.

## Payment and refunds

Google Play handles all payments. We never see your payment details. Refunds
follow Google Play's policy.

## Open source

<!-- claim: CLAIM-OPEN-SOURCE-VERIFIABLE -->
Telltale is GPL-3.0. Every claim in this policy is verifiable in the source,
which is worth more than the policy text.

## Changes

If this policy changes, the date on this page changes with it and the full diff
stays in the GitHub history.

## Contact

https://gitlab.com/aa22396584/telltale/-/issues
