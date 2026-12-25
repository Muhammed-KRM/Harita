import 'package:demirbogaz_app/core/constants/category_registry.dart';
import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/filter_state.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Zoom LOD + Filter Override (`overrideLOD`) görünürlük karar motoru.
class LodFilterEngine {
  LodFilterEngine._();

  /// Görünür viewport sınırlarını her yönden [ratio] (varsayılan %15) genişletir.
  static LatLngBounds padBounds(
    LatLngBounds bounds, {
    double ratio = MapConstants.viewportPadRatio,
  }) {
    final latSpan = (bounds.north - bounds.south).abs();
    final lngSpan = (bounds.east - bounds.west).abs();
    final latPad = latSpan * ratio;
    final lngPad = lngSpan * ratio;
    return LatLngBounds(
      LatLng(
        (bounds.south - latPad).clamp(LatLngBounds.minLatitude, LatLngBounds.maxLatitude),
        (bounds.west - lngPad).clamp(LatLngBounds.minLongitude, LatLngBounds.maxLongitude),
      ),
      LatLng(
        (bounds.north + latPad).clamp(LatLngBounds.minLatitude, LatLngBounds.maxLatitude),
        (bounds.east + lngPad).clamp(LatLngBounds.minLongitude, LatLngBounds.maxLongitude),
      ),
    );
  }

  /// Verilen POI'nin tek bir filtre chip anahtarına uyup uymadığını kontrol eder.
  static bool matchesKey(PoiModel poi, String key) {
    final normalizedKey = CoordConverter.normalizeTr(key);
    if (normalizedKey.isEmpty) return true;

    final spec = CategoryRegistry.findFilterChip(normalizedKey);
    if (spec != null) {
      if (spec.matchTier != null && poi.tier == spec.matchTier) {
        return true;
      }
      final poiCat = CoordConverter.normalizeTr(poi.category);
      if (spec.matchCategories.contains(poiCat)) {
        return true;
      }
      final poiShort = CoordConverter.normalizeTr(poi.shortType);
      for (final st in spec.matchShortTypes) {
        if (poiShort == CoordConverter.normalizeTr(st)) {
          return true;
        }
      }
      return false;
    }

    // Bilinmeyen anahtar doğrudan category veya shortType ile karşılaştırılır.
    return CoordConverter.normalizeTr(poi.category) == normalizedKey ||
        CoordConverter.normalizeTr(poi.shortType) == normalizedKey;
  }

  /// Aktif filtre ve Türkçe arama sorgusunun POI ile eşleşip eşleşmediğini döner.
  static bool matchesFilter(
    PoiModel poi,
    FilterState filter, {
    RoleMode roleMode = RoleMode.player,
  }) {
    final hasCategoryFilter = filter.activeFilterKeys.isNotEmpty;
    if (hasCategoryFilter) {
      var anyKeyMatched = false;
      for (final key in filter.activeFilterKeys) {
        if (matchesKey(poi, key)) {
          anyKeyMatched = true;
          break;
        }
      }
      if (!anyKeyMatched) return false;
    }

    if (filter.searchQuery.trim().isNotEmpty) {
      if (!poi.matchesTurkishQuery(
        filter.searchQuery,
        includeGmFields: roleMode == RoleMode.gm,
      )) {
        return false;
      }
    }

    return true;
  }

  /// Chip sayaçları için (`Eczane · 27`) rol kurallarına göre eşleşme sayısı.
  static int countMatchesByKey(
    List<PoiModel> allPois,
    String key,
    RoleMode roleMode, {
    bool hideLooted = false,
  }) {
    var count = 0;
    for (final poi in allPois) {
      if (poi.isDeleted) continue;
      if (hideLooted && poi.isLooted) continue;
      if (roleMode == RoleMode.player &&
          poi.visibility == VisibilityScope.gmOnly) {
        continue;
      }
      if (matchesKey(poi, key)) {
        count++;
      }
    }
    return count;
  }

  /// Verilen viewport, zoom ve filtre durumuna göre çizilecek POI listesini üretir.
  ///
  /// Arama veya kategori filtresi aktifken (`overrideLOD = true`) normal
  /// `minZoom` eşikleri bilerek ezilir ve eşleşen tüm noktalar uzak zoomda bile
  /// görünür.
  static List<PoiModel> computeVisiblePois({
    required List<PoiModel> allPois,
    required FilterState filter,
    required double currentZoom,
    required RoleMode roleMode,
    required LatLngBounds viewport,
  }) {
    final bool overrideLOD = filter.isFiltering;
    final paddedViewport = padBounds(viewport);

    final result = <PoiModel>[];
    for (final poi in allPois) {
      if (poi.isDeleted) continue;
      if (filter.hideLooted && poi.isLooted) continue;

      // 1) Rol / Gizlilik Kuralı
      if (roleMode == RoleMode.player &&
          poi.visibility == VisibilityScope.gmOnly) {
        continue;
      }

      // 2) %15 tamponlu viewport spatial culling
      final point = CoordConverter.pixelToLatLng(poi.x, poi.y);
      if (!paddedViewport.contains(point)) continue;

      // 3) Filtre Ezme (overrideLOD)
      if (overrideLOD) {
        if (matchesFilter(poi, filter, roleMode: roleMode)) {
          result.add(poi);
        }
        continue;
      }

      // 4) Normal Zoom LOD eşikleri
      switch (poi.tier) {
        case PoiTier.faction:
          result.add(poi);
        case PoiTier.major:
        case PoiTier.remote:
          if (currentZoom >= MapConstants.majorMinZoom) {
            result.add(poi);
          }
        case PoiTier.micro:
          if (currentZoom >= MapConstants.microMinZoom) {
            result.add(poi);
          }
      }
    }
    return result;
  }
}
