/// Demirboğaz v2 harita tuvali, karo piramidi, LOD ve protokol sabitleri.
class MapConstants {
  MapConstants._();

  // Aktif harita alanı (piksel uzayı, 1:1 z=5 seviyesinde).
  static const double mapWidth = 9000.0;
  static const double mapHeight = 6000.0;

  // Sanal karo tuvali (32 ve 256'nın tam katı -> 0 px kayma).
  static const double tileCanvasWidth = 9216.0;
  static const double tileCanvasHeight = 6144.0;
  static const int tileSize = 256;

  // Zoom ve karo seviyeleri.
  static const int minZoom = 0;
  static const int maxNativeZoom = 5;
  static const double minZoomDouble = 0.0;
  static const double maxZoom = 6.5;
  static const double defaultInitialZoom = 1.2;

  // flutter_map 8.4 CrsSimple scale(z) = 256 * 2^z olduğundan, z=5'te 1:1 piksel
  // ve LatLngBounds [-90..90]×[-180..180] uyumu için ölçek = tileSize * 2^5 = 8192.
  // (0..9216 px -> lng 0..1.125, 0..6144 px -> lat 0..-0.75)
  static const double crsScale = 8192.0;

  // Viewport spatial culling tamponu (%15).
  static const double viewportPadRatio = 0.15;

  // Kurgusal ölçek katsayıları (demirbogaz_v2_db.json canvas değerleriyle eşleşir).
  static const double metersPerPx = 2.3333;
  static const double scaleBar500mPx = 214.3;
  static const double scaleBar2kmPx = 857.1;

  // Normal Zoom LOD görünürlük eşikleri (filtre yokken).
  static const double majorMinZoom = 1.65;
  static const double microMinZoom = 2.85;

  // 5x5 baskı ızgarası (A1..E5).
  static const int gridCols = 5;
  static const int gridRows = 5;
  static const double gridCellWidth = mapWidth / gridCols; // 1800 px
  static const double gridCellHeight = mapHeight / gridRows; // 1200 px
  static const List<String> gridRowLabels = ['A', 'B', 'C', 'D', 'E'];

  // Kalıcı parti piyonu varsayılan konumu (harita merkezi, C3).
  static const double defaultPartyTokenX = 4500.0;
  static const double defaultPartyTokenY = 3000.0;
  static const String partyTokenTargetId = 'party_token';

  // Op-Log ve Undo/Redo bellek limitleri.
  static const int maxUndoHistory = 200;
  static const int compactThreshold = 1000;

  // Yerel ağ / WebSocket / mDNS protokol sabitleri.
  static const int syncProtocolVersion = 1;
  static const int defaultWsPort = 8765;
  static const String mdnsServiceType = '_demirbogaz._tcp';
  static const int defaultPingTtlMs = 4000;

  // Kampanya ve varsayılan kapsam kimlikleri.
  static const String defaultCampaignId = 'default';
  static const String baseDbAssetPath = 'assets/data/demirbogaz_v2_db.json';
  static const String assetManifestPath = 'assets/data/asset_manifest.json';

  // z=0..5 arası karo ızgara sayıları (genişlik, yükseklik).
  static const Map<int, (int cols, int rows)> tilesGridPerZoom = {
    0: (2, 1),
    1: (3, 2),
    2: (5, 3),
    3: (9, 6),
    4: (18, 12),
    5: (36, 24),
  };

  // Metro hat renkleri ve Türkçe adları.
  static const Map<String, int> metroLineColors = {
    'M1': 0xFFD93025,
    'M2': 0xFF1A73E8,
    'M3': 0xFF188038,
    'M4': 0xFF8E24AA,
    'M5': 0xFFE8710A,
  };

  static const Map<String, String> metroLineNames = {
    'M1': 'M1 Batı–Doğu Hattı',
    'M2': 'M2 Kuzey–Güney Hattı',
    'M3': 'M3 Çapraz Kıyı Hattı',
    'M4': 'M4 Doğu–Liman Hattı',
    'M5': 'M5 Çevre Ring Hattı',
  };
}
