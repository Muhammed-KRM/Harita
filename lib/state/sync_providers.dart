import 'dart:async';

import 'package:demirbogaz_app/domain/models/sync_models.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:demirbogaz_app/sync/lan/mdns_discovery_service.dart';
import 'package:demirbogaz_app/sync/sync_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Aktif ortak harita oturum durumu (`Host` / `Client` / `Idle`).
class RoomSessionNotifier extends Notifier<RoomSessionState> {
  @override
  RoomSessionState build() => const RoomSessionState();

  void update(RoomSessionState next) {
    state = next;
  }
}

final roomSessionProvider =
    NotifierProvider<RoomSessionNotifier, RoomSessionState>(
  RoomSessionNotifier.new,
);

/// Bir odaya Oyuncu (Client) olarak bağlıyken Ayarlar'daki GM Modu anahtarı
/// otomatik kilitlenir.
final clientGmLockedProvider = Provider<bool>(
  (ref) => ref.watch(roomSessionProvider.select((s) => s.isClientConnected)),
);

/// Bağlı cihaz listesi.
final connectedPeersProvider = Provider<List<PeerInfo>>(
  (ref) => ref.watch(roomSessionProvider.select((s) => s.connectedPeers)),
);

/// Geçici 4 saniyelik "Buraya Bak!" ping halkaları.
class PingMarkersNotifier extends Notifier<List<PingMarker>> {
  Timer? _pruneTimer;

  @override
  List<PingMarker> build() {
    ref.onDispose(() {
      _pruneTimer?.cancel();
      _pruneTimer = null;
    });
    return const [];
  }

  void addPing(PingMarker marker) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final active = state.where((m) => !m.isExpired(now)).toList();
    active.add(marker);
    state = active;

    _pruneTimer ??= Timer.periodic(const Duration(milliseconds: 500), (_) {
      final t = DateTime.now().millisecondsSinceEpoch;
      final remaining = state.where((m) => !m.isExpired(t)).toList();
      if (remaining.length != state.length) {
        state = remaining;
      }
      if (remaining.isEmpty) {
        _pruneTimer?.cancel();
        _pruneTimer = null;
      }
    });
  }

  void clear() {
    _pruneTimer?.cancel();
    _pruneTimer = null;
    state = const [];
  }
}

final pingMarkersProvider =
    NotifierProvider<PingMarkersNotifier, List<PingMarker>>(
  PingMarkersNotifier.new,
);

/// Son alınan `OP_REJECT` uyarısı (UI snackbar/banner için).
class LastSyncErrorNotifier extends Notifier<SyncError?> {
  @override
  SyncError? build() => null;

  void setError(String code, String? message) {
    state = SyncError(code: code, message: message ?? code);
  }

  void clear() {
    state = null;
  }
}

final lastSyncErrorProvider =
    NotifierProvider<LastSyncErrorNotifier, SyncError?>(
  LastSyncErrorNotifier.new,
);

/// Ev Wi-Fi ağlarında mDNS keşfi servisi (`_demirbogaz._tcp`).
final mdnsDiscoveryServiceProvider = Provider<MdnsDiscoveryService>((ref) {
  final svc = MdnsDiscoveryService();
  ref.onDispose(() => unawaited(svc.dispose()));
  return svc;
});

/// Keşfedilen yerel ağ odaları listesi.
final discoveredRoomsProvider = StreamProvider<List<DiscoveredRoom>>((ref) {
  final mdns = ref.watch(mdnsDiscoveryServiceProvider);
  return mdns.startDiscovery();
});

/// Ana Host/Client senkronizasyon yöneticisi.
final syncManagerProvider = Provider<SyncManager>((ref) {
  final undoRedo = ref.read(undoRedoControllerProvider);
  final storage = ref.read(localStorageServiceProvider);
  final actorId = ref.read(actorIdProvider);
  final displayName =
      ref.read(appSettingsProvider.select((s) => s.deviceDisplayName));
  final mdns = ref.read(mdnsDiscoveryServiceProvider);

  var disposed = false;

  final manager = SyncManager(
    undoRedo: undoRedo,
    storageService: storage,
    deviceId: actorId,
    displayName: displayName,
    mdnsService: mdns,
    onSessionChanged: (next) {
      if (disposed || !ref.mounted) return;
      ref.read(roomSessionProvider.notifier).update(next);
      // Client oturumunda kalıcılığı `room_<roomId>` dosyasına yönlendir.
      if (next.isClientConnected && next.roomId != null) {
        ref.read(activeClientRoomIdProvider.notifier).setRoomId(next.roomId);
        // Bir odaya Client olarak bağlanınca GM Modu derhal Player'a çekilir.
        ref.read(roleModeProvider.notifier).switchToPlayer();
      } else {
        ref.read(activeClientRoomIdProvider.notifier).setRoomId(null);
        if (next.isClientConnected) {
          ref.read(roleModeProvider.notifier).switchToPlayer();
        }
      }
    },
    onRestoreLocalCampaign: () async {
      if (disposed || !ref.mounted) return;
      final baseData = ref.read(baseMapDataProvider).asData?.value;
      if (baseData == null) return;
      final campaignId = ref.read(activeCampaignIdProvider);
      final repo = ref.read(mapRepositoryProvider);
      final hydrated = await repo.hydrateFromBase(
        baseData,
        campaignId: campaignId,
      );
      if (disposed || !ref.mounted) return;
      undoRedo.replaceCommittedState(hydrated, clearStacks: true);
    },
    onPingReceived: (marker) {
      if (disposed || !ref.mounted) return;
      ref.read(pingMarkersProvider.notifier).addPing(marker);
    },
    onOpRejected: (reason, message) {
      if (disposed || !ref.mounted) return;
      ref.read(lastSyncErrorProvider.notifier).setError(reason, message);
    },
  );

  ref.onDispose(() {
    disposed = true;
    unawaited(manager.dispose());
  });
  return manager;
});
