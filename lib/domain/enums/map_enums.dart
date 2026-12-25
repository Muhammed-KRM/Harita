/// Harita görsel teması.
enum MapTheme {
  color,
  bw;

  static MapTheme fromName(String? value) =>
      value == 'bw' ? MapTheme.bw : MapTheme.color;
}

/// Uygulama rol ve görünürlük modu.
enum RoleMode {
  player,
  gm;

  static RoleMode fromName(String? value) =>
      value == 'gm' ? RoleMode.gm : RoleMode.player;
}

/// Birleşik POI katman seviyesi.
enum PoiTier {
  faction,
  major,
  remote,
  micro;

  static PoiTier fromName(String? value) => switch (value) {
        'faction' => PoiTier.faction,
        'major' => PoiTier.major,
        'remote' => PoiTier.remote,
        _ => PoiTier.micro,
      };
}

/// Bir POI veya işlemin ağ ve oyuncu görünürlük kapsamı.
enum VisibilityScope {
  player,
  gmOnly;

  static VisibilityScope fromName(String? value) =>
      value == 'gmOnly' || value == 'gm_only'
          ? VisibilityScope.gmOnly
          : VisibilityScope.player;
}

/// Ortak harita odası düzenleme yetki politikası.
enum EditPolicy {
  gmOnly,
  collaborative;

  static EditPolicy fromName(String? value) =>
      value == 'collaborative' ? EditPolicy.collaborative : EditPolicy.gmOnly;
}

/// Kartografik S-B modda POI şekil kodları.
enum BwShape {
  circle,
  square,
  diamond,
  pentagon,
  triangle,
  doubleSquare,
  dashedCircle,
}

/// Editör aktif araç modu.
enum EditorTool {
  view,
  addPin,
  movePin,
  ruler,
}

/// Senkronizasyon oturum durumu.
enum SyncConnectionStatus {
  idle,
  hosting,
  connecting,
  connected,
  reconnecting,
  error,
}
