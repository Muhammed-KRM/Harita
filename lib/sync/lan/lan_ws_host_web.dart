import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/sync_models.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:demirbogaz_app/sync/lan/local_ip_selector.dart';
import 'package:demirbogaz_app/sync/lan/mdns_discovery_service.dart';
import 'package:demirbogaz_app/sync/sync_transport.dart';

/// Web ortamı için `LanWebSocketHost` stub'ı.
///
/// Tarayıcı güvenlik modeli gereği yerel WebSocket sunucusu açılamaz.
class LanWebSocketHost {
  final WorldState Function() getWorldState;
  final Future<void> Function(MapOp op, {bool preserveGmFields}) onApplyHostOp;
  final void Function(PingMarker marker)? onPingReceived;
  final void Function(List<PeerInfo> peers)? onPeersChanged;
  final MdnsDiscoveryService? mdnsService;

  LanWebSocketHost({
    required this.getWorldState,
    required this.onApplyHostOp,
    this.onPingReceived,
    this.onPeersChanged,
    this.mdnsService,
  });

  bool get isRunning => false;
  int get boundPort => MapConstants.defaultWsPort;
  int get currentSeq => 0;
  EditPolicy get editPolicy => EditPolicy.gmOnly;
  String? get selectedHostIp => null;
  List<CandidateIp> get candidateIps => const [];
  HostConfig? get config => null;
  List<PeerInfo> get connectedPeers => const [];

  Future<({String? hostIp, int port, List<CandidateIp> candidates})> start(
    HostConfig config, {
    String bindAddress = '0.0.0.0',
    bool enableMdns = true,
    bool enableForegroundService = true,
  }) async {
    throw UnsupportedError('Web tarayıcıda Host sunucusu desteklenmez.');
  }

  void selectHostIp(String ip) {}

  Future<int> commitHostOp(MapOp op) async => 0;

  int broadcastAlreadyCommittedHostOp(MapOp op) => 0;

  int broadcastUpsertPoi(PoiModel poi) => 0;

  int broadcastBatchUpsertPoi(String scopeLabel, List<PoiModel> pois) => 0;

  int broadcastHidePoi(String targetId) => 0;

  int broadcastUndo(String targetOpId, MapOp inverseOp) => 0;

  void broadcastPolicyUpdate(EditPolicy policy) {}

  void broadcastPing(PingMarker marker) {
    onPingReceived?.call(marker);
  }

  Future<void> kickPeer(String deviceId) async {}

  Future<void> stop() async {}
}
