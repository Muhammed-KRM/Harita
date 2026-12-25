# 🗺️ Demirboğaz İnteraktif Harita Uygulaması — Kapsamlı Mimari, Dosya/Fonksiyon Rehberi ve Uçtan Uca Süreç Ansiklopedisi *(v2.3 — Faz 0 Eklendi)*

> **Revizyon Notu (v2.3 — Faz 0 Eklendi):** Başlangıçta başka bir bilgisayarda veya temiz ortamda sıfır sürprizle kuruluma geçilebilmesi için **Bölüm 0 (Faz 0: Ortam, SDK, Git ve Derleme Doğrulama / Kurulum)** eklenmiş; alt bölümdeki Yol Haritası `Faz 0`'dan başlayacak şekilde güncellenmiş ve **Geliştirme, Commit ve Gece Otonom Çalışma Kuralları** (`Parça Parça Kodlama`, `Sürekli Commit & Push`, `DEVIR_TESLIM_RAPORU.md`) tanımlanmıştır.

> **Revizyon Notu (v2.1):** İki tur bağımsız teknik mimari denetiminde tespit edilen tüm derleme, `CrsSimple` karo hizalama, `JSONL` append/compact ayrımı, Android Doze `WakeLock/WifiLock`, `WELCOME_FULL_SYNC` snapshot, Windows QR koruması, `noCompress += "webp"`, çoklu cihaz veri kaybı, gizlilik ve `Zombi` şifreli GM Modu kararları tek tutarlı sürümde birleştirilmiştir. *(Not: Bölüm 2.1'deki `Flutter 3.50.1`, `PIL 13.0.0` ve `cv2 5.0.0` sürümleri geliştirme makinesinde doğrudan çalıştırılarak doğrulanmış gerçek sürümlerdir.)*

> **Doküman Amacı:** Bu doküman, **Lanetli Dünya (Sürüm 2.0)** masaüstü FRP sisteminin **Mega-Demirboğaz v2 (`9000×6000`)** haritasını hem **Windows bilgisayarda (native `.exe`)** hem de **Play Store dışı sideload Android `.apk`** olarak %100 çevrimdışı çalıştıracak **Demirboğaz İnteraktif Harita Uygulaması** (`demirbogaz_app`) için hazırlanmış uçtan uca mühendislik ansiklopedisidir. Kaynak kod yazımına geçmeden önce; projenin neden bu teknolojileri seçtiğini, **her bir klasörün, her bir dosyanın ve içindeki her bir sınıf/fonksiyonun ne işe yaradığını**, sunucusuz yakın cihaz paylaşım protokolünü ve kullanıcının arayüzde yaptığı her işlemin tıklama anından yerel kalıcılığa, ağ senkronizasyonuna ve tekrar ekrana çizime kadar nasıl aktığını eksiksiz anlatır.

---

## İçindekiler

0. [BÖLÜM 0 (FAZ 0): Ortam, SDK, Git ve Derleme Doğrulama / Kurulum](#bölüm-0-faz-0-ortam-sdk-git-ve-derleme-doğrulama--kurulum)
1. [BÖLÜM 1: Projenin Amacı, Felsefesi ve Çalışma Mantığı](#bölüm-1-projenin-amacı-felsefesi-ve-çalışma-mantığı)
2. [BÖLÜM 2: Kullanılan Teknolojiler, Kütüphaneler, SDK Ortamı ve Ekosistem](#bölüm-2-kullanılan-teknolojiler-kütüphaneler-sdk-ortamı-ve-ekosistem)
3. [BÖLÜM 3: Tüm Projenin Klasör ve Dosya Yapısı (Tam Harita)](#bölüm-3-tüm-projenin-klasör-ve-dosya-yapısı-tam-harita)
4. [BÖLÜM 4: Karo Üretim Hattı, Gerçek Veri Şeması ve Yerel Kalıcılık](#bölüm-4-karo-üretim-hattı-gerçek-veri-şeması-ve-yerel-kalıcılık)
5. [BÖLÜM 5: Çekirdek Harita Motoru, Zoom LOD ve Filtre Ezme (`Filter Override`) Katmanı](#bölüm-5-çekirdek-harita-motoru-zoom-lod-ve-filtre-ezme-filter-override-katmanı)
6. [BÖLÜM 6: Düzenleme Kilidi (`Edit Lock`) ve Sınırsız `Undo / Redo` Motoru](#bölüm-6-düzenleme-kilidi-edit-lock-ve-sınırsız-undo--redo-motoru)
7. [BÖLÜM 7: Sunucusuz Yakın Cihaz Ortak Harita Senkronizasyonu](#bölüm-7-sunucusuz-yakın-cihaz-ortak-harita-senkronizasyonu)
8. [BÖLÜM 8: Arayüz (`UI`), Minimalist Tasarım, Ekranlar ve Ergonomi](#bölüm-8-arayüz-ui-minimalist-tasarım-ekranlar-ve-ergonomi)
9. [BÖLÜM 9: Uçtan Uca Kullanıcı Süreçleri (Adım Adım Akışlar)](#bölüm-9-uçtan-uca-kullanıcı-süreçleri-adım-adım-akışlar)
10. [BÖLÜM 10: Tüm Dosyaların, Sınıfların ve Fonksiyonların Tam Teknik Referans Sözlüğü (Ekler)](#bölüm-10-tüm-dosyaların-sınıfların-ve-fonksiyonların-tam-teknik-referans-sözlüğü-ekler)
    - **EK A:** Python Karo Üretim Hattı (`tools/slice_tiles.py`) ve Gerçek JSON Veri Sözleşmesi (`demirbogaz_v2_db.json`)
    - **EK B:** Core, Domain, Data ve Sync Katmanları (`lib/core/`, `lib/domain/`, `lib/data/`, `lib/sync/`) Tam Dosya & Fonksiyon Referansı
    - **EK C:** Map Engine, Editor, UI Bileşenleri (`lib/map/`, `lib/editor/`, `lib/ui/`) ve Native Android/Windows Yapılandırması

---

## BÖLÜM 0 (FAZ 0): Ortam, SDK, Git ve Derleme Doğrulama / Kurulum

Faz 1'de karo kesme (`tools/slice_tiles.py`) veya Flutter iskelet kurulumuna geçmeden önce, tüm araçların, SDK ortam değişkenlerinin, kaynak harita dosyalarının ve Git deposunun hazır olduğu **tek seferde** doğrulanır. Bu bölüm hem mevcut geliştirme makinesi hem de projeyi GitHub'dan (`Harita.git`) klonlayacak yeni bir Windows bilgisayar için eksiksiz başlangıç rehberidir.

### 0.1. Faz 0 Kontrol Matrisi

| Bileşen | Gereksinim / Beklenen Değer | Kontrol Kriteri | Kullanım Amacı |
| :--- | :--- | :--- | :--- |
| **`Git`** | `user.name=Muhammed-KRM`<br>`user.email=ustunmuhammed09@gmail.com`<br>`origin=https://github.com/Muhammed-KRM/Harita.git` | `git --version`, yerel repo kimliği ve uzak `origin` tanımlı | Sürüm kontrolü, faz sonu commit & push, başka PC'ye devir teslim |
| **`Flutter` & `Dart`** | `stable` kanalı (doğrulanmış: `3.50.1`) | `flutter --version`, `dart --version`, `flutter doctor` | Tek kod tabanından Android `.apk` ve Windows `.exe` üretimi |
| **`Python 3`** | `Pillow` (`PIL`), `OpenCV` (`cv2`), `numpy` | `import PIL, cv2, numpy` hatasız | Build-time `9000×6000 → 9216×6144` WebP karo piramidi ve DB doğrulama |
| **`JDK 17`** | Adoptium Temurin JDK 17 (portable ZIP destekli), `JAVA_HOME` + `%JAVA_HOME%\bin` | `java -version` (`17.x`) ve `javac -version` (`17.x`) | Gradle / Android `.apk` derleme motoru |
| **`Android SDK`** | `cmdline-tools\latest`, `platform-tools`, `platforms;android-35`, `platforms;android-34`, `build-tools;35.0.0`, `build-tools;34.0.0`, lisanslar kabul edilmiş, `ANDROID_HOME` & `ANDROID_SDK_ROOT` tanımlı | `flutter doctor -v` çıktısında `[√] Android toolchain` ve `adb version` | Release sideload `.apk` derlemesi ve telefona doğrudan kurulum/logcat |
| **`Visual Studio Community 2026`** *(Desktop development with C++)* | `MSVC`, `CMake`, `Windows SDK` (`Microsoft.VisualStudio.Workload.NativeDesktop`) | `vswhere.exe` sorgusunda iş yükü kurulu ve `flutter doctor` Windows `[√]` | Native Windows `.exe` Host (gömülü WebSocket + `dart:io`) derlemesi |
| **4 Kaynak Dosya** *(Mega-Demirboğaz v2)* | `mega_v2_base_color.png`<br>`mega_v2_base_bw.png`<br>`demirbogaz_v2_db.json`<br>`mega_v2_meta.json` | 4 dosya da mevcut ve boyutları `> 0` bayt | Renkli/S-B karo üretimi, POI veritabanı ve `geo_labels` birleştirme |

### 0.2. Hızlı PowerShell Kontrol Komutları (10 Saniye Doğrulama)

Aşağıdaki komut bloğu Windows PowerShell 5.1+ üzerinde herhangi bir değişiklik yapmadan tüm Faz 0 matrisini 10 saniye içinde denetler:

```powershell
# 1) Git, Flutter, Dart ve Python paket kontrolü
git --version
flutter --version
dart --version
python --version
python -c "import PIL, cv2, numpy; print('PIL:', PIL.__version__, '| cv2:', cv2.__version__, '| numpy:', numpy.__version__)"

# 2) JDK 17 kontrolü
Write-Host "JAVA_HOME=$env:JAVA_HOME"
java -version
javac -version

# 3) Android SDK ve paket kontrolü
Write-Host "ANDROID_HOME=$env:ANDROID_HOME | ANDROID_SDK_ROOT=$env:ANDROID_SDK_ROOT"
adb version
$sdkManager = Join-Path $env:ANDROID_HOME "cmdline-tools\latest\bin\sdkmanager.bat"
if (Test-Path $sdkManager) {
    & $sdkManager --list_installed | Select-String "platform-tools|platforms;android-(34|35)|build-tools;(34|35)\.0\.0"
} else {
    Write-Warning "sdkmanager.bat bulunamadı: $sdkManager"
}

# 4) Visual Studio Community 2026 — Desktop development with C++ (vswhere)
$vswhere = "C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe"
if (Test-Path $vswhere) {
    & $vswhere -all -products * -requires Microsoft.VisualStudio.Workload.NativeDesktop -property displayName,installationPath
} else {
    Write-Warning "vswhere.exe bulunamadı."
}

# 5) Mega-Demirboğaz v2 4 kaynak dosya kontrolü (kendi kaynak klasörünüzle değiştirilebilir)
$srcDir = "C:\Users\Kursu\.gemini\antigravity\brain\acce95a5-ec54-4da2-8364-f987a1345d53\scratch"
foreach ($f in @("mega_v2_base_color.png", "mega_v2_base_bw.png", "demirbogaz_v2_db.json", "mega_v2_meta.json")) {
    $p = Join-Path $srcDir $f
    if (Test-Path $p) {
        $sizeMB = [math]::Round((Get-Item $p).Length / 1MB, 2)
        Write-Host "[OK] $f ($sizeMB MB)"
    } else {
        Write-Warning "[EKSIK] $p"
    }
}

# 6) Genel Flutter ortam raporu
flutter doctor -v
```

### 0.3. Eksik Bileşen Kurulum Komutları (Katılımsız / Non-Interactive)

Android Studio kurmak zorunlu değildir. Eksik bileşenler resmi taşınabilir (portable) ZIP paketleri ve tek satır Visual Studio Installer komutuyla kurulabilir:

#### A) Portable Adoptium Temurin JDK 17 (`UAC` gerektirmez)

```powershell
$jdkUrl = "https://api.adoptium.net/v3/binary/latest/17/ga/windows/x64/jdk/hotspot/normal/eclipse"
$jdkZip = "$env:TEMP\temurin-jdk17.zip"
$jdkTmp = "$env:TEMP\temurin-jdk17-extract"
$jdkDir = "C:\Users\Kursu\AppData\Local\Programs\jdk-17"

curl.exe -L $jdkUrl -o $jdkZip
if (Test-Path $jdkTmp) { Remove-Item $jdkTmp -Recurse -Force }
Expand-Archive -Path $jdkZip -DestinationPath $jdkTmp -Force
$inner = Get-ChildItem $jdkTmp -Directory | Select-Object -First 1
if (Test-Path $jdkDir) { Remove-Item $jdkDir -Recurse -Force }
New-Item -ItemType Directory -Path (Split-Path $jdkDir) -Force | Out-Null
Move-Item $inner.FullName $jdkDir
Remove-Item $jdkZip, $jdkTmp -Recurse -Force

# Kullanıcı düzeyinde ortam değişkenleri ve Flutter bağlantısı
[Environment]::SetEnvironmentVariable("JAVA_HOME", $jdkDir, "User")
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($userPath -notlike "*$jdkDir\bin*") {
    [Environment]::SetEnvironmentVariable("Path", "$userPath;$jdkDir\bin", "User")
}
$env:JAVA_HOME = $jdkDir
$env:Path = "$jdkDir\bin;$env:Path"
flutter config --jdk-dir "$jdkDir"
java -version; javac -version
```

#### B) Google Android SDK `commandlinetools-win` + `sdkmanager` (`UAC` gerektirmez)

```powershell
$sdkRoot = "C:\Users\Kursu\AppData\Local\Android\Sdk"
$cmdUrl  = "https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip"
$cmdZip  = "$env:TEMP\cmdline-tools.zip"
$cmdTmp  = "$env:TEMP\cmdline-tools-extract"
$latest  = Join-Path $sdkRoot "cmdline-tools\latest"

New-Item -ItemType Directory -Path (Join-Path $sdkRoot "cmdline-tools") -Force | Out-Null
curl.exe -L $cmdUrl -o $cmdZip
if (Test-Path $cmdTmp) { Remove-Item $cmdTmp -Recurse -Force }
Expand-Archive -Path $cmdZip -DestinationPath $cmdTmp -Force
if (Test-Path $latest) { Remove-Item $latest -Recurse -Force }
Move-Item (Join-Path $cmdTmp "cmdline-tools") $latest
Remove-Item $cmdZip, $cmdTmp -Recurse -Force

# Kullanıcı düzeyinde ortam değişkenleri ve Flutter bağlantısı
[Environment]::SetEnvironmentVariable("ANDROID_HOME", $sdkRoot, "User")
[Environment]::SetEnvironmentVariable("ANDROID_SDK_ROOT", $sdkRoot, "User")
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
foreach ($entry in @("$latest\bin", "$sdkRoot\platform-tools")) {
    if ($userPath -notlike "*$entry*") { $userPath = "$userPath;$entry" }
}
[Environment]::SetEnvironmentVariable("Path", $userPath, "User")
$env:ANDROID_HOME = $sdkRoot
$env:ANDROID_SDK_ROOT = $sdkRoot
$env:Path = "$latest\bin;$sdkRoot\platform-tools;$env:Path"
flutter config --android-sdk "$sdkRoot"

# Lisansları katılımsız kabul et ve gerekli SDK paketlerini kur
$sdkManager = "$latest\bin\sdkmanager.bat"
1..40 | ForEach-Object { "y" } | & $sdkManager --licenses
& $sdkManager "platform-tools" "platforms;android-35" "platforms;android-34" "build-tools;35.0.0" "build-tools;34.0.0"
```

#### C) Visual Studio Community 2026 — `Desktop development with C++` *(Yönetici PowerShell gerekir)*

Native Windows `.exe` Host derlemesi için `MSVC`, `CMake` ve `Windows SDK` eksikse **Yönetici (Administrator) PowerShell** penceresinde şu komut çalıştırılır *(önce `vswhere` ile kurulum yolu dinamik bulunur)*:

```powershell
$vsPath = & "C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -property installationPath
& "C:\Program Files (x86)\Microsoft Visual Studio\Installer\vs_installer.exe" modify `
    --installPath "$vsPath" `
    --add Microsoft.VisualStudio.Workload.NativeDesktop `
    --includeRecommended --passive --norestart
```

### 0.4. Git Repo ve Kimlik Kurulum Komutları

`D:\frp\demirbogaz_app\` klasörü, baskı haritalarından (`D:\frp\haritalar\mega_v2\`) ayrı olarak tek bir temiz Git deposu olarak başlatılır:

```powershell
New-Item -ItemType Directory -Path "D:\frp\demirbogaz_app\docs" -Force | Out-Null
Set-Location "D:\frp\demirbogaz_app"

git init -b main
git config user.name "Muhammed-KRM"
git config user.email "ustunmuhammed09@gmail.com"
git remote add origin https://github.com/Muhammed-KRM/Harita.git

# İlk doğrulama dokümanı ve temel dosyalar eklendikten sonra:
git add .
git commit -m "chore(faz-0): initialize Harita repo, add v2.3 architecture doc and Faz 0 setup"
git push -u origin main
```

### 0.5. Faz 0 Çıkış Kriteri (Gate)

Aşağıdaki maddeler tamamlanmadan **Faz 1 (karo kesme / `validate_db.py` / Flutter iskeleti)** başlatılmaz:

- [ ] **`flutter doctor -v`** çıktısında **`[√] Android toolchain`** yeşil onaylı (`JDK 17`, `cmdline-tools\latest`, `platforms;android-35`, `platforms;android-34`, `build-tools;35.0.0`, `build-tools;34.0.0` ve kabul edilmiş lisanslar).
- [ ] **4 Mega-Demirboğaz v2 kaynak dosyası** (`mega_v2_base_color.png`, `mega_v2_base_bw.png`, `demirbogaz_v2_db.json`, `mega_v2_meta.json`) mevcut ve boyutları doğrulandı.
- [ ] **`D:\frp\demirbogaz_app`** Git deposu `main` dalıyla başlatıldı, `user.name=Muhammed-KRM`, `user.email=ustunmuhammed09@gmail.com`, `origin=https://github.com/Muhammed-KRM/Harita.git` bağlandı ve **ilk commit** atıldı.
- [ ] *(Windows `.exe` Host derlemesi için)* **Visual Studio Community 2026 — `Desktop development with C++`** iş yükü kurulu (veya eksikse Yönetici PowerShell komutu kayıt altına alındı).
- [ ] *(Önerilen)* İlk `git push -u origin main` kimlik doğrulaması test edildi.

---

## BÖLÜM 1: Projenin Amacı, Felsefesi ve Çalışma Mantığı

### 1.1. Demirboğaz Harita Uygulaması Nedir ve Hangi Problemi Çözer?
**Lanetli Dünya (Sürüm 2.0)** kampanyası için üretilen **Mega-Demirboğaz v2** şehri; `9000×6000` piksel (`~21 km × 14 km` kurgusal ölçek) büyüklüğünde, 10 çete üssü, 40 büyük yağma/stratejik yapı, 7 ücra kenar noktası, 8 şehir içi tarım parkı, 5 renkli/desenli metro hattı (30 istasyon) ve GM'in masa başında doğaçlama yükünü azaltmak için eklenen **363 mikro-mekan** (`Bakkal`, `Market`, `Eczane`, `Nalbur`, `Tamirhane`, `Benzinlik`, `Karakol`, `Kuyu`, `Gözcü Noktası` vb.) içerir.

Bu zenginliği yalnızca düz PNG veya 25 sayfalık PDF'lerle kullanmak masa başında şu üç pratik sınırı doğurur:
1. **Görsel Kalabalık vs. Detay Çelişkisi:** Tüm 363 mikro-mekanı tek bir genel haritaya basmak haritayı okunmaz kılar; gizlemek ise oyuncular *"yakında eczane ya da nalbur var mı?"* dediğinde sayfalar arasında arama yapmayı gerektirir.
2. **Canlı Değişiklik ve Hata Riski:** Oyuncular bir eczaneyi yağmaladığında, bir sığınak keşfettiğinde veya yanlışlıkla bir işareti kaydırdığında bunu hem güvenle kilitleyip hem de gerektiğinde **tek tıkla geri/ileri alabilmek (`Undo/Redo`)** gerekir.
3. **Sunucusuz ve Mağazasız Ortak Harita İhtiyacı:** Uygulama Google Play Store'da yayımlanmayacak ve ücretli bir bulut sunucuya (`hosting`) bağlanmayacaktır; doğrudan `.apk` olarak arkadaşların telefonlarına gönderilecektir. Buna rağmen aynı masada oturan oyuncuların telefonları ile GM'in Windows laptopu/telefonu **internet olmadan** aynı ortak haritayı canlı paylaşabilmelidir.

**Demirboğaz İnteraktif Harita Uygulaması**, Google Haritalar sadeliğinde, tamamen harita odaklı, %100 çevrimdışı çalışan, tek kod tabanından hem **Windows** hem **Android `.apk`** üreten ve sunucusuz yerel ağ/P2P senkronizasyonu destekleyen özel amaçlı bir masaüstü FRP harita motorudur.

### 1.2. Sistemin Kalbi: Tahribatsız Taban ve Event-Sourced Op-Log Felsefesi
Geleneksel harita araçlarında kullanıcı bir pini sildiğinde veya taşıdığında doğrudan ana JSON dosyası üzerine yazılır. Bu yaklaşım hem geri almayı (`Undo/Redo`) zorlaştırır hem de çoklu cihaz senkronizasyonunda çakışmalara yol açar.

Bu uygulama, tıpkı modern veritabanlarında ve video editörlerindeki EDL (Edit Decision List) mantığında olduğu gibi **Tahribatsız Taban + Olay Günlüğü (`Op-Log`)** mimarisi üzerine kurulur:

1. **Salt Okunur Görsel Zemin (Karo Piramidi):** `mega_v2_base_color.png` (`9000×6000` RGB) ve `mega_v2_base_bw.png` (`9000×6000` 8-bit S-B) dosyalarının üzerinde **hiçbir yazı, pin veya metro çizgisi yoktur**. Python karo kesici (`tools/slice_tiles.py`) bu iki tabanı önce `9216×6144` (`32` ve `256`'nın tam katı) boyutuna kenar uzatmayla (`BORDER_REPLICATE`) pad'ler, ardından `256×256` WebP karo piramidine (`z=0..5`, düz `{z}_{x}_{y}.webp` isimlendirmeyle) böler. Uygulama bu karoları asla değiştirmez; yalnızca GPU üzerinde akıcı biçimde çizer.
2. **Salt Okunur Başlangıç Veritabanı (`demirbogaz_v2_db.json`):** 10 çete, 40 ana yapı, 7 ücra yer, 8 tarım parkı, 5 metro hattı (30 istasyon) ve 363 mikro-POI'nin fabrika çıkışı hali APK/EXE içine salt okunur asset olarak gömülür. Kullanıcı *"Varsayılan Haritaya Sıfırla"* dediğinde sistem sıfır veri kaybıyla ilk haline döner.
3. **Her Değişiklik Atomik Bir İşlem Kaydıdır (`MapOp`):** Kullanıcının haritada yaptığı her değişiklik (`ADD_POI`, `DELETE_POI`, `UPDATE_POI`, `MOVE_POI`, `TOGGLE_LOOTED`, `MOVE_PARTY_TOKEN`) ana veriyi ezmez; kampanya/oda bazlı ayrı bir **işlem günlüğü (`ops_<campaignId>.jsonl` / `room_<roomId>.jsonl`)** dosyasına `{ opId, seq, ts, actorId, type, targetId, patch/before/after, visibility }` şeklinde eklenir.
4. **Tek Modelden Üç Kazanç:**
   - **Sınırsız ve Çakışma-Güvenli `Undo / Redo`:** Her cihazın kendi değişikliklerinin deterministik bir tersi (`before` anlık görüntüsü veya soft-delete tombstone bayrağı) vardır; kısmi `patch` güncellemesi sayesinde GM'in gizli notları asla ezilmez.
   - **Anlık Yerel Kalıcılık:** Uygulama kapatılıp açıldığında `base_db + replay(ops_log)` milisaniyeler içinde (<15 ms) çalıştırılır; 1.000 işlemi aşınca `compactOps()` ile temiz `snapshot.json` alınır.
   - **~150 Byte'lık Canlı Çoklu Cihaz Senkronizasyonu:** Aynı masadaki telefonlara tüm 400+ pinlik veritabanını yeniden yollamak yerine yalnızca o tek `MapOp` delta nesnesi WebSocket üzerinden yayınlanır.

### 1.3. Uygulamanın 6 Çekirdek Yeteneği
1. **Akıllı Zoom LOD + Kategori Filtre Ezme (`Filter Override`):** Normal gezinmede harita temizdir; yakınlaştıkça mikro-mekanlar açılır. Ancak kullanıcı üstteki **"Eczane"** filtresine dokunduğu anda `overrideLOD = true` devreye girer ve harita **en uzak görünümde bile olsa** şehirdeki tüm eczaneler anında vurgulanarak belirir.
2. **Varsayılan Kilitli Düzenleme + Sınırsız `Undo / Redo` + Kalıcı Parti Piyonu:** Oyun sırasında yanlışlıkla pin silinmesini veya sürüklenmesini önlemek için düzenleme katmanı varsayılan olarak **kilitlidir (`editLocked = true`)**. Kullanıcı **Ayarlar → Düzenleme Kilidini Aç** anahtarını çevirdiğinde üstte ince bir uyarı şeridi ile `+ Pin Ekle`, `↶ Geri Al`, `↷ İleri Al` kontrolleri belirir. Ayrıca *"Geçen oturum nerede kalmıştık?"* sorusu için sürüklenebilir tek bir kalıcı **Ekip / Parti Piyonu (`PartyToken`)** ve 4 saniyelik geçici **"Buraya Bak!"** ping halkası bulunur.
3. **Tek APK'da Çift Mod (`Oyuncu ↔ Zombi Şifreli GM`) ve Çift Stil (`Renkli ↔ Kartografik S-B`):** Ortak ağ bağlantısı kurulamadığı durumlarda bile tek bir APK hem oyuncular hem GM tarafından eksiksiz kullanılır. Uygulama her açılışta güvenli varsayılan olarak **Oyuncu Modu (`RoleMode.player`)** ile başlar; **GM Modu (`RoleMode.gm`)** yalnızca Ayarlar'dan **`Zombi`** şifresi *(tuzlu `SHA-256` özetle doğrulanır)* girildiğinde açılır. Karolar ve canlı vektör katmanı ayrıştırıldığı için hem görsel tema (renkli ↔ taramalı S-B) hem de bilgi düzeyi **sayfa yenilemeden 1 kare içinde** değişir.
4. **Sunucusuz Yakın Cihaz Ortak Harita Paylaşımı:** Bulut sunucu olmadan; **v1.0 birincil** olarak **Yerel Wi-Fi / Mobil Hotspot Gömülü WebSocket + QR Kod (ana yöntem) + mDNS (ev Wi-Fi bonusu)** (Windows `.exe` ↔ Android ve Android ↔ Android) kullanılır. **Google Nearby Connections (BLE → BT → Wi-Fi Direct)** ise `SyncTransport` arayüzünü koruyacak şekilde **Faz 6 (Opsiyonel)** olarak planlanmıştır; böylece v1.0 sideload APK hiçbir Bluetooth/Konum izni veya GMS zorunluluğu taşımaz.
5. **GM Gizlilik Güvenlik Duvarı (`Privacy Firewall`) & Kısmi Patch Koruması:** Host (GM) cihazı, `visibility == "gm_only"` olan mikro-mekanları, Gezgin sırlarını ve özel GM notlarını oyuncu soketlerine göndermeden önce protokol katmanında süzer; gizli bir pini açarken **`UPSERT_POI`**, gizlerken **`HIDE_POI`** yollar; istemciden gelen güncellemelerde `gm_*` alanlarını korur.
6. **%100 Çevrimdışı, Tek Kod Tabanı (`Windows .exe + Android APK`):** `Flutter (Dart)` ile tek proje üzerinden hem sideload Android `.apk` (~32–44 MB) hem native Windows `.exe` masaüstü uygulaması üretilir; internet bağlantısı hiçbir aşamada gerekmez.

```mermaid
flowchart TD
    subgraph ASSETS["Salt Okunur Paketlenmiş Kaynaklar (APK / EXE)"]
        T1["WebP Karolar: color z_x_y.webp"]
        T2["WebP Karolar: bw z_x_y.webp"]
        DB["demirbogaz_v2_db.json (458 Nokta + geo_labels)"]
    end

    subgraph CORE["Uygulama Çekirdeği (Flutter / Dart)"]
        REPO["MapRepository (baseDb + opsLog)"]
        ENG["OpLogEngine & Actor-Safe UndoRedo"]
        LOD["LodFilterEngine (overrideLOD + %15 Pad)"]
        STORE["JSONL Op-Log + Snapshot (campaignId / roomId)"]
    end

    subgraph UI["Sunum & Harita Motoru"]
        MAP["flutter_map (CrsSimple + BoundedAssetTileProvider)"]
        HUD["Minimal HUD (Arama, Filtre Chip, Kilit, PartyToken)"]
    end

    subgraph SYNC["Sunucusuz Senkronizasyon (SyncTransport)"]
        WS["Katman 1 (v1.0): LAN/Hotspot WebSocket + QR/mDNS"]
        NB["Katman 2 (Faz 6 Ops.): Android Nearby P2P"]
        FW["GM Privacy Firewall (UPSERT / HIDE / Patch Guard)"]
    end

    T1 --> MAP
    T2 --> MAP
    DB --> REPO
    STORE --> REPO
    REPO --> ENG
    ENG --> STORE
    ENG --> LOD
    LOD --> MAP
    HUD --> LOD
    HUD --> ENG
    ENG <--> FW
    FW <--> WS
    FW -.-> NB
```

---

## BÖLÜM 2: Kullanılan Teknolojiler, Kütüphaneler, SDK Ortamı ve Ekosistem

### 2.1. Geliştirme Makinesinin Mevcut SDK Denetimi
Projenin geliştirileceği Windows 11 bilgisayar (`flutter doctor` ve PATH taraması) doğrudan kontrol edilmiş ve gerçek ortam durumu aşağıya çıkarılmıştır:

| Bileşen / Araç | Durum | Sürüm / Yol | Uygulamadaki Rolü |
| :--- | :--- | :--- | :--- |
| **`Flutter` / `Dart`** | **Kurulu & Hazır** | `3.50.1` (`stable`) — `C:\Users\Kursu\flutter\bin\flutter.bat` | Ana uygulama çerçevesi (tek kod tabanı) |
| **`Python 3` (`Pillow`, `OpenCV`, `numpy`)** | **Kurulu & Hazır** | `PIL 13.0.0`, `cv2 5.0.0` | Build-time `9000×6000 → 256×256 WebP` karo kesimi |
| **`Node.js` / `npm`** | **Kurulu & Hazır** | `C:\Program Files\nodejs\node.exe` | Yardımcı araçlar / alternatif web testleri |
| **`Rust` / `Cargo`** | **Kurulu & Hazır** | `C:\Users\Kursu\.cargo\bin\cargo.exe` | Gerekirse gelecekte performans araçları |
| **`ADB` (Platform Tools)** | **Kurulu & Hazır** | WinGet `Google.PlatformTools` | Android telefona doğrudan APK kurulum ve logcat |
| **`Chrome`** | **Kurulu & Hazır** | `flutter doctor` Web hedefi aktif | Hızlı prototip ve arayüz testleri |
| **`Git`** | **Kurulu & Hazır** | `C:\Program Files\Git\cmd\git.exe` | Sürüm kontrolü |
| **`JDK 17` + Android SDK `cmdline-tools`** | **Kurulacak** | ~220 MB CLI paketi (Android Studio şart değil) | Release sideload `.apk` derlemesi |
| **Visual Studio C++ Workload (`MSVC`, `CMake`)** | **Zorunlu (Windows Host `.exe` için)** | SSMS 22 yüklü, C++ Desktop eksik | Native Windows `.exe` derlemesi. **Kritik Uyarı:** Mimari `dart:io` (`shelf_io.serve`, `NetworkInterface.list`, `bonsoir`, yerel `File`) kullandığı için Chrome Web/PWA içinde Host (oda kurucu) **çalışmaz**; Web derlemesi yalnızca salt okunur görüntüleyici veya bir Android Host'a bağlanan Client olabilir. |

> **Güncel Doğrulama & Kurulum:** Yukarıdaki bileşenlerin güncel kontrol matrisi, PowerShell denetim komutları, katılımsız `JDK 17` / `Android SDK` / `VS Community 2026 C++` kurulum adımları ve Git repo başlangıcı için **[BÖLÜM 0 (FAZ 0)](#bölüm-0-faz-0-ortam-sdk-git-ve-derleme-doğrulama--kurulum)** bölümünü kullanın.

### 2.2. Mimari Yığın Karşılaştırması ve Seçim Gerekçesi

| Değerlendirme Kriteri | **A) Flutter (Dart) + `flutter_map`** *(Seçilen Mimari)* | **B) React/TS + `Leaflet` + `Capacitor` + `Tauri v2`** | **C) Kotlin Multiplatform (KMP)** |
| :--- | :--- | :--- | :--- |
| **Tek Kod Tabanı (PC + Android)** | **Mükemmel:** Tek `lib/` ağacı → `.apk` + `.exe` + Web | İki ayrı native kabuk (`Capacitor` + `Tauri`) gerekir | Compose Desktop + Android olgun ama harita ekosistemi dar |
| **Render Performansı (450+ Pin)** | **60–120 FPS** doğrudan GPU (Impeller/Skia) | WebView içinde DOM/Canvas (iyi ama WebView I/O sınırı var) | İyi fakat özel `CrsSimple` karo desteği zayıf |
| **Gömülü Yerel WebSocket Sunucusu** | **Çok Kolay:** Saf Dart `shelf` + `shelf_web_socket` (Android + Windows'ta sıfır köprü) | Android'de özel Kotlin plugin (`NanoHTTPD`/`Java-WebSocket`), Windows'ta Rust `tokio-tungstenite` gerekir | Ktor CIO ile iyi ama UI/Harita maliyeti yüksek |
| **mDNS & Yakın P2P Paketleri** | `bonsoir` (mDNS) + `nearby_connections` (Android P2P) hazır | Capacitor'da Nearby/Wi-Fi Direct desteği sınırlı; manuel Kotlin gerekir | Yalnız Android'de doğal |
| **Geliştirici Hızı & Mevcut Ortam** | Flutter 3.50.1 zaten kurulu | Node kurulu ama Rust/Kotlin çift bakım yükü | JDK + Gradle baştan kurulmalı |

**Mühendislik Kararı:** Bu proje yalnızca salt okunur bir harita görüntüleyici olsaydı `React + Leaflet` en kısa yol olabilirdi. Ancak **Android içinde gömülü sunucu açma**, **Windows ↔ Android yerel ağ senkronizasyonu**, **opsiyonel Bluetooth/Wi-Fi Direct P2P** ve **tek kod tabanıyla hem PC hem APK dağıtma** gereksinimleri birleştiğinde **`Flutter (Dart)`** açık ara en temiz, az bakım gerektiren ve performanslı mimaridir.

### 2.3. Kullanılacak Kütüphaneler (`pubspec.yaml`, Android Native ve Build Araçları)

#### A) Flutter / Dart Paketleri (`pubspec.yaml` — `flutter pub get` Sırasında Sabitlenir)
> **Sürüm Sabitleme Notu:** `flutter_map` (`v7`/`v8+`) ve `flutter_riverpod` (`2.6`/`3.x`) arasında kırıcı API farkları olabileceğinden, **Faz 1** başında `pubspec.yaml` sürümleri kurulu `Flutter 3.50.1` ile uyumlu tek bir kararlı sete kilitlenecektir.

| Paket | Faz / Durum | Kullanım Amacı |
| :--- | :---: | :--- |
| **`flutter_map`** + **`latlong2`** | v1.0 | `CrsSimple` kartezyen harita motoru, özel **`BoundedAssetTileProvider`**, vektör polyline/circle/marker katmanları |
| **`flutter_riverpod`** | v1.0 | Tip güvenli, test edilebilir reaktif durum yönetimi (`Notifier`, `Provider`, seçici rebuild) |
| **`shared_preferences`** | v1.0 | Tema (`color/bw`), `editLocked`, `rememberGmSession` (`false`), `customGmPasswordHash`, `showMetro`, `showGrid5x5`, `activeCampaignId` gibi hafif ayarlar |
| **`shelf` + `shelf_web_socket` + `web_socket_channel`** | v1.0 | Host cihazda `0.0.0.0:8765` gömülü WebSocket sunucusu ve istemci bağlantısı (`dart:io` gerektirir) |
| **`bonsoir`** | v1.0 | Ev Wi-Fi ağlarında otomatik oda keşfi (`mDNS / _demirbogaz._tcp`; Hotspot'ta QR birincildir) |
| **`qr_flutter` + `mobile_scanner`** | v1.0 | **Birincil eşleşme:** Host ekranda saf Dart `qr_flutter` ile QR gösterme; Android istemcilerde **`Platform.isAndroid`** korumasıyla `mobile_scanner` kamera tarayıcı *(Windows `.exe`'de gizlenir; CMake uyarı verirse `qr_scanner_stub.dart` / `qr_scanner_android.dart` conditional import arkasına alınır)* |
| **`share_plus` + `file_picker`** | v1.0 | Kampanya `JSONL/Snapshot` yedeğini `.json` olarak dışa aktarma, paylaşma ve içe aktarma |
| **`uuid`** + **`crypto`** + **`path_provider`** | v1.0 | UUID v4 `opId/poiId`, oda token & GM Modu şifresi (`Zombi` — tuzlu `SHA-256`), kampanya/oda dosyaları için güvenli dizin |
| **Yerel Gömülü `Inter` `.ttf` Fontları** | v1.0 | %100 çevrimdışı tam Türkçe karakter (`Ç, Ğ, İ, Ö, Ş, Ü`) desteği |
| **`nearby_connections`** *(Android-only)* | **Faz 6 (Opsiyonel)** | v1.0'a **dahil edilmez.** Hotspot bile açmak istemeyen Android ↔ Android kullanıcılar için ileride eklenecek isteğe bağlı adaptör; böylece v1.0 APK gereksiz Bluetooth/Konum izni ve GMS bağımlılığı taşımaz |

*(Sadeleştirme Kararı: Önceki taslakta bulunan **`drift` + `sqlite3_flutter_libs`** bağımlılıkları tamamen çıkarılmıştır. `458` baz nokta ve birkaç yüz–bin kullanıcı işlemi için saf **`JSONL` Op-Log + periyodik `snapshot.json`** hem daha hafif hem sıfır native C derleme riski taşır.)*

#### B) Android Native & Kotlin Katmanı
* **`SyncForegroundService.kt`**: Host rolündeki Android telefon ekranı kilitlediğinde veya başka bir uygulamaya geçtiğinde işletim sisteminin WebSocket sunucusunu öldürmesini ve Wi-Fi'ı uykuya sokmasını önleyen **`specialUse`** tipli, `POST_NOTIFICATIONS` izinli kalıcı bildirimli servis; içinde **`PowerManager.PARTIAL_WAKE_LOCK`** ve **`WifiManager.WIFI_MODE_FULL_LOW_LATENCY`** *(eski API'lerde `WIFI_MODE_FULL_HIGH_PERF`)* kilitlerini yönetir.
* **`android/app/build.gradle.kts`**: APK içindeki `2,314` küçük WebP karonun hızlı kaydırmada takılmadan `mmap` ile doğrudan okunması için **`androidResources { noCompress += listOf("webp") }`** ayarı.
* **`network_security_config.xml`**: Modern Android'de (API 28+) varsayılan olarak engellenen yerel IP `ws://192.168.x.x:8765` trafiğine izin veren politika (`<base-config cleartextTrafficPermitted="true" />`).
* **`Google Play Services (Nearby)` (`com.google.android.gms:play-services-nearby`)**: **Yalnızca Faz 6 (Opsiyonel)** aktif edildiğinde eklenir; v1.0 APK'da bulunmaz.

#### C) Build-Time Python Araçları
* **`Pillow (PIL)`**: `9000×6000` `mega_v2_base_color.png` ve `mega_v2_base_bw.png` görüntülerini `LANCZOS` yeniden örnekleme ile `z=0..5` WebP karo piramidine dönüştürmek için.
* **`json` / `hashlib`**: `demirbogaz_v2_db.json` bütünlük doğrulaması ve `asset_manifest.json` üretimi için.

---

## BÖLÜM 3: Tüm Projenin Klasör ve Dosya Yapısı (Tam Harita)

Aşağıdaki ağaç yapısı, geliştirilecek `D:\frp\demirbogaz_app\` projesinin önerilen tam klasör ve dosya organizasyonunu gösterir. Mevcut baskı haritaları (`D:\frp\haritalar\mega_v2\`) bu klasörden tamamen ayrı ve bozulmadan kalır.

```text
D:\frp\demirbogaz_app\
├── pubspec.yaml                                      # Flutter bağımlılıkları, gömülü asset/font ve sürüm tanımları
├── analysis_options.yaml                             # Dart lint ve kod kalitesi kuralları
├── tools/
│   ├── slice_tiles.py                                # 9000×6000 → 9216×6144 (BORDER_REPLICATE) → z=0..5 düz {z}_{x}_{y}.webp karo kesici
│   └── validate_db.py                                # demirbogaz_v2_db.json + mega_v2_meta.json (geo_labels) doğrulayıcı/birleştirici
│
├── assets/
│   ├── data/
│   │   ├── demirbogaz_v2_db.json                     # Salt okunur DB (10 çete, 40 ana, 7 ücra, 8 park, geo_labels, 5 metro, 363 mikro-POI)
│   │   └── asset_manifest.json                       # Karo zoom seviyeleri, 9216×6144 sanal tuval, 9000×6000 aktif alan, SHA-256
│   ├── fonts/
│   │   ├── Inter-Regular.ttf                         # Çevrimdışı tam Türkçe UI & etiket fontu
│   │   ├── Inter-SemiBold.ttf
│   │   └── Inter-Bold.ttf
│   └── tiles/                                        # DÜZ klasör (pubspec.yaml alt klasör jokeri ** desteklemediği için!)
│       ├── color/{z}_{x}_{y}.webp                    # Renkli taban piramidi (z=0..5, tek klasör, kalite 82, ~14–18 MB)
│       └── bw/{z}_{x}_{y}.webp                       # Kartografik S-B taban piramidi (z=0..5, tek klasör, kalite 84, ~7–10 MB)
│
├── lib/
│   ├── main.dart                                     # Uygulama giriş noktası, ProviderScope, yerel veri hidrasyonu ve hata yakalama
│   ├── app.dart                                      # MaterialApp, tema (Renkli/S-B uyumlu), klavye kısayolları (Ctrl+Z/Y) ve ana rota
│   │
│   ├── core/
│   │   ├── constants/
│   │   │   ├── map_constants.dart                    # Canvas 9000×6000, meters_per_px (2.3333), min/max zoom, LOD eşikleri
│   │   │   └── category_registry.dart                # Tüm POI kategorileri için Türkçe ad, ikon, renk ve S-B şekil kodu sözlüğü
│   │   ├── utils/
│   │   │   ├── coord_converter.dart                  # 9000×6000 piksel (x,y) <-> CrsSimple LatLng(lat,lng) dönüşüm fonksiyonları
│   │   │   ├── id_generator.dart                     # UUID v4 ve cihaz kısa kimliği (actorId) üreticisi
│   │   │   └── gm_auth_helper.dart                   # GM Modu şifre doğrulayıcısı (varsayılan 'Zombi' — tuzlu SHA-256 özet)
│   │   └── command/
│   │       ├── op_log_engine.dart                    # Salt okunur base_db üzerine MapOp dizisini uygulayıp anlık WorldState üreten motor
│   │       └── undo_redo_controller.dart             # Sınırsız undoStack/redoStack yönetimi, ters işlem üretimi ve yerel kayıt köprüsü
│   │
│   ├── domain/
│   │   ├── enums/
│   │   │   ├── map_enums.dart                        # MapTheme(color,bw), RoleMode(player,gm), PoiTier, VisibilityScope, EditPolicy
│   │   │   └── op_types.dart                         # MapOpType(addPoi, deletePoi, updatePoi, movePoi, toggleLooted, bulkRestore)
│   │   ├── models/
│   │   │   ├── poi_model.dart                        # Tüm çete, ana yapı, ücra nokta ve mikro-POI için birleşik immutable veri modeli
│   │   │   ├── metro_model.dart                      # MetroLineModel (M1–M5 polyline/stil) ve MetroStationModel (30 istasyon)
│   │   │   ├── park_model.dart                       # AgriculturalParkModel (8 park), GeoLabelModel ve GridCellBounds (A1–E5)
│   │   │   ├── party_token_model.dart                # Kalıcı sürüklenebilir Grup/Parti Piyonu ("Geçen oturum buradaydık")
│   │   │   ├── map_op.dart                           # Atomik işlem kaydı (opId, seq, ts, actorId, patch/before/after, inverseOf)
│   │   │   ├── filter_state.dart                     # Aktif kategoriler, searchQuery, hideLooted, showMetro, showGrid5x5, showHalos
│   │   │   ├── app_settings.dart                     # Kalıcı kullanıcı tercihleri (editLocked, theme, rememberGmSession, customGmPasswordHash)
│   │   │   └── sync_models.dart                      # PeerInfo, RoomSessionState, SyncMessageEnvelope ve SyncError modelleri
│   │   └── rules/
│   │       ├── lod_filter_engine.dart                # Zoom LOD + Filter Override (overrideLOD) görünürlük karar motoru
│   │       └── privacy_firewall.dart                 # Oyunculara gönderilecek state ve delta mesajlarından gm_only alanlarını süzen kural
│   │
│   ├── data/
│   │   ├── base_db_loader.dart                       # assets/data/demirbogaz_v2_db.json okuyucu ve domain model dönüştürücü
│   │   ├── local_storage_service.dart                # Cihaz içi JSONL Op-Log (append-only) + compactOps snapshot + yedek dışa/içe aktarma
│   │   ├── settings_repository.dart                  # SharedPreferences tabanlı kalıcı ayar deposu
│   │   └── map_repository.dart                       # base_db + ops_log birleştiricisi (Single Source of Truth)
│   │
│   ├── map/
│   │   ├── bounded_asset_tile_provider.dart          # Sınır dışı karoda şeffaf 1x1 PNG döndüren güvenli AssetTileProvider
│   │   ├── demirbogaz_map_view.dart                  # Ana flutter_map sarmalayıcısı (CrsSimple, bounds clamp, jestler, tile layer)
│   │   ├── layers/
│   │   │   ├── metro_vector_layer.dart               # M1–M5 renkli (düz/kesikli tünel) ve S-B 5 farklı desenli CustomPainter katmanı
│   │   │   ├── faction_influence_layer.dart          # GM modunda 10 çete etki halkaları (yarı saydam daireler / S-B kesikli halkalar)
│   │   │   ├── grid_5x5_layer.dart                   # İsteğe bağlı A1–E5 5×5 atlas ızgarası ve köşe etiketleri
│   │   │   ├── park_label_layer.dart                 # 8 tarım parkı + su/orman/yarımada/ada italik etiket katmanı
│   │   │   ├── poi_marker_layer.dart                 # Viewport spatial culling uygulayan yüksek performanslı dinamik POI katmanı
│   │   │   └── ruler_overlay_layer.dart              # İki nokta arası canlı mesafe ölçme (metre / km) ve geçici ping halkası
│   │   └── painters/
│   │       ├── bw_metro_painter.dart                 # S-B modda M1 düz, M2 çift kenarlı, M3 kesikli, M4 tırnaklı, M5 nokta-çizgi çizici
│   │       └── poi_badge_painter.dart                # Renkli dairesel ikonlar ve S-B geometrik şekil kodlu (kare/elmas/beşgen/üçgen) rozetler
│   │
│   ├── editor/
│   │   ├── edit_mode_controller.dart                 # Düzenleme kilidi, aktif araç (seç/ekle/taşı/ölç) ve seçili POI kontrolcüsü
│   │   ├── poi_drag_handler.dart                     # Kilit açıkken haritada uzun basarak pin taşıma ve bırakıldığında MOVE_POI üretme
│   │   └── poi_form_sheet.dart                       # Yeni POI ekleme ("Buraya Eczane Ekle") veya mevcut POI düzenleme/silme formu
│   │
│   ├── sync/
│   │   ├── sync_transport.dart                       # Soyut taşıyıcı arayüzü (startHost, join, send, disconnect, incomingStream)
│   │   ├── sync_protocol.dart                        # JSON zarf serileştirme/ayrıştırma ve sürüm kontrolü (HELLO, OP_PROPOSE, OP_COMMIT...)
│   │   ├── sync_manager.dart                         # Authoritative Host / Client orkestratörü, reconnect catch-up ve conflict çözümü
│   │   ├── lan/
│   │   │   ├── local_ip_selector.dart                # ap0/swlan0/wlan1/192.168.43.* öncelikli IPv4 seçici (tun0/rmnet hariç)
│   │   │   ├── lan_ws_host.dart                      # shelf + shelf_web_socket gömülü sunucu (0.0.0.0:8765) + mDNS duyuru
│   │   │   ├── lan_ws_client.dart                    # web_socket_channel istemci + otomatik yeniden bağlanma (backoff)
│   │   │   └── mdns_discovery_service.dart           # bonsoir ile _demirbogaz._tcp yerel ev Wi-Fi masa keşfi
│   │   ├── nearby/                                   # [FAZ 6 - OPSİYONEL, v1.0 APK'YA DAHİL DEĞİL]
│   │   │   ├── nearby_p2p_transport.dart             # Android-only Google Nearby Connections (Strategy.P2P_STAR) adaptörü
│   │   │   └── nearby_permissions.dart               # Android 12–14 BT/Wi-Fi/Location izin akışı ve GMS varlık kontrolü
│   │   └── platform/
│   │       └── foreground_service_bridge.dart        # MethodChannel -> Android SyncForegroundService.kt köprüsü
│   │
│   ├── state/
│   │   └── providers.dart                            # Tüm Riverpod provider ve türetilmiş (computed) durum tanımları
│   │
│   └── ui/
│       ├── theme/
│       │   └── app_theme.dart                        # Sade, yüksek okunurluklu açık tema (Renkli) ve yüksek kontrast S-B tema
│       ├── screens/
│       │   ├── map_home_screen.dart                  # Ana tam ekran harita sayfası (Stack: Harita + Floating HUD + Çekmeceler)
│       │   └── settings_sheet.dart                   # Ayarlar paneli (Düzenleme Kilidi, GM/Oyuncu [Zombi şifreli], Renkli/S-B, Yedekle/Sıfırla)
│       └── widgets/
│           ├── gm_password_dialog.dart               # Maskeli GM Modu şifre giriş diyaloğu (varsayılan: 'Zombi', büyük/küçük harf duyarlı)
│           ├── top_search_bar.dart                   # Yüzen arama çubuğu + eşleşen sonuç listesi + temizle butonu
│           ├── category_filter_chips.dart            # Yatay kaydırılabilir filtreler (Eczane, Nalbur, Market, Benzinlik, Karakol...)
│           ├── edit_mode_banner.dart                 # Kilit açıkken üstte görünen ince turuncu bar + [+] [↶] [↷] [Kilitle]
│           ├── floating_map_controls.dart            # Sağ kenar minimal butonlar (Zoom +/-, Merkeze Dön, Cetvel, Katman/S-B, Oturum)
│           ├── poi_detail_sheet.dart                 # Alt bilgi kartı (Oyuncu: ad/tür/konum | GM: ganimet/tehlike/not + Yağmalandı anahtarı)
│           └── sync_room_modal.dart                  # Oda Kur (QR + IP + İzin Modu), Masaya Katıl (mDNS + QR Tara) ve Bağlı Cihaz Listesi
│
├── android/
│   └── app/
│       ├── build.gradle.kts                          # androidResources { noCompress += listOf("webp") } hızlı mmap ayarı
│       └── src/main/
│           ├── AndroidManifest.xml                   # v1.0: INTERNET, Wi-Fi, mDNS, WAKE_LOCK, POST_NOTIFICATIONS, specialUse, CAMERA
│           ├── res/xml/network_security_config.xml   # Yerel IP ws:// cleartext bağlantıları için güvenlik izni
│           └── kotlin/.../SyncForegroundService.kt   # specialUse + PARTIAL_WAKE_LOCK + WIFI_MODE_FULL_LOW_LATENCY servisi
│
├── windows/                                          # Standart Flutter Windows masaüstü kabuğu
│
└── test/
    ├── op_log_engine_test.dart                       # ADD/DELETE/UPDATE/MOVE/UNDO/REDO determinizm ve idempotency testleri
    ├── lod_filter_engine_test.dart                   # Zoom eşikleri ve Filter Override ("Sadece Eczaneler") birim testleri
    ├── privacy_firewall_test.dart                    # gm_only verilerin oyuncu paketlerine sızmadığını doğrulayan güvenlik testleri
    └── sync_protocol_test.dart                       # Host/Client loopback WebSocket catch-up ve seq çakışma testleri
```

---

## BÖLÜM 4: Karo Üretim Hattı, Gerçek Veri Şeması ve Yerel Kalıcılık

### 4.1. Karo Piramidi Matematiği (`tools/slice_tiles.py`) — Sıfır Kayma & Düz Paketleme
`9000×6000` piksel büyüklüğündeki iki PNG'yi (Renkli: `7.35 MB`, S-B: `4.00 MB`) tek parça olarak telefonda RAM'e açmak **~216 MB** ham RGBA bellek tüketir ve düşük/orta segment telefonlarda uygulamayı çökertebilir. Bu nedenle **256×256 piksellik WebP karo piramidi** üretilir.

**Kritik Hizalama Düzeltmesi (`9216×6144` Ön-Pad + `BORDER_REPLICATE`):**
* `9000 / 32 = 281.25` küsuratlı olduğu için önce `282`'ye yuvarlayıp küçültmek `z=0..4` seviyelerinde birkaç piksellik **pin kayması (`drift`)** yaratır.
* Bunun yerine `slice_tiles.py`, ana `9000×6000` görüntüyü **en başta** `32` ve `256`'nın tam katı olan **`9216 × 6144`** (`36×256` × `24×256`) boyutuna **sağdan `+216 px`, alttan `+144 px` `cv2.copyMakeBorder(..., cv2.BORDER_REPLICATE)`** (son kenar piksellerini doğal uzatma — asla tek renk mavi/krem şerit yok!) ile tamamlar; **ardından** her zoom seviyesinde tam `/2` bölerek piramidi üretir:

| Zoom Seviyesi (`z`) | Tam `/2` Piramit Boyutu | Yatay × Dikey Karo (`256×256`) | Toplam Karo Adedi | Görsel / Kullanım Karşılığı |
| :---: | :---: | :---: | :---: | :--- |
| **`z = 0`** | `288 × 192` *(sağ/alt `BORDER_REPLICATE` → **`512×256`**)* | `2 × 1` | `2` | Minimap / en uzak kuşbakışı |
| **`z = 1`** | `576 × 384` *(→ `768×512`)* | `3 × 2` | `6` | Tüm şehir telefona sığar |
| **`z = 2`** | `1152 × 768` *(→ `1280×768`)* | `5 × 3` | `15` | Laptop genel görünüm |
| **`z = 3`** | `2304 × 1536` | `9 × 6` | `54` | Çete bölgeleri & 5×5 pafta yakınlığı |
| **`z = 4`** | `4608 × 3072` | `18 × 12` | `216` | Mahalle & ana cadde detayı |
| **`z = 5`** | **`9216 × 6144`** (`0..9000 × 0..6000` gerçek 1:1!) | `36 × 24` | `864` | Sokak/bina seviyesi, sıfır kayma |

* **Düz Dosya İsimlendirmesi (`pubspec.yaml` Tuzağına Çözüm):** Flutter `pubspec.yaml` alt dizin jokerini (`**`) desteklemez. `{z}/{x}/{y}.webp` yapısı 146 ayrı alt klasör üreteceği için karolar **`assets/tiles/color/{z}_{x}_{y}.webp`** ve **`assets/tiles/bw/{z}_{x}_{y}.webp`** şeklinde tek seviyede düz kaydedilir; `pubspec.yaml` içinde yalnızca **2 klasör satırı** yeterlidir:
  ```yaml
  flutter:
    assets:
      - assets/data/
      - assets/tiles/color/
      - assets/tiles/bw/
  ```
* **Toplam Karo Sayısı (Tek Stil):** `1,157` karo. **WebP Bütçesi:** Renkli (`q=82`) ~13–18 MB + S-B (`q=84`) ~6–10 MB = **~22–32 MB** toplam asset (Flutter motoru dahil release `arm64-v8a` APK ~35–48 MB).

### 4.2. Gerçek Kaynak Veritabanı Şeması (`demirbogaz_v2_db.json`)
Uygulama, mevcut baskı atlaslarıyla (%100 aynı koordinatlarla) senkronize çalışan **gerçek `demirbogaz_v2_db.json`** dosyasını kullanır. Şema özeti ve gerçek kayıt örnekleri:

| Kök Anahtar | Tip / Adet | İçerik Alanları | Uygulama Katmanı |
| :--- | :---: | :--- | :--- |
| **`canvas`** | `object` | `width: 9000`, `height: 6000`, `meters_per_px: 2.3333`, `scale_bar_500m_px: 214.3`, `scale_bar_2km_px: 857.1` | Koordinat dönüşümü & cetvel |
| **`factions`** | `array[10]` | `number`, `name`, `landmark`, `color`, `x`, `y`, `pref`, `cell`, `influence_r`, `gm_status` | Oyuncu + `gm_status`/`influence_r` GM |
| **`major_pois`** | `array[40]` | `id`, `name`, `category`, `icon`, `x`, `y`, `cell` | Oyuncu + GM (Zoom ≥ 2) |
| **`remote_sites`** | `array[7]` | `id`, `name`, `category`, `icon`, `x`, `y`, `cell`, `gm_secret`, `gm_tag`, `threat` | İsim Oyuncu + `gm_secret`/`gm_tag`/`threat` GM |
| **`ag_parks`** | `array[8]` | `name`, `x`, `y`, `cell` | Harita tarım parkı etiket katmanı |
| **`geo_labels`** *(build-time eklenir)* | `array[~18]` | `name`, `kind` (`strait`/`bay`/`sea`/`peninsula`/`island`/`lake`/`river`/`forest`), `x`, `y`, `angle`, `size_tier` | `mega_v2_meta.json` kaynağından `validate_db.py` ile birleştirilen coğrafi su/orman/yarımada/ada yazıları (`DEMİRBOĞAZ`, `İÇ KÖRFEZ`, `KARASU YARIMADASI` vb.) |
| **`metro_lines`** | `dict[5]` | `M1`..`M5` (renk, ad, güzergah polyline düğümleri, tünel segmentleri) | Vektör metro katmanı |
| **`metro_stations`** | `array[30]` | `name`, `lines[]`, `hub`, `x`, `y`, `cell` | İstasyon rozet katmanı |
| **`micro_pois`** | `array[363]` | `id`, `cell`, `tile_num`, `x`, `y`, `zone`, `category`, `short_type`, `name`, `loot`, `threat`, `note`, `on_building` | Varsayılan GM katmanı (Filtre veya yakın zoom ile açılır) |

**Gerçek Kategori Dağılımı (`micro_pois` — 363 Adet):**
`remote (99)`, `food (56)`, `service (48)`, `public (28)`, `health (27)`, `auto (21)`, `water (20)`, `tech (16)`, `hardware (15)`, `shelter (10)`, `security (8)`, `logistics (7)`, `fuel (6)`, `salvage (2)`.

### 4.3. Birleşik Domain Veri Modelleri (`lib/domain/models/`)

Uygulama içinde 4 farklı JSON dizisi (`factions`, `major_pois`, `remote_sites`, `micro_pois`) tek tip filtreleme, arama ve `Undo/Redo` için ortak **`PoiModel`** sınıfına normalize edilir:

```dart
enum PoiTier { faction, major, remote, micro }
enum VisibilityScope { player, gmOnly }

class PoiModel {
  final String id;               // ör: "m_C3_13", "com_kuzey_avm", "fac_01"
  final PoiTier tier;
  final String name;             // ör: "Anadolu Eczanesi"
  final String shortType;        // ör: "Eczane" (etiket/chip eşleşmesi için)
  final String category;         // ör: "health", "hardware", "food", "fuel", "security"...
  final String iconKey;          // ör: "plus", "wrench", "bag", "flag"
  final double x;                // 0..9000 piksel uzayı
  final double y;                // 0..6000 piksel uzayı
  final String cell;             // "A1".."E5"
  final int? tileNum;            // Baskı atlasıyla birebir referans numarası (ör: 13)
  final VisibilityScope visibility;
  final bool isCustom;           // Kullanıcı/GM tarafından sonradan eklenen pin mi?
  final bool isDeleted;          // Soft-delete tombstone (Undo için)
  final bool isLooted;           // Yağmalandı / Temizlendi durumu
  final String? lootHint;        // GM ganimet notu
  final String? threat;          // "Düşük" | "Orta" | "Yüksek"
  final String? gmNote;          // Sadece GM modunda görünür ek not
  final String? playerNote;      // Oyuncuların görebileceği ortak not
  final int? factionNumber;      // 1..10 (yalnız tier == faction)
  final double? influenceRadius; // px (yalnız tier == faction)
  final List<int>? colorRgb;
}
```

### 4.4. Yerel Kalıcılık, Kampanya/Oda Dosya Ayrımı ve Sıkıştırma (`lib/data/`)
* **Ayarlar (`SettingsRepository`):** `SharedPreferences` içinde düz JSON/anahtar-değer olarak tutulur (`editLocked: true`, `theme: "color"`, `rememberGmSession: false`, `customGmPasswordHash: null`, `customGmPasswordSalt: null`, `showMetro: true`, `showGrid5x5: false`, `activeCampaignId: "default"`). **Açılışta Rol Kuralı:** `rememberGmSession == false` (varsayılan) olduğu sürece uygulama her açılışta güvenli biçimde **`RoleMode.player`** olarak başlar; GM kendi şahsi cihazında isterse Ayarlar'dan *"Bu cihazda GM oturumunu hatırla"* seçeneğini açabilir.
* **Kampanya ve Oda Bazlı `JSONL` Dosya Ayrımı (`LocalStorageService`):** Tek bir ortak dosya yerine kayıtlar çakışmasın diye ayrılır:
  * **Solo / GM Kampanyaları:** `getApplicationDocumentsDirectory()/demirbogaz_ops_<campaignId>.jsonl` *(ör. `default`, `cuma_grubu`, `cumartesi_grubu`)*.
  * **Oyuncu Olarak Katılınan Oda:** `getApplicationDocumentsDirectory()/demirbogaz_room_<roomId>.jsonl` *(oyuncunun kendi evdeki deneme pinleri GM masasıyla asla karışmaz!)*.
  * **Yazma Kuralı (Gerçek Append-Only):** Normal işlemler (**`Undo` dahil!** — asla satır silinmez, `inverseOf` içeren yeni ters işlem sona eklenir) **`FileMode.append` + `flush()`** ile yazılır; ani kapanmada yarım kalmış son satır varsa açılışta `try/catch jsonDecode` ile güvenle atlanır. **`temp file + atomic rename` yalnızca `compactOps()`** sırasında `snapshot_<scopeId>.json` yazılırken kullanılır!
* **Sıkıştırma (`compactOps()`):** Bir pini defalarca sürükleyip düzenlediğimizde `jsonl` şişmesini önlemek için işlem sayısı `1.000`'i aştığında (veya kullanıcı istediğinde) `WorldState` temiz bir `snapshot_<scopeId>.json` dosyasına atomik olarak yazılır ve eski ara `ops` kayıtları budanır.
* **Parti Piyonu (`PartyToken`) Varsayılanı:** İlk açılışta harita merkezinde **`(4500, 3000)` (`C3`)** konumunda başlar; `gmOnly` odada sadece GM, `collaborative` odada oyuncular da sürükleyebilir (`movePartyToken`).
* **Dışa / İçe Aktarma (Yedek):** Ayarlar menüsündeki **"Kampanyayı Dışa Aktar (.json)"** butonu aktif kampanyanın `snapshot + ops_log` yedeğini tek dosya olarak üretir; başka bir cihaza gönderip **"İçe Aktar"** dendiğinde aynı masa durumu saniyeler içinde kopyalanır.

---

## BÖLÜM 5: Çekirdek Harita Motoru, Zoom LOD ve Filtre Ezme (`Filter Override`) Katmanı

### 5.1. `CrsSimple` Koordinat Sistemi Eşlemesi (`lib/core/utils/coord_converter.dart`)
`flutter_map`, standart `LatLng(latitude, longitude)` tipini kullanır ancak `const CrsSimple()` seçildiğinde dünya küresel değil **düz kartezyen düzlemdir**. `9216×6144` sanal karo tuvalimiz (aktif içerik `0..9000 × 0..6000`) `maxNativeZoom = 5` seviyesinde `1:1` piksel keskinliğine kilitlenir:

```dart
// z = 5 seviyesinde 1 dünya birimi = 1 piksel olacak şekilde scale = 2^5 = 32
// Yukarı (+lat) kuzeye, aşağı (-lat) güneye karşılık gelir (y aşağı artar!)
// Sanal karo tuvali: 9216x6144 (32 ve 256'nın tam katı -> 0 drift!)
// Aktif harita ve kamera sınırı: 9000x6000
class CoordConverter {
  static const double maxNativeZoom = 5.0;
  static const double maxZoom = 6.5;   // Parmakla rahat tıklamak için dijital büyütme
  static const double _scale = 32.0;   // pow(2, 5)
  static const double mapWidth = 9000.0;
  static const double mapHeight = 6000.0;
  static const double tileCanvasWidth = 9216.0;
  static const double tileCanvasHeight = 6144.0;

  static LatLng pixelToLatLng(double x, double y) =>
      LatLng(-y / _scale, x / _scale);

  static (double x, double y) latLngToPixel(LatLng p) =>
      (p.longitude * _scale, -p.latitude * _scale);

  static LatLngBounds get mapBounds => LatLngBounds(
        pixelToLatLng(0, mapHeight),   // Güneybatı (alt-sol)
        pixelToLatLng(mapWidth, 0),    // Kuzeydoğu (üst-sağ)
      );
}
```
Bu formül sayesinde:
* `z = 0..5` arasında **her zoom seviyesinde tam `/2` hizalama** sağlanır; ekranda yarım piksellik bile kayma olmaz.
* `maxZoom: 6.5` ile yüksek DPI telefon ekranlarında ekstra karo boyutu harcamadan parmak dostu dijital büyütme sunulur.
* İki nokta arası gerçek kurgusal mesafe: `sqrt((x2-x1)^2 + (y2-y1)^2) * 2.3333` metre.
* Kamera `CameraConstraint.contain(bounds: mapBounds)` ile `9000×6000` aktif şehir sınırlarının dışına kaçamaz.

### 5.2. Zoom LOD + Filtre Ezme (`Filter Override`) Algoritması (`lib/domain/rules/lod_filter_engine.dart`)
Uygulamanın en kritik kullanıcı deneyimi kuralı budur: **Normal gezinmede sadece o zoom seviyesine yakışan detaylar görünür; ama kullanıcı bir filtre seçtiğinde (ör. `"Eczane"` veya `"Nalbur"`), o kategorideki noktalar zoom seviyesi kaç olursa olsun anında görünür!**

| Durum | `Zoom 0.0 – 1.65` (Tüm Şehir) | `Zoom 1.65 – 2.85` (Bölge) | `Zoom 2.85 – 6.5` (Mahalle / Sokak + Dijital Büyütme) |
| :--- | :--- | :--- | :--- |
| **Normal (Filtre Yok)** | 10 Çete + 5 Metro Hattı + Su/Orman | +40 Ana Yapı + 7 Ücra Yer + 8 Tarım Parkı + 30 `M` İstasyon | +363 Mikro-POI (GM modunda tümü; Oyuncu modunda yalnızca keşfedilen/eklenen `player` pinleri) |
| **Arama / Kategori Filtresi Aktif (`overrideLOD = true`)** | **Eşleşen tüm noktalar hemen görünür** (uzakta vurgulu hale/rozet + üstte *"27 Eczane bulundu"* sayacı) | Eşleşen tüm noktalar + kısa ad etiketi | Eşleşen tüm noktalar + tam ad/etiket |

```dart
List<PoiModel> computeVisiblePois({
  required List<PoiModel> allPois,
  required FilterState filter,
  required double currentZoom,
  required RoleMode roleMode,
  required LatLngBounds viewport,
}) {
  final bool hasActiveFilter = filter.activeFilterKeys.isNotEmpty ||
      filter.searchQuery.trim().isNotEmpty;

  return allPois.where((poi) {
    if (poi.isDeleted) return false;
    if (filter.hideLooted && poi.isLooted) return false;

    // 1) Rol / Gizlilik Kuralı
    if (roleMode == RoleMode.player && poi.visibility == VisibilityScope.gmOnly) {
      return false;
    }

    // 2) %15 Tamponlu Viewport Spatial Culling (kenarda pop-in/out yok, 60-120 FPS!)
    final paddedViewport = padBounds(viewport, ratio: 0.15);
    final point = CoordConverter.pixelToLatLng(poi.x, poi.y);
    if (!paddedViewport.contains(point)) return false;

    // 3) Filtre Ezme (Filter Override)
    if (hasActiveFilter) {
      return matchesFilter(poi, filter); // minZoom kuralını bilerek EZER!
    }

    // 4) Normal Zoom LOD Eşikleri
    switch (poi.tier) {
      case PoiTier.faction:
        return true;                  // Her zoomda görünür
      case PoiTier.major:
      case PoiTier.remote:
        return currentZoom >= 1.65;
      case PoiTier.micro:
        return currentZoom >= 2.85;
    }
  }).toList();
}
```

**Alt-Tür (Sub-Type) ve Türkçe Toleranslı Arama Eşleşmesi:** `demirbogaz_v2_db.json` içinde `"Eczane"` ayrı bir `category` değil `category: "health"` altında `short_type: "Eczane"` olarak geçer. Bu nedenle `matchesFilter(...)`, kullanıcının seçtiği üst filtre chip'lerini hem `category` hem de Türkçe normalize edilmiş `shortType` / `name` anahtarlarıyla eşleştirir (`normalizeTr`: **`İ→i, I→ı, ı→i, ğ→g, ş→s, ü→u, ö→o, ç→c`** katlaması). Böylece kullanıcı hızlıca `"gunes ecz"` yazdığında da `"Güneş Eczanesi"`ni anında bulur.

### 5.3. Çok Katmanlı Vektör Render Sırası (`lib/map/`)
`FlutterMap` içinde alttan üste sabit çizim sırası (Z-Index):
1. **`TileLayer`**: `urlTemplate: 'assets/tiles/{color|bw}/{z}_{x}_{y}.webp'`, **`tileProvider: BoundedAssetTileProvider(tilesGridPerZoom)`** *(sınır dışı veya eksik karoda önbellekli 1×1 şeffaf PNG döndürür; `flutter_map` sürümlerinde negatif `-y` `tileBounds` kırpma hatalarından tamamen kaçınır!)*, `maxNativeZoom: 5`, `tileSize: 256`.
   * **Faz 2 Zorunlu Hizalama Smoke Testi:** Harita motoru kurulduğu gün `(0, 0)` sol-üst ve `(9000, 6000)` sağ-alt köşelerine geçici bir test pini konulup **`z=0`, `z=3` ve `z=5`** seviyelerinde **0.0 px kayma** olduğu görsel olarak doğrulanır.
2. **`FactionInfluenceLayer`** *(Yalnız GM & ayar açıksa)*: 10 çetenin yarı saydam etki daireleri (S-B modda kesikli halka).
3. **`Grid5x5Layer`** *(Ayar açıksa)*: İnce `A1–E5` çizgileri ve köşe etiketleri (`A1`..`E5`), baskı atlasıyla birebir eşleşir.
4. **`MetroVectorLayer`**:
   - **Renkli Mod:** `M1` (`#D93025`), `M2` (`#1A73E8`), `M3` (`#188038`), `M4` (`#8E24AA`), `M5` (`#E8710A`); su altı tünelleri kesikli.
   - **Kartografik S-B Mod (`bw_metro_painter.dart`):** `M1` kalın düz siyah, `M2` içi boş çift kenarlı, `M3` kalın kesikli, `M4` demiryolu tırnaklı (`cross-tick`), `M5` nokta-çizgi (`— · —`).
5. **`ParkLabelLayer`**: `ag_parks[8]` + `geo_labels` (`DEMİRBOĞAZ`, `İÇ KÖRFEZ`, `GÜNEY AÇIK DENİZİ`, `KARASU YARIMADASI`, adalar, nehirler, göller ve dış ormanlar — zoom'a bağlı yumuşak opaklık).
6. **`PoiMarkerLayer`**: `poi_badge_painter.dart` ile Renkli dairesel ikonlar / S-B geometrik şekil kodlu rozetler (`Sağlık=Kare`, `Enerji=Elmas`, `Sanayi=Beşgen`, `Kamu=Üçgen`, `Ticari=Daire`, `Ücra=Kesikli`). **Yağmalanmış (`isLooted`)** noktalar `%45` soluklaşır ve küçük `✓` rozeti taşır.
7. **`RulerOverlayLayer` (+ `PartyToken`)**: Cetvel modu açıkken dokunulan iki nokta arası çizgi + `1.42 km` etiketi; ortak haritada GM/oyuncu tarafından bırakılan 4 saniyelik **"Buraya Bak!"** ping halkası; ve sürüklenebilir kalıcı **Ekip / Parti Piyonu (`PartyToken`)**.

---

## BÖLÜM 6: Düzenleme Kilidi (`Edit Lock`) ve Sınırsız `Undo / Redo` Motoru

### 6.1. Varsayılan Kilitli Çalışma Sözleşmesi (`editLocked = true`)
Masa başında telefonu oyuncular elden ele geçirirken veya GM haritayı hızla kaydırırken yanlışlıkla bir eczaneyi silmek ya da bir üssü sürükleyip bozmak en sık yaşanan kazalardır. Bu nedenle uygulama **güvenli varsayılan** ilkesiyle çalışır:

* **Kilit Kapalı (`editLocked = true`, Varsayılan):**
  * Haritaya dokunmak yalnızca `PoiDetailSheet` (bilgi kartı) açar.
  * Pin sürükleme (`MOVE_POI`), uzun basarak pin ekleme (`ADD_POI`), silme (`DELETE_POI`) ve düzenleme butonları tamamen devre dışıdır / gizlidir.
  * `Yağmalandı` anahtarı bile kilit kapalıyken pasif gösterilir (GM dilerse ayrı ayar olarak *"Kilitliyken de Yağmalandı işaretlenebilsin"* seçeneğini açabilir).
* **Kilit Açık (`editLocked = false`):**
  * Kullanıcı **Ayarlar → Düzenleme Kilidi** anahtarını açar *(Düzenleme Kilidi, GM şifresinden bağımsız sade bir kazara-dokunma kilididir; `GM Modu` şifresi olan **`Zombi`** ise yalnızca gizli GM katmanını korur)*.
  * Ekranın üstünde ince, dikkat çekici bir **`EditModeBanner`** belirir: *"Düzenleme Modu Açık"* | **`+ Pin Ekle`** | **`↶ Geri Al (n)`** | **`↷ İleri Al (m)`** | **`Kilitle`**.
  * Windows'ta ayrıca **`Ctrl+Z`** (Geri Al), **`Ctrl+Y` / `Ctrl+Shift+Z`** (İleri Al) ve **`Esc`** (Aktif aracı iptal et) kısayolları global olarak dinlenir.

### 6.2. Command Pattern + Event-Sourced `Op-Log` Tasarımı (`lib/core/command/`)

Her kullanıcı değişikliği, ileri ve geri yönlü deterministik veri taşıyan tek bir **`MapOp`** nesnesidir:

```dart
enum MapOpType { addPoi, deletePoi, updatePoi, movePoi, toggleLooted, movePartyToken, batchReveal }

class MapOp {
  final String opId;                  // UUID v4 (idempotency anahtarı)
  final int? seq;                     // Host tarafından atanan monoton sıra no
  final int ts;                       // Unix epoch ms
  final String actorId;               // Değişikliği yapan cihazın kısa ID'si
  final MapOpType type;
  final String targetId;              // Hedef POI id'si (veya "party_token")
  final VisibilityScope visibility;
  final Map<String, dynamic>? patch;  // updatePoi için YALNIZ değişen alanlar (gm_* ezilmez!)
  final Map<String, dynamic>? before; // Geri alma (Undo) için değişen alanların önceki hali
  final Map<String, dynamic>? after;  // addPoi için tam nesne; move/toggle için yeni değerler
  final String? inverseOf;
}
```

| İşlem Türü | İleri Uygulama (`apply`) | Geri Alma (`invert` / `Undo`) |
| :--- | :--- | :--- |
| **`addPoi`** | `world[targetId] = PoiModel.fromJson(after)` | `world[targetId].isDeleted = true` *(tombstone)* |
| **`deletePoi`** | `world[targetId].isDeleted = true` *(soft-delete — asla bellekten uçurulmaz!)* | `world[targetId] = PoiModel.fromJson(before).copyWith(isDeleted: false)` |
| **`updatePoi`** | **`patch` alanlarını mevcut nesne üzerine birleştirir** *(Client asla `gmNote`/`lootHint`/`threat`/`gmSecret` alanlarını `null` ile ezemez!)* | `before` içindeki önceki alan değerlerini geri birleştirir |
| **`movePoi`** | `world[targetId]` koordinatını `(after.x, after.y)` ve yeni `cell` (`A1..E5`) değerine günceller | `world[targetId]` koordinatını `(before.x, before.y)` ve eski `cell`'e döndürür |
| **`toggleLooted`** | `world[targetId].isLooted = after.isLooted` | `world[targetId].isLooted = before.isLooted` |
| **`movePartyToken`** | `partyToken` koordinatını `(after.x, after.y)` konumuna taşır | `partyToken` koordinatını `(before.x, before.y)` konumuna geri alır |

**Kritik `Undo/Redo`, Çakışma ve `OP_REJECT` Kuralları (`UndoRedoController`):**
1. **Solo / Host modunda** yeni işlem (`pushAndExecute(op)`) anında uygulanır, `undoStack`'a eklenir, `redoStack.clear()` yapılır ve aktif kampanya dosyasına (`demirbogaz_ops_<campaignId>.jsonl`) yazılır.
2. **Ortak Odaya Bağlı İstemci (Client) Kuralı:** İstemci bir işlem önerdiğinde UI'da geçici iyimser (`optimistic`) olarak gösterir, **ancak `demirbogaz_room_<roomId>.jsonl` dosyasına yalnızca Host'tan `OP_COMMIT` döndüğünde yazar.** Host **`OP_REJECT`** dönerse (`EDIT_LOCKED_BY_HOST`, `PERMISSION_DENIED` vb.) iyimser durum anında geri alınır ve ekranda kısa bir uyarı çıkar.
3. **Aktör Bazlı & Çakışma-Güvenli `Undo`:** Ortak odada `undo()` yalnızca **`actorId` kendi cihazına ait** ve `targetId` üzerindeki **en son işlem hâlâ o cihazın işlemiyse** doğrudan geri alır. Başka bir oyuncu aynı pini daha sonra düzenlediyse sessizce üzerine yazmaz; *"Bu pin başka bir oyuncu tarafından güncellendi"* uyarısı gösterir. (GM/Host ayrıca ayrı bir **İşlem Geçmişi** listesinden istediği herhangi bir ağ işlemini kontrollü geri alabilir.)
4. **Bellek & İdempotency:** `undoStack` RAM'de en fazla **200** adım tutar; aynı `opId` ağdan iki kez gelirse `appliedOpIds` kontrolü nedeniyle ikinci kez uygulanmaz.

```mermaid
stateDiagram-v2
    [*] --> Kilitli
    Kilitli --> DuzenlemeAcik: "Ayarlar > Kilidi Ac"
    DuzenlemeAcik --> Kilitli: "Kilitle butonu"

    state DuzenlemeAcik {
        [*] --> SecimAraci
        SecimAraci --> PinEkleme: "+ Pin Ekle / Uzun Bas"
        PinEkleme --> OpUygulandi: "Kaydet (ADD_POI)"
        SecimAraci --> PinTasima: "Surukle Birak (MOVE_POI)"
        PinTasima --> OpUygulandi
        SecimAraci --> PinSilme: "Sil (DELETE_POI)"
        PinSilme --> OpUygulandi
        OpUygulandi --> SecimAraci: "undoStack++ / redoStack temizle"
        SecimAraci --> GeriAlindi: "Undo / Ctrl+Z"
        GeriAlindi --> SecimAraci: "Redo / Ctrl+Y"
    }
```

---

## BÖLÜM 7: Sunucusuz Yakın Cihaz Ortak Harita Senkronizasyonu

### 7.1. Problem: Play Store ve Bulut Sunucu Olmadan Ortak Harita Nasıl Çalışır?
Uygulama Play Store üzerinden değil doğrudan `.apk` olarak dağıtılacağı için arkasında kiralanmış bir sunucu, Firebase veya WebSocket bulutu bulunmaz. Bu kısıt altında cihazların birbiriyle haberleşmesini sağlayan **iki tamamlayıcı, tamamen çevrimdışı katman** tasarlanmıştır:

| Özellik | **Katman 1 (v1.0 Birincil): Yerel Wi-Fi / Mobil Hotspot WebSocket** | **Katman 2 (Faz 6 Opsiyonel): Google Nearby Connections (`P2P_STAR`)** |
| :--- | :--- | :--- |
| **İnternet Gerekir mi?** | **Hayır** (Ev Wi-Fi'ı veya GM'in *mobil verisiz* Hotspot'u yeterli) | **Hayır** (Doğrudan cihaz radyosundan eşleşir) |
| **Bulut Hosting Gerekir mi?** | **Hayır** (Host cihaz kendi içinde sunucu açar) | **Hayır** |
| **Windows ↔ Android Desteği** | **Tam Destek** (GM `.exe` laptop ↔ oyuncu telefonları) | Hayır (Yalnız **Android ↔ Android**) |
| **Google Play Services Şart mı?** | **Hayır** (Huawei/de-Googled cihazlarda bile çalışır) | **Evet** (Sideload APK'da çalışır ama telefonda GMS yüklü olmalı) |
| **Eşleşme Deneyimi** | **Birincil: QR Kod + Manuel IP** *(Hotspot'ta garanti)* · Bonus: ev Wi-Fi'ında mDNS listesi | Tek tıkla yakın cihaz keşfi (BLE → BT → Wi-Fi Direct) |
| **Gecikme / Stabilite** | `<10 ms`, son derece kararlı | `15–60 ms`, Android üretici pil kısıtlarına duyarlı |
| **İzin Karmaşası** | Minimum (`INTERNET`, `ACCESS_WIFI_STATE`, `FOREGROUND_SERVICE_SPECIAL_USE`, `POST_NOTIFICATIONS`, `CAMERA`) | Android 12–14 çoklu BT/Wi-Fi/Konum runtime izni gerekir |

**Hotspot, mDNS ve Doğru IPv4 Seçimi (`LocalIpSelector`):**
* Samsung, Xiaomi ve Pixel telefonlar **Hotspot (AP) modundayken** mDNS multicast yayınını çoğunlukla istemcilere yönlendirmez. Bu nedenle **QR Kod birincil katılım yöntemidir**; `bonsoir` mDNS ise ev Wi-Fi ağlarında çalışan yardımcı kolaylıktır.
* `NetworkInterface.list()` ile QR koda basılacak IP seçilirken `tun0` (VPN), `rmnet*` (hücresel `10.x`), `lo` (`127.x`) elenir; öncelik sırası **`ap0` / `swlan0` / `wlan1` / `192.168.43.*` / `192.168.49.*` → `wlan0` / `192.168.*`** olur ve ekranda gerekirse elle değiştirilebilen arayüz açılır listesi gösterilir.

**Mimari İlke:** Soyut **`SyncTransport`** arayüzü sayesinde **v1.0 yalnızca Katman 1 (LAN/Hotspot WebSocket)** ile tertemiz ve minimum izinli çıkar. İleride gerekirse `nearby_connections` adaptörü **Faz 6** olarak tek dosya eklemesiyle takılabilir.

### 7.2. Authoritative Host Modeli ve Oda Politikaları
Odayı kuran cihaz (genellikle GM'in Windows laptopu veya telefonu) **Yetkili Sunucu (`Authoritative Host`)** rolünü üstlenir:
1. Host, oturum açarken **Düzenleme İzin Politikasını (`EditPolicy`)** seçer ve oyun sırasında tek tıkla değiştirebilir:
   - **`gmOnly`:** Yalnızca Host (GM) pin ekler/siler/taşır; bağlı tüm oyuncular canlı izler ve ping atabilir.
   - **`collaborative`:** Bağlı oyuncular da düzenleme kilidini açıp ortak (`visibility == "player"`) pin ekleyebilir, düzenleyebilir veya silebilir; Host her işlemi anlık görür ve isterse tek tıkla geri alabilir (`Undo`).
2. Host her kabul edilen işleme artan bir **`seq`** numarası (`1, 2, 3...`) atar. Bu sayede tüm telefonlar işlemleri **birebir aynı sırada** uygular (sıfır ayrışma / divergence).

### 7.3. JSON Kablo Protokolü (`lib/sync/sync_protocol.dart`)
Hem WebSocket hem Nearby Bytes payload'u üzerinden **aynı UTF-8 JSON zarfı** akar:

| Mesaj Tipi (`type`) | Yön | İçerik Özeti |
| :--- | :--- | :--- |
| **`HELLO`** | Client → Host | `{ protocolVersion: 1, roomToken, deviceId, displayName, lastSeq }` |
| **`WELCOME_FULL_SYNC`** | Host → Client | `{ hostSeq, editPolicy, peers[], playerVisibleSnapshot: PoiModel[], partyToken }` *(**~60–80 KB, <5 ms:** `gmOnly → player` açılışları veya `compactOps()` sonrası sonradan katılan/dönen cihazlarda eksik baz hatasını kökten önler! Kısa kopmalarda yalnız `sinceSeq` deltası da desteklenir.)* |
| **`OP_PROPOSE`** | Client → Host | `{ op: MapOp }` (istemci yeni pin/silme/taşıma önerir) |
| **`OP_COMMIT`** | Host → Tümü | `{ seq, op: MapOp }` (onaylanan kısmi `patch`/atomik değişiklik — **Privacy Firewall'dan geçirilmiş!**) |
| **`UPSERT_POI`** | Host → Tümü | `{ seq, poi: SanitizedPoiJson }` *(GM gizli bir pini **`gmOnly → player`** açtığında gönderilen tam sanitized snapshot!)* |
| **`BATCH_UPSERT_POI`** | Host → Tümü | `{ seq, scopeLabel, pois: SanitizedPoiJson[] }` *(GM tüm paftayı [ör. `C3`] veya mikro-POI'leri toplu açtığında 363 ayrı mesaj yerine **tek atomik paket & tek `Undo` adımı**)* |
| **`HIDE_POI`** | Host → Tümü | `{ seq, targetId }` *(GM ortak bir pini **`player → gmOnly`** gizlediğinde oyuncudan kaldırır)* |
| **`OP_REJECT`** | Host → Client | `{ opId, reason: "EDIT_LOCKED_BY_HOST" \| "PERMISSION_DENIED" \| "INVALID_OP" \| "CONFLICT" }` *(Client iyimser durumu geri alır)* |
| **`OP_UNDO_SYNC`** | Host → Tümü | `{ seq, targetOpId, inverseOp: MapOp }` |
| **`PING_MARKER`** | Çift Yönlü | `{ actorId, actorName, x, y, colorHex, ttlMs: 4000 }` (*"Bakın şuradayız!"* geçici halkası) |
| **`POLICY_UPDATE`** | Host → Tümü | `{ editPolicy: "gmOnly" \| "collaborative" }` |

### 7.4. GM Gizlilik Güvenlik Duvarı (`lib/domain/rules/privacy_firewall.dart`) ve APK Güven Sınırı
Ortak haritada oyuncuların GM'in sırlarını (ör. `363` gizli mikro-POI, `Gezgin'in olası sığınağı`, `tuzaklı yol` notları, yüksek tehlike etiketleri) ağ trafiğinde ve ekranlarında görmemeleri için üç kademeli koruma uygulanır:

1. **Ağ Çıkış Süzgeci:** `op.visibility == VisibilityScope.gmOnly` olan tüm `MapOp` kayıtları tamamen **düşürülür**. `tier == PoiTier.faction` veya `remote` kayıtlarında `gmStatus`, `gmSecret`, `gmTag`, `threat`, `lootHint`, `gmNote` alanları **strip edilir**.
2. **`gmOnly ↔ player` Yaşam Döngüsü:** GM gizli bir pini oyunculara açtığında Host asla `UPDATE_POI` yollamaz (oyuncuda `targetId` yoktur!); bunun yerine **`UPSERT_POI`** (sanitized tam snapshot) yollar. Tersi yönde gizlerken **`HIDE_POI`** yollar. Ayrıca istemciden gelen `UPDATE_POI` kısmi `patch` olduğu için Host mevcut `gm_*` alanlarını daima korur.
3. **Tek APK Çift Mod (`Zombi` Şifreli GM Kapısı), Client Kilidi & Şeffaflık Notu:**
   * **Bağlantı Olmasa Bile Güvenli Çift Mod:** Ağ bağlantısı kurulamadığı durumlarda bile aynı `.apk` hem oyuncular hem GM tarafından kullanılabilir. Uygulama varsayılan olarak **`Oyuncu Modu`** ile açılır; **`GM Modu`** yalnızca Ayarlar'dan **`Zombi`** şifresi *(büyük/küçük harf duyarlı, kodda tuzlu `SHA-256` özetli; GM dilerse kendi cihazında özel şifreyle değiştirebilir)* girildiğinde açılır. Oyuncu Modu'na dönüldüğünde veya uygulama kapatılıp açıldığında *(aksi seçilmediyse)* GM Modu tekrar kilitlenir.
   * **Oturumda Otomatik Kilit:** Bir cihaz odaya **Oyuncu (Client)** olarak bağlıyken Ayarlar'daki **`GM Modu`** anahtarı **otomatik kilitlenir**; bağlantı kesilmeden şifre diyaloğu bile açılmaz.
   * **Mühendislik Şeffaflığı:** Aynı `.apk` oyuncunun telefonuna da kurulduğu için fabrika `demirbogaz_v2_db.json` teknik olarak `.apk` zip paketinin içindedir (ağ trafiği %100 korunur; normal kullanıcı arayüzü `Zombi` şifresiyle korunur ama ileri düzey teknik incelemeye karşı yerel dosya güven esasına dayanır). İleride tam anti-spoiler istenirse `gm_only` alanlar ayrı bir **AES-256 şifreli `gm_secrets.enc`** dosyasına ayrılıp yalnızca `Zombi` (veya özel GM şifresi) ile türetilen anahtarla çözülebilir.

### 7.5. Uçtan Uca Çoklu Cihaz Akış Diyagramı

```mermaid
sequenceDiagram
    participant GM as "GM Host (Laptop / Android)"
    participant FW as "PrivacyFirewall"
    participant P1 as "Oyuncu 1 (Android APK)"
    participant P2 as "Oyuncu 2 (Android APK)"

    GM->>GM: "Oda Kur (0.0.0.0:8765 + mDNS + QR)"
    P1->>GM: "HELLO (roomToken, lastSeq=0)"
    GM->>FW: "Build playerVisibleSnapshot"
    FW-->>P1: "WELCOME_FULL_SYNC (seq=4, policy=collaborative)"
    P2->>GM: "HELLO (roomToken, lastSeq=0)"
    FW-->>P2: "WELCOME_FULL_SYNC (seq=4, policy=collaborative)"

    Note over P1: "P1 Ayarlardan kilidi acar, Eczane ekler"
    P1->>GM: "OP_PROPOSE (ADD_POI: Merkez Eczane)"
    GM->>GM: "Yetki dogrula + seq=5 ata + diske yaz"
    GM->>FW: "Sanitize op (visibility=player)"
    FW-->>P1: "OP_COMMIT (seq=5, Merkez Eczane)"
    FW-->>P2: "OP_COMMIT (seq=5, Merkez Eczane)"

    Note over GM: "GM gizli not ekler (visibility=gmOnly)"
    GM->>GM: "seq=6 olarak yerel kaydet"
    GM->>FW: "Check visibility"
    FW--xP1: "BLOCKED (gmOnly sizmaz!)"
    FW--xP2: "BLOCKED (gmOnly sizmaz!)"

    Note over GM: "GM gizli notu oyunculara acar (gmOnly -> player)"
    GM->>FW: "Reveal pin"
    FW-->>P1: "UPSERT_POI (seq=7, sanitized snapshot)"
    FW-->>P2: "UPSERT_POI (seq=7, sanitized snapshot)"

    Note over GM: "GM islemi geri alir"
    GM->>P1: "OP_UNDO_SYNC (seq=8, inverseOp)"
    GM->>P2: "OP_UNDO_SYNC (seq=8, inverseOp)"
```

### 7.6. Android Özel Gereksinimleri (Kritik Saha Notları)
1. **Cleartext Yerel Trafik İzni (`network_security_config.xml`):** Android 9+ varsayılan olarak `ws://` (şifresiz WebSocket) trafiğini engeller ve `domain-config` IP wildcard desteklemez; uygulama %100 çevrimdışı çalıştığı için `<base-config cleartextTrafficPermitted="true" />` ile yerel Wi-Fi/Hotspot trafiğine izin verilir.
2. **Foreground Service + Doze/Wi-Fi Kilidi (`SyncForegroundService.kt`):** Host rolündeki telefon ekranı karardığında Android 10–14 hem soketi öldürür hem de 2–3 dk içinde CPU/Wi-Fi'ı uyku moduna (paket düşürme) sokar. Bu nedenle Android 14+ (`API 34`) üzerinde `connectedDevice` yerine **`foregroundServiceType="specialUse"`**, Android 13+ için **`POST_NOTIFICATIONS`**, ve servis ömrü boyunca **`WAKE_LOCK`** izniyle **`PowerManager.PARTIAL_WAKE_LOCK`** + **`WifiManager.WIFI_MODE_FULL_LOW_LATENCY`** *(eski API'lerde `WIFI_MODE_FULL_HIGH_PERF`)* kilitleri tutulur (`onDestroy`'da serbest bırakılır).
3. **Android 12–14 Nearby İzinleri *(Yalnız Faz 6 Opsiyonel eklenirse)*:**
   - v1.0 APK'da **istemediğimiz** izinlerdir (`BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, `BLUETOOTH_ADVERTISE`, `NEARBY_WIFI_DEVICES`, `ACCESS_FINE_LOCATION`). Sideload kuran oyuncular bu yüzden gereksiz konum/Bluetooth izin uyarısı görmez.
4. **Windows Güvenlik Duvarı:** Laptop ilk kez Host açtığında Windows Defender *"Özel Ağlar (Private Networks)"* için tek seferlik izin penceresi açar; onaylandığında aynı Wi-Fi/Hotspot'taki telefonlar `ws://<laptop-ip>:8765` adresine anında bağlanır.

---

## BÖLÜM 8: Arayüz (`UI`), Minimalist Tasarım, Ekranlar ve Ergonomi

Uygulamanın temel tasarım ilkesi **"%90 Harita, %10 Yüzen Arayüz"** kuralıdır. Kalıcı yan paneller veya karmaşık menü ağaçları yoktur; ekran tamamen Google Haritalar sadeliğinde nefes alır.

### 8.1. Ana Ekran Yerleşimi (`MapHomeScreen`)
* **Arka Plan (Tam Ekran `100%`):** `DemirbogazMapView` (dokunma, çift tık zoom, iki parmak pinch, Windows fare tekerleği).
* **Üst Yüzen Alan:**
  1. **`TopSearchBar`:** *"Eczane, nalbur, çete veya yer ara..."* — yazdıkça canlı sonuç açılır; seçilen noktaya kamera yumuşak animasyonla uçar (`animateMove`).
  2. **`CategoryFilterChips`:** Yatay kaydırılabilir sade hap butonlar: `Tümü`, `Eczane`, `Nalbur`, `Market`, `Benzinlik`, `Karakol`, `Tamir`, `Sağlık`, `Teknoloji`, `Su`, `Ücra`, `Çeteler`. Aktif chip olduğunda yanında adet rozeti çıkar *(ör: **`Eczane · 27`**)* ve `overrideLOD` tetiklenir.
  3. **`EditModeBanner`** *(Yalnız `editLocked == false` iken belirir)*: İnce turuncu üst şerit — `[+ Pin Ekle]` `[↶]` `[↷]` `[Kilitle]`.
* **Sağ Kenar Yüzen Mini Butonlar (`FloatingMapControls`):**
  * **Zoom `+` / `−`** (Windows ve tek elle telefon kullanımı için)
  * **Tüm Şehre Dön** (kapsam sıfırlama)
  * **Cetvel** (iki dokunuş arası metre/km ölçümü)
  * **Renkli / S-B** tek tık hızlı geçiş
  * **Oturum (`LAN/QR`)** — bağlı cihaz sayısı noktalı rozet olarak görünür *(ör. yeşil nokta `• 4`)*
  * **Ayarlar (`⚙`)**

### 8.2. Alt Bilgi Kartı (`PoiDetailSheet`)
Bir pine dokunulduğunda ekranın altından kayarak açılan temiz, kısa kart:
* **Oyuncu Modunda:** İkon + İsim + Alt Tür (`Eczane`) + Bölge/Pafta (`Pafta C3`) + Ortak Not (`"Ön cam kırık, boşaltıldı"`). **Ganimet/tehlike/GM sırrı asla görünmez.**
* **GM Modunda Ek Olarak:** `Ganimet İpucu`, `Tehlike Seviyesi` (`Düşük / Orta / Yüksek`), `GM Özel Notu`, `Görünürlük Anahtarı (Oyunculara Göster / Gizli)` ve `Yağmalandı ✓` anahtarı.
* **Düzenleme Kilidi Açıkken Ek Butonlar:** `Düzenle`, `Konumu Taşı`, `Sil` *(her biri `Undo/Redo` destekli!)*.

### 8.3. Ayarlar Çekmecesi (`SettingsSheet`)
Tüm karmaşık ayarlar ana haritadan uzak, düzenli tek bir sayfada toplanır:
1. **Düzenleme Kilidi:** `Harita Değişiklik Kilidi` (Açık / Kapalı — varsayılan **Kilitli**).
2. **Görünüm Modu:** `Oyuncu Modu` ↔ `GM Modu` *(Açarken maskeli **`GmPasswordDialog`** açılır; varsayılan şifre **`Zombi`** [büyük/küçük harf duyarlı]. Altında opsiyonel `Bu cihazda GM oturumunu hatırla` [varsayılan kapalı] ve `Özel GM şifresi belirle` seçenekleri bulunur. Bir odaya **Oyuncu (Client)** olarak bağlıyken otomatik kilitlidir!)*.
3. **Harita Stili:** `Renkli (Google Maps)` ↔ `Kartografik Siyah-Beyaz`.
4. **Katman Anahtarları:** `Metro Hatları (M1–M5)`, `5×5 Baskı Izgarası (A1–E5)`, `Çete Etki Halkaları (GM)`, `Ekip / Parti Piyonu`, `Yağmalanmışları Gizle`.
5. **Toplu GM Açma & Kampanya/Yedekleme:** *(Yalnız GM Modu'nda)* **`Bu Paftadaki (ör. C3) Mikro-Mekanları Oyunculara Aç`** ve **`Mikro-Mekanları Oyuncu Modunda da Göster`** toplu anahtarı *(363 pini tek tek açmak gerekmez!)*; ayrıca `Aktif Kampanya Seç / Yeni Oluştur` (`campaignId`), `Dışa Aktar (.json)`, `Yedek İçe Aktar`, `Varsayılan Haritaya Sıfırla` *(çift onaylı)*.

### 8.4. Ortak Harita Oturum Modalı (`SyncRoomModal`)
* **Masa Kur (Host):** v1.0'da taşıyıcı doğrudan **`Yerel Wi-Fi / Mobil Hotspot (WebSocket)`** *(Android Nearby P2P seçeneği **Faz 6'da** eklenecek)*; düzenleme politikası (`Sadece GM` / `Oyuncular da Düzenlesin`), ekranda büyük **QR Kod + seçilen IP:Port + Oda Kodu**, arayüz IP seçici açılır listesi ve canlı bağlı cihaz listesi (isteyen cihazı çıkarma butonuyla).
* **Masaya Katıl (Client):** Otomatik keşfedilen ev Wi-Fi **mDNS masa listesi**, **`QR Tara`** kamera butonu *(yalnız **`Platform.isAndroid`** iken gösterilir; Windows `.exe`'de gizlenir!)* ve manuel IP:Port giriş alanı.

---

## BÖLÜM 9: Uçtan Uca Kullanıcı Süreçleri (Adım Adım Akışlar)

### Süreç 1: Uygulama Başlangıcı ve Yerel Veri Hidrasyonu
1. `main.dart` çalışır; `WidgetsFlutterBinding.ensureInitialized()` sonrası `SettingsRepository` (`SharedPreferences`), `BaseDbLoader` (`assets/data/demirbogaz_v2_db.json`) ve `LocalStorageService` (`demirbogaz_ops_<campaignId>.jsonl` + varsa `snapshot_<campaignId>.json`) paralel yüklenir.
2. `OpLogEngine.replay(baseDb, savedOps)` fabrika verisi üzerine geçmiş tüm kullanıcı değişikliklerini `<15 ms` içinde uygular ve `WorldState` üretilir.
3. Varsayılan güvenlik durumu uygulanır: `editLocked = true`, `roleMode = RoleMode.player` *(yalnızca `rememberGmSession == true` işaretlenmiş GM cihazlarında `gm` açılır)* ve son kullanılan `theme` (`color`/`bw`) yüklenir.
4. `MapHomeScreen` çizilir; `z=1.2` genel Demirboğaz görünümü ve ilk `TileLayer` karoları GPU'ya anında basılır.

### Süreç 2: Yakınlaştıkça Detayların Açılması (`Zoom LOD`)
1. Kullanıcı iki parmakla (veya Windows'ta fare tekerleğiyle) `Karasu Yarımadası` (`C3`) üzerine yakınlaşır.
2. `MapController` her kamera hareketinde throttled (`~16–32 ms`) olarak `currentZoom` ve `viewportBounds` değerlerini `lodFilterEngineProvider`'a bildirir.
3. `Zoom` `1.65`'i geçtiğinde `40` ana yapı, `7` ücra nokta, `8` tarım parkı ve `30` `M` istasyonu; `2.85`'i geçtiğinde *(GM modundaysa veya oyuncuya açılmışsa)* `C3` paftasındaki `22` mikro-mekan (`Anadolu Eczanesi`, `Eski Nalbur`, `Aslan Bakkal` vb.) görünür hale gelir.
4. Ekran dışındaki pinler `viewport.contains(point)` kontrolüyle hiç widget olarak inşa edilmediği için akıcılık 60–120 FPS'te kalır.

### Süreç 3: Uzak Görünümde Kategori Filtresi (`"Sadece Eczaneler"`)
1. Kullanıcı en uzak şehir görünümündeyken (`Zoom = 1.1`) üst şeritteki **`Eczane`** chip'ine dokunur.
2. `filterStateProvider.toggleKey('eczane')` çalışır → `hasActiveFilter = true` olur.
3. `LodFilterEngine`, `minZoom = 2.85` kuralını ezer (`overrideLOD = true`) ve `demirbogaz_v2_db.json` ile kullanıcı tarafından sonradan eklenen tüm `Eczane` noktalarını (ör. `27` nokta) **en uzak görünümde bile** parlak halka rozetleriyle ekranda yakar.
4. Chip üzerinde **`Eczane · 27`** sayacı belirir. Kullanıcı isterse yanındaki **`Nalbur`** chip'ine de basıp aynı anda hem eczaneleri hem nalburları görür. Chip tekrar tıklandığında normal Zoom LOD görünümüne dönülür.

### Süreç 4: Kilidi Açma ve Yeni Pin Ekleme (`"Buraya Eczane Ekle"`)
1. Kullanıcı **`Ayarlar (⚙) → Düzenleme Kilidi`** anahtarını **Açık** yapar.
2. Üstte `EditModeBanner` (`+ Pin Ekle | ↶ | ↷ | Kilitle`) açılır.
3. Kullanıcı **`+ Pin Ekle`** butonuna basıp haritada istediği binaya dokunur (veya doğrudan kilit açıkken binaya **uzun basar**).
4. `PoiFormSheet` açılır; piksel `(x, y)` ve otomatik hesaplanan `cell` (`A1..E5`) önceden doldurulur. Kullanıcı `Tür: Eczane`, `Ad: Güneş Eczanesi`, `Görünürlük: Oyunculara Açık` seçip **Kaydet**'e basar.
5. `EditModeController` yeni bir `MapOp(type: addPoi, before: null, after: {...})` üretir → `UndoRedoController.pushAndExecute(op)` çalıştırır → solo/Host modunda `demirbogaz_ops_<campaignId>.jsonl` dosyasına ekler *(Client modunda `OP_COMMIT` bekler!)* → `PoiMarkerLayer` anında güncellenir. Ortak oda açıksa `OP_PROPOSE` / `OP_COMMIT` ile tüm bağlı telefonlarda belirir.

### Süreç 5: Yanlışlıkla Silme, `Undo / Redo` ve Yeniden Başlatma Dayanıklılığı
1. Kilit açıkken kullanıcı bir eczane pinine dokunup **`Sil`** butonuna basar.
2. `MapOp(type: deletePoi, before: {tam_eski_poi}, after: null)` uygulanır; pin `isDeleted = true` (soft-delete) yapılarak haritadan gizlenir.
3. Kullanıcı hemen üstteki **`↶ Geri Al`** butonuna (veya Windows'ta **`Ctrl+Z`**) basar.
4. `UndoRedoController` `undoStack`'tan son işlemi çeker, tersini (`before` görüntüsünü `isDeleted = false` ile geri yükleme) **`inverseOf: op.opId` taşıyan yeni bir satır olarak `FileMode.append + flush()` ile JSONL sonuna ekler** *(asla satır silinmez!)* ve pini tam eski yerine, notları ve yağmalandı durumuyla birlikte **eksiksiz geri getirir**.
5. Kullanıcı vazgeçerse **`↷ İleri Al`** (`Ctrl+Y`) aynı işlemi yeniden uygular.

### Süreç 6: `Renkli ↔ Kartografik S-B` ve `Zombi` Şifreli `Oyuncu ↔ GM` Geçişi
1. Kullanıcı sağdaki **`Renkli / S-B`** butonuna bastığında `appSettings.theme` değişir. `TileLayer` URL şablonu `assets/tiles/bw/{z}_{x}_{y}.webp` (`BoundedAssetTileProvider`) olarak güncellenir; `MetroVectorLayer` 5 farklı S-B çizgi desenine (`bw_metro_painter.dart`), `PoiMarkerLayer` ise şekil kodlu siyah-beyaz rozetlere (`poi_badge_painter.dart`) **sayfa yenilemeden** geçer.
2. **GM Modu'nu Açma (Ağ Bağlantısı Olmasa Bile Çalışır):** GM, Ayarlar'dan **`GM Modu`** anahtarına dokunur → maskeli **`GmPasswordDialog`** açılır → **`Zombi`** şifresini girer → `GmAuthHelper.verifyPassword(input, settings)` tuzlu `SHA-256` özetini doğrular *(yanlışsa kısa hata verir, `RoleMode.player` değişmez)*. Doğruysa `roleMode = RoleMode.gm` olur; `363` mikro-POI, ganimet/tehlike notları, Gezgin sırları ve çete etki halkaları anında belirir.
3. **Oyuncu Modu'na Dönüş:** GM ekranı oyunculara çevirmek istediğinde Ayarlar'dan **`Oyuncu Modu`**na döner; tüm `gmOnly` veriler anında gizlenir ve GM Modu tekrar şifre ister *(bir odaya Client olarak bağlıyken GM anahtarı zaten kilitlidir)*.

### Süreç 7: Sunucusuz Ortak Harita Kurma ve Katılma (LAN / Hotspot + QR)
1. GM (Windows laptop veya Android telefon) ev Wi-Fi'ına bağlanır **ya da** telefonunda Mobil Hotspot'u açar *(mobil veri kapalı olabilir!)*.
2. Uygulamada **`Oturum → Oda Kur`** seçer (`Sadece GM` veya `Oyuncular da Düzenlesin`).
3. `LanWebSocketHost` `0.0.0.0:8765` portunu açar, `LocalIpSelector` ile doğru Wi-Fi/Hotspot IPv4'ünü (`ap0/swlan0/wlan1/192.168.43.*`) seçer, ev Wi-Fi için `bonsoir` duyurusunu yayınlar, Android'de `specialUse` `SyncForegroundService` bildirimi başlatır ve ekranda **birincil yöntem olarak QR Kod** (`ws://192.168.43.1:8765|<token>`) gösterir.
4. Arkadaşlar telefonlarında `Demirboğaz APK`'sını açıp **`Oturum → Masaya Katıl`** der; **`QR Tara`** ile (veya ev Wi-Fi'ındaysa mDNS listesinden) anında katılırlar.
5. `HELLO → WELCOME_FULL_SYNC` el sıkışması `<100 ms` içinde tamamlanır; istemci kendi solo kaydını bozmadan `demirbogaz_room_<roomId>.jsonl` alanına geçer ve `GM Modu` anahtarı otomatik kilitlenir.

### Süreç 8: Canlı İşbirlikçi Düzenleme, Gizlilik Süzgeci ve Kopup Geri Bağlanma
1. `collaborative` odada Oyuncu 1 kilit açıp yeni bir `"Terk Edilmiş Depo"` pini eklediğinde `OP_PROPOSE` Host'a gider.
2. Host `EditPolicy` kontrolünden geçirir, `seq` atar, diske kaydeder ve `PrivacyFirewall` üzerinden Oyuncu 1, Oyuncu 2 ve kendi ekranına `OP_COMMIT` olarak yayar.
3. GM kendi cihazında `visibility: gmOnly` bir `"Tuzak!"` notu eklediğinde `PrivacyFirewall` bu paketi oyuncu soketlerine **hiç göndermez**.
4. Bir oyuncunun telefonu uyuyup uyandığında `LanWebSocketClient` otomatik olarak yeniden bağlanır ve `HELLO(lastSeq: 12)` yollar; Host yalnızca `seq > 12` olan kaçırılmış işlemleri göndererek ekranı anında eşitler.

### Süreç 9: Build & Dağıtım Süreci (Sideload `.apk` + Windows)
1. `python tools/slice_tiles.py` ile `mega_v2_base_color.png` ve `mega_v2_base_bw.png` karolara bölünür; `python tools/validate_db.py` ile DB bütünlüğü doğrulanır.
2. Android APK için (tek seferlik `JDK 17` + Android `cmdline-tools` kurulumu sonrası):
   `flutter build apk --release --split-per-abi` → `app-arm64-v8a-release.apk` (küçük, hızlı, ~35–45 MB) doğrudan arkadaşlara gönderilir.
3. Windows için: **Visual Studio C++ Desktop Workload** kurularak `flutter build windows --release` ile tam yetkili (Host destekli) native `.exe` derlenir. *(Not: Web/PWA çıktısı `dart:io` desteklemediği için Host olamaz.)*

---

## BÖLÜM 10: Tüm Dosyaların, Sınıfların ve Fonksiyonların Tam Teknik Referans Sözlüğü (Ekler)

Aşağıdaki üç ek, kodlama aşamasında **her bir dosyanın, sınıfın, enum'un ve fonksiyonun kesin sözleşmesini** eksiksiz tanımlar.

---

# EK A: Python Karo Üretim Hattı ve Veri Sözleşmesi

### A.1. `tools/slice_tiles.py`
* **Amacı:** `9000×6000` piksel `mega_v2_base_color.png` (`RGB`) ve `mega_v2_base_bw.png` (`L`) zeminlerini önce **`9216×6144`** (`36×256` × `24×256`) boyutuna **`cv2.copyMakeBorder(..., cv2.BORDER_REPLICATE)`** ile uzatır, ardından her zoom seviyesinde tam `/2` küçülterek **`assets/tiles/{color|bw}/{z}_{x}_{y}.webp`** (düz klasör, `z=0..5`) karo piramidini ve `assets/data/asset_manifest.json` dosyasını üretir.
* **Temel Fonksiyonlar:**
  * `build_pyramid(src_path: str, out_dir: str, mode: str, webp_quality: int) -> dict` — `9000×6000` görüntüyü `9216×6144`'e `BORDER_REPLICATE` ile pad'ler (`z=5`), `z=4..0` için her adımda tam `/2` (`LANCZOS`) küçültür (`z=0`: `288×192` → `512×256`'ya `BORDER_REPLICATE`, `2×1 = 2` karo!) ve düz `{z}_{x}_{y}.webp` olarak kaydeder.
  * `write_manifest(meta_path: str, db_path: str, stats: dict, out_path: str) -> None` — `minZoom`, `maxNativeZoom`, `tileSize`, `width (9000)`, `height (6000)`, `tileCanvasWidth (9216)`, `tileCanvasHeight (6144)`, `metersPerPx`, `dbSha256`, `totalTiles` ve toplam byte boyutlarını yazar.

### A.2. `tools/validate_db.py`
* **Amacı:** `demirbogaz_v2_db.json` ve `mega_v2_meta.json` dosyalarını doğrulayıp **`geo_labels`** (boğaz, körfez, deniz, yarımada, ada, göl, nehir ve orman yazıları) dizisini build-time'da birleştirir.
* **Doğrulama Kuralları:**
  * Tüm `x` değerleri `[0, 9000]`, `y` değerleri `[0, 6000]` aralığında mı?
  * `factions == 10`, `major_pois == 40`, `remote_sites == 7`, `ag_parks == 8`, `metro_stations == 30`, `micro_pois >= 300` mü?
  * Benzersiz `id` kontrolü (çakışan ID = sıfır).
  * Yasaklı terim taraması: sıfır eşleşme.
  * Tüm `cell` değerleri `A1..E5` kümesinde mi?

### A.3. `assets/data/asset_manifest.json`
* **Alanları:** `schemaVersion (1)`, `mapName ("Demirboğaz v2")`, `width (9000)`, `height (6000)`, `tileSize (256)`, `minZoom (0)`, `maxNativeZoom (5)`, `metersPerPx (2.3333)`, `scaleBar500mPx (214.3)`, `scaleBar2kmPx (857.1)`, `dbSha256`, `tileSets: { color: {...}, bw: {...} }`.

---

# EK B: Core, Domain, Data ve Sync Katmanları Tam Dosya & Fonksiyon Referansı

### B.1. `lib/core/`
| Dosya | Sınıf / Fonksiyon | Görev ve İmza Özeti |
| :--- | :--- | :--- |
| `constants/map_constants.dart` | `MapConstants` | `mapWidth=9000`, `mapHeight=6000`, `tileCanvasWidth=9216`, `tileCanvasHeight=6144`, `tileSize=256`, `maxNativeZoom=5`, `maxZoom=6.5`, `viewportPadRatio=0.15`, `metersPerPx=2.3333`, `majorMinZoom=1.65`, `microMinZoom=2.85`, `maxUndoHistory=200`, `compactThreshold=1000`, `defaultWsPort=8765`, `mdnsServiceType="_demirbogaz._tcp"`. |
| `constants/category_registry.dart` | `CategorySpec`, `CategoryRegistry` | Her kategori & popüler alt-tür (`eczane`, `nalbur`, `market`, `benzinlik`, `karakol`, `tamir`, `health`, `food`, `hardware`, `fuel`, `security`, `auto`, `tech`, `water`, `public`, `service`, `shelter`, `logistics`, `salvage`, `remote`, `commercial`, `industry`, `energy`) için `labelTr`, `colorHex`, `iconData`, `bwShape` (`circle`, `square`, `diamond`, `pentagon`, `triangle`, `doubleSquare`, `dashedCircle`). |
| `utils/coord_converter.dart` | `CoordConverter` | `pixelToLatLng(double x, double y) -> LatLng`, `latLngToPixel(LatLng p) -> (double, double)`, `pixelToCell(double x, double y) -> String` (`A1..E5`), `distanceMeters(x1, y1, x2, y2) -> double`. |
| `utils/id_generator.dart` | `IdGenerator` | `newOpId() -> String`, `newPoiId() -> String`, `getOrCreateActorId() -> Future<String>`, `newRoomToken() -> String` (kriptografik rastgele 6–8 karakter). |
| `utils/gm_auth_helper.dart` | `GmAuthHelper` | `defaultPasswordSalt`, `defaultGmPasswordHash` (`Zombi` şifresinin tuzlu `SHA-256` özeti), `verifyPassword(String input, AppSettings settings) -> bool` (büyük/küçük harf duyarlı; `customGmPasswordHash` varsa onu, yoksa varsayılan `Zombi` özetini kullanır), `hashCustomPassword(String newPassword) -> (salt, hash)`. |
| `command/op_log_engine.dart` | `OpLogEngine` | `replay(WorldState base, List<MapOp> ops) -> WorldState`, `applySingle(WorldState state, MapOp op) -> WorldState`, `invert(MapOp op, String newOpId, String actorId) -> MapOp`. |
| `command/undo_redo_controller.dart` | `UndoRedoController` | `pushAndExecute(MapOp op)`, `undo()`, `redo()`, `canUndo`, `canRedo`, `undoCount`, `redoCount`, `applyRemoteOp(MapOp op, int seq)`, `clearHistory()`. |

### B.2. `lib/domain/`
| Dosya | Sınıf / Enum | Temel Alanlar / Metotlar |
| :--- | :--- | :--- |
| `enums/map_enums.dart` | `MapTheme`, `RoleMode`, `PoiTier`, `VisibilityScope`, `EditPolicy`, `BwShape` | Tüm uygulama mod ve şekil enum sabitleri. |
| `enums/op_types.dart` | `MapOpType` | `addPoi`, `deletePoi`, `updatePoi`, `movePoi`, `toggleLooted`, `movePartyToken`, `batchReveal`. |
| `models/poi_model.dart` | `PoiModel` | Immutable dataclass; `fromJson`, `toJson`, `applyPatch(Map<String, dynamic> patch)`, `copyWith`, `matchesTurkishQuery(String q)` (diacritic-folded). |
| `models/metro_model.dart` | `MetroLineModel`, `MetroStationModel` | `id ("M1".."M5")`, `name`, `colorHex`, `segments` (yüzey / su altı tünel ayrımıyla), `hub`, `lines[]`. |
| `models/park_model.dart` | `AgriculturalParkModel`, `GeoLabelModel`, `GridCellBounds` | `name`, `x`, `y`, `cell`; coğrafi su/orman/yarımada/ada etiketleri (`angle`, `sizeTier`); `A1..E5` sınırları. |
| `models/party_token_model.dart` | `PartyTokenModel` | Kalıcı sürüklenebilir parti piyonu (`x`, `y`, `label`, `cell`, `updatedAt`). |
| `models/map_op.dart` | `MapOp` | `opId`, `seq`, `ts`, `actorId`, `type`, `targetId`, `visibility`, `patch`, `before`, `after`, `inverseOf`. |
| `models/filter_state.dart` | `FilterState` | `Set<String> activeFilterKeys`, `String searchQuery`, `bool hideLooted`, `bool showMetro`, `bool showGrid5x5`, `bool showFactionHalos`, `bool isFiltering`. |
| `models/app_settings.dart` | `AppSettings` | `editLocked (true)`, `theme (color)`, `rememberGmSession (false)`, `customGmPasswordHash`, `customGmPasswordSalt`, `allowLootToggleWhileLocked (false)`, `activeCampaignId ("default")`, `deviceDisplayName`, `preferredTransport`. *(Açılışta `roleMode`, `rememberGmSession == false` ise daima `player` başlar.)* |
| `models/sync_models.dart` | `PeerInfo`, `RoomSessionState`, `SyncEnvelope` | Bağlantı durumu (`idle`, `hosting`, `connecting`, `connected`, `reconnecting`), `connectedPeers`, `hostAddress`, `roomToken`, `editPolicy`, `lastSyncedSeq`. |
| `rules/lod_filter_engine.dart` | `LodFilterEngine` | `computeVisiblePois(...)`, `matchesFilter(PoiModel, FilterState)`, `countMatchesByKey(List<PoiModel>, String key, RoleMode)` (chip sayaçları için). |
| `rules/privacy_firewall.dart` | `PrivacyFirewall` | `sanitizeOpForPlayer(MapOp op) -> MapOp?`, `sanitizePoiForPlayer(PoiModel poi) -> PoiModel?`, `buildPlayerVisibleSnapshot(WorldState state) -> List<PoiModel>`. |

### B.3. `lib/data/`
| Dosya | Sınıf | Temel Metotlar |
| :--- | :--- | :--- |
| `base_db_loader.dart` | `BaseDbLoader` | `loadFromAssets() -> Future<BaseMapData>` (`factions`, `major_pois`, `remote_sites`, `micro_pois` listelerini tek `List<PoiModel>` haline getirir + `metroLines`, `metroStations`, `agParks`). |
| `local_storage_service.dart` | `LocalStorageService` | `readSnapshotAndOps(scopeId)`, `appendOp(scopeId, op)` (`FileMode.append + flush()`), `compactOps(scopeId, worldState)` (yalnız burada `temp + atomic rename`!), `exportBackupJson(campaignId)`, `importBackupJson(rawJson)`, `wipeScope(scopeId)`. |
| `settings_repository.dart` | `SettingsRepository` | `load() -> Future<AppSettings>`, `save(AppSettings settings)`. |
| `map_repository.dart` | `MapRepository` | `hydrate() -> Future<WorldState>`, `resetToFactory()`, `getNextTileNum(String cell) -> int` (yeni pinlere pafta numarası atamak için). |

### B.4. `lib/sync/`
| Dosya | Sınıf / Arayüz | Temel Metotlar ve Sorumluluk |
| :--- | :--- | :--- |
| `sync_transport.dart` | `abstract class SyncTransport` | `startHost(HostConfig)`, `joinRoom(JoinConfig)`, `sendToPeer(peerId, payload)`, `broadcast(payload)`, `disconnect()`, `Stream<TransportEvent> get events`. |
| `sync_protocol.dart` | `SyncProtocol` | `encode(SyncEnvelope) -> String`, `decode(String raw) -> SyncEnvelope`, `validateVersion(int v)`. |
| `sync_manager.dart` | `SyncManager` | `startHosting(EditPolicy)`, `joinLan(url, token)`, `proposeLocalOp(MapOp)`, `broadcastUndo(targetOpId, inverseOp)`, `sendPing(x, y)`, `updatePolicy(EditPolicy)`, `kickPeer(peerId)`, `_handleReconnectCatchUp(peer, lastSeq)`. *(Not: `joinNearby` **[FAZ 6 - v1.0'DA KODLANMAYACAK]**)* |
| `lan/local_ip_selector.dart` | `LocalIpSelector` | `listCandidateIps()`, `pickBestHostIp()` (`ap0`/`swlan0`/`wlan1`/`192.168.43.*`/`192.168.49.*` öncelikli, `tun0`/`rmnet*` hariç). |
| `lan/lan_ws_host.dart` | `LanWebSocketHost` | `shelf_io.serve(..., '0.0.0.0', 8765)`, `LocalIpSelector` entegrasyonu, `roomToken` doğrulama, aktif WebSocket havuzu, `PrivacyFirewall` (`playerVisibleSnapshot` + `UPSERT_POI`/`HIDE_POI` + `gm_*` patch koruması). |
| `lan/lan_ws_client.dart` | `LanWebSocketClient` | `WebSocketChannel.connect`, üstel geri çekilmeli (`1s, 2s, 4s, 8s`) otomatik yeniden bağlanma, kalp atışı (`ping/pong`). |
| `lan/mdns_discovery_service.dart` | `MdnsDiscoveryService` | `advertise(port, roomName)`, `startDiscovery() -> Stream<DiscoveredRoom>`, `stop()`. |
| `nearby/nearby_p2p_transport.dart` | `NearbyP2PTransport` | **[FAZ 6 - v1.0'DA KODLANMAYACAK]** Android `Strategy.P2P_STAR`, `startAdvertising`, `startDiscovery`, `Payload.bytes` JSON iletimi. |
| `nearby/nearby_permissions.dart` | `NearbyPermissions` | **[FAZ 6 - v1.0'DA KODLANMAYACAK]** Android 12–14 BT/Wi-Fi/Location izin akışı ve GMS varlık kontrolü. |
| `platform/foreground_service_bridge.dart` | `ForegroundServiceBridge` | `MethodChannel('com.demirbogaz.map/fg_service')` ile `start(title, body)`, `update(peerCount)`, `stop()`. |

---

# EK C: Map Engine, Editor, UI Bileşenleri ve Native Yapılandırma Referansı

### C.1. `lib/map/`
| Dosya | Sınıf / Widget | Sorumluluk |
| :--- | :--- | :--- |
| `bounded_asset_tile_provider.dart` | `BoundedAssetTileProvider` | `AssetTileProvider` alt sınıfı; `(x, y, z)` karo indeksini `tilesGridPerZoom` ile denetler, sınır dışında önbellekli 1×1 şeffaf PNG döndürür. |
| `demirbogaz_map_view.dart` | `DemirbogazMapView` | `FlutterMap(options: MapOptions(crs: const CrsSimple(), maxZoom: 6.5, ...))`, `TileLayer(tileProvider: BoundedAssetTileProvider(...))`, kamera sınır kilidi, `onLongPress` pin ekleme. |
| `layers/metro_vector_layer.dart` | `MetroVectorLayer` | Renkli/S-B ayrımıyla `M1–M5` güzergahlarını ve `30` `M` istasyon rozetini (zoom'a göre etiketli) çizer. |
| `layers/faction_influence_layer.dart` | `FactionInfluenceLayer` | GM modunda 10 çetenin etki çemberlerini çizer (Renkli: düşük opaklıklı dolgu; S-B: ince kesikli çizgi). |
| `layers/grid_5x5_layer.dart` | `Grid5x5Layer` | Baskı atlaslarıyla birebir aynı `A1..E5` (`1800×1200`) çizgileri ve köşe etiketleri. |
| `layers/park_label_layer.dart` | `ParkLabelLayer` | 8 tarım parkı, `DEMİRBOĞAZ`, körfez, göl, yarımada ve ada adlarını beyaz haleli italik stil ile çizer. |
| `layers/poi_marker_layer.dart` | `PoiMarkerLayer` | `LodFilterEngine` çıktısını yüksek performanslı `MarkerLayer`'a dönüştürür; aktif filtre modunda eşleşen pinleri belirginleştirir (`highlightRing`). |
| `layers/ruler_overlay_layer.dart` | `RulerOverlayLayer` | İki nokta arası çizgi + `X m / Y km` rozeti + geçici `PING_MARKER` animasyon halkası. |
| `painters/bw_metro_painter.dart` | `BwMetroPainter` | `Canvas` üzerinde `M1` (düz kalın), `M2` (içi beyaz çift kenarlı), `M3` (uzun kesikli), `M4` (demiryolu dikey tırnaklı), `M5` (nokta-çizgi) ve su altı ince noktalı tünelleri çizer. |
| `painters/poi_badge_painter.dart` | `PoiBadgePainter` | Renkli dairesel simge + S-B geometrik şekil kodlu rozetler + beyaz hale (`Paint.style = stroke`) yardımcıları. |

### C.2. `lib/editor/` ve `lib/ui/`
| Dosya | Sınıf / Widget | Sorumluluk |
| :--- | :--- | :--- |
| `editor/edit_mode_controller.dart` | `EditModeController` | `activeTool` (`view`, `addPin`, `movePin`, `ruler`), `selectedPoiId`, `draftCoords` yönetimi; `editLocked == true` iken tüm yazma çağrılarını reddeder. |
| `editor/poi_drag_handler.dart` | `PoiDragHandler` | Kilit açıkken pini basılı tutup yeni konuma bırakma ve otomatik `MOVE_POI` (`before/after` koordinat + yeni `cell`) üretme. |
| `editor/poi_form_sheet.dart` | `PoiFormSheet` | Tür/kategori seçici (`Eczane`, `Nalbur`, `Market`, `Karakol`, `Benzinlik`, `Sığınak`, `Özel...`), ad, ganimet, tehlike, ortak/GM notu, görünürlük anahtarı. |
| `ui/screens/map_home_screen.dart` | `MapHomeScreen` | Tam ekran `Stack`: `DemirbogazMapView` + yüzen üst arama/filtre/düzenleme barı + sağ kontroller + koşullu alt kart. |
| `ui/screens/settings_sheet.dart` | `SettingsSheet` | Düzenleme kilidi, GM/Oyuncu geçişi (`GmPasswordDialog` — varsayılan `Zombi`, Client odada kilitli), `Bu cihazda GM oturumunu hatırla`, özel GM şifresi, Renkli/S-B, katman anahtarları, kampanya yedekle/sıfırla. |
| `ui/widgets/gm_password_dialog.dart` | `GmPasswordDialog` | Maskeli şifre giriş modalı (`obscureText: true`, Enter desteği, yanlış şifre uyarısı, `GmAuthHelper.verifyPassword` doğrulaması). |
| `ui/widgets/top_search_bar.dart` | `TopSearchBar` | Türkçe karakter duyarlı arama + otomatik tamamlama açılır listesi + tek tıkla konuma uçma. |
| `ui/widgets/category_filter_chips.dart` | `CategoryFilterChips` | Yatay filtre chip'leri + canlı eşleşme adedi rozetleri (`Eczane · 27`) + temizle chip'i. |
| `ui/widgets/edit_mode_banner.dart` | `EditModeBanner` | Yalnız kilit açıkken görünen üst turuncu düzenleme çubuğu (`+`, `↶`, `↷`, `Kilitle`). |
| `ui/widgets/floating_map_controls.dart` | `FloatingMapControls` | Sağ kenar kompakt ikon buton grubu (Zoom, Sıfırla, Cetvel, Tema, Oturum, Ayarlar). |
| `ui/widgets/poi_detail_sheet.dart` | `PoiDetailSheet` | Seçili POI alt bilgi kartı (rol tabanlı içerik gizleme + yağmalandı/düzenle/taşı/sil eylemleri). |
| `ui/widgets/sync_room_modal.dart` | `SyncRoomModal` | Host QR/IP/mDNS/Politika, Client mDNS liste/QR tarayıcı ve bağlı cihaz yönetimi. |

### C.3. Native Android & Windows Yapılandırması
* **`android/app/build.gradle.kts`**
  * `androidResources { noCompress += listOf("webp") }` — `2,314` WebP karonun APK içinde sıkıştırılmadan tutulup doğrudan `mmap` ile sıfır takılmayla okunmasını sağlar.
* **`android/app/src/main/AndroidManifest.xml`**
  * **v1.0 İzinleri (Bluetooth/Konum YOK!):** `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE` (`mDNS` için), `FOREGROUND_SERVICE`, **`FOREGROUND_SERVICE_SPECIAL_USE`** (API 34+ çökme güvenliği!), **`POST_NOTIFICATIONS`** (Android 13+ bildirim görünürlüğü için), **`WAKE_LOCK`** (Doze Mode'da CPU/Wi-Fi uyumasını önlemek için), `CAMERA` (`QR` okuma için).
  * **Servis Tanımı:** `<service android:name=".SyncForegroundService" android:foregroundServiceType="specialUse" />` (+ `PROPERTY_SPECIAL_USE_FGS_SUBTYPE`).
  * **Faz 6 Opsiyonel Nearby İzni *(v1.0'da eklenmez)*:** `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, `BLUETOOTH_ADVERTISE`, `NEARBY_WIFI_DEVICES`, `ACCESS_FINE_LOCATION`.
  * `<application android:networkSecurityConfig="@xml/network_security_config">` bağlantısı.
* **`android/app/src/main/res/xml/network_security_config.xml`**
  * Android `domain-config` IP wildcard (`192.168.*`) desteklemediğinden, %100 çevrimdışı çalışan bu uygulamada `<base-config cleartextTrafficPermitted="true" />` tanımlanır; böylece yerel Wi-Fi/Hotspot `ws://192.168.x.x:8765` bağlantıları Android 9+ tarafından engellenmez (uygulama zaten hiçbir dış internet API'sine bağlanmaz).
* **`android/app/src/main/kotlin/.../SyncForegroundService.kt`**
  * Düşük öncelikli kalıcı bildirim kanalı (`demirbogaz_sync_channel`) oluşturur, `startForeground(...)` çağırır, **`PowerManager.PARTIAL_WAKE_LOCK`** ve **`WifiManager.WIFI_MODE_FULL_LOW_LATENCY`** *(API < 29: `WIFI_MODE_FULL_HIGH_PERF`)* kilitlerini alıp `onDestroy`'da bırakır ve `MethodChannel` üzerinden bağlı oyuncu sayısını bildirimde günceller.
* **`windows/runner/`**
  * Standart Flutter Windows masaüstü kabuğu; `Ctrl+Z` / `Ctrl+Y` / `Esc` klavye kısayolları Flutter `Shortcuts` + `Actions` widget'ıyla doğrudan `app.dart` içinde bağlanır.

---

> **Uygulama Yol Haritası (`v2.3` — Faz 0'dan Faz 6'ya):**
> 0. **Faz 0 — Ortam, SDK, Git ve Repo Kurulumu:** `Git` (`Muhammed-KRM` / `Harita.git`), `Flutter/Dart`, `Python 3` (`PIL`, `cv2`, `numpy`), `JDK 17`, `Android SDK` (`cmdline-tools\latest`, `android-34/35`, lisanslar), `VS Community 2026 C++` kontrolü, 4 kaynak dosyanın doğrulanması, `D:\frp\demirbogaz_app` ilk commit & push (ayrıntılar: [Bölüm 0](#bölüm-0-faz-0-ortam-sdk-git-ve-derleme-doğrulama--kurulum)).
> 1. **Faz 1 — Hazırlık & Veri Boru Hattı:** `tools/slice_tiles.py` (`9216×6144` `BORDER_REPLICATE` → düz `{z}_{x}_{y}.webp`) ve `validate_db.py` (`geo_labels` birleştirme).
> 2. **Faz 2 — Çekirdek Harita (MVP):** `Flutter` iskeleti + sabit sürümler + `CrsSimple` (`BoundedAssetTileProvider`, `maxZoom: 6.5` + `(0,0)/(9000,6000)` hizalama smoke testi) + `Renkli/S-B` + `Zoom LOD` + `%15` padding + `Filter Override` (`"Sadece Eczaneler"`) + `PartyToken`.
> 3. **Faz 3 — Editör & Kampanya Kalıcılığı:** `Edit Lock` + kısmi `patch` `OpLogEngine` + aktör bazlı güvenli `Undo/Redo` + `campaign_<id>.jsonl` / `compactOps()` + `.json` yedek dışa/içe aktarma.
> 4. **Faz 4 — Sunucusuz Ortak Harita (v1.0):** `LanWebSocketHost/Client` + `LocalIpSelector` + **QR Kod (birincil)** + `mDNS` (ev Wi-Fi bonusu) + `PrivacyFirewall` (`UPSERT_POI`/`HIDE_POI` + Client GM kilidi + `OP_REJECT` rollback) + `specialUse` `SyncForegroundService.kt`.
> 5. **Faz 5 — Test & Release:** Birim testleri (`op_log`, `lod_filter`, `privacy_firewall`, `sync_protocol`) + gerçek Android telefona sideload `.apk` + Windows `.exe` Host + Hotspot canlı çoklu cihaz testi.
> 6. **Faz 6 (Opsiyonel — v1.1+):** Hotspot açmak istemeyen Android ↔ Android grupları için `NearbyP2PTransport` ve tam anti-spoiler için şifreli `gm_secrets.enc` ayrımı.

> [!IMPORTANT]
> **Geliştirme, Commit ve Gece Otonom Çalışma Kuralları**
> - **Parça Parça Kodlama:** Tek seferde dev dosya veya bütün sistem yazılmaz; her modül küçük parçalar halinde, kısa Türkçe açıklamayla ve anında analiz/test doğrulamasıyla (`flutter analyze` / `flutter test`) yazılır.
> - **Sürekli Commit & Push:** Her büyük faz veya modül bitiminde `git add` + `git commit` + `git push` çalıştırılır (`user.name=Muhammed-KRM`, `user.email=ustunmuhammed09@gmail.com`).
> - **Devir Teslim Dokümanı (`DEVIR_TESLIM_RAPORU.md`):** Tüm fazlar tamamlandığında başka bir bilgisayardan kesintisiz devam edilebilmesi için; yapılanları, çalışan/eksik noktaları, üretilen APK/EXE konumlarını, kurulum ve test komutlarını ve sonraki adımları içeren **`DEVIR_TESLIM_RAPORU.md`** oluşturulup repo köküne eklenir, commit ve push edilir.
