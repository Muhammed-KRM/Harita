import 'dart:async';

import 'package:demirbogaz_app/domain/models/sync_models.dart';

/// Web ortamı için mDNS no-op stub'ı (`bonsoir_web` gerektirmez).
class MdnsDiscoveryService {
  final _roomsController = StreamController<List<DiscoveredRoom>>.broadcast();

  Stream<List<DiscoveredRoom>> get discoveredRoomsStream =>
      _roomsController.stream;

  List<DiscoveredRoom> get discoveredRooms => const [];

  Future<void> advertise({
    required int port,
    required String roomName,
    String? roomId,
    String? hostIp,
  }) async {}

  Stream<List<DiscoveredRoom>> startDiscovery() {
    if (!_roomsController.isClosed) {
      scheduleMicrotask(() {
        if (!_roomsController.isClosed) {
          _roomsController.add(const []);
        }
      });
    }
    return _roomsController.stream;
  }

  Future<void> stopBroadcast() async {}

  Future<void> stopDiscovery() async {}

  Future<void> stop() async {}

  Future<void> dispose() async {
    await _roomsController.close();
  }
}
