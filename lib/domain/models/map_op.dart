import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';

/// Event-sourced Op-Log içindeki atomik değişiklik kaydı.
class MapOp {
  final String opId;
  final int? seq;
  final int ts;
  final String actorId;
  final MapOpType type;
  final String targetId;
  final VisibilityScope visibility;
  final Map<String, dynamic>? patch;
  final Map<String, dynamic>? before;
  final Map<String, dynamic>? after;
  final String? inverseOf;

  const MapOp({
    required this.opId,
    this.seq,
    required this.ts,
    required this.actorId,
    required this.type,
    required this.targetId,
    this.visibility = VisibilityScope.player,
    this.patch,
    this.before,
    this.after,
    this.inverseOf,
  });

  MapOp copyWith({
    String? opId,
    Object? seq = _unset,
    int? ts,
    String? actorId,
    MapOpType? type,
    String? targetId,
    VisibilityScope? visibility,
    Object? patch = _unset,
    Object? before = _unset,
    Object? after = _unset,
    Object? inverseOf = _unset,
  }) {
    return MapOp(
      opId: opId ?? this.opId,
      seq: seq == _unset ? this.seq : seq as int?,
      ts: ts ?? this.ts,
      actorId: actorId ?? this.actorId,
      type: type ?? this.type,
      targetId: targetId ?? this.targetId,
      visibility: visibility ?? this.visibility,
      patch: patch == _unset
          ? this.patch
          : (patch as Map<String, dynamic>?),
      before: before == _unset
          ? this.before
          : (before as Map<String, dynamic>?),
      after: after == _unset
          ? this.after
          : (after as Map<String, dynamic>?),
      inverseOf: inverseOf == _unset ? this.inverseOf : inverseOf as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'opId': opId,
        if (seq != null) 'seq': seq,
        'ts': ts,
        'actorId': actorId,
        'type': type.name,
        'targetId': targetId,
        'visibility': visibility.name,
        if (patch != null) 'patch': patch,
        if (before != null) 'before': before,
        if (after != null) 'after': after,
        if (inverseOf != null) 'inverseOf': inverseOf,
      };

  factory MapOp.fromJson(Map<String, dynamic> json) {
    return MapOp(
      opId: json['opId'] as String,
      seq: (json['seq'] as num?)?.toInt(),
      ts: (json['ts'] as num).toInt(),
      actorId: json['actorId'] as String? ?? 'unknown',
      type: MapOpType.fromName(json['type'] as String?),
      targetId: json['targetId'] as String? ?? '',
      visibility: VisibilityScope.fromName(json['visibility'] as String?),
      patch: json['patch'] is Map
          ? Map<String, dynamic>.from(json['patch'] as Map)
          : null,
      before: json['before'] is Map
          ? Map<String, dynamic>.from(json['before'] as Map)
          : null,
      after: json['after'] is Map
          ? Map<String, dynamic>.from(json['after'] as Map)
          : null,
      inverseOf: json['inverseOf'] as String?,
    );
  }
}

const Object _unset = Object();
