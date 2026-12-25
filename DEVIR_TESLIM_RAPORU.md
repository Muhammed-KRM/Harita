# Demirboğaz v2 İnteraktif FRP Harita Uygulaması — Devir Teslim Raporu

**Tarih:** 25 Aralık 2026  
**Depo:** `https://github.com/Muhammed-KRM/Harita.git` (`main` dalı)  
**Yerel Proje Dizini:** `D:\frp\demirbogaz_app\`  
**Sürüm:** `v1.0.0+1` (`com.demirbogaz.demirbogaz_app`)  
**Durum:** **Faz 0 → Faz 5 Tamamlandı** — Android sürüm APK'ları üretildi ve doğrulandı; Windows `.exe` derlemesi Visual Studio C++ (`CMake` + `Windows SDK`) kurulumunu bekliyor.

---

## 1. Yönetici Özeti (Faz 0 → Faz 5)

Demirboğaz v2 masaüstü rol yapma oyunu (FRP) harita uygulaması, tamamen çevrimdışı çalışan, yüksek çözünürlüklü `9000×6000` piksel haritayı `2,314` WebP karoya bölerek sunan ve sunucusuz yerel ağ (`LAN/Hotspot WebSocket` + `QR` + `mDNS`) senkronizasyonu sağlayan bir Flutter uygulaması olarak baştan sona tamamlanmıştır.

| Faz | Kapsam | Durum | Commit |
|---|---|---|---|
| **Faz 0** | Ortam/SDK kurulumu (Git, Flutter `3.50.1`, Dart `3.14.0`, Python `3.14.7`, Temurin JDK `17`, Android SDK `34/35/36`), `v2.3` mimari dokümanı, GitHub repo başlatma | Tamamlandı | `59c01a0` |
| **Faz 1** | `9000×6000` → `9216×6144` `z=0..5` WebP karo piramidi (`1,157` renkli + `1,157` S-B = `2,314` karo), doğrulanmış veritabanı (`geo_labels` dahil), Flutter iskeleti, Inter (`DemirbogazSans`) fontları, Android yerel servis (`SyncForegroundService`) ve manifest izinleri | Tamamlandı | `f724140` |
| **Faz 2A** | Çekirdek alan modelleri, `MapConstants` (`crsScale = 8192.0`), `OpLogEngine` (7 işlem tipi), aktör güvenli `UndoRedoController`, `LodFilterEngine`, `PrivacyFirewall`, tuzlanmış `SHA-256` `GmAuthHelper` (`Zombi`), `JSONL` depolama (`compactOps`) ve Riverpod `3.5.0` sağlayıcıları | Tamamlandı | `d4934ff` |
| **Faz 4A** | Sunucusuz `LAN/Hotspot WebSocket` sunucu/istemci (`shelf` + `shelf_web_socket` + `web_socket_channel`), `LocalIpSelector`, `bonsoir 7.1.6` mDNS (`_demirbogaz._tcp`), `ForegroundServiceBridge`, `SyncManager` ve loopback entegrasyon testleri | Tamamlandı | `bf0ba7b` |
| **Faz 2B + 4B** | `CrsSimple` harita motoru, `BoundedAssetTileProvider`, S-B desenli metro katmanı (`M1–M5`), şekil kodlu POI rozetleri, 5×5 atlas ızgarası, `PartyToken`, mesafe cetveli, `Edit Lock`, `GmPasswordDialog`, `SyncRoomModal`, QR tarayıcı (Android koşullu import), `SettingsSheet`, kısayollar (`Ctrl+Z/Y`, `Esc`) ve widget testleri | Tamamlandı | `6b86f26` |
| **Faz 5 (Fix)** | Windows diskler arası (`C:` Pub Cache ↔ `D:` proje) Kotlin `2.4.20` artımlı önbellek çökmesine karşı `android/gradle.properties` içine `kotlin.incremental=false` eklendi | Tamamlandı | `38f750a` |
| **Faz 5 (Doğrulama)** | `flutter analyze` (0 sorun), `flutter test` (**31/31 geçti**), ilk split release APK derlemesi, ZIP/WebP (`ZIP_STORED`) ve birleştirilmiş `AndroidManifest` izin denetimi, yasaklı kelime/paket taraması, ilk devir teslim raporu | Tamamlandı | `b7d21a2` |
| **Derin Denetim (Sync)** | Host kampanya kalıcılığı ve Client oda izolasyonu (`leaveSession` sonrası geri yükleme), Host/Client senkronize `Undo/Redo` (`performUndo`/`performRedo`), reconnect sırasında çift `OP_COMMIT` tekrarının kaldırılması | Tamamlandı | `d03d29d` |
| **Derin Denetim (Dispose)** | Riverpod `3.5.0` `Provider<SyncManager>` dispose sırasında `Ref` kullanım hatasını önleyen `disposed || !ref.mounted` korumaları ve `leaveSession(notify: false)` | Tamamlandı | `3d6bad8` |
| **Derin Denetim (UI)** | `Bu cihazda GM oturumunu hatırla` anahtarının yalnızca `if (isGm)` içinde gösterilmesi (`Zombi` şifre atlama açığının kapatılması), `triggerUndo()`/`triggerRedo()` fonksiyonlarının `syncManagerProvider` ile bağlanması ve widget regresyon testleri | Tamamlandı | `f730599` |
| **Faz 5 (Yeniden Doğrulama)** | `flutter analyze` (0 sorun), `flutter test` (**32/32 geçti**), taze split release APK derlemesi, ZIP/Manifest yeniden doğrulama ve güncellenmiş devir teslim raporu | Tamamlandı | Bu raporun commit'i |

---

## 2. Mimari ve Özellik Özeti

- **Harita & Karo Piramidi:**
  - Kaynak tuval: `9000×6000` piksel (`metersPerPx = 2.3333`, `500 m = 214.3 px`, `2 km = 857.1 px`).
  - Sanal karo tuvali: `9216×6144` piksel (`BORDER_REPLICATE` kenar dolgusu ile `256×256` tam katı).
  - `z=0..5` kademe dağılımı: `2×1 (2)` + `3×2 (6)` + `5×3 (15)` + `9×6 (54)` + `18×12 (216)` + `36×24 (864)` = **`1,157` karo/tema**.
  - Renkli tema (`quality=82`): `5,385,126` bayt (`5.14 MiB`).
  - Siyah-Beyaz baskı teması (`quality=84`): `9,243,016` bayt (`8.81 MiB`).
  - Toplam karo boyutu: **`14,628,142` bayt (`13.95 MiB` / `14.63 MB`)**, tamamı APK içinde sıkıştırılmadan (`ZIP_STORED`, `compress_type = 0`) tutulur ve doğrudan `mmap` ile okunur.
- **`CrsSimple` Koordinat Hizalaması:**
  - `flutter_map 8.4.0` `CrsSimple.scale(z) = 256 * 2^z` formülüne tam uyum ve `LatLngBounds` (`[-90..90]×[-180..180]`) taşmasını önlemek için `MapConstants.crsScale = 8192.0` (`256 * 2^5`) kullanılmıştır.
  - `0..9216 px → lng 0..1.125`, `0..6144 px → lat 0..-0.75`. `(0,0)`, `(4500,3000)`, `(9000,6000)` köşelerinde `z=0, 3, 5` seviyelerinde `0.0 px` sapma doğrulanmıştır.
  - `CameraConstraint.containCenter(bounds: CoordConverter.mapBounds)` ile düşük zoom'larda taşma/assertion engellenmiştir.
- **`BoundedAssetTileProvider`:**
  - `tilesGridPerZoom` sınırları dışındaki karo istekleri için önbelleğe alınmış `1×1` şeffaf PNG döndürür; dosya sistemi hatası veya boş gri blok üretmez.
- **Veritabanı İçeriği (`assets/data/demirbogaz_v2_db.json`):**
  - `10` fraksiyon (`factions`), `40` ana mekan (`major_pois`), `7` ücra mekan (`remote_sites`), `8` tarım parkı (`ag_parks`), `5` metro hattı (`M1–M5`, `M5` ring), `30` metro istasyonu (`metro_stations`), `363` mikro mekan (`micro_pois`), `19` coğrafi etiket (`geo_labels`).
  - `asset_manifest.json` içindeki `dbSha256`: `263bb00ec3b8b5ecc6816302ac21470ba0c0c57929eb5ebe1e61a1a028b414fe`.
- **Zoom LOD & Arama/Filtreleme:**
  - Görünüm alanı (`viewport`) kırpmasında `%15` tampon (`viewportPadRatio = 0.15`).
  - Normal LOD eşikleri: ana mekanlar `z >= 1.65`, mikro mekanlar `z >= 2.85`.
  - Kategori filtresi (`Eczane`, `Nalbur`, `Market`, `Benzinlik`, `Karakol`, `Tamir`, `Sağlık`, `Teknoloji`, `Su`, `Ücra`, `Çeteler`) veya arama etkinken `overrideLOD` devreye girer ve eşleşen mikro mekanlar düşük zoom'larda (`z=1.0` dahil) görünür.
  - Türkçe harf katlama (`normalizeTr`: `İ→i, I→ı, ı→i, ğ→g, ş→s, ü→u, ö→o, ç→c`) ile canlı arama.
- **Kartografik Siyah-Beyaz Görünüm:**
  - Metro hatları: `M1` kalın düz siyah, `M2` içi boş çift kenarlı beyaz çekirdek, `M3` kalın uzun kesik, `M4` dik tren traversli, `M5` nokta-çizgi; tünel/su altı geçişleri noktalı.
  - POI rozetleri: Renkli modda dairesel ikonlar; S-B modda kategoriye göre geometrik şekil kodları + beyaz halo etiketler; yağmalanmış (`isLooted`) mekanlar `%45` soluk ve `✓` rozetli.
- **Rol Güvenliği, GM Modu & Düzenleme Kilidi:**
  - Varsayılan başlangıç: `RoleMode.player`, `editLocked = true`, `PartyToken = (4500, 3000)` (`C3` pafta merkezi).
  - `Düzenleme Kilidi (Edit Lock)` şifresiz hızlı anahtardır; açıkken üstte kehribar `EditModeBanner` (`[+ Pin Ekle] [↶] [↷] [Kilitle]`) görünür.
  - `GM Modu`, büyük/küçük harf duyarlı varsayılan şifre **`Zombi`** ile tuzlanmış `SHA-256` doğrulamalı (`GmAuthHelper`) `GmPasswordDialog` üzerinden açılır; özel şifre atanabilir ve `Bu cihazda GM oturumunu hatırla` seçeneği bulunur.
  - İstemci (`Client`) olarak bir odaya bağlıyken `clientGmLockedProvider` aktif olur ve GM geçişi kilitlenir.
- **Komut Günlüğü (`OpLog`), `Undo/Redo` & `JSONL` Depolama:**
  - 7 işlem tipi (`addPoi`, `updatePoi`, `movePoi`, `toggleLooted`, `deletePoi`, `batchReveal`, `movePartyToken`).
  - Normal tüm yazımlar ve `Undo` (`inverseOf` kaydı dahil) `FileMode.append + flush()` ile eklenir; geçici dosya + atomik yeniden adlandırma yalnızca `compactOps()` içinde çalışır.
  - Aktör güvenli `Undo`: başka bir aktörün daha yeni düzenlemesini ezmez. Maksimum `200` geri alma adımı; bozuk son satır güvenle atlanır.
  - Kampanya (`campaign_<id>`) ve oda (`room_<id>`) izolasyonu, JSON yedek dışa/içe aktarma (`share_plus 13.3.1`, `file_picker 13.6.3`) ve çift onaylı sıfırlama.
- **Sunucusuz `LAN/Hotspot WebSocket` Senkronizasyon:**
  - `shelf 1.4.3` + `shelf_web_socket 3.0.0` ile Host `0.0.0.0:8765` üzerinde açılır.
  - `LocalIpSelector`: `ap0`, `swlan0`, `wlan1`, `192.168.43.*`, `192.168.49.*` gibi Hotspot arayüzlerini `wlan0` önüne alır; `tun0`, `rmnet*` ve `127.*` dışlar.
  - `bonsoir 7.1.6` ile `_demirbogaz._tcp` mDNS otomatik oda keşfi.
  - `qr_flutter 4.1.0` ile Host QR kodu üretimi; `mobile_scanner 7.5.1` yalnızca Android'de koşullu import (`qr_scanner_android.dart` / `qr_scanner_stub.dart`) ile çalışır.
  - Protokol mesajları: `HELLO`, `WELCOME_FULL_SYNC` (`playerVisibleSnapshot`), `OP_PROPOSE`, `OP_COMMIT`, `OP_REJECT` (istemci iyimser geri alma), `UPSERT_POI`, `BATCH_UPSERT_POI`, `HIDE_POI`, `OP_UNDO_SYNC`, `PING_MARKER` (4 sn animasyonlu ping), `POLICY_UPDATE`.
  - **`PrivacyFirewall`:** Oyuncu anlık görüntüsünden ve yayınlanan işlemlerden tüm `gm_*` alanlarını ve `gmOnly` kayıtlarını temizler; istemciden gelen `updatePoi` yamalarının mevcut `gm_*` alanlarını ezmesini engeller.
- **Android Arka Plan Servisi (`SyncForegroundService`):**
  - `MethodChannel("com.demirbogaz.map/fg_service")` (`Platform.isAndroid` korumalı).
  - `foregroundServiceType="specialUse"` (`PROPERTY_SPECIAL_USE_FGS_SUBTYPE`), bildirim kanalı `demirbogaz_sync_channel`.
  - `PowerManager.PARTIAL_WAKE_LOCK` + `WifiManager.WIFI_MODE_FULL_LOW_LATENCY` (API >= 29; altında `WIFI_MODE_FULL_HIGH_PERF`) kilitlerini `onDestroy()` / `ACTION_STOP` sırasında güvenle bırakır.
  - `network_security_config.xml`: yalnızca çevrimdışı yerel `ws://192.168.x.x:8765` trafiği için `cleartextTrafficPermitted="true"`.

### Çözümlenen Ana Paket Sürümleri (`pubspec.lock`)

| Paket | Sürüm | Paket | Sürüm |
|---|---|---|---|
| `flutter_map` | `8.4.0` | `latlong2` | `0.10.1` |
| `flutter_riverpod` | `3.5.0` | `shared_preferences` | `2.5.6` |
| `shelf` | `1.4.3` | `shelf_web_socket` | `3.0.0` |
| `web_socket_channel` | `3.0.3` | `bonsoir` | `7.1.6` |
| `qr_flutter` | `4.1.0` | `mobile_scanner` | `7.5.1` |
| `share_plus` | `13.3.1` | `file_picker` | `13.6.3` |
| `uuid` | `4.7.0` | `crypto` | `3.0.8` |
| `path_provider` | `2.1.7` | **Font ailesi** | `DemirbogazSans` (Inter TTF × 4) |

*(Kod tabanı: `lib/` içinde `61` Dart dosyası, `test/` içinde `6` test dosyası.)*

---

## 3. Teslim Edilen Artefaktlar & Konumları

### Android Sürüm APK'ları (`.gitignore` ile git dışında tutulur)

| Artefakt | Konum | Boyut (bayt) | Boyut (MiB / MB) | Durum |
|---|---|---|---|---|
| **Ana Sürüm APK (`arm64-v8a`)** | `D:\frp\haritalar\mega_v2\Demirbogaz_Harita_v1.0_arm64.apk` | `42,438,544` | `40.47 MiB` / `42.44 MB` | Doğrulandı & kopyalandı |
| Kaynak APK (`arm64-v8a`) | `D:\frp\demirbogaz_app\build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` | `42,438,544` | `40.47 MiB` / `42.44 MB` | SHA-256 eşleşti |
| Eski/32-bit APK (`armeabi-v7a`) | `D:\frp\demirbogaz_app\build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk` | `38,603,266` | `36.81 MiB` / `38.60 MB` | Derlendi |
| Emülatör/x86_64 APK | `D:\frp\demirbogaz_app\build\app\outputs\flutter-apk\app-x86_64-release.apk` | `44,797,835` | `42.72 MiB` / `44.80 MB` | Derlendi |

**`Demirbogaz_Harita_v1.0_arm64.apk` SHA-256 (derin denetim düzeltmeleri sonrası taze sürüm):**  
`d4b0f3e68c020d9ab75d8316228152b9ed2c6d5b792b7e06320a02fdb9e36b3a`

> **Not:** Sürüm APK şu anda Flutter varsayılan debug anahtarıyla imzalanmıştır (sideload kurulum için hazırdır; Google Play yayını düşünülürse özel `keystore` eklenmelidir).

### APK ZIP İçerik Denetimi (`app-arm64-v8a-release.apk`)

- Toplam ZIP girdisi: **`2,656`**
- `assets/flutter_assets/assets/data/demirbogaz_v2_db.json`: **Var** (`157,435 B`, SHA-256 `263bb00ec3b8b5ec...` manifest ile uyumlu)
- `assets/flutter_assets/assets/data/asset_manifest.json`: **Var** (`847 B`)
- `assets/flutter_assets/assets/tiles/color/*.webp`: **`1,157` adet** (`5,385,126 B`)
- `assets/flutter_assets/assets/tiles/bw/*.webp`: **`1,157` adet** (`9,243,016 B`)
- Toplam `.webp` karo: **`2,314` adet** (`14,628,142 B`)
- `compress_type != 0` olan `.webp`: **`0`** (**%100 `ZIP_STORED` — sıkıştırmasız mmap hazır!**)
- Boş (`0 B`) `.webp`: **`0`**
- Örnek karo doğrulaması:
  - `color/0_0_0.webp`: `7,916 B`, `compress_type = 0`, `RIFF/WEBP = True`
  - `bw/5_35_23.webp`: `388 B`, `compress_type = 0`, `RIFF/WEBP = True`
- Gömülü fontlar (`4` adet): `Inter-Regular.ttf`, `Inter-Italic.ttf`, `Inter-SemiBold.ttf`, `Inter-Bold.ttf`

### Birleştirilmiş `AndroidManifest.xml` & `aapt2 dump permissions` Denetimi

**Kullanılan araç:** `Android SDK build-tools\36.0.0\aapt2.exe`  
**Paket adı:** `com.demirbogaz.demirbogaz_app`

| İzin | Durum |
|---|---|
| `android.permission.INTERNET` | Mevcut |
| `android.permission.ACCESS_NETWORK_STATE` | Mevcut |
| `android.permission.ACCESS_WIFI_STATE` | Mevcut |
| `android.permission.CHANGE_WIFI_MULTICAST_STATE` | Mevcut |
| `android.permission.FOREGROUND_SERVICE` | Mevcut |
| `android.permission.FOREGROUND_SERVICE_SPECIAL_USE` | Mevcut |
| `android.permission.POST_NOTIFICATIONS` | Mevcut |
| `android.permission.WAKE_LOCK` | Mevcut |
| `android.permission.CAMERA` | Mevcut (`uses-feature required="false"`) |
| `com.demirbogaz.demirbogaz_app.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | Mevcut (standart AndroidX) |
| **`BLUETOOTH*` (herhangi biri)** | **YOK (0 sızıntı)** |
| **`*LOCATION*` (herhangi biri)** | **YOK (0 sızıntı)** |

`SyncForegroundService` (`PROPERTY_SPECIAL_USE_FGS_SUBTYPE`) ve `android:networkSecurityConfig="@xml/network_security_config"` birleştirilmiş manifest içinde doğrulanmıştır.

### Windows `.exe` Derleme Durumu

`flutter doctor -v` çıktısında **`6/7 [√]`, `1 [!]`**:
- `[!] Visual Studio - develop Windows apps` — Visual Studio Community 2026 (`18.11.3`) kurulu olmakla birlikte **`C++ CMake tools for Windows`** ve **`Windows 10/11 SDK`** bileşenleri eksik olduğu için `flutter doctor` `SSMS 22`'ye düşmektedir.
- Bu nedenle bu makinede `flutter build windows --release` **henüz çalıştırılmamıştır**.
- Eksik bileşenleri yüklemek için Yönetici PowerShell komutu (tek satır):
  ```powershell
  & "C:\Program Files (x86)\Microsoft Visual Studio\Installer\vs_installer.exe" modify --installPath "C:\Program Files\Microsoft Visual Studio\18\Community" --add Microsoft.VisualStudio.Workload.NativeDesktop --includeRecommended --passive --norestart
  ```
- Kurulumdan sonra `flutter build windows --release` çalıştırılarak `build\windows\x64\runner\Release\demirbogaz_app.exe` üretilebilir.

### Baskı Haritaları (`D:\frp\haritalar\mega_v2\`)

Uygulama dışı yüksek çözünürlüklü baskı dosyalarına hiç dokunulmamış, yalnızca doğrulanmış APK eklenmiştir:
- `01_DEMIRBOGAZ_OYUNCU_RENKLI.png` (`6,408,813 B`), `02_DEMIRBOGAZ_OYUNCU_SIYAH_BEYAZ.png` (`3,066,018 B`)
- `03_DEMIRBOGAZ_GM_RENKLI.png` (`6,470,208 B`), `04_DEMIRBOGAZ_GM_SIYAH_BEYAZ.png` (`3,092,203 B`)
- `05`–`08_ATLAS_5x5_*.pdf` (4 dosya, `8.9–15.2 MB`)
- `09`–`12_POSTER_YAPISTIRMALIK_5x5_*.pdf` (4 dosya, `9.8–16.6 MB`)
- `13`–`14_POSTER_YAPISTIRMALIK_3x3_MASA_OYUNCU_*.pdf` (2 dosya, `4.7–8.0 MB`)
- **`Demirbogaz_Harita_v1.0_arm64.apk`** (`42,438,544 B` — yeni eklendi)

---

## 4. Test ve Kalite Sonuçları

- **`flutter analyze`:** **`No issues found!`** (`0` hata, `0` uyarı, `2.8 s`).
- **`flutter test --reporter expanded`:** **`32/32 All tests passed!`** (`4 s`, `TEST_EXIT=0`):
  - `test/gm_auth_test.dart` (4 test): varsayılan kilit/oyuncu modu, `rememberGmSession`, büyük/küçük harf duyarlı `Zombi` SHA-256 doğrulama, özel şifre tuzlama.
  - `test/lod_filter_engine_test.dart`: Türkçe harf katlama (`normalizeTr`), LOD görünürlük eşikleri, `%15` viewport tamponu, `overrideLOD` ve sayaçlar.
  - `test/op_log_engine_test.dart`: gerçek `assets/data/demirbogaz_v2_db.json` şema ve adet doğrulaması, 7 işlem tipi (`gm_*` korunumu dahil), `batchReveal` tersine çevirme, `inverseOf` append-only `Undo`, aktör güvenli `Undo`, `OP_REJECT` geri alma, max `200` adım sınırı, bozuk son satır atlama ve atomik `compactOps()`.
  - `test/privacy_firewall_test.dart`: `gmOnly` engelleme ve tüm `gm_*` alanlarını temizleme.
  - `test/sync_protocol_test.dart` (3 grup test): `LocalIpSelector` Hotspot önceliklendirme/VPN-hücresel dışlama + gerçek loopback WebSocket entegrasyon testi + **denetim regresyon testi** (Host kampanya kalıcılığı ve `Undo/Redo` yayını, Client `Undo/Redo` + `OP_REJECT` geri alma, oda izolasyonu + `leaveSession` yerel kampanya geri yükleme, reconnect'te `0` çift `OP_COMMIT`).
  - `test/widget_smoke_test.dart` (5 test): Oyuncu + kilitli açılış, `CrsSimple` köşe hizalama (`z=0, 3, 5`), `GmPasswordDialog` (`Zombi` ile açılış **ve `Bu cihazda GM oturumunu hatırla` anahtarının Oyuncu modunda gizli olduğu regresyon testi**), düşük zoom'da (`z=1.0`) `Eczane` filtresi `overrideLOD`, `Edit Lock` banner ve `Undo/Redo`.
- **Yasaklı Kelime Taraması:**
  - Taranan yollar: `lib/`, `test/`, `tools/`, `assets/data/`, `docs/`, `README.md` (`73` metin dosyası).
  - Gerçek içerik ihlali: **`0`**.
  - *(Not: Otomatik tarayıcı, yalnızca `tools/validate_db.py:37` satırındaki kara liste dizisi tanımının kendisini yakalamıştır; uygulama kodu, veritabanı, testler ve dokümantasyonda 0 eşleşme vardır.)*
- **Yasaklı Paket Taraması (`pubspec.yaml` & `pubspec.lock`):**
  - `drift`: **`0`**
  - `sqlite3_flutter_libs`: **`0`**
  - `nearby_connections`: **`0`**
- **Flutter Doctor Notu:**
  - `flutter doctor` iki adet `adb.exe` (`Android\Sdk\platform-tools` ve WinGet `Google.PlatformTools`) hakkında bilgi uyarısı verir; derlemeyi etkilemez.

---

## 5. Git Geçmişi ve Depo Bilgisi

- **Uzak Depo (`origin`):** `https://github.com/Muhammed-KRM/Harita.git`
- **Dal:** `main` (`origin/main` ile senkronize)

| Commit | Tarih | Özet | Değişiklik |
|---|---|---|---|
| `59c01a0` | 2026-12-25 | `chore(faz-0): initialize Harita repo, add v2.3 architecture doc and Faz 0 setup` | `3` dosya, `+1178` |
| `f724140` | 2026-12-25 | `feat(faz-1): WebP tile pyramid (z0-z5), validated DB with geo_labels, Flutter scaffold & Android native configs` | `2367` dosya, `+10285` |
| `d4934ff` | 2026-12-25 | `feat(faz-2a): core domain models, OpLog/UndoRedo, LOD filter, Zombi GmAuth & JSONL storage` | `29` dosya, `+4581` |
| `bf0ba7b` | 2026-12-25 | `feat(faz-4a): serverless LAN/Hotspot WebSocket host/client, mDNS, PrivacyFirewall & sync tests` | `10` dosya, `+2315` |
| `6b86f26` | 2026-12-25 | `feat(faz-2b-4b): CrsSimple map engine, B&W painters, edit lock, Zombi GM UI & SyncRoomModal` | `29` dosya, `+5991 / -150` |
| `38f750a` | 2026-12-25 | `fix(android): disable kotlin incremental cache for cross-drive Windows builds` | `1` dosya, `+2` |
| `b7d21a2` | 2026-12-25 | `docs(faz-5): add comprehensive handoff report DEVIR_TESLIM_RAPORU.md` | `1` dosya, `+269` |
| `d03d29d` | 2026-12-25 | `fix(sync-audit): host/client Undo-Redo sync, campaign/room isolation & clean snapshot reconnect` | `6` dosya, `+447 / -39` |
| `3d6bad8` | 2026-12-25 | `fix(sync-audit): guard SyncManager disposal callbacks against disposed Riverpod Ref` | `2` dosya, `+19 / -6` |
| `f730599` | 2026-12-25 | `fix(ui-audit): guard rememberGmSession behind GM mode & wire synced Undo/Redo` | `3` dosya, `+22 / -20` |
| *(son)* | 2026-12-25 | `docs(audit): update DEVIR_TESLIM_RAPORU.md after deep audit fixes & APK rebuild` | Bu rapor |

---

## 6. Başka Bilgisayarda Kurulum & Devam Etme Rehberi

1. **Depoyu klonlayın:**
   ```powershell
   git clone https://github.com/Muhammed-KRM/Harita.git D:\frp\demirbogaz_app
   cd D:\frp\demirbogaz_app
   ```
2. **Gerekli ortamı doğrulayın:**
   - Flutter `3.50.1+` (`stable`) ve Dart `3.14.0+`
   - Android derleme için: Temurin JDK `17` (`JAVA_HOME`) ve Android SDK (`ANDROID_HOME`, `platforms;android-34/35/36`, `build-tools;34.0.0/35.0.0/36.0.0`)
   - Windows `.exe` derleme için: Visual Studio 2022/2026 **"Desktop development with C++"** iş yükü (`MSVC`, `C++ CMake tools`, `Windows 10/11 SDK`)
   ```powershell
   flutter doctor -v
   ```
3. **Bağımlılıkları çekin ve test edin:**
   ```powershell
   flutter pub get
   flutter analyze
   flutter test
   ```
4. **Android sürüm APK üretin** *(Windows diskler arası Kotlin önbellek düzeltmesi `android/gradle.properties` içinde hazırdır)*:
   ```powershell
   flutter build apk --release --split-per-abi
   ```
   Çıktı: `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk`
5. **Windows masaüstü `.exe` üretin** *(VS C++ kuruluysa)*:
   ```powershell
   flutter build windows --release
   ```
   Çıktı: `build\windows\x64\runner\Release\demirbogaz_app.exe`

---

## 7. Telefona Sideload Kurulum ve Masada Kullanım Rehberi

1. **APK Kurulumu:**
   - Modern telefonlar için `Demirbogaz_Harita_v1.0_arm64.apk` (`40.47 MiB`) dosyasını USB/WhatsApp/Drive ile telefona kopyalayın.
   - Telefonda dosyaya dokunup *"Bilinmeyen uygulamalara izin ver"* onayını vererek kurun.
   - *(Eski 32-bit Android cihazlarda `app-armeabi-v7a-release.apk` kullanılır.)*
   - *(USB + `adb` ile: `adb install -r D:\frp\haritalar\mega_v2\Demirbogaz_Harita_v1.0_arm64.apk`)*
2. **İnternetsiz Masada Eşleşme (Hotspot + QR):**
   - GM telefonunda **Mobil Erişim Noktası (Hotspot)** açın (mobil veri kapalı olabilir; internet gerekmez!).
   - Oyuncular GM'in Hotspot ağına bağlanır.
   - GM uygulamada sağdaki **Oturum (`LAN/QR`)** simgesine dokunur → **Host** sekmesinde odayı başlatır (`ap0` / `192.168.43.*` gibi Hotspot IP'si otomatik önceliklenir).
   - Oyuncular **İstemci** sekmesinde mDNS listesinden odayı seçer **veya** **`QR Tara`** ile GM ekranındaki QR kodu okutur.
   - Host telefon ekranı kilitlense bile `SyncForegroundService` (`PARTIAL_WAKE_LOCK` + `WifiLock`) sunucuyu canlı tutar.
3. **GM Modu Şifresi Hatırlatması:**
   - Varsayılan GM Modu şifresi: **`Zombi`** *(büyük/küçük harf duyarlı)*.
   - **Ayarlar (`⚙`) → GM Modu** ile şifreli geçiş yapılır. İsteğe bağlı olarak özel şifre belirlenebilir ve *Bu cihazda GM oturumunu hatırla* açılabilir.
   - *Düzenleme Kilidi* şifresizdir; kazara pin taşımamak için varsayılan olarak kilitli başlar.

---

## 8. Bilinen Kısıtlar & İsteğe Bağlı Faz 6 Yol Haritası

1. **Gerçek Cihaz Hotspot Saha Testi:** Loopback WebSocket testleri geçti; ancak 2–5 gerçek Android telefonun Hotspot üzerinden uzun oturum, ekran kilidi ve Doze modu altındaki kararlılığı sahada test edilmelidir.
2. **Windows `.exe` Derlemesi & `mobile_scanner` Doğrulaması:** VS C++ `CMake` + `Windows SDK` kurulduktan sonra `flutter build windows --release` çalıştırılıp `qr_scanner_stub.dart` koşullu import'u ve masaüstü kısayolları (`Ctrl+Z/Y`, `Esc`) gerçek Windows çalıştırılabilir dosyasında doğrulanmalıdır.
3. **Android Release Keystore İmzalama:** Şu anki APK debug anahtarıyla imzalıdır. Kalıcı güncelleme uyumu ve mağaza dağıtımı istenirse özel `upload-keystore.jks` tanımlanmalıdır.
4. **Şifreli GM Sırları (`gm_secrets.enc`):** İleri güvenlik istenirse GM özel notları ve şifreli veriler için ayrı bir AES-GCM kasası (`gm_secrets.enc`) eklenebilir.
5. **`Nearby Connections` P2P (Opsiyonel):** v1.0 APK'da sıfır Bluetooth/Konum izni kuralını korumak için bilinçli olarak ertelenmiştir (`SyncRoomModal` içinde not olarak belirtilir). İnternetsiz Hotspot'suz doğrudan P2P gerekirse Faz 6'da ayrı bir derleme bayrağı/flavors altında eklenebilir.
6. **AGP 9 / Gradle 10 Uyarıları:** `android.builtInKotlin=false` ve `android.newDsl=false` şu an Flutter şablonu gereği aktiftir; gelecekteki Flutter/AGP 10 sürümlerinde eklentiler güncellendiğinde yeni built-in Kotlin DSL'e geçilebilir.
