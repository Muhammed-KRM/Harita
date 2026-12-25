import 'dart:typed_data';

import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

/// `MapConstants.tilesGridPerZoom` (`asset_manifest.json` ile eşleşen) sınır
/// tablosu dışındaki karo istekleri için 1×1 şeffaf PNG döndüren çevrimdışı
/// karo sağlayıcısı.
///
/// Sınır içi karolar [AssetImage] ile okunur; sınır dışı koordinatlarda ise
/// hiçbir dosya sistemi/bundle hatası üretilmeden önbellekli şeffaf bellek
/// görseli döner.
class BoundedAssetTileProvider extends TileProvider {
  /// Kullanılacak karo ızgara sınırları (`zoom -> (cols, rows)`).
  final Map<int, (int cols, int rows)> gridPerZoom;

  /// Örnek: `'assets/tiles/color/{z}_{x}_{y}.webp'`.
  final String urlTemplateOverride;

  /// 1×1 tam şeffaf PNG (önbellekli, tek kopya).
  static final Uint8List _transparentPngBytes = Uint8List.fromList(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR length + type
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, // 1x1
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, // RGBA, CRC
    0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, // IDAT
    0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01,
    0x0D, 0x0A, 0x2D, 0xB4, // IDAT CRC
    0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, // IEND
    0xAE, 0x42, 0x60, 0x82, // IEND CRC
  ]);

  static final MemoryImage _transparentImage =
      MemoryImage(_transparentPngBytes);

  /// Doğrudan dış kullanıma açık şeffaf 1×1 PNG baytları.
  static Uint8List get transparentPngBytes => _transparentPngBytes;

  BoundedAssetTileProvider({
    this.gridPerZoom = MapConstants.tilesGridPerZoom,
    this.urlTemplateOverride = '',
  });

  /// Verilen karo koordinatının `asset_manifest.json` sınırları içinde olup
  /// olmadığını denetler.
  bool isWithinBounds(TileCoordinates coordinates) {
    final bounds = gridPerZoom[coordinates.z];
    if (bounds == null) return false;
    final (cols, rows) = bounds;
    return coordinates.x >= 0 &&
        coordinates.y >= 0 &&
        coordinates.x < cols &&
        coordinates.y < rows;
  }

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    if (!isWithinBounds(coordinates)) {
      return _transparentImage;
    }
    final path = urlTemplateOverride.isNotEmpty
        ? urlTemplateOverride
            .replaceAll('{z}', '${coordinates.z}')
            .replaceAll('{x}', '${coordinates.x}')
            .replaceAll('{y}', '${coordinates.y}')
        : getTileUrl(coordinates, options);
    return AssetImage(path);
  }
}
