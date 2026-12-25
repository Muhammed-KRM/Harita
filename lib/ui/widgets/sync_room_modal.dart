import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:demirbogaz_app/state/sync_providers.dart';
import 'package:demirbogaz_app/sync/lan/local_ip_selector.dart';
import 'package:demirbogaz_app/sync/platform/platform_check.dart';
import 'package:demirbogaz_app/ui/widgets/qr_scanner_stub.dart'
    if (dart.library.io) 'package:demirbogaz_app/ui/widgets/qr_scanner_android.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Sunucusuz Yerel Wi-Fi / Mobil Hotspot ortak harita oturumu modalı.
///
/// - `Oda Kur (Host)`: IP seçimi, `EditPolicy` anahtarı, büyük QR kod, oda
///   kodu ve bağlı cihaz yönetimi.
/// - `Odaya Katıl (Client)`: mDNS ile bulunan yerel odalar, yalnızca Android'de
///   görünen `QR Tara` butonu ve manuel `IP:Port` + token girişi.
class SyncRoomModal extends ConsumerStatefulWidget {
  const SyncRoomModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const SyncRoomModal(),
    );
  }

  @override
  ConsumerState<SyncRoomModal> createState() => _SyncRoomModalState();
}

class _SyncRoomModalState extends ConsumerState<SyncRoomModal>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _hostPortCtrl =
      TextEditingController(text: '${MapConstants.defaultWsPort}');
  final TextEditingController _joinAddressCtrl = TextEditingController();
  final TextEditingController _joinTokenCtrl = TextEditingController();

  EditPolicy _selectedPolicy = EditPolicy.gmOnly;
  List<CandidateIp> _previewIps = const [];
  bool _busy = false;
  String? _statusMessage;

  bool get _isAndroid => !kIsWeb && isAndroidPlatform;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadCandidateIps();
  }

  Future<void> _loadCandidateIps() async {
    final ips = await LocalIpSelector.listCandidateIps();
    if (mounted) {
      setState(() => _previewIps = ips);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _hostPortCtrl.dispose();
    _joinAddressCtrl.dispose();
    _joinTokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _startHosting() async {
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      final port =
          int.tryParse(_hostPortCtrl.text.trim()) ?? MapConstants.defaultWsPort;
      await ref.read(syncManagerProvider).startHosting(
            _selectedPolicy,
            port: port,
          );
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Oda başlatılamadı: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _joinManual() async {
    final rawAddr = _joinAddressCtrl.text.trim();
    final token = _joinTokenCtrl.text.trim();
    if (rawAddr.isEmpty || token.isEmpty) {
      setState(() => _statusMessage = 'IP:Port ve oda kodunu girin.');
      return;
    }
    final wsUrl = rawAddr.startsWith('ws://') ? rawAddr : 'ws://$rawAddr';
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      await ref.read(syncManagerProvider).joinLan(wsUrl, token);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Bağlantı başarısız: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _scanQrAndJoin() async {
    final scanned = await QrScannerSheet.show(context);
    if (scanned == null || !mounted) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      await ref.read(syncManagerProvider).joinFromQr(scanned);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Geçersiz QR veya hata: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(roomSessionProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 16 + bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.84,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.wifi_tethering_rounded),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ortak Oturum (Yerel Wi-Fi / Hotspot)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                if (session.isActive)
                  TextButton(
                    onPressed: () =>
                        ref.read(syncManagerProvider).leaveSession(),
                    child: const Text('Ayrıl'),
                  ),
              ],
            ),
            if (_statusMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12.5,
                  ),
                ),
              ),
            if (session.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  session.errorMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Oda Kur (Host)'),
                Tab(text: 'Odaya Katıl'),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildHostTab(context, session),
                  _buildClientTab(context, session),
                ],
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Yakın P2P ilerideki sürümde',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHostTab(BuildContext context, dynamic session) {
    final isHosting = session.isHost && session.isActive;
    final candidates = (session.candidateIps as List<String>).isNotEmpty
        ? session.candidateIps as List<String>
        : _previewIps.map((e) => e.address).toList();
    final roleMode = ref.watch(roleModeProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Oyuncular da Düzenlesin'),
            subtitle: Text(
              (isHosting ? session.editPolicy : _selectedPolicy) ==
                      EditPolicy.collaborative
                  ? 'Açık: Bağlı oyuncular pin ekleyebilir/taşıyabilir.'
                  : 'Sadece GM: Oyuncular salt okunur izler.',
            ),
            value: (isHosting ? session.editPolicy : _selectedPolicy) ==
                EditPolicy.collaborative,
            onChanged: (collab) {
              final next =
                  collab ? EditPolicy.collaborative : EditPolicy.gmOnly;
              setState(() => _selectedPolicy = next);
              if (isHosting) {
                ref.read(syncManagerProvider).updatePolicy(next);
              }
            },
          ),
          if (!isHosting) ...[
            if (roleMode != RoleMode.gm)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'İpucu: Gizli GM verilerini koruyarak oda kurmak için '
                  'Ayarlar’dan GM Modu’nu açmanız önerilir.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                ),
              ),
            if (kIsWeb) ...[
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFE082)),
                ),
                child: const Text(
                  'Web tarayıcıda Host sunucusu desteklenmez. Oda kurmak için '
                  'Android veya Windows sürümünü kullanın.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF795548)),
                ),
              ),
            ],
            TextField(
              controller: _hostPortCtrl,
              keyboardType: TextInputType.number,
              enabled: !kIsWeb,
              decoration: const InputDecoration(
                labelText: 'Port',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: (_busy || kIsWeb) ? null : _startHosting,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Yerel Wi-Fi / Hotspot Odası Başlat'),
            ),
          ] else ...[
            if (candidates.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: candidates.contains(session.hostAddress)
                    ? session.hostAddress as String?
                    : candidates.first,
                decoration: const InputDecoration(
                  labelText: 'Yayın IP Adresi',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  for (final ip in candidates)
                    DropdownMenuItem(value: ip, child: Text(ip)),
                ],
                onChanged: (ip) {
                  if (ip != null) {
                    ref.read(syncManagerProvider).selectHostIp(ip);
                  }
                },
              ),
            const SizedBox(height: 12),
            if (session.qrPayload != null)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0x22000000)),
                  ),
                  child: QrImageView(
                    data: session.qrPayload as String,
                    size: 196,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${session.hostAddress ?? '-'}:${session.hostPort}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          'Oda Kodu: ${session.roomToken ?? '-'}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kopyala',
                    icon: const Icon(Icons.copy_rounded, size: 19),
                    onPressed: () {
                      final text = session.qrPayload as String?;
                      if (text != null) {
                        Clipboard.setData(ClipboardData(text: text));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Oda bilgisi kopyalandı.')),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Bağlı Oyuncular (${(session.connectedPeers as List).length})',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 4),
            if ((session.connectedPeers as List).isEmpty)
              const Text(
                'Henüz bağlanan cihaz yok.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              )
            else
              for (final peer in session.connectedPeers)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.smartphone_rounded, size: 18),
                  title: Text(peer.displayName as String),
                  subtitle: Text('Seq #${peer.lastSeq}'),
                  trailing: IconButton(
                    tooltip: 'Odadan çıkar',
                    icon: const Icon(Icons.person_remove_rounded, size: 18),
                    onPressed: () => ref
                        .read(syncManagerProvider)
                        .kickPeer(peer.peerId as String),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Widget _buildClientTab(BuildContext context, dynamic session) {
    final discoveredAsync = ref.watch(discoveredRoomsProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isAndroid) ...[
            FilledButton.icon(
              key: const ValueKey('btn_scan_qr'),
              onPressed: _busy ? null : _scanQrAndJoin,
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: const Text('QR Tara ve Katıl'),
            ),
            const SizedBox(height: 12),
          ],
          const Text(
            'Yerel Ağda Bulunan Odalar',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 4),
          discoveredAsync.when(
            data: (rooms) {
              if (rooms.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'Ağda henüz yayın yapan oda bulunamadı.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                );
              }
              return Column(
                children: [
                  for (final room in rooms)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.router_rounded, size: 18),
                      title: Text(room.name),
                      subtitle: Text('${room.host}:${room.port}'),
                      trailing: TextButton(
                        onPressed: () {
                          _joinAddressCtrl.text = '${room.host}:${room.port}';
                          if (room.roomToken != null) {
                            _joinTokenCtrl.text = room.roomToken!;
                          }
                        },
                        child: const Text('Seç'),
                      ),
                    ),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'Yerel ağ taranıyor...',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const Divider(height: 20),
          const Text(
            'Manuel Bağlantı',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _joinAddressCtrl,
            decoration: const InputDecoration(
              labelText: 'Host IP:Port',
              hintText: 'Örn. 192.168.43.1:8765',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _joinTokenCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Oda Kodu (Token)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _joinManual,
            icon: const Icon(Icons.login_rounded),
            label: const Text('Odaya Katıl'),
          ),
        ],
      ),
    );
  }
}
