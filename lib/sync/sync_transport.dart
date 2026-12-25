import 'package:demirbogaz_app/domain/enums/map_enums.dart';

/// Host başlatma ayarları.
class HostConfig {
  final int port;
  final String roomToken;
  final String roomId;
  final String hostDisplayName;
  final EditPolicy editPolicy;

  const HostConfig({
    this.port = 8765,
    required this.roomToken,
    required this.roomId,
    required this.hostDisplayName,
    required this.editPolicy,
  });
}

/// Client odaya katılma ayarları.
class JoinConfig {
  final String url;
  final String roomToken;
  final String deviceId;
  final String displayName;
  final int lastSeq;

  const JoinConfig({
    required this.url,
    required this.roomToken,
    required this.deviceId,
    required this.displayName,
    this.lastSeq = 0,
  });
}

/// Taşıyıcı katmandan yukarı akıtılan olaylar.
sealed class TransportEvent {
  const TransportEvent();
}

class TransportMessageEvent extends TransportEvent {
  final String? peerId;
  final String rawMessage;

  const TransportMessageEvent({
    this.peerId,
    required this.rawMessage,
  });
}

class TransportPeerConnectedEvent extends TransportEvent {
  final String peerId;

  const TransportPeerConnectedEvent(this.peerId);
}

class TransportPeerDisconnectedEvent extends TransportEvent {
  final String peerId;

  const TransportPeerDisconnectedEvent(this.peerId);
}

class TransportStatusEvent extends TransportEvent {
  final SyncConnectionStatus status;
  final String? errorMessage;

  const TransportStatusEvent(this.status, {this.errorMessage});
}

/// Sunucusuz yerel ağ (v1.0 WebSocket) ve ileride eklenecek Faz 6 P2P
/// taşıyıcıları için ortak soyut arayüz.
abstract class SyncTransport {
  Stream<TransportEvent> get events;

  Future<void> startHost(HostConfig config);

  Future<void> joinRoom(JoinConfig config);

  Future<void> sendToPeer(String peerId, String payload);

  Future<void> broadcast(String payload);

  Future<void> disconnect();
}
