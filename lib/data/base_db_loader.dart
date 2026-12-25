import 'dart:convert';

import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/metro_model.dart';
import 'package:demirbogaz_app/domain/models/park_model.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:flutter/services.dart';

/// `assets/data/demirbogaz_v2_db.json` dosyasını okuyup birleşik domain
/// modellerine dönüştüren salt okunur yükleyici.
class BaseDbLoader {
  const BaseDbLoader();

  /// Flutter asset paketinden yükler.
  Future<BaseMapData> loadFromAssets({
    String assetPath = MapConstants.baseDbAssetPath,
  }) async {
    final raw = await rootBundle.loadString(assetPath);
    return parseJson(raw);
  }

  /// Ham JSON metnini [BaseMapData] nesnesine çevirir (birim testlerde doğrudan
  /// kullanılabilir).
  BaseMapData parseJson(String rawJson) {
    final root = jsonDecode(rawJson) as Map<String, dynamic>;
    final canvas = root['canvas'] as Map<String, dynamic>? ?? const {};
    final width = (canvas['width'] as num?)?.toDouble() ?? MapConstants.mapWidth;
    final height =
        (canvas['height'] as num?)?.toDouble() ?? MapConstants.mapHeight;
    final metersPerPx = (canvas['meters_per_px'] as num?)?.toDouble() ??
        MapConstants.metersPerPx;

    final pois = <PoiModel>[];

    // 1) Çeteler (factions: 10 adet) — isim/konum oyuncuya açık, gmStatus/influenceR GM
    final factions = root['factions'] as List? ?? const [];
    for (final raw in factions) {
      final map = Map<String, dynamic>.from(raw as Map);
      final numId = (map['number'] as num).toInt();
      final id = 'fac_${numId.toString().padLeft(2, '0')}';
      final x = (map['x'] as num).toDouble();
      final y = (map['y'] as num).toDouble();
      pois.add(
        PoiModel(
          id: id,
          tier: PoiTier.faction,
          name: map['name'] as String,
          shortType: 'Çete Üssü',
          category: 'faction',
          iconKey: 'shield',
          x: x,
          y: y,
          cell: (map['cell'] as String?) ?? CoordConverter.pixelToCell(x, y),
          visibility: VisibilityScope.player,
          factionNumber: numId,
          landmark: map['landmark'] as String?,
          labelPref: map['pref'] as String?,
          influenceRadius: (map['influence_r'] as num?)?.toDouble(),
          gmStatus: map['gm_status'] as String?,
          playerNote: map['player_note'] as String?,
          gmNote: map['gm_note'] as String?,
          threat: map['threat'] as String?,
          lootHint: map['loot'] as String?,
          colorRgb: (map['color'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList(),
        ),
      );
    }

    // 2) Büyük yapılar (major_pois: 40 adet) — oyuncuya açık
    final majors = root['major_pois'] as List? ?? const [];
    for (final raw in majors) {
      final map = Map<String, dynamic>.from(raw as Map);
      final x = (map['x'] as num).toDouble();
      final y = (map['y'] as num).toDouble();
      final category = map['category'] as String? ?? 'public';
      pois.add(
        PoiModel(
          id: map['id'] as String,
          tier: PoiTier.major,
          name: map['name'] as String,
          shortType: _majorLabelForCategory(category),
          category: category,
          iconKey: map['icon'] as String? ?? 'building',
          x: x,
          y: y,
          cell: (map['cell'] as String?) ?? CoordConverter.pixelToCell(x, y),
          visibility: VisibilityScope.player,
          playerNote: map['player_note'] as String?,
          gmNote: map['gm_note'] as String?,
          threat: map['threat'] as String?,
          lootHint: map['loot'] as String?,
        ),
      );
    }

    // 3) Ücra kenar noktaları (remote_sites: 7 adet) — isim oyuncuya açık, sır/tehlike GM
    final remotes = root['remote_sites'] as List? ?? const [];
    for (final raw in remotes) {
      final map = Map<String, dynamic>.from(raw as Map);
      final x = (map['x'] as num).toDouble();
      final y = (map['y'] as num).toDouble();
      pois.add(
        PoiModel(
          id: map['id'] as String,
          tier: PoiTier.remote,
          name: map['name'] as String,
          shortType: 'Ücra Nokta',
          category: map['category'] as String? ?? 'remote',
          iconKey: map['icon'] as String? ?? 'flag',
          x: x,
          y: y,
          cell: (map['cell'] as String?) ?? CoordConverter.pixelToCell(x, y),
          visibility: VisibilityScope.player,
          gmSecret: map['gm_secret'] as String?,
          gmTag: map['gm_tag'] as String?,
          threat: map['threat'] as String?,
        ),
      );
    }

    // 4) Mikro-POI'ler (micro_pois: 363 adet) — varsayılan gmOnly
    final micros = root['micro_pois'] as List? ?? const [];
    for (final raw in micros) {
      final map = Map<String, dynamic>.from(raw as Map);
      final x = (map['x'] as num).toDouble();
      final y = (map['y'] as num).toDouble();
      final category = map['category'] as String? ?? 'service';
      final shortType = map['short_type'] as String? ?? category;
      pois.add(
        PoiModel(
          id: map['id'] as String,
          tier: PoiTier.micro,
          name: map['name'] as String,
          shortType: shortType,
          category: category,
          iconKey: _iconForCategory(category),
          x: x,
          y: y,
          cell: (map['cell'] as String?) ?? CoordConverter.pixelToCell(x, y),
          tileNum: (map['tile_num'] as num?)?.toInt(),
          zone: (map['zone'] as num?)?.toInt(),
          visibility: VisibilityScope.gmOnly,
          lootHint: map['loot'] as String?,
          threat: map['threat'] as String?,
          gmNote: map['note'] as String?,
          onBuilding: map['on_building'] as bool? ?? false,
        ),
      );
    }

    // 5) Metro hatları — gerçek şema: dict[M1..M5] -> List<[x, y]>
    final metroLines = <MetroLineModel>[];
    final rawLines = root['metro_lines'];
    if (rawLines is Map) {
      rawLines.forEach((key, value) {
        final lineId = key.toString();
        final points = <(double x, double y)>[];
        if (value is List) {
          for (final coord in value) {
            if (coord is List && coord.length >= 2) {
              points.add((
                (coord[0] as num).toDouble(),
                (coord[1] as num).toDouble(),
              ));
            }
          }
        }
        final isLoop = points.length >= 3 &&
            points.first.$1 == points.last.$1 &&
            points.first.$2 == points.last.$2;
        metroLines.add(
          MetroLineModel(
            id: lineId,
            name: MapConstants.metroLineNames[lineId] ?? lineId,
            colorHex: MapConstants.metroLineColors[lineId] ?? 0xFF333333,
            points: points,
            segments: [MetroSegment(points: points)],
            isLoop: isLoop,
          ),
        );
      });
    }

    // 6) Metro istasyonları (30 adet)
    final metroStations = (root['metro_stations'] as List? ?? const [])
        .map(
          (e) => MetroStationModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList(growable: false);

    // 7) Tarım parkları (8 adet)
    final agParks = (root['ag_parks'] as List? ?? const [])
        .map(
          (e) => AgriculturalParkModel.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList(growable: false);

    // 8) Coğrafi etiketler (19 adet)
    final geoLabels = (root['geo_labels'] as List? ?? const [])
        .map((e) => GeoLabelModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);

    return BaseMapData(
      pois: pois,
      metroLines: metroLines,
      metroStations: metroStations,
      agParks: agParks,
      geoLabels: geoLabels,
      width: width,
      height: height,
      metersPerPx: metersPerPx,
    );
  }

  static String _majorLabelForCategory(String category) => switch (category) {
        'commercial' => 'Ticari',
        'energy' => 'Enerji',
        'food' => 'Gıda',
        'health' => 'Sağlık',
        'industry' => 'Sanayi',
        'public' => 'Kamu',
        'tech' => 'Teknoloji',
        'water' => 'Su Tesisi',
        _ => 'Ana Yapı',
      };

  static String _iconForCategory(String category) => switch (category) {
        'health' => 'cross',
        'food' => 'bag',
        'hardware' => 'wrench',
        'fuel' => 'flame',
        'energy' => 'bolt',
        'security' => 'shield',
        'auto' => 'gear',
        'tech' => 'chip',
        'water' => 'drop',
        'public' => 'columns',
        'service' => 'building',
        'shelter' => 'shield',
        'logistics' => 'warehouse',
        'salvage' => 'crate',
        'remote' => 'flag',
        _ => 'flag',
      };
}
