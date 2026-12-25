import 'dart:math' as math;

import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// 9000×6000 piksel harita uzayı ile flutter_map CrsSimple LatLng dönüşümleri.
class CoordConverter {
  CoordConverter._();

  static const double maxNativeZoom = 5.0;
  static const double maxZoom = MapConstants.maxZoom;
  static const double _scale = MapConstants.crsScale; // 8192.0 (256 * 2^5)
  static const double mapWidth = MapConstants.mapWidth;
  static const double mapHeight = MapConstants.mapHeight;
  static const double tileCanvasWidth = MapConstants.tileCanvasWidth;
  static const double tileCanvasHeight = MapConstants.tileCanvasHeight;

  /// Piksel `(x, y)` koordinatını CrsSimple `LatLng(-y / 8192, x / 8192)` değerine çevirir.
  ///
  /// `flutter_map` `CrsSimple.scale(z) = 256 * 2^z` olduğundan `z = 5` seviyesinde
  /// `scale(5) = 8192` olur ve `(x, y)` tam `1:1` piksel hizasına oturur.
  static LatLng pixelToLatLng(double x, double y) =>
      LatLng(-y / _scale, x / _scale);

  /// CrsSimple `LatLng` noktasını piksel `(x, y)` çiftine çevirir.
  static (double x, double y) latLngToPixel(LatLng p) =>
      (p.longitude * _scale, -p.latitude * _scale);

  /// Aktif 9000×6000 harita sınırlarını döner (kamera kısıtlaması için).
  static LatLngBounds get mapBounds => LatLngBounds(
        pixelToLatLng(0, mapHeight), // Güneybatı (alt-sol)
        pixelToLatLng(mapWidth, 0), // Kuzeydoğu (üst-sağ)
      );

  /// Sanal 9216×6144 karo tuvali sınırlarını döner.
  static LatLngBounds get tileCanvasBounds => LatLngBounds(
        pixelToLatLng(0, tileCanvasHeight),
        pixelToLatLng(tileCanvasWidth, 0),
      );

  /// Verilen piksel koordinatının ait olduğu 5×5 pafta adını (`A1`..`E5`) hesaplar.
  static String pixelToCell(double x, double y) {
    final clampedX = x.clamp(0.0, mapWidth - 0.001);
    final clampedY = y.clamp(0.0, mapHeight - 0.001);
    final col = (clampedX / MapConstants.gridCellWidth)
        .floor()
        .clamp(0, MapConstants.gridCols - 1);
    final row = (clampedY / MapConstants.gridCellHeight)
        .floor()
        .clamp(0, MapConstants.gridRows - 1);
    return '${MapConstants.gridRowLabels[row]}${col + 1}';
  }

  /// İki piksel noktası arasındaki kurgusal mesafeyi metre cinsinden hesaplar.
  static double distanceMeters(double x1, double y1, double x2, double y2) {
    final dx = x2 - x1;
    final dy = y2 - y1;
    return math.sqrt(dx * dx + dy * dy) * MapConstants.metersPerPx;
  }

  /// Mesafeyi Türkçe okunaklı biçimde (`840 m` / `1.42 km`) döndürür.
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }

  /// Türkçe karakter katlaması: `İ→i, I→ı, ı→i, ğ→g, ş→s, ü→u, ö→o, ç→c`.
  ///
  /// Not: Önce `İ → i` ve `I → ı` çevrilir, ardından küçük harfe alınır ve
  /// aksan/diakritik karakterler sadeleştirilir; böylece hem `"gunes"` hem
  /// `"GÜNEŞ"` hem de `"ISIK"` / `"ışık"` aramaları tutarlı eşleşir.
  static String normalizeTr(String input) {
    if (input.isEmpty) return '';
    final buffer = StringBuffer();
    for (final rune in input.trim().runes) {
      switch (rune) {
        case 0x0130: // İ
          buffer.write('i');
        case 0x0049: // I
          buffer.write('ı');
        default:
          buffer.writeCharCode(rune);
      }
    }
    return buffer
        .toString()
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ş', 's')
        .replaceAll('ü', 'u')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');
  }
}
