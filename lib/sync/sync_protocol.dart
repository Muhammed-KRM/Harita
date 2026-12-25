import 'dart:convert';

import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/party_token_model.dart';
import 'package:demirbogaz_app/domain/models/sync_models.dart';

/// Demirboğaz v2 ortak harita kablo protokolü mesaj tipleri ve zarf kodlayıcı.
class SyncMessageTypes {
  SyncMessageTypes._();

  static const String hello = 'HELLO';
  static const String welcomeFullSync = 'WELCOME_FULL_SYNC';
  static const String opPropose = 'OP_PROPOSE';
  static const String opCommit = 'OP_COMMIT';
  static const String upsertPoi = 'UPSERT_POI';
  static const String batchUpsertPoi = 'BATCH_UPSERT_POI';
  static const String hidePoi = 'HIDE_POI';
  static const String opReject = 'OP_REJECT';
  static const String opUndoSync = 'OP_UNDO_SYNC';
  static const String pingMarker = 'PING_MARKER';
  static const String policyUpdate = 'POLICY_UPDATE';
  static const String peerListUpdate = 'PEER_LIST_UPDATE';
  static const String heartbeat = 'HEARTBEAT';
  static const String heartbeatAck = 'HEARTBEAT_ACK';
}

/// UTF-8 JSON zarf serileştirme / ayrıştırma ve protokol sürüm kontrolü.
class SyncProtocol {
  SyncProtocol._();

  static bool validateVersion(int version) =>
      version == MapConstants.syncProtocolVersion;

  static String encode(SyncEnvelope envelope) => jsonEncode(envelope.toJson());

  static SyncEnvelope decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('SyncEnvelope JSON nesnesi olmalıdır.');
    }
    return SyncEnvelope.fromJson(Map<String, dynamic>.from(decoded));
  }

  static SyncEnvelope buildHello({
    required String roomToken,
    required String deviceId,
    required String displayName,
    required int lastSeq,
  }) =>
      SyncEnvelope(
        type: SyncMessageTypes.hello,
        payload: {
          'protocolVersion': MapConstants.syncProtocolVersion,
          'roomToken': roomToken,
          'deviceId': deviceId,
          'displayName': displayName,
          'lastSeq': lastSeq,
        },
      );

  static SyncEnvelope buildWelcomeFullSync({
    required int hostSeq,
    required EditPolicy editPolicy,
    required List<PeerInfo> peers,
    required List<Map<String, dynamic>> playerVisibleSnapshot,
    required PartyTokenModel partyToken,
    String? roomId,
  }) =>
      SyncEnvelope(
        type: SyncMessageTypes.welcomeFullSync,
        payload: {
          'hostSeq': hostSeq,
          'editPolicy': editPolicy.name,
          'peers': peers.map((p) => p.toJson()).toList(),
          'playerVisibleSnapshot': playerVisibleSnapshot,
          'partyToken': partyToken.toJson(),
          'roomId': ?roomId,
        },
      );

  static SyncEnvelope buildOpPropose(MapOp op) => SyncEnvelope(
        type: SyncMessageTypes.opPropose,
        payload: {'op': op.toJson()},
      );

  static SyncEnvelope buildOpCommit({
    required int seq,
    required MapOp op,
  }) =>
      SyncEnvelope(
        type: SyncMessageTypes.opCommit,
        payload: {
          'seq': seq,
          'op': op.copyWith(seq: seq).toJson(),
        },
      );

  static SyncEnvelope buildUpsertPoi({
    required int seq,
    required Map<String, dynamic> sanitizedPoi,
  }) =>
      SyncEnvelope(
        type: SyncMessageTypes.upsertPoi,
        payload: {
          'seq': seq,
          'poi': sanitizedPoi,
        },
      );

  static SyncEnvelope buildBatchUpsertPoi({
    required int seq,
    required String scopeLabel,
    required List<Map<String, dynamic>> pois,
  }) =>
      SyncEnvelope(
        type: SyncMessageTypes.batchUpsertPoi,
        payload: {
          'seq': seq,
          'scopeLabel': scopeLabel,
          'pois': pois,
        },
      );

  static SyncEnvelope buildHidePoi({
    required int seq,
    required String targetId,
  }) =>
      SyncEnvelope(
        type: SyncMessageTypes.hidePoi,
        payload: {
          'seq': seq,
          'targetId': targetId,
        },
      );

  static SyncEnvelope buildOpReject({
    required String opId,
    required String reason,
    String? message,
  }) =>
      SyncEnvelope(
        type: SyncMessageTypes.opReject,
        payload: {
          'opId': opId,
          'reason': reason,
          'message': ?message,
        },
      );

  static SyncEnvelope buildOpUndoSync({
    required int seq,
    required String targetOpId,
    required MapOp inverseOp,
  }) =>
      SyncEnvelope(
        type: SyncMessageTypes.opUndoSync,
        payload: {
          'seq': seq,
          'targetOpId': targetOpId,
          'inverseOp': inverseOp.copyWith(seq: seq).toJson(),
        },
      );

  static SyncEnvelope buildPingMarker(PingMarker marker) => SyncEnvelope(
        type: SyncMessageTypes.pingMarker,
        payload: marker.toJson(),
      );

  static SyncEnvelope buildPolicyUpdate(EditPolicy editPolicy) => SyncEnvelope(
        type: SyncMessageTypes.policyUpdate,
        payload: {'editPolicy': editPolicy.name},
      );

  static SyncEnvelope buildPeerListUpdate(List<PeerInfo> peers) => SyncEnvelope(
        type: SyncMessageTypes.peerListUpdate,
        payload: {'peers': peers.map((p) => p.toJson()).toList()},
      );

  static SyncEnvelope buildHeartbeat() => const SyncEnvelope(
        type: SyncMessageTypes.heartbeat,
        payload: {},
      );

  static SyncEnvelope buildHeartbeatAck() => const SyncEnvelope(
        type: SyncMessageTypes.heartbeatAck,
        payload: {},
      );
}
