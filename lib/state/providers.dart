import 'package:demirbogaz_app/core/command/undo_redo_controller.dart';
import 'package:demirbogaz_app/core/constants/category_registry.dart';
import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/core/utils/gm_auth_helper.dart';
import 'package:demirbogaz_app/core/utils/id_generator.dart';
import 'package:demirbogaz_app/data/base_db_loader.dart';
import 'package:demirbogaz_app/data/local_storage_service.dart';
import 'package:demirbogaz_app/data/map_repository.dart';
import 'package:demirbogaz_app/data/settings_repository.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/app_settings.dart';
import 'package:demirbogaz_app/domain/models/filter_state.dart';
import 'package:demirbogaz_app/domain/models/metro_model.dart';
import 'package:demirbogaz_app/domain/models/park_model.dart';
import 'package:demirbogaz_app/domain/models/party_token_model.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:demirbogaz_app/domain/rules/lod_filter_engine.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `visiblePoisProvider` için eşitlik destekli viewport sorgusu.
class ViewportQuery {
  final double south;
  final double west;
  final double north;
  final double east;
  final double zoom;

  const ViewportQuery({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
    required this.zoom,
  });

  factory ViewportQuery.fromBounds(LatLngBounds bounds, double zoom) =>
      ViewportQuery(
        south: bounds.south,
        west: bounds.west,
        north: bounds.north,
        east: bounds.east,
        zoom: zoom,
      );

  factory ViewportQuery.fullMap({
    double zoom = MapConstants.defaultInitialZoom,
  }) =>
      ViewportQuery.fromBounds(CoordConverter.mapBounds, zoom);

  LatLngBounds toBounds() => LatLngBounds(
        CoordConverter.pixelToLatLng(
          west * MapConstants.crsScale,
          -south * MapConstants.crsScale,
        ),
        CoordConverter.pixelToLatLng(
          east * MapConstants.crsScale,
          -north * MapConstants.crsScale,
        ),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ViewportQuery &&
          runtimeType == other.runtimeType &&
          south == other.south &&
          west == other.west &&
          north == other.north &&
          east == other.east &&
          zoom == other.zoom;

  @override
  int get hashCode => Object.hash(south, west, north, east, zoom);
}

// ---------------------------------------------------------------------------
// Altyapı / Depo Sağlayıcıları (main.dart içinde override edilebilir)
// ---------------------------------------------------------------------------

final sharedPreferencesProvider = Provider<SharedPreferences?>(
  (ref) => null,
);

final actorIdProvider = Provider<String>(
  (ref) => IdGenerator.newTempActorId(),
);

final baseDbLoaderProvider = Provider<BaseDbLoader>(
  (ref) => const BaseDbLoader(),
);

final localStorageServiceProvider = Provider<LocalStorageService>(
  (ref) => LocalStorageService(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(sharedPreferencesProvider)),
);

final mapRepositoryProvider = Provider<MapRepository>(
  (ref) => MapRepository(
    baseDbLoader: ref.watch(baseDbLoaderProvider),
    storageService: ref.watch(localStorageServiceProvider),
  ),
);

/// `main.dart` tarafından hidrate edilip override edilir veya assetten yüklenir.
final baseMapDataProvider = FutureProvider<BaseMapData>(
  (ref) => ref.watch(baseDbLoaderProvider).loadFromAssets(),
);

/// İlk açılışta okunan ayar nesnesi (`main.dart` içinde override edilebilir).
final initialAppSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

/// İlk açılışta hidrate edilen `WorldState` (`main.dart` içinde override edilebilir).
final initialWorldStateProvider = Provider<WorldState>(
  (ref) => WorldState.fromBasePois(const []),
);

// ---------------------------------------------------------------------------
// Kalıcı Ayarlar ve Aktif Kampanya
// ---------------------------------------------------------------------------

class AppSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(initialAppSettingsProvider);

  Future<void> _persist(AppSettings next) async {
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
  }

  Future<void> setEditLocked(bool locked) =>
      _persist(state.copyWith(editLocked: locked));

  Future<void> toggleEditLocked() => setEditLocked(!state.editLocked);

  Future<void> setTheme(MapTheme theme) => _persist(state.copyWith(theme: theme));

  Future<void> toggleTheme() =>
      setTheme(state.theme == MapTheme.color ? MapTheme.bw : MapTheme.color);

  Future<void> setRememberGmSession(bool remember) =>
      _persist(state.copyWith(rememberGmSession: remember));

  Future<void> setCustomGmPassword(String newPassword) {
    final pair = GmAuthHelper.hashCustomPassword(newPassword);
    return _persist(
      state.copyWith(
        customGmPasswordSalt: pair.salt,
        customGmPasswordHash: pair.hash,
      ),
    );
  }

  Future<void> resetGmPasswordToDefault() => _persist(
        state.copyWith(
          customGmPasswordSalt: null,
          customGmPasswordHash: null,
        ),
      );

  Future<void> setAllowLootToggleWhileLocked(bool allow) =>
      _persist(state.copyWith(allowLootToggleWhileLocked: allow));

  Future<void> setShowMetro(bool value) {
    ref.read(filterStateProvider.notifier).setShowMetro(value);
    return _persist(state.copyWith(showMetro: value));
  }

  Future<void> setShowGrid5x5(bool value) {
    ref.read(filterStateProvider.notifier).setShowGrid5x5(value);
    return _persist(state.copyWith(showGrid5x5: value));
  }

  Future<void> setShowFactionHalos(bool value) {
    ref.read(filterStateProvider.notifier).setShowFactionHalos(value);
    return _persist(state.copyWith(showFactionHalos: value));
  }

  Future<void> setShowPartyToken(bool value) {
    ref.read(filterStateProvider.notifier).setShowPartyToken(value);
    return _persist(state.copyWith(showPartyToken: value));
  }

  Future<void> setActiveCampaignId(String campaignId) =>
      _persist(state.copyWith(activeCampaignId: campaignId));

  Future<void> setDeviceDisplayName(String displayName) =>
      _persist(state.copyWith(deviceDisplayName: displayName));

  Future<void> replace(AppSettings settings) => _persist(settings);
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettings>(AppSettingsNotifier.new);

final editLockedProvider = Provider<bool>(
  (ref) => ref.watch(appSettingsProvider.select((s) => s.editLocked)),
);

final activeCampaignIdProvider = Provider<String>(
  (ref) => ref.watch(appSettingsProvider.select((s) => s.activeCampaignId)),
);

// ---------------------------------------------------------------------------
// Rol Modu (Oyuncu <-> 'Zombi' Şifreli GM)
// ---------------------------------------------------------------------------

class RoleModeNotifier extends Notifier<RoleMode> {
  @override
  RoleMode build() {
    final initial = ref.read(initialAppSettingsProvider);
    return initial.initialRoleMode;
  }

  /// GM Modu'nu yalnızca doğru şifreyle (`Zombi` veya özel şifre) açar.
  bool unlockGm(String password) {
    final settings = ref.read(appSettingsProvider);
    if (GmAuthHelper.verifyPassword(password, settings)) {
      state = RoleMode.gm;
      return true;
    }
    return false;
  }

  /// Oyuncu Modu'na döner (tüm gizli GM katmanları gizlenir).
  void switchToPlayer() {
    state = RoleMode.player;
  }

  void setRole(RoleMode mode) {
    state = mode;
  }
}

final roleModeProvider =
    NotifierProvider<RoleModeNotifier, RoleMode>(RoleModeNotifier.new);

// ---------------------------------------------------------------------------
// Filtre ve Arama Durumu
// ---------------------------------------------------------------------------

class FilterStateNotifier extends Notifier<FilterState> {
  @override
  FilterState build() {
    final s = ref.read(initialAppSettingsProvider);
    return FilterState(
      showMetro: s.showMetro,
      showGrid5x5: s.showGrid5x5,
      showFactionHalos: s.showFactionHalos,
      showPartyToken: s.showPartyToken,
    );
  }

  void toggleKey(String key) {
    state = state.toggleKey(key);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void clearFilters() {
    state = state.clearFilters();
  }

  void setHideLooted(bool hide) {
    state = state.copyWith(hideLooted: hide);
  }

  void setShowMetro(bool show) {
    state = state.copyWith(showMetro: show);
  }

  void setShowGrid5x5(bool show) {
    state = state.copyWith(showGrid5x5: show);
  }

  void setShowFactionHalos(bool show) {
    state = state.copyWith(showFactionHalos: show);
  }

  void setShowPartyToken(bool show) {
    state = state.copyWith(showPartyToken: show);
  }
}

final filterStateProvider =
    NotifierProvider<FilterStateNotifier, FilterState>(FilterStateNotifier.new);

// ---------------------------------------------------------------------------
// WorldState, UndoRedoController ve Türetilmiş Görünür POI'ler
// ---------------------------------------------------------------------------

class WorldStateNotifier extends Notifier<WorldState> {
  @override
  WorldState build() => ref.watch(initialWorldStateProvider);

  void updateState(WorldState next) {
    state = next;
  }
}

final worldStateProvider =
    NotifierProvider<WorldStateNotifier, WorldState>(WorldStateNotifier.new);

final partyTokenProvider = Provider<PartyTokenModel>(
  (ref) => ref.watch(worldStateProvider.select((s) => s.partyToken)),
);

/// Ortak odaya Oyuncu (Client) olarak bağlıyken aktif `roomId` değeri.
/// `null` ise işlemler aktif solo kampanyaya (`activeCampaignId`) yazılır.
class ActiveClientRoomIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setRoomId(String? roomId) {
    state = roomId;
  }
}

final activeClientRoomIdProvider =
    NotifierProvider<ActiveClientRoomIdNotifier, String?>(
  ActiveClientRoomIdNotifier.new,
);

/// Aktif kampanya/oda üzerinde çalışan `UndoRedoController`.
final undoRedoControllerProvider = Provider<UndoRedoController>((ref) {
  final actorId = ref.read(actorIdProvider);
  final initial = ref.read(worldStateProvider);
  final repo = ref.read(mapRepositoryProvider);

  return UndoRedoController(
    initialState: initial,
    actorId: actorId,
    onPersistOp: (op) async {
      final roomId = ref.read(activeClientRoomIdProvider);
      if (roomId != null && roomId.isNotEmpty) {
        await repo.persistOp(op, roomId: roomId);
      } else {
        final campaignId = ref.read(activeCampaignIdProvider);
        await repo.persistOp(op, campaignId: campaignId);
      }
    },
    onStateChanged: (next) {
      ref.read(worldStateProvider.notifier).updateState(next);
    },
  );
});

/// Verilen viewport + zoom için `LodFilterEngine` çıktısı.
final visiblePoisProvider =
    Provider.family<List<PoiModel>, ViewportQuery>((ref, query) {
  final world = ref.watch(worldStateProvider);
  final filter = ref.watch(filterStateProvider);
  final roleMode = ref.watch(roleModeProvider);

  return LodFilterEngine.computeVisiblePois(
    allPois: world.allPois,
    filter: filter,
    currentZoom: query.zoom,
    roleMode: roleMode,
    viewport: query.toBounds(),
  );
});

/// Üst filtre şeridindeki her chip için canlı eşleşme sayıları (`Eczane · 27`).
final filterMatchCountsProvider = Provider<Map<String, int>>((ref) {
  final world = ref.watch(worldStateProvider);
  final roleMode = ref.watch(roleModeProvider);
  final hideLooted =
      ref.watch(filterStateProvider.select((f) => f.hideLooted));
  final allPois = world.allPois;

  return {
    for (final spec in CategoryRegistry.filterChips)
      spec.key: LodFilterEngine.countMatchesByKey(
        allPois,
        spec.key,
        roleMode,
        hideLooted: hideLooted,
      ),
  };
});

// ---------------------------------------------------------------------------
// Statik Referans Katmanları (Metro, Parklar, Coğrafi Etiketler)
// ---------------------------------------------------------------------------

final metroLinesProvider = Provider<List<MetroLineModel>>((ref) {
  return ref.watch(baseMapDataProvider).maybeWhen(
        data: (d) => d.metroLines,
        orElse: () => const [],
      );
});

final metroStationsProvider = Provider<List<MetroStationModel>>((ref) {
  return ref.watch(baseMapDataProvider).maybeWhen(
        data: (d) => d.metroStations,
        orElse: () => const [],
      );
});

final agParksProvider = Provider<List<AgriculturalParkModel>>((ref) {
  return ref.watch(baseMapDataProvider).maybeWhen(
        data: (d) => d.agParks,
        orElse: () => const [],
      );
});

final geoLabelsProvider = Provider<List<GeoLabelModel>>((ref) {
  return ref.watch(baseMapDataProvider).maybeWhen(
        data: (d) => d.geoLabels,
        orElse: () => const [],
      );
});
