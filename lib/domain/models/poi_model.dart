import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';

/// Çete, ana yapı, ücra nokta ve mikro-POI kayıtları için birleşik immutable model.
class PoiModel {
  /// İstemcilerin (oyuncuların) `updatePoi` patch ile ASLA değiştiremeyeceği veya
  /// ezemeyeceği GM korumalı alan anahtarları.
  static const Set<String> gmProtectedFields = {
    'lootHint',
    'loot',
    'threat',
    'gmNote',
    'gm_note',
    'gmSecret',
    'gm_secret',
    'gmTag',
    'gm_tag',
    'gmStatus',
    'gm_status',
    'influenceRadius',
    'influence_r',
    'visibility',
  };

  final String id;
  final PoiTier tier;
  final String name;
  final String shortType;
  final String category;
  final String iconKey;
  final double x;
  final double y;
  final String cell;
  final int? tileNum;
  final int? zone;
  final VisibilityScope visibility;
  final bool isCustom;
  final bool isDeleted;
  final bool isLooted;
  final String? lootHint;
  final String? threat;
  final String? gmNote;
  final String? gmSecret;
  final String? gmTag;
  final String? gmStatus;
  final String? playerNote;
  final String? landmark;
  final String? labelPref;
  final bool onBuilding;
  final int? factionNumber;
  final double? influenceRadius;
  final List<int>? colorRgb;

  const PoiModel({
    required this.id,
    required this.tier,
    required this.name,
    required this.shortType,
    required this.category,
    required this.iconKey,
    required this.x,
    required this.y,
    required this.cell,
    this.tileNum,
    this.zone,
    required this.visibility,
    this.isCustom = false,
    this.isDeleted = false,
    this.isLooted = false,
    this.lootHint,
    this.threat,
    this.gmNote,
    this.gmSecret,
    this.gmTag,
    this.gmStatus,
    this.playerNote,
    this.landmark,
    this.labelPref,
    this.onBuilding = false,
    this.factionNumber,
    this.influenceRadius,
    this.colorRgb,
  });

  /// Sentinel ile null ataması destekleyen copyWith.
  PoiModel copyWith({
    String? id,
    PoiTier? tier,
    String? name,
    String? shortType,
    String? category,
    String? iconKey,
    double? x,
    double? y,
    String? cell,
    Object? tileNum = _unset,
    Object? zone = _unset,
    VisibilityScope? visibility,
    bool? isCustom,
    bool? isDeleted,
    bool? isLooted,
    Object? lootHint = _unset,
    Object? threat = _unset,
    Object? gmNote = _unset,
    Object? gmSecret = _unset,
    Object? gmTag = _unset,
    Object? gmStatus = _unset,
    Object? playerNote = _unset,
    Object? landmark = _unset,
    Object? labelPref = _unset,
    bool? onBuilding,
    Object? factionNumber = _unset,
    Object? influenceRadius = _unset,
    Object? colorRgb = _unset,
  }) {
    return PoiModel(
      id: id ?? this.id,
      tier: tier ?? this.tier,
      name: name ?? this.name,
      shortType: shortType ?? this.shortType,
      category: category ?? this.category,
      iconKey: iconKey ?? this.iconKey,
      x: x ?? this.x,
      y: y ?? this.y,
      cell: cell ?? this.cell,
      tileNum: tileNum == _unset ? this.tileNum : tileNum as int?,
      zone: zone == _unset ? this.zone : zone as int?,
      visibility: visibility ?? this.visibility,
      isCustom: isCustom ?? this.isCustom,
      isDeleted: isDeleted ?? this.isDeleted,
      isLooted: isLooted ?? this.isLooted,
      lootHint: lootHint == _unset ? this.lootHint : lootHint as String?,
      threat: threat == _unset ? this.threat : threat as String?,
      gmNote: gmNote == _unset ? this.gmNote : gmNote as String?,
      gmSecret: gmSecret == _unset ? this.gmSecret : gmSecret as String?,
      gmTag: gmTag == _unset ? this.gmTag : gmTag as String?,
      gmStatus: gmStatus == _unset ? this.gmStatus : gmStatus as String?,
      playerNote:
          playerNote == _unset ? this.playerNote : playerNote as String?,
      landmark: landmark == _unset ? this.landmark : landmark as String?,
      labelPref: labelPref == _unset ? this.labelPref : labelPref as String?,
      onBuilding: onBuilding ?? this.onBuilding,
      factionNumber:
          factionNumber == _unset ? this.factionNumber : factionNumber as int?,
      influenceRadius: influenceRadius == _unset
          ? this.influenceRadius
          : (influenceRadius as num?)?.toDouble(),
      colorRgb: colorRgb == _unset
          ? this.colorRgb
          : (colorRgb as List?)?.map((e) => (e as num).toInt()).toList(),
    );
  }

  /// Kısmi `patch` güncellemesini mevcut nesne üzerine uygular.
  ///
  /// [preserveGmFields] `true` ise (ör. istemciden gelen güncellemelerde)
  /// `gm_*`, `lootHint`, `threat`, `influenceRadius` ve `visibility` alanları
  /// asla değiştirilmez veya `null` ile ezilmez.
  ///
  /// Ayrıca `patch` içinde anahtarı yer almayan hiçbir alan ezilmez; böylece
  /// oyuncu yalnızca `name`/`playerNote` değiştirdiğinde GM'in gizli notları
  /// her zaman korunur.
  PoiModel applyPatch(
    Map<String, dynamic> patch, {
    bool preserveGmFields = true,
  }) {
    final effective = Map<String, dynamic>.from(patch);
    if (preserveGmFields) {
      effective.removeWhere((key, _) => gmProtectedFields.contains(key));
    }

    final nextX = effective.containsKey('x')
        ? (effective['x'] as num).toDouble()
        : x;
    final nextY = effective.containsKey('y')
        ? (effective['y'] as num).toDouble()
        : y;
    final nextCell = effective.containsKey('cell')
        ? effective['cell'] as String
        : (effective.containsKey('x') || effective.containsKey('y'))
            ? CoordConverter.pixelToCell(nextX, nextY)
            : cell;

    return PoiModel(
      id: effective.containsKey('id') ? effective['id'] as String : id,
      tier: effective.containsKey('tier')
          ? PoiTier.fromName(effective['tier'] as String?)
          : tier,
      name: effective.containsKey('name')
          ? effective['name'] as String
          : name,
      shortType: effective.containsKey('shortType')
          ? effective['shortType'] as String
          : (effective.containsKey('short_type')
              ? effective['short_type'] as String
              : shortType),
      category: effective.containsKey('category')
          ? effective['category'] as String
          : category,
      iconKey: effective.containsKey('iconKey')
          ? effective['iconKey'] as String
          : (effective.containsKey('icon')
              ? effective['icon'] as String
              : iconKey),
      x: nextX,
      y: nextY,
      cell: nextCell,
      tileNum: effective.containsKey('tileNum')
          ? (effective['tileNum'] as num?)?.toInt()
          : (effective.containsKey('tile_num')
              ? (effective['tile_num'] as num?)?.toInt()
              : tileNum),
      zone: effective.containsKey('zone')
          ? (effective['zone'] as num?)?.toInt()
          : zone,
      visibility: effective.containsKey('visibility')
          ? VisibilityScope.fromName(effective['visibility'] as String?)
          : visibility,
      isCustom: effective.containsKey('isCustom')
          ? effective['isCustom'] as bool
          : isCustom,
      isDeleted: effective.containsKey('isDeleted')
          ? effective['isDeleted'] as bool
          : isDeleted,
      isLooted: effective.containsKey('isLooted')
          ? effective['isLooted'] as bool
          : isLooted,
      lootHint: effective.containsKey('lootHint')
          ? effective['lootHint'] as String?
          : (effective.containsKey('loot')
              ? effective['loot'] as String?
              : lootHint),
      threat: effective.containsKey('threat')
          ? effective['threat'] as String?
          : threat,
      gmNote: effective.containsKey('gmNote')
          ? effective['gmNote'] as String?
          : (effective.containsKey('gm_note')
              ? effective['gm_note'] as String?
              : gmNote),
      gmSecret: effective.containsKey('gmSecret')
          ? effective['gmSecret'] as String?
          : (effective.containsKey('gm_secret')
              ? effective['gm_secret'] as String?
              : gmSecret),
      gmTag: effective.containsKey('gmTag')
          ? effective['gmTag'] as String?
          : (effective.containsKey('gm_tag')
              ? effective['gm_tag'] as String?
              : gmTag),
      gmStatus: effective.containsKey('gmStatus')
          ? effective['gmStatus'] as String?
          : (effective.containsKey('gm_status')
              ? effective['gm_status'] as String?
              : gmStatus),
      playerNote: effective.containsKey('playerNote')
          ? effective['playerNote'] as String?
          : playerNote,
      landmark: effective.containsKey('landmark')
          ? effective['landmark'] as String?
          : landmark,
      labelPref: effective.containsKey('labelPref')
          ? effective['labelPref'] as String?
          : (effective.containsKey('pref')
              ? effective['pref'] as String?
              : labelPref),
      onBuilding: effective.containsKey('onBuilding')
          ? effective['onBuilding'] as bool
          : (effective.containsKey('on_building')
              ? effective['on_building'] as bool
              : onBuilding),
      factionNumber: effective.containsKey('factionNumber')
          ? (effective['factionNumber'] as num?)?.toInt()
          : factionNumber,
      influenceRadius: effective.containsKey('influenceRadius')
          ? (effective['influenceRadius'] as num?)?.toDouble()
          : (effective.containsKey('influence_r')
              ? (effective['influence_r'] as num?)?.toDouble()
              : influenceRadius),
      colorRgb: effective.containsKey('colorRgb')
          ? (effective['colorRgb'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList()
          : colorRgb,
    );
  }

  /// Türkçe diakritik duyarsız arama eşleşmesi (`gunes ecz` -> `Güneş Eczanesi`).
  bool matchesTurkishQuery(String query, {bool includeGmFields = false}) {
    final q = CoordConverter.normalizeTr(query);
    if (q.isEmpty) return true;

    final haystacks = <String?>[
      name,
      shortType,
      category,
      cell,
      landmark,
      playerNote,
      if (includeGmFields) ...[lootHint, gmNote, gmSecret, gmTag, gmStatus],
    ];

    for (final raw in haystacks) {
      if (raw != null && CoordConverter.normalizeTr(raw).contains(q)) {
        return true;
      }
    }
    return false;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tier': tier.name,
      'name': name,
      'shortType': shortType,
      'category': category,
      'iconKey': iconKey,
      'x': x,
      'y': y,
      'cell': cell,
      if (tileNum != null) 'tileNum': tileNum,
      if (zone != null) 'zone': zone,
      'visibility': visibility.name,
      'isCustom': isCustom,
      'isDeleted': isDeleted,
      'isLooted': isLooted,
      if (lootHint != null) 'lootHint': lootHint,
      if (threat != null) 'threat': threat,
      if (gmNote != null) 'gmNote': gmNote,
      if (gmSecret != null) 'gmSecret': gmSecret,
      if (gmTag != null) 'gmTag': gmTag,
      if (gmStatus != null) 'gmStatus': gmStatus,
      if (playerNote != null) 'playerNote': playerNote,
      if (landmark != null) 'landmark': landmark,
      if (labelPref != null) 'labelPref': labelPref,
      if (onBuilding) 'onBuilding': onBuilding,
      if (factionNumber != null) 'factionNumber': factionNumber,
      if (influenceRadius != null) 'influenceRadius': influenceRadius,
      if (colorRgb != null) 'colorRgb': colorRgb,
    };
  }

  factory PoiModel.fromJson(Map<String, dynamic> json) {
    final x = (json['x'] as num).toDouble();
    final y = (json['y'] as num).toDouble();
    return PoiModel(
      id: json['id'] as String,
      tier: PoiTier.fromName(json['tier'] as String?),
      name: json['name'] as String? ?? '',
      shortType:
          (json['shortType'] ?? json['short_type'] ?? json['category'] ?? '')
              as String,
      category: json['category'] as String? ?? 'custom',
      iconKey: (json['iconKey'] ?? json['icon'] ?? 'flag') as String,
      x: x,
      y: y,
      cell: (json['cell'] as String?) ?? CoordConverter.pixelToCell(x, y),
      tileNum: ((json['tileNum'] ?? json['tile_num']) as num?)?.toInt(),
      zone: (json['zone'] as num?)?.toInt(),
      visibility: VisibilityScope.fromName(json['visibility'] as String?),
      isCustom: json['isCustom'] as bool? ?? false,
      isDeleted: json['isDeleted'] as bool? ?? false,
      isLooted: json['isLooted'] as bool? ?? false,
      lootHint: (json['lootHint'] ?? json['loot']) as String?,
      threat: json['threat'] as String?,
      gmNote: (json['gmNote'] ?? json['gm_note']) as String?,
      gmSecret: (json['gmSecret'] ?? json['gm_secret']) as String?,
      gmTag: (json['gmTag'] ?? json['gm_tag']) as String?,
      gmStatus: (json['gmStatus'] ?? json['gm_status']) as String?,
      playerNote: json['playerNote'] as String?,
      landmark: json['landmark'] as String?,
      labelPref: (json['labelPref'] ?? json['pref']) as String?,
      onBuilding: (json['onBuilding'] ?? json['on_building']) as bool? ?? false,
      factionNumber: (json['factionNumber'] as num?)?.toInt(),
      influenceRadius:
          ((json['influenceRadius'] ?? json['influence_r']) as num?)
              ?.toDouble(),
      colorRgb: ((json['colorRgb'] ?? json['color']) as List?)
          ?.map((e) => (e as num).toInt())
          .toList(),
    );
  }
}

const Object _unset = Object();
