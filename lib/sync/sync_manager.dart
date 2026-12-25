import 'dart:async';

import 'package:demirbogaz_app/core/command/undo_redo_controller.dart';
import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/id_generator.dart';
import 'package:demirbogaz_app/data/local_storage_service.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/party_token_model.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/sync_models.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:demirbogaz_app/sync/lan/lan_ws_client.dart';
import 'package:demirbogaz_app/sync/lan/lan_ws_host.dart';
import 'package:demirbogaz_app/sync/lan/mdns_discovery_service.dart';
import 'package:demirbogaz_app/sync/sync_protocol.dart';
import 'package:demirbogaz_app/sync/sync_transport.dart';

/// Host / Client ortak harita orkestratörü (`SyncManager`).
class SyncManager {
  final UndoRedoController undoRedo;
  final LocalStorageService storageService;
  final String deviceId;
  final String displayName;
  final MdnsDiscoveryService mdnsService;

  final void Function(RoomSessionState session)? onSessionChanged;
  final void Function(PingMarker marker)? onPingReceived;
  final void Function(String reason, String? message)? onOpRejected;
  final Future<void> Function()? onRestoreLocalCampaign;

  RoomSessionState _session = const RoomSessionState();
  LanWebSocketHost? _host;
  LanWebSocketClient? _client;
  StreamSubscription<TransportEvent>? _clientSub;

  SyncManager({
    required this.undoRedo,
    required this.storageService,
    required this.deviceId,
    required this.displayName,
    MdnsDiscoveryService? mdnsService,
    this.onSessionChanged,
    this.onPingReceived,
    this.onOpRejected,
    this.onRestoreLocalCampaign,
  }) : mdnsService = mdnsService ?? MdnsDiscoveryService();

  RoomSessionState get session => _session;
  LanWebSocketHost? get activeHost => _host;
  LanWebSocketClient? get activeClient => _client;

  /// Yerel Wi-Fi / Mobil Hotspot üzerinde Host odası başlatır.
  Future<RoomSessionState> startHosting(
    EditPolicy policy, {
    int port = MapConstants.defaultWsPort,
    String bindAddress = '0.0.0.0',
    String? roomId,
    String? roomToken,
    bool enableMdns = true,
    bool enableForegroundService = true,
  }) async {
    await leaveSession();

    final finalRoomId = roomId ?? IdGenerator.newRoomId();
    final finalToken = roomToken ?? IdGenerator.newRoomToken();
    final config = HostConfig(
      port: port,
      roomToken: finalToken,
      roomId: finalRoomId,
      hostDisplayName: displayName,
      editPolicy: policy,
    );

    final host = LanWebSocketHost(
      getWorldState: () => undoRedo.committedState,
      onApplyHostOp: (op, {preserveGmFields = false}) async {
        // Host işlemleri kendi aktif kampanyasına yazılır (undoRedo.onPersistOp)
        // ve Host'un kendi işlemleri `_undoStack`'e eklenir.
        await undoRedo.recordHostCommittedOp(
          op,
          preserveGmFields: preserveGmFields,
        );
        _updateSession(
          _session.copyWith(lastSyncedSeq: hostSeqOrDefault(op.seq)),
        );
      },
      onPingReceived: onPingReceived,
      onPeersChanged: (peers) {
        _updateSession(_session.copyWith(connectedPeers: peers));
      },
      mdnsService: mdnsService,
    );

    final info = await host.start(
      config,
      bindAddress: bindAddress,
      enableMdns: enableMdns,
      enableForegroundService: enableForegroundService,
    );
    _host = host;

    _updateSession(
      RoomSessionState(
        status: SyncConnectionStatus.hosting,
        isHost: true,
        roomId: finalRoomId,
        roomToken: finalToken,
        hostAddress: info.hostIp,
        hostPort: info.port,
        editPolicy: policy,
        lastSyncedSeq: host.currentSeq,
        candidateIps: info.candidates.map((c) => c.address).toList(),
      ),
    );
    return _session;
  }

  int hostSeqOrDefault(int? seq) => seq ?? _host?.currentSeq ?? _session.lastSyncedSeq;

  /// Host QR kodunda gösterilen IPv4 adresini elle seçer.
  void selectHostIp(String ip) {
    _host?.selectHostIp(ip);
    _updateSession(_session.copyWith(hostAddress: ip));
  }

  /// QR veya manuel girişten gelen `ws://ip:port|token` metnini ayrıştırıp katılır.
  Future<void> joinFromQr(String qrPayload) async {
    final parts = qrPayload.trim().split('|');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      throw const FormatException('Geçersiz QR oda kodu.');
    }
    await joinLan(parts[0], parts[1]);
  }

  /// Verilen LAN WebSocket URL'ine ve oda token'ına bağlanır.
  Future<void> joinLan(String url, String token) async {
    await leaveSession();

    final client = LanWebSocketClient();
    _client = client;
    _clientSub = client.events.listen(_handleClientEvent);

    final uri = Uri.parse(url);
    _updateSession(
      RoomSessionState(
        status: SyncConnectionStatus.connecting,
        isHost: false,
        roomToken: token,
        hostAddress: uri.host,
        hostPort: uri.hasPort ? uri.port : MapConstants.defaultWsPort,
      ),
    );

    await client.connect(
      JoinConfig(
        url: url,
        roomToken: token,
        deviceId: deviceId,
        displayName: displayName,
        lastSeq: undoRedo.committedState.lastSeq,
      ),
    );
  }

  void _handleClientEvent(TransportEvent event) {
    switch (event) {
      case TransportStatusEvent():
        _updateSession(
          _session.copyWith(
            status: event.status,
            errorMessage: event.errorMessage,
          ),
        );
      case TransportMessageEvent():
        unawaited(_handleClientMessage(event.rawMessage));
      default:
        break;
    }
  }

  Future<void> _handleClientMessage(String raw) async {
    SyncEnvelope env;
    try {
      env = SyncProtocol.decode(raw);
    } catch (_) {
      return;
    }

    final payload = env.payload;
    switch (env.type) {
      case SyncMessageTypes.welcomeFullSync:
        final hostSeq = (payload['hostSeq'] as num?)?.toInt() ?? 0;
        final editPolicy = EditPolicy.fromName(payload['editPolicy'] as String?);
        final roomId = payload['roomId'] as String?;
        final peers = (payload['peers'] as List? ?? const [])
            .map((e) => PeerInfo.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(growable: false);
        final snapshotPois =
            (payload['playerVisibleSnapshot'] as List? ?? const [])
                .map(
                  (e) => PoiModel.fromJson(Map<String, dynamic>.from(e as Map)),
                )
                .toList(growable: false);
        final partyTokenJson = payload['partyToken'];
        final partyToken = partyTokenJson is Map
            ? PartyTokenModel.fromJson(Map<String, dynamic>.from(partyTokenJson))
            : PartyTokenModel.initial();

        final syncedState = WorldState(
          poisById: {for (final p in snapshotPois) p.id: p},
          partyToken: partyToken,
          lastSeq: hostSeq,
        );
        // `roomId` bilgisini `confirmPending`/`applyRemoteOp` persistence'ından
        // ÖNCE güncelle ki istemci kayıtları kesinlikle `room_<id>` dosyasına gitsin.
        _updateSession(
          _session.copyWith(
            status: SyncConnectionStatus.connected,
            roomId: roomId,
            editPolicy: editPolicy,
            lastSyncedSeq: hostSeq,
            connectedPeers: peers,
            errorMessage: null,
          ),
        );
        undoRedo.replaceCommittedState(syncedState, clearStacks: true);
        _client?.updateLastSeq(hostSeq);

      case SyncMessageTypes.opCommit:
        final seq = (payload['seq'] as num?)?.toInt() ?? 0;
        final rawOp = payload['op'];
        if (rawOp is Map) {
          final op = MapOp.fromJson(Map<String, dynamic>.from(rawOp));
          if (op.actorId == deviceId) {
            await undoRedo.confirmPending(op.copyWith(seq: seq));
          } else {
            await undoRedo.applyRemoteOp(op, seq);
          }
          _client?.updateLastSeq(seq);
          _updateSession(_session.copyWith(lastSyncedSeq: seq));
        }

      case SyncMessageTypes.upsertPoi:
        final seq = (payload['seq'] as num?)?.toInt() ?? 0;
        final rawPoi = payload['poi'];
        if (rawPoi is Map) {
          final poi = PoiModel.fromJson(Map<String, dynamic>.from(rawPoi));
          final pois = Map<String, PoiModel>.from(undoRedo.committedState.poisById)
            ..[poi.id] = poi.copyWith(isDeleted: false);
          undoRedo.replaceCommittedState(
            undoRedo.committedState.copyWith(poisById: pois, lastSeq: seq),
          );
          _client?.updateLastSeq(seq);
          _updateSession(_session.copyWith(lastSyncedSeq: seq));
        }

      case SyncMessageTypes.batchUpsertPoi:
        final seq = (payload['seq'] as num?)?.toInt() ?? 0;
        final rawPois = payload['pois'];
        if (rawPois is List) {
          final pois = Map<String, PoiModel>.from(undoRedo.committedState.poisById);
          for (final item in rawPois) {
            if (item is Map) {
              final poi = PoiModel.fromJson(Map<String, dynamic>.from(item));
              pois[poi.id] = poi.copyWith(isDeleted: false);
            }
          }
          undoRedo.replaceCommittedState(
            undoRedo.committedState.copyWith(poisById: pois, lastSeq: seq),
          );
          _client?.updateLastSeq(seq);
          _updateSession(_session.copyWith(lastSyncedSeq: seq));
        }

      case SyncMessageTypes.hidePoi:
        final seq = (payload['seq'] as num?)?.toInt() ?? 0;
        final targetId = payload['targetId'] as String? ?? '';
        if (targetId.isNotEmpty) {
          final pois = Map<String, PoiModel>.from(undoRedo.committedState.poisById)
            ..remove(targetId);
          undoRedo.replaceCommittedState(
            undoRedo.committedState.copyWith(poisById: pois, lastSeq: seq),
          );
          _client?.updateLastSeq(seq);
          _updateSession(_session.copyWith(lastSyncedSeq: seq));
        }

      case SyncMessageTypes.opReject:
        final opId = payload['opId'] as String? ?? '';
        final reason = payload['reason'] as String? ?? SyncError.invalidOp;
        final message = payload['message'] as String?;
        if (opId.isNotEmpty) {
          undoRedo.rollbackPending(opId);
        }
        onOpRejected?.call(reason, message);

      case SyncMessageTypes.opUndoSync:
        final seq = (payload['seq'] as num?)?.toInt() ?? 0;
        final rawInverse = payload['inverseOp'];
        if (rawInverse is Map) {
          final inverseOp =
              MapOp.fromJson(Map<String, dynamic>.from(rawInverse));
          await undoRedo.applyRemoteOp(inverseOp, seq);
          _client?.updateLastSeq(seq);
          _updateSession(_session.copyWith(lastSyncedSeq: seq));
        }

      case SyncMessageTypes.policyUpdate:
        final policy = EditPolicy.fromName(payload['editPolicy'] as String?);
        _updateSession(_session.copyWith(editPolicy: policy));

      case SyncMessageTypes.peerListUpdate:
        final peers = (payload['peers'] as List? ?? const [])
            .map((e) => PeerInfo.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(growable: false);
        _updateSession(_session.copyWith(connectedPeers: peers));

      case SyncMessageTypes.pingMarker:
        try {
          final marker = PingMarker.fromJson(payload);
          onPingReceived?.call(marker);
        } catch (_) {}

      default:
        break;
    }
  }

  /// Yerel bir işlemi (Solo / Host / Client moduna uygun şekilde) yürütür.
  Future<void> proposeLocalOp(MapOp op) async {
    if (_host != null) {
      await _host!.commitHostOp(op);
      return;
    }
    if (_client != null && _session.status == SyncConnectionStatus.connected) {
      undoRedo.stageOptimistic(op);
      _client!.sendEnvelope(SyncProtocol.buildOpPropose(op));
      return;
    }
    await undoRedo.pushAndExecute(op);
  }

  /// Solo / Host / Client moduna uygun senkronize `Undo`.
  Future<({UndoOutcome outcome, MapOp? inverseOp})> performUndo({
    bool allowOtherActor = false,
  }) async {
    if (_client != null && _session.status == SyncConnectionStatus.connected) {
      final res = undoRedo.prepareClientUndo(allowOtherActor: allowOtherActor);
      if (res.outcome == UndoOutcome.success && res.inverseOp != null) {
        undoRedo.stageOptimistic(res.inverseOp!);
        _client!.sendEnvelope(SyncProtocol.buildOpPropose(res.inverseOp!));
      }
      return res;
    }

    final res = await undoRedo.undo(allowOtherActor: allowOtherActor);
    if (_host != null &&
        res.outcome == UndoOutcome.success &&
        res.inverseOp != null) {
      final inverse = res.inverseOp!;
      _host!.broadcastUndo(inverse.inverseOf ?? '', inverse);
    }
    return res;
  }

  /// Solo / Host / Client moduna uygun senkronize `Redo`.
  Future<MapOp?> performRedo() async {
    if (_client != null && _session.status == SyncConnectionStatus.connected) {
      final reapplied = undoRedo.prepareClientRedo();
      if (reapplied != null) {
        undoRedo.stageOptimistic(reapplied);
        _client!.sendEnvelope(SyncProtocol.buildOpPropose(reapplied));
      }
      return reapplied;
    }

    final reapplied = await undoRedo.redo();
    if (_host != null && reapplied != null) {
      _host!.broadcastAlreadyCommittedHostOp(reapplied);
    }
    return reapplied;
  }

  /// Host'un geri aldığı işlemi tüm istemcilere yayınlar.
  void broadcastUndo(String targetOpId, MapOp inverseOp) {
    _host?.broadcastUndo(targetOpId, inverseOp);
  }

  /// Host düzenleme politikasını değiştirir.
  void updatePolicy(EditPolicy policy) {
    _host?.broadcastPolicyUpdate(policy);
    _updateSession(_session.copyWith(editPolicy: policy));
  }

  /// Geçici "Buraya Bak!" ping halkası yollar.
  void sendPing(double x, double y, {int colorHex = 0xFFFF5722}) {
    final marker = PingMarker(
      actorId: deviceId,
      actorName: displayName,
      x: x,
      y: y,
      colorHex: colorHex,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (_host != null) {
      _host!.broadcastPing(marker);
    } else if (_client != null) {
      _client!.sendEnvelope(SyncProtocol.buildPingMarker(marker));
    } else {
      onPingReceived?.call(marker);
    }
  }

  Future<void> kickPeer(String peerId) async {
    await _host?.kickPeer(peerId);
  }

  Future<void> leaveSession({bool notify = true}) async {
    final wasClientConnected = _session.isClientConnected;
    await _clientSub?.cancel();
    _clientSub = null;
    final client = _client;
    _client = null;
    if (client != null) {
      await client.dispose();
    }
    final host = _host;
    _host = null;
    if (host != null) {
      await host.stop();
    }
    _session = const RoomSessionState();
    if (notify) {
      onSessionChanged?.call(_session);
      if (wasClientConnected && onRestoreLocalCampaign != null) {
        await onRestoreLocalCampaign!();
      }
    }
  }

  void _updateSession(RoomSessionState next) {
    _session = next;
    onSessionChanged?.call(next);
  }

  Future<void> dispose() async {
    await leaveSession(notify: false);
    await mdnsService.dispose();
  }
}
