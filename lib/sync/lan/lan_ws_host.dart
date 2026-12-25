import 'dart:async';
import 'dart:io';

import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/sync_models.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:demirbogaz_app/domain/rules/privacy_firewall.dart';
import 'package:demirbogaz_app/sync/lan/local_ip_selector.dart';
import 'package:demirbogaz_app/sync/lan/mdns_discovery_service.dart';
import 'package:demirbogaz_app/sync/platform/foreground_service_bridge.dart';
import 'package:demirbogaz_app/sync/sync_protocol.dart';
import 'package:demirbogaz_app/sync/sync_transport.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _ConnectedPeer {
  final String tempId;
  final WebSocketChannel channel;
  String? deviceId;
  PeerInfo? info;
  bool authenticated = false;

  _ConnectedPeer({
    required this.tempId,
    required this.channel,
  });
}

/// Gömülü `shelf` + `shelf_web_socket` yetkili Host sunucusu (`0.0.0.0:8765`).
class LanWebSocketHost {
  final WorldState Function() getWorldState;
  final Future<void> Function(MapOp op, {bool preserveGmFields}) onApplyHostOp;
  final void Function(PingMarker marker)? onPingReceived;
  final void Function(List<PeerInfo> peers)? onPeersChanged;
  final MdnsDiscoveryService? mdnsService;

  HttpServer? _server;
  HostConfig? _config;
  EditPolicy _editPolicy = EditPolicy.gmOnly;
  int _seq = 0;
  int _tempCounter = 0;

  final Map<String, _ConnectedPeer> _peersByTempId = {};
  String? _selectedHostIp;
  List<CandidateIp> _candidates = const [];

  LanWebSocketHost({
    required this.getWorldState,
    required this.onApplyHostOp,
    this.onPingReceived,
    this.onPeersChanged,
    this.mdnsService,
  });

  bool get isRunning => _server != null;
  int get boundPort => _server?.port ?? _config?.port ?? MapConstants.defaultWsPort;
  int get currentSeq => _seq;
  EditPolicy get editPolicy => _editPolicy;
  String? get selectedHostIp => _selectedHostIp;
  List<CandidateIp> get candidateIps => _candidates;
  HostConfig? get config => _config;

  List<PeerInfo> get connectedPeers => _peersByTempId.values
      .where((p) => p.authenticated && p.info != null)
      .map((p) => p.info!)
      .toList(growable: false);

  /// Sunucuyu `bindAddress:port` üzerinde başlatır.
  Future<({String? hostIp, int port, List<CandidateIp> candidates})> start(
    HostConfig config, {
    String bindAddress = '0.0.0.0',
    bool enableMdns = true,
    bool enableForegroundService = true,
  }) async {
    await stop();
    _config = config;
    _editPolicy = config.editPolicy;
    _seq = getWorldState().lastSeq;

    final wsHandler = webSocketHandler(
      (WebSocketChannel channel, String? subprotocol) {
        _handleConnection(channel);
      },
      pingInterval: const Duration(seconds: 20),
    );

    final handler = const Pipeline().addHandler((Request request) {
      if (request.url.path == 'health') {
        return Response.ok('demirbogaz-ok');
      }
      return wsHandler(request);
    });

    final server = await shelf_io.serve(handler, bindAddress, config.port);
    _server = server;

    _candidates = await LocalIpSelector.listCandidateIps();
    _selectedHostIp = _candidates.isNotEmpty
        ? _candidates.first.address
        : (bindAddress == '0.0.0.0' ? '127.0.0.1' : bindAddress);

    if (enableMdns && mdnsService != null) {
      await mdnsService!.advertise(
        port: server.port,
        roomName: config.hostDisplayName,
        roomId: config.roomId,
        hostIp: _selectedHostIp,
      );
    }

    if (enableForegroundService) {
      await ForegroundServiceBridge.start(
        body: 'Yerel oda açık (bağlı: 0)',
      );
    }

    return (
      hostIp: _selectedHostIp,
      port: server.port,
      candidates: _candidates,
    );
  }

  /// QR kodda kullanılacak arayüz IP'sini elle değiştirir.
  void selectHostIp(String ip) {
    _selectedHostIp = ip;
  }

  void _handleConnection(WebSocketChannel channel) {
    final tempId = 'peer_${++_tempCounter}';
    final peer = _ConnectedPeer(tempId: tempId, channel: channel);
    _peersByTempId[tempId] = peer;

    channel.stream.listen(
      (dynamic data) {
        if (data is String) {
          unawaited(_handleMessage(peer, data));
        }
      },
      onDone: () => _removePeer(tempId),
      onError: (_) => _removePeer(tempId),
      cancelOnError: true,
    );
  }

  Future<void> _handleMessage(_ConnectedPeer peer, String raw) async {
    SyncEnvelope env;
    try {
      env = SyncProtocol.decode(raw);
    } catch (_) {
      return;
    }

    switch (env.type) {
      case SyncMessageTypes.hello:
        await _handleHello(peer, env.payload);
      case SyncMessageTypes.heartbeat:
        _sendEnvelope(peer, SyncProtocol.buildHeartbeatAck());
      case SyncMessageTypes.opPropose:
        if (!peer.authenticated) {
          _sendEnvelope(
            peer,
            SyncProtocol.buildOpReject(
              opId: '',
              reason: SyncError.invalidToken,
              message: 'Önce HELLO ile oturum doğrulanmalı.',
            ),
          );
          return;
        }
        await _handleOpPropose(peer, env.payload);
      case SyncMessageTypes.pingMarker:
        if (!peer.authenticated) return;
        try {
          final marker = PingMarker.fromJson(env.payload);
          onPingReceived?.call(marker);
          _broadcastRaw(SyncProtocol.encode(SyncProtocol.buildPingMarker(marker)));
        } catch (_) {}
      default:
        break;
    }
  }

  Future<void> _handleHello(
    _ConnectedPeer peer,
    Map<String, dynamic> payload,
  ) async {
    final proto = (payload['protocolVersion'] as num?)?.toInt() ?? 0;
    if (!SyncProtocol.validateVersion(proto)) {
      _sendEnvelope(
        peer,
        SyncProtocol.buildOpReject(
          opId: '',
          reason: SyncError.protocolMismatch,
          message: 'Uyumsuz protokol sürümü.',
        ),
      );
      await peer.channel.sink.close();
      return;
    }

    final token = payload['roomToken'] as String? ?? '';
    if (token != _config?.roomToken) {
      _sendEnvelope(
        peer,
        SyncProtocol.buildOpReject(
          opId: '',
          reason: SyncError.invalidToken,
          message: 'Oda kodu geçersiz.',
        ),
      );
      await peer.channel.sink.close();
      return;
    }

    final deviceId = payload['deviceId'] as String? ?? peer.tempId;
    final displayName = payload['displayName'] as String? ?? 'Oyuncu';
    final lastSeq = (payload['lastSeq'] as num?)?.toInt() ?? 0;

    // Aynı cihaz yeniden bağlandıysa eski soketi kapat.
    final staleIds = _peersByTempId.values
        .where((p) => p.tempId != peer.tempId && p.deviceId == deviceId)
        .map((p) => p.tempId)
        .toList();
    for (final staleId in staleIds) {
      final stale = _peersByTempId.remove(staleId);
      unawaited(stale?.channel.sink.close());
    }

    peer.deviceId = deviceId;
    peer.authenticated = true;
    peer.info = PeerInfo(
      peerId: deviceId,
      displayName: displayName,
      connectedAt: DateTime.now().millisecondsSinceEpoch,
      lastSeq: lastSeq,
    );

    final state = getWorldState();
    final snapshot = PrivacyFirewall.buildPlayerVisibleSnapshot(state)
        .map((p) => p.toJson())
        .toList(growable: false);

    // Daima güvenli playerVisibleSnapshot ile WELCOME_FULL_SYNC gönderilir.
    // Snapshot zaten güncel hostSeq durumunu eksiksiz içerdiğinden eski
    // OP_COMMIT kayıtları tekrar gönderilmez (0 duplicate replay).
    _sendEnvelope(
      peer,
      SyncProtocol.buildWelcomeFullSync(
        hostSeq: _seq,
        editPolicy: _editPolicy,
        peers: connectedPeers,
        playerVisibleSnapshot: snapshot,
        partyToken: state.partyToken,
        roomId: _config?.roomId,
      ),
    );

    _notifyPeersChanged();
  }

  Future<void> _handleOpPropose(
    _ConnectedPeer peer,
    Map<String, dynamic> payload,
  ) async {
    final rawOp = payload['op'];
    if (rawOp is! Map) return;

    MapOp proposed;
    try {
      proposed = MapOp.fromJson(Map<String, dynamic>.from(rawOp));
    } catch (_) {
      return;
    }

    // 1) Politika kontrolü
    if (_editPolicy != EditPolicy.collaborative) {
      _sendEnvelope(
        peer,
        SyncProtocol.buildOpReject(
          opId: proposed.opId,
          reason: SyncError.editLockedByHost,
          message: 'Bu odada yalnızca GM düzenleme yapabilir.',
        ),
      );
      return;
    }

    // 2) Yetki ve gizlilik kontrolü: istemci gmOnly veya batchReveal gönderemez
    if (proposed.visibility == VisibilityScope.gmOnly ||
        proposed.type == MapOpType.batchReveal) {
      _sendEnvelope(
        peer,
        SyncProtocol.buildOpReject(
          opId: proposed.opId,
          reason: SyncError.permissionDenied,
          message: 'Bu işlem için yetkiniz yok.',
        ),
      );
      return;
    }

    final state = getWorldState();
    if (state.appliedOpIds.contains(proposed.opId)) {
      return; // Idempotent
    }

    // 3) Hedef POI gmOnly ise istemci ona dokunamaz!
    if (proposed.type != MapOpType.addPoi &&
        proposed.type != MapOpType.movePartyToken) {
      final target = state.poisById[proposed.targetId];
      if (target == null || target.visibility == VisibilityScope.gmOnly) {
        _sendEnvelope(
          peer,
          SyncProtocol.buildOpReject(
            opId: proposed.opId,
            reason: SyncError.permissionDenied,
            message: 'Hedef nokta bulunamadı veya gizli.',
          ),
        );
        return;
      }
    }

    // 4) İstemci `updatePoi` / `addPoi` verisindeki GM korumalı alanları temizle
    MapOp authoritative;
    switch (proposed.type) {
      case MapOpType.updatePoi:
        final cleanPatch = proposed.patch != null
            ? PrivacyFirewall.stripClientProtectedFields(proposed.patch!)
            : <String, dynamic>{};
        authoritative = proposed.copyWith(
          actorId: peer.deviceId ?? proposed.actorId,
          visibility: VisibilityScope.player,
          patch: cleanPatch,
          before: proposed.before != null
              ? PrivacyFirewall.stripClientProtectedFields(proposed.before!)
              : null,
          after: null,
        );
      case MapOpType.addPoi:
        if (proposed.after == null) {
          _sendEnvelope(
            peer,
            SyncProtocol.buildOpReject(
              opId: proposed.opId,
              reason: SyncError.invalidOp,
            ),
          );
          return;
        }
        final cleanAfter =
            PrivacyFirewall.stripClientProtectedFields(proposed.after!);
        cleanAfter['visibility'] = VisibilityScope.player.name;
        cleanAfter['isCustom'] = true;
        final x = (cleanAfter['x'] as num?)?.toDouble() ?? 0;
        final y = (cleanAfter['y'] as num?)?.toDouble() ?? 0;
        cleanAfter['cell'] ??= CoordConverter.pixelToCell(x, y);
        authoritative = proposed.copyWith(
          actorId: peer.deviceId ?? proposed.actorId,
          visibility: VisibilityScope.player,
          after: cleanAfter,
          before: null,
        );
      default:
        authoritative = proposed.copyWith(
          actorId: peer.deviceId ?? proposed.actorId,
          visibility: VisibilityScope.player,
        );
    }

    final seq = ++_seq;
    authoritative = authoritative.copyWith(seq: seq);

    await onApplyHostOp(authoritative, preserveGmFields: true);

    final sanitized = PrivacyFirewall.sanitizeOpForPlayer(authoritative);
    if (sanitized != null) {
      _broadcastRaw(
        SyncProtocol.encode(SyncProtocol.buildOpCommit(seq: seq, op: sanitized)),
      );
    }

    if (peer.info != null) {
      peer.info = peer.info!.copyWith(lastSeq: seq);
    }
  }

  /// Host (GM) kendi cihazında bir işlem yaptığında monoton `seq` atar ve
  /// `PrivacyFirewall` kurallarına göre bağlı istemcilere yayınlar.
  Future<int> commitHostOp(MapOp op) async {
    final prevState = getWorldState();
    final prevPoi = prevState.poisById[op.targetId];
    final seq = ++_seq;
    final sequenced = op.copyWith(seq: seq);

    await onApplyHostOp(sequenced, preserveGmFields: false);

    final nextState = getWorldState();
    final nextPoi = nextState.poisById[op.targetId];

    // Özel gmOnly <-> player geçişleri
    if (op.type == MapOpType.updatePoi && prevPoi != null && nextPoi != null) {
      if (prevPoi.visibility == VisibilityScope.gmOnly &&
          nextPoi.visibility == VisibilityScope.player) {
        final clean = PrivacyFirewall.sanitizePoiForPlayer(nextPoi);
        if (clean != null) {
          _broadcastRaw(
            SyncProtocol.encode(
              SyncProtocol.buildUpsertPoi(
                seq: seq,
                sanitizedPoi: clean.toJson(),
              ),
            ),
          );
        }
        return seq;
      }
      if (prevPoi.visibility == VisibilityScope.player &&
          nextPoi.visibility == VisibilityScope.gmOnly) {
        _broadcastRaw(
          SyncProtocol.encode(
            SyncProtocol.buildHidePoi(seq: seq, targetId: nextPoi.id),
          ),
        );
        return seq;
      }
    }

    if (op.type == MapOpType.batchReveal) {
      final scopeLabel = op.after?['scopeLabel'] as String? ?? 'Toplu';
      final ids = (op.after?['ids'] as List?)?.map((e) => e.toString()).toList() ??
          const <String>[];
      final revealedPois = <Map<String, dynamic>>[];
      for (final id in ids) {
        final p = nextState.poisById[id];
        if (p != null && !p.isDeleted) {
          final clean = PrivacyFirewall.sanitizePoiForPlayer(p);
          if (clean != null) revealedPois.add(clean.toJson());
        }
      }
      if (revealedPois.isNotEmpty) {
        _broadcastRaw(
          SyncProtocol.encode(
            SyncProtocol.buildBatchUpsertPoi(
              seq: seq,
              scopeLabel: scopeLabel,
              pois: revealedPois,
            ),
          ),
        );
      }
      return seq;
    }

    final sanitized = PrivacyFirewall.sanitizeOpForPlayer(sequenced);
    if (sanitized != null) {
      _broadcastRaw(
        SyncProtocol.encode(SyncProtocol.buildOpCommit(seq: seq, op: sanitized)),
      );
    }
    return seq;
  }

  /// Host üzerinde zaten uygulanmış bir işlemi (ör. `redo()`) yeniden
  /// uygulamadan yeni monoton `seq` numarasıyla bağlı istemcilere yayınlar.
  int broadcastAlreadyCommittedHostOp(MapOp op) {
    final seq = ++_seq;
    final sequenced = op.copyWith(seq: seq);

    if (op.type == MapOpType.batchReveal) {
      final nextState = getWorldState();
      final scopeLabel = op.after?['scopeLabel'] as String? ?? 'Toplu';
      final ids =
          (op.after?['ids'] as List?)?.map((e) => e.toString()).toList() ??
              const <String>[];
      final revealedPois = <Map<String, dynamic>>[];
      for (final id in ids) {
        final p = nextState.poisById[id];
        if (p != null && !p.isDeleted) {
          final clean = PrivacyFirewall.sanitizePoiForPlayer(p);
          if (clean != null) revealedPois.add(clean.toJson());
        }
      }
      if (revealedPois.isNotEmpty) {
        _broadcastRaw(
          SyncProtocol.encode(
            SyncProtocol.buildBatchUpsertPoi(
              seq: seq,
              scopeLabel: scopeLabel,
              pois: revealedPois,
            ),
          ),
        );
      }
      return seq;
    }

    final sanitized = PrivacyFirewall.sanitizeOpForPlayer(sequenced);
    if (sanitized != null) {
      _broadcastRaw(
        SyncProtocol.encode(SyncProtocol.buildOpCommit(seq: seq, op: sanitized)),
      );
    }
    return seq;
  }

  /// Gizli bir pini oyunculara açarken sanitized tam snapshot yollar (`UPSERT_POI`).
  int broadcastUpsertPoi(PoiModel poi) {
    final clean = PrivacyFirewall.sanitizePoiForPlayer(poi);
    if (clean == null) return _seq;
    final seq = ++_seq;
    _broadcastRaw(
      SyncProtocol.encode(
        SyncProtocol.buildUpsertPoi(seq: seq, sanitizedPoi: clean.toJson()),
      ),
    );
    return seq;
  }

  /// Tüm paftayı veya birden fazla pini tek atomik paket olarak açar (`BATCH_UPSERT_POI`).
  int broadcastBatchUpsertPoi(String scopeLabel, List<PoiModel> pois) {
    final sanitized = <Map<String, dynamic>>[];
    for (final poi in pois) {
      final clean = PrivacyFirewall.sanitizePoiForPlayer(poi);
      if (clean != null) sanitized.add(clean.toJson());
    }
    final seq = ++_seq;
    _broadcastRaw(
      SyncProtocol.encode(
        SyncProtocol.buildBatchUpsertPoi(
          seq: seq,
          scopeLabel: scopeLabel,
          pois: sanitized,
        ),
      ),
    );
    return seq;
  }

  /// Ortak bir pini oyunculardan gizler (`HIDE_POI`).
  int broadcastHidePoi(String targetId) {
    final seq = ++_seq;
    _broadcastRaw(
      SyncProtocol.encode(
        SyncProtocol.buildHidePoi(seq: seq, targetId: targetId),
      ),
    );
    return seq;
  }

  /// Host'un geri aldığı işlemi bağlı istemcilere yayınlar (`OP_UNDO_SYNC`).
  int broadcastUndo(String targetOpId, MapOp inverseOp) {
    final sanitized = PrivacyFirewall.sanitizeOpForPlayer(inverseOp);
    if (sanitized == null) return _seq;
    final seq = ++_seq;
    _broadcastRaw(
      SyncProtocol.encode(
        SyncProtocol.buildOpUndoSync(
          seq: seq,
          targetOpId: targetOpId,
          inverseOp: sanitized,
        ),
      ),
    );
    return seq;
  }

  /// Oda düzenleme politikasını günceller ve tüm istemcilere bildirir.
  void broadcastPolicyUpdate(EditPolicy policy) {
    _editPolicy = policy;
    _broadcastRaw(SyncProtocol.encode(SyncProtocol.buildPolicyUpdate(policy)));
  }

  /// Host ping halkası gönderir.
  void broadcastPing(PingMarker marker) {
    onPingReceived?.call(marker);
    _broadcastRaw(SyncProtocol.encode(SyncProtocol.buildPingMarker(marker)));
  }

  /// Belirtilen istemciyi odadan çıkarır.
  Future<void> kickPeer(String deviceId) async {
    final target = _peersByTempId.values
        .where((p) => p.deviceId == deviceId)
        .toList();
    for (final peer in target) {
      _peersByTempId.remove(peer.tempId);
      await peer.channel.sink.close();
    }
    _notifyPeersChanged();
  }

  void _removePeer(String tempId) {
    final removed = _peersByTempId.remove(tempId);
    if (removed != null && removed.authenticated) {
      _notifyPeersChanged();
    }
  }

  void _notifyPeersChanged() {
    final peers = connectedPeers;
    onPeersChanged?.call(peers);
    _broadcastRaw(SyncProtocol.encode(SyncProtocol.buildPeerListUpdate(peers)));
    unawaited(ForegroundServiceBridge.update(peerCount: peers.length));
  }

  void _sendEnvelope(_ConnectedPeer peer, SyncEnvelope envelope) {
    try {
      peer.channel.sink.add(SyncProtocol.encode(envelope));
    } catch (_) {}
  }

  void _broadcastRaw(String raw) {
    for (final peer in _peersByTempId.values) {
      if (!peer.authenticated) continue;
      try {
        peer.channel.sink.add(raw);
      } catch (_) {}
    }
  }

  /// Sunucuyu, mDNS duyurusunu ve foreground servisi temiz kapatır.
  Future<void> stop() async {
    final peers = List<_ConnectedPeer>.from(_peersByTempId.values);
    _peersByTempId.clear();
    for (final peer in peers) {
      try {
        await peer.channel.sink.close();
      } catch (_) {}
    }
    await mdnsService?.stopBroadcast();
    await ForegroundServiceBridge.stop();
    final server = _server;
    _server = null;
    if (server != null) {
      await server.close(force: true);
    }
  }
}
