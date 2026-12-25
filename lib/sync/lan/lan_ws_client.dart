import 'dart:async';

import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/sync_models.dart';
import 'package:demirbogaz_app/sync/sync_protocol.dart';
import 'package:demirbogaz_app/sync/sync_transport.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Üstel geri çekilmeli (`1s, 2s, 4s, 8s`) ve kalp atışlı LAN WebSocket istemcisi.
class LanWebSocketClient {
  static const List<int> _backoffSeconds = [1, 2, 4, 8];
  static const Duration _heartbeatInterval = Duration(seconds: 15);

  final _eventsController = StreamController<TransportEvent>.broadcast();
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;

  JoinConfig? _config;
  int _lastSeq = 0;
  int _retryAttempt = 0;
  bool _manualDisconnect = false;

  Stream<TransportEvent> get events => _eventsController.stream;
  bool get isConnected => _channel != null;

  void updateLastSeq(int seq) {
    if (seq > _lastSeq) _lastSeq = seq;
  }

  /// Verilen Host URL'ine bağlanır ve `HELLO` el sıkışmasını gönderir.
  Future<void> connect(JoinConfig config) async {
    _manualDisconnect = false;
    _config = config;
    _lastSeq = config.lastSeq;
    _retryAttempt = 0;
    _reconnectTimer?.cancel();
    await _openSocket(isReconnect: false);
  }

  Future<void> _openSocket({required bool isReconnect}) async {
    final config = _config;
    if (config == null || _manualDisconnect) return;

    _emitStatus(
      isReconnect
          ? SyncConnectionStatus.reconnecting
          : SyncConnectionStatus.connecting,
    );

    await _cleanupSocket();

    try {
      final uri = Uri.parse(config.url);
      final channel = WebSocketChannel.connect(uri);
      await channel.ready;
      if (_manualDisconnect) {
        await channel.sink.close();
        return;
      }

      _channel = channel;
      _retryAttempt = 0;

      _sub = channel.stream.listen(
        (dynamic data) {
          if (data is String) {
            _eventsController.add(TransportMessageEvent(rawMessage: data));
          }
        },
        onDone: _handleUnexpectedClose,
        onError: (_) => _handleUnexpectedClose(),
        cancelOnError: true,
      );

      // El sıkışma: HELLO
      sendRaw(
        SyncProtocol.encode(
          SyncProtocol.buildHello(
            roomToken: config.roomToken,
            deviceId: config.deviceId,
            displayName: config.displayName,
            lastSeq: _lastSeq,
          ),
        ),
      );

      _startHeartbeat();
      _emitStatus(SyncConnectionStatus.connected);
    } catch (e) {
      await _cleanupSocket();
      _emitStatus(
        SyncConnectionStatus.reconnecting,
        errorMessage: 'Bağlantı kurulamadı: $e',
      );
      _scheduleReconnect();
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      sendRaw(SyncProtocol.encode(SyncProtocol.buildHeartbeat()));
    });
  }

  void _handleUnexpectedClose() {
    unawaited(_cleanupSocket());
    if (_manualDisconnect) return;
    _emitStatus(SyncConnectionStatus.reconnecting);
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_manualDisconnect || _config == null) return;
    _reconnectTimer?.cancel();
    final idx = _retryAttempt.clamp(0, _backoffSeconds.length - 1);
    final delay = Duration(seconds: _backoffSeconds[idx]);
    _retryAttempt++;
    _reconnectTimer = Timer(delay, () {
      if (!_manualDisconnect) {
        unawaited(_openSocket(isReconnect: true));
      }
    });
  }

  void sendRaw(String payload) {
    try {
      _channel?.sink.add(payload);
    } catch (_) {}
  }

  void sendEnvelope(SyncEnvelope envelope) {
    sendRaw(SyncProtocol.encode(envelope));
  }

  Future<void> _cleanupSocket() async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    await _sub?.cancel();
    _sub = null;
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      try {
        await ch.sink.close();
      } catch (_) {}
    }
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _cleanupSocket();
    _emitStatus(SyncConnectionStatus.idle);
  }

  void _emitStatus(SyncConnectionStatus status, {String? errorMessage}) {
    if (!_eventsController.isClosed) {
      _eventsController.add(
        TransportStatusEvent(status, errorMessage: errorMessage),
      );
    }
  }

  Future<void> dispose() async {
    await disconnect();
    await _eventsController.close();
  }
}
