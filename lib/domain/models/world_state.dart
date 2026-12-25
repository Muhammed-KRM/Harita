import 'package:demirbogaz_app/domain/models/metro_model.dart';
import 'package:demirbogaz_app/domain/models/park_model.dart';
import 'package:demirbogaz_app/domain/models/party_token_model.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';

/// Salt okunur fabrika harita veritabanı (`demirbogaz_v2_db.json`).
class BaseMapData {
  final List<PoiModel> pois;
  final List<MetroLineModel> metroLines;
  final List<MetroStationModel> metroStations;
  final List<AgriculturalParkModel> agParks;
  final List<GeoLabelModel> geoLabels;
  final double width;
  final double height;
  final double metersPerPx;

  const BaseMapData({
    required this.pois,
    required this.metroLines,
    required this.metroStations,
    required this.agParks,
    required this.geoLabels,
    required this.width,
    required this.height,
    required this.metersPerPx,
  });
}

/// Uygulamanın anlık tek doğruluk kaynağı (`baseDb + replay(opsLog)`).
class WorldState {
  final Map<String, PoiModel> poisById;
  final PartyTokenModel partyToken;
  final int lastSeq;
  final Set<String> appliedOpIds;
  final Map<String, String> lastActorByTargetId;

  const WorldState({
    required this.poisById,
    required this.partyToken,
    this.lastSeq = 0,
    this.appliedOpIds = const {},
    this.lastActorByTargetId = const {},
  });

  factory WorldState.fromBasePois(
    List<PoiModel> basePois, {
    PartyTokenModel? partyToken,
  }) {
    return WorldState(
      poisById: {for (final p in basePois) p.id: p},
      partyToken: partyToken ?? PartyTokenModel.initial(),
    );
  }

  List<PoiModel> get allPois => poisById.values.toList(growable: false);

  List<PoiModel> get activePois =>
      poisById.values.where((p) => !p.isDeleted).toList(growable: false);

  WorldState copyWith({
    Map<String, PoiModel>? poisById,
    PartyTokenModel? partyToken,
    int? lastSeq,
    Set<String>? appliedOpIds,
    Map<String, String>? lastActorByTargetId,
  }) {
    return WorldState(
      poisById: poisById ?? this.poisById,
      partyToken: partyToken ?? this.partyToken,
      lastSeq: lastSeq ?? this.lastSeq,
      appliedOpIds: appliedOpIds ?? this.appliedOpIds,
      lastActorByTargetId: lastActorByTargetId ?? this.lastActorByTargetId,
    );
  }

  Map<String, dynamic> toSnapshotJson() => {
        'schemaVersion': 1,
        'lastSeq': lastSeq,
        'partyToken': partyToken.toJson(),
        'pois': poisById.values.map((p) => p.toJson()).toList(),
        'appliedOpIds': appliedOpIds.toList(),
      };

  factory WorldState.fromSnapshotJson(Map<String, dynamic> json) {
    final poisList = (json['pois'] as List? ?? const [])
        .map((e) => PoiModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final partyTokenJson = json['partyToken'];
    return WorldState(
      poisById: {for (final p in poisList) p.id: p},
      partyToken: partyTokenJson is Map
          ? PartyTokenModel.fromJson(Map<String, dynamic>.from(partyTokenJson))
          : PartyTokenModel.initial(),
      lastSeq: (json['lastSeq'] as num?)?.toInt() ?? 0,
      appliedOpIds: (json['appliedOpIds'] as List? ?? const [])
          .map((e) => e.toString())
          .toSet(),
    );
  }
}
