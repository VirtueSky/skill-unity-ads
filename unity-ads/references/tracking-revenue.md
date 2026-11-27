# Tracking ad_impression và ad revenue

## 1. Callback revenue theo SDK

| SDK | Callback | Dữ liệu |
|---|---|---|
| AdMob | `OnAdPaid(AdValue)` | Chỉ có `AdValue` (value micros, currency, precision). Muốn ad network/ad source phải gọi thêm `ad.GetResponseInfo()` → `GetLoadedAdapterResponseInfo().AdSourceName` (https://developers.google.com/admob/unity/response-info). Revenue = `value.Value / 1_000_000`. |
| AppLovin MAX | `OnAdRevenuePaidEvent(adUnitId, AdInfo)` | Đầy đủ: `Revenue`, `NetworkName`, `AdFormat`, `Placement`, `RevenuePrecision`, `AdUnitIdentifier`. |
| LevelPlay | `LevelPlay.OnImpressionDataReady(LevelPlayImpressionData)` | Đầy đủ: `Revenue` (nullable), `AdNetwork`, `AdFormat`, `MediationAdUnitId`, `Placement`, `Precision`, `AuctionId`. Đây là event **global** → phải lọc theo `MediationAdUnitId`. |

## 2. Quy tắc

- **Không** dispatch tracking revenue về main thread (gây trễ, mất event khi app pause). Khi đọc code của user, chỉ ra mọi chỗ bọc log revenue trong `RunOnMainThread` / dispatcher / coroutine.
- Mỗi impression chỉ track **một lần**. Khi điều tra trùng, **liệt kê đủ mọi nguồn log rồi mới kết luận** (đừng khẳng định "module không log" khi chưa đọc code tracking):
  1. Firebase tự log `ad_impression` khi app AdMob đã **link Firebase** (chỉ AdMob).
  2. Module/thư viện tracking của project (VirtueSky: xem mục 5).
  3. Code game tự viết (subscribe `OnAdPaid` / `paidedCallback` / `OnAdRevenuePaidEvent`).
  4. Handler bị đăng ký nhiều lần: subscribe trong `Start`/`OnEnable`/`Awake` của object bị tạo lại khi reload scene (không gỡ ở `OnDestroy`/`OnDisable`), `Init` chạy lại, ad object mới nhưng handler cũ chưa gỡ, nhiều ad unit cùng nghe một event global mà không lọc id.
- Chọn **một** nguồn cho mỗi đích (Firebase / Adjust / AppsFlyer) theo yêu cầu của marketing, tắt các nguồn còn lại.
- Revenue `null`/0 (LevelPlay) → bỏ qua, không gửi event 0.
- Gửi đủ tham số marketing yêu cầu: `ad_platform` (mediation), `ad_source` (network), `ad_unit_name`, `ad_format`, `value`, `currency` (USD).
- Nếu gửi lên nhiều nơi (Firebase, Adjust, AppsFlyer): mỗi nơi có API riêng (Adjust `AdjustAdRevenue`, AppsFlyer `logAdRevenue`), đảm bảo source string đúng mediation.

## 3. Kiểm tra

- Firebase **DebugView**: bật debug mode (Android `adb shell setprop debug.firebase.analytics.app <package>`, iOS argument `-FIRDebugEnabled`), show ad, xác nhận `ad_impression` xuất hiện **một lần** với đủ tham số.
- Adjust/AppsFlyer: dùng sandbox/test mode và dashboard testing console.
- So sánh số impression trên dashboard mediation với số `ad_impression` trên analytics sau vài ngày — lệch lớn → trùng hoặc mất event.

## 4. Lỗi hay gặp

| Triệu chứng | Nguyên nhân thường gặp |
|---|---|
| `ad_impression` gấp đôi | Auto-tracking AdMob–Firebase + log thủ công; handler đăng ký 2 lần; event global không lọc id. |
| Thiếu `ad_source` với AdMob | Không gọi `GetResponseInfo()` hoặc gọi trước khi load xong. |
| Revenue sai 1e6 lần | Quên chia micros của AdMob. |
| Mất event khi đóng ad | Đẩy tracking qua main thread / coroutine, app bị pause trước khi chạy. |
| Banner không có revenue | Không bind `OnAdPaid` cho banner, hoặc banner object tạo mới mà không bind lại. |
| Revenue AdMob lệch ~30% so với dashboard | Bật `MobileAds.RaiseAdEventsOnUnityMainThread` (event bị hoãn/mất khi app background) — tắt và dispatch từng event, xem `runtime-debugging.md` mục 3. |

## 5. Module `VirtueSky.Tracking` (sunflower_2/Module/Tracking)

Source: https://github.com/VirtueSky/sunflower_2/tree/main/Module/Tracking. Module `VirtueSky.Ads` gọi vào đây qua `AdUnit.TrackRevenue(info)`, được gắn vào `paidedCallback` trong `Init()` của mỗi ad unit (chạy trên thread của callback paid, không qua main thread). Bị tắt hoàn toàn khi `AdSettings.enableTrackAdRevenue = false`.

| Đích | Hàm | Define bắt buộc | Gửi gì |
|---|---|---|---|
| Firebase | `FirebaseAnalyticTrackingRevenue.FirebaseAnalyticTrackRevenue` | `VIRTUESKY_FIREBASE_ANALYTIC` | Event `ad_impression` với `value`, `ad_platform` (`Admob` / `AppLovin` / `IronSource`), `ad_format`, `currency=USD`, `ad_unit_id`, `ad_source`. **Với AdMob: return sớm khi `autoTrackAdImpressionAdmob = true`** (giá trị lấy từ `AdSettings.autoTrackingAdImpressionAdmob` lúc `AdmobClient.Initialize`). MAX/LevelPlay luôn log. |
| Adjust | `AdjustTrackingRevenue.AdjustTrackRevenue` | `VIRTUESKY_ADJUST` | `AdjustAdRevenue` source `admob_sdk` / `applovin_max_sdk` / `levelplay_ironsource_sdk`, revenue USD, network, ad unit. Lưu ý: `AdRevenuePlacement` đang nhận **ad format** (tham số thứ 4 được truyền `info.AdFormat`). |
| AppsFlyer | `AppsFlyerTrackingRevenue.AppsFlyerTrackRevenueAd` | `VIRTUESKY_APPSFLYER` | `AppsFlyer.logAdRevenue` với `MediationNetwork` theo mediation, `AD_UNIT`, `AD_TYPE`. Lưu ý: `COUNTRY` gán cứng `"US"`. |

Ma trận nguồn `ad_impression` trên Firebase khi dùng module (AdMob):

| AdMob link Firebase | `autoTrackingAdImpressionAdmob` | Code tự log thêm | Số event / impression |
|---|---|---|---|
| Có | true | Không | 1 (Firebase tự log) |
| Có | true | Có | **2** |
| Có | false | Không | **2** (Firebase tự log + module) |
| Có | false | Có | **3** |
| Không | false | Không | 1 (module) |
| Không | true | Không | **0** — mất tracking AdMob |

Mỗi đích có `OnTracked` (static Action) để hook kiểm tra trong lúc debug.
