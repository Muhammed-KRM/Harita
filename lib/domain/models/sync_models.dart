import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';

/// Ortak odaya bağlı bir cihazın bilgisi.
class PeerInfo {
  final String peerId;
  final String displayName;
  final bool isHost;
  final int connectedAt;
  final int lastSeq;

  const PeerInfo({
    required this.peerId,
    required this.displayName,
    this.isHost = false,
    required this.connectedAt,
    this.lastSeq = 0,
  });

  PeerInfo copyWith({
    String? displayName,
    bool? isHost,
    int? lastSeq,
  }) {
    return PeerInfo(
      peerId: peerId,
      displayName: displayName ?? this.displayName,
      isHost: isHost ?? this.isHost,
      connectedAt: connectedAt,
      lastSeq: lastSeq ?? this.lastSeq,
    );
  }

  Map<String, dynamic> toJson() => {
        'peerId': peerId,
        'displayName': displayName,
        'isHost': isHost,
        'connectedAt': connectedAt,
        'lastSeq': lastSeq,
      };

  factory PeerInfo.fromJson(Map<String, dynamic> json) => PeerInfo(
        peerId: json['peerId'] as String,
        displayName: json['displayName'] as String? ?? 'Oyuncu',
        isHost: json['isHost'] as bool? ?? false,
        connectedAt: (json['connectedAt'] as num?)?.toInt() ?? 0,
        lastSeq: (json['lastSeq'] as num?)?.toInt() ?? 0,
      );
}

/// mDNS üzerinde keşfedilen yerel ağ odası.
class DiscoveredRoom {
  final String name;
  final String host;
  final int port;
  final String? roomToken;
  final String? roomId;

  const DiscoveredRoom({
    required this.name,
    required this.host,
    required this.port,
    this.roomToken,
    this.roomId,
  });

  String get wsUrl => 'ws://$host:$port';
}

/// Geçici 4 saniyelik "Buraya Bak!" ping halkası.
class PingMarker {
  final String actorId;
  final String actorName;
  final double x;
  final double y;
  final int colorHex;
  final int ttlMs;
  final int createdAtMs;

  const PingMarker({
    required this.actorId,
    required this.actorName,
    required this.x,
    required this.y,
    required this.colorHex,
    this.ttlMs = MapConstants.defaultPingTtlMs,
    required this.createdAtMs,
  });

  bool isExpired(int nowMs) => nowMs - createdAtMs >= ttlMs;

  Map<String, dynamic> toJson() => {
        'actorId': actorId,
        'actorName': actorName,
        'x': x,
        'y': y,
        'colorHex': '#${colorHex.toRadixString(16).padLeft(8, '0')}',
        'ttlMs': ttlMs,
      };

  factory PingMarker.fromJson(Map<String, dynamic> json) {
    final rawColor = json['colorHex'];
    int parsedColor = 0xFFFF5722;
    if (rawColor is int) {
      parsedColor = rawColor;
    } else if (rawColor is String) {
      final cleaned = rawColor.replaceFirst('#', '');
      final v = int.tryParse(cleaned, radix: 16);
      if (v != null) {
        parsedColor = cleaned.length <= 6 ? (0xFF000000 | v) : v;
      }
    }
    return PingMarker(
      actorId: json['actorId'] as String? ?? '',
      actorName: json['actorName'] as String? ?? 'Oyuncu',
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      colorHex: parsedColor,
      ttlMs: (json['ttlMs'] as num?)?.toInt() ?? MapConstants.defaultPingTtlMs,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }
}

/// Host/Client ortak oturum durumu.
class RoomSessionState {
  final SyncConnectionStatus status;
  final bool isHost;
  final String? roomId;
  final String? roomToken;
  final String? hostAddress;
  final int hostPort;
  final EditPolicy editPolicy;
  final int lastSyncedSeq;
  final List<PeerInfo> connectedPeers;
  final List<String> candidateIps;
  final String? errorMessage;

  const RoomSessionState({
    this.status = SyncConnectionStatus.idle,
    this.isHost = false,
    this.roomId,
    this.roomToken,
    this.hostAddress,
    this.hostPort = MapConstants.defaultWsPort,
    this.editPolicy = EditPolicy.gmOnly,
    this.lastSyncedSeq = 0,
    this.connectedPeers = const [],
    this.candidateIps = const [],
    this.errorMessage,
  });

  bool get isActive =>
      status == SyncConnectionStatus.hosting ||
      status == SyncConnectionStatus.connected ||
      status == SyncConnectionStatus.reconnecting ||
      status == SyncConnectionStatus.connecting;

  /// Bir odaya Oyuncu (Client) olarak bağlıysa GM Modu anahtarı kilitlenir.
  bool get isClientConnected => !isHost && isActive;

  String? get qrPayload {
    if (hostAddress == null || roomToken == null) return null;
    return 'ws://$hostAddress:$hostPort|$roomToken';
  }

  RoomSessionState copyWith({
    SyncConnectionStatus? status,
    bool? isHost,
    Object? roomId = _unset,
    Object? roomToken = _unset,
    Object? hostAddress = _unset,
    int? hostPort,
    EditPolicy? editPolicy,
    int? lastSyncedSeq,
    List<PeerInfo>? connectedPeers,
    List<String>? candidateIps,
    Object? errorMessage = _unset,
  }) {
    return RoomSessionState(
      status: status ?? this.status,
      isHost: isHost ?? this.isHost,
      roomId: roomId == _unset ? this.roomId : roomId as String?,
      roomToken: roomToken == _unset ? this.roomToken : roomToken as String?,
      hostAddress:
          hostAddress == _unset ? this.hostAddress : hostAddress as String?,
      hostPort: hostPort ?? this.hostPort,
      editPolicy: editPolicy ?? this.editPolicy,
      lastSyncedSeq: lastSyncedSeq ?? this.lastSyncedSeq,
      connectedPeers: connectedPeers ?? this.connectedPeers,
      candidateIps: candidateIps ?? this.candidateIps,
      errorMessage:
          errorMessage == _unset ? this.errorMessage : errorMessage as String?,
    );
  }
}

/// Kablo üzerindeki JSON zarfı.
class SyncEnvelope {
  final int protocolVersion;
  final String type;
  final Map<String, dynamic> payload;

  const SyncEnvelope({
    this.protocolVersion = MapConstants.syncProtocolVersion,
    required this.type,
    required this.payload,
  });

  Map<String, dynamic> toJson() => {
        'protocolVersion': protocolVersion,
        'type': type,
        'payload': payload,
      };

  factory SyncEnvelope.fromJson(Map<String, dynamic> json) {
    return SyncEnvelope(
      protocolVersion:
          (json['protocolVersion'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? '',
      payload: json['payload'] is Map
          ? Map<String, dynamic>.from(json['payload'] as Map)
          : const {},
    );
  }
}

/// Protokol red/hata nedenleri.
class SyncError {
  static const String editLockedByHost = 'EDIT_LOCKED_BY_HOST';
  static const String permissionDenied = 'PERMISSION_DENIED';
  static const String invalidOp = 'INVALID_OP';
  static const String conflict = 'CONFLICT';
  static const String invalidToken = 'INVALID_TOKEN';
  static const String protocolMismatch = 'PROTOCOL_MISMATCH';

  final String code;
  final String message;

  const SyncError({required this.code, required this.message});
}

const Object _unset = Object();
