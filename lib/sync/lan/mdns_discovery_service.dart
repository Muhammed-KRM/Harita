import 'dart:async';

import 'package:bonsoir/bonsoir.dart';
import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/domain/models/sync_models.dart';

/// Ev Wi-Fi ağlarında `_demirbogaz._tcp` mDNS masa duyurusu ve keşfi (`bonsoir` 7.x).
///
/// Not: Mobil Hotspot (AP) modunda Android/iOS multicast'ı genellikle iletmez;
/// bu nedenle QR kod birincil yöntemdir, mDNS yardımcı keşiftir.
class MdnsDiscoveryService {
  BonsoirBroadcast? _broadcast;
  BonsoirDiscovery? _discovery;
  StreamSubscription<BonsoirDiscoveryEvent>? _discoverySub;

  final _roomsController = StreamController<List<DiscoveredRoom>>.broadcast();
  final Map<String, DiscoveredRoom> _rooms = {};

  Stream<List<DiscoveredRoom>> get discoveredRoomsStream =>
      _roomsController.stream;

  List<DiscoveredRoom> get discoveredRooms =>
      List.unmodifiable(_rooms.values.toList(growable: false));

  /// Yerel ağda odayı duyurur.
  Future<void> advertise({
    required int port,
    required String roomName,
    String? roomId,
    String? hostIp,
  }) async {
    await stopBroadcast();
    try {
      final service = BonsoirService(
        name: roomName,
        type: MapConstants.mdnsServiceType,
        port: port,
        attributes: {
          'app': 'demirbogaz',
          'roomId': ?roomId,
          'ip': ?hostIp,
          'proto': MapConstants.syncProtocolVersion.toString(),
        },
      );
      final broadcast = BonsoirBroadcast(service: service, printLogs: false);
      await broadcast.initialize();
      await broadcast.start();
      _broadcast = broadcast;
    } catch (_) {
      // Hotspot/desteklenmeyen platformlarda sessizce yoksayılır.
    }
  }

  /// Yerel ağdaki `_demirbogaz._tcp` odalarını dinlemeye başlar.
  Stream<List<DiscoveredRoom>> startDiscovery() {
    unawaited(_startDiscoveryInternal());
    return _roomsController.stream;
  }

  Future<void> _startDiscoveryInternal() async {
    await stopDiscovery();
    _rooms.clear();
    _emit();

    try {
      final discovery = BonsoirDiscovery(
        type: MapConstants.mdnsServiceType,
        printLogs: false,
      );
      await discovery.initialize();
      _discovery = discovery;

      _discoverySub = discovery.eventStream?.listen((event) {
        switch (event) {
          case BonsoirDiscoveryServiceFoundEvent():
            discovery.serviceResolver.resolveService(event.service);
          case BonsoirDiscoveryServiceResolvedEvent():
          case BonsoirDiscoveryServiceUpdatedEvent():
            final svc = event.service;
            if (svc == null) return;
            final ip = _pickServiceHost(svc);
            if (ip == null || ip.isEmpty) return;
            final room = DiscoveredRoom(
              name: svc.name,
              host: ip,
              port: svc.port,
              roomId: svc.attributes['roomId'],
            );
            _rooms[svc.name] = room;
            _emit();
          case BonsoirDiscoveryServiceLostEvent():
            _rooms.remove(event.service.name);
            _emit();
          default:
            break;
        }
      });

      await discovery.start();
    } catch (_) {
      // Platform desteklemiyorsa boş liste akışı korunur.
    }
  }

  String? _pickServiceHost(BonsoirService svc) {
    final attrIp = svc.attributes['ip'];
    if (attrIp != null && attrIp.isNotEmpty) return attrIp;
    for (final addr in svc.hostAddresses) {
      if (addr.contains('.') && !addr.startsWith('127.')) {
        return addr;
      }
    }
    return svc.hostAddress ?? svc.hostname;
  }

  void _emit() {
    if (!_roomsController.isClosed) {
      _roomsController.add(discoveredRooms);
    }
  }

  Future<void> stopBroadcast() async {
    final b = _broadcast;
    _broadcast = null;
    if (b != null) {
      try {
        await b.stop();
      } catch (_) {}
    }
  }

  Future<void> stopDiscovery() async {
    await _discoverySub?.cancel();
    _discoverySub = null;
    final d = _discovery;
    _discovery = null;
    if (d != null) {
      try {
        await d.stop();
      } catch (_) {}
    }
  }

  Future<void> stop() async {
    await stopBroadcast();
    await stopDiscovery();
  }

  Future<void> dispose() async {
    await stop();
    await _roomsController.close();
  }
}
