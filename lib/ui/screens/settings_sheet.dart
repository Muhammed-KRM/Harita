import 'dart:convert';

import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/core/utils/id_generator.dart';
import 'package:demirbogaz_app/data/local_storage_service.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:demirbogaz_app/state/sync_providers.dart';
import 'package:demirbogaz_app/ui/screens/backup_export_helper_web.dart'
    if (dart.library.io) 'package:demirbogaz_app/ui/screens/backup_export_helper_io.dart';
import 'package:demirbogaz_app/ui/widgets/gm_password_dialog.dart';
import 'package:demirbogaz_app/ui/widgets/pdf_export_modal.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Tek sade Ayarlar alt paneli:
/// - Düzenleme Kilidi (şifresiz basit anahtar)
/// - GM / Oyuncu Modu (`Zombi` / özel şifreli `GmPasswordDialog`, Client iken kilitli)
/// - Bu cihazda GM oturumunu hatırla + Özel GM şifresi
/// - Harita teması (Renkli / S-B) ve katman anahtarları
/// - GM toplu açığa çıkarma (`Bu Paftadaki Mikro-Mekanları Oyunculara Aç` vb.)
/// - Kampanya yönetimi, JSON Dışa/İçe Aktar ve çift onaylı Sıfırlama
class SettingsSheet extends ConsumerStatefulWidget {
  final String currentCenterCell;

  const SettingsSheet({
    super.key,
    required this.currentCenterCell,
  });

  static Future<void> show(
    BuildContext context, {
    required String currentCenterCell,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SettingsSheet(currentCenterCell: currentCenterCell),
    );
  }

  @override
  ConsumerState<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends ConsumerState<SettingsSheet> {
  List<String> _campaigns = const ['default'];

  @override
  void initState() {
    super.initState();
    _refreshCampaigns();
  }

  Future<void> _refreshCampaigns() async {
    try {
      final list = await ref.read(localStorageServiceProvider).listCampaignIds();
      if (mounted) setState(() => _campaigns = list);
    } catch (_) {}
  }

  Future<void> _toggleGmMode(bool wantGm) async {
    if (!wantGm) {
      ref.read(roleModeProvider.notifier).switchToPlayer();
      return;
    }
    final settings = ref.read(appSettingsProvider);
    final ok = await GmPasswordDialog.show(context, settings: settings);
    if (ok && mounted) {
      ref.read(roleModeProvider.notifier).setRole(RoleMode.gm);
    }
  }

  Future<void> _promptCustomGmPassword() async {
    final ctrl = TextEditingController();
    final newPass = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Özel GM Şifresi Belirle'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Yeni Şifre',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (newPass != null && newPass.isNotEmpty) {
      await ref.read(appSettingsProvider.notifier).setCustomGmPassword(newPass);
      _showSnack('Özel GM şifresi güncellendi.');
    }
  }

  Future<void> _bulkRevealCell(String cell) async {
    final world = ref.read(worldStateProvider);
    final targets = world.activePois
        .where(
          (p) =>
              p.cell == cell &&
              p.tier == PoiTier.micro &&
              p.visibility == VisibilityScope.gmOnly,
        )
        .toList(growable: false);
    if (targets.isEmpty) {
      _showSnack('$cell paftasında gizli mikro-mekan kalmadı.');
      return;
    }

    final actorId = ref.read(actorIdProvider);
    final op = MapOp(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      type: MapOpType.batchReveal,
      targetId: 'cell_$cell',
      visibility: VisibilityScope.player,
      before: {
        'scopeLabel': cell,
        'visibility': VisibilityScope.gmOnly.name,
        'previousVisibilities': {
          for (final t in targets) t.id: t.visibility.name,
        },
      },
      after: {
        'scopeLabel': cell,
        'visibility': VisibilityScope.player.name,
        'ids': [for (final t in targets) t.id],
      },
    );
    await ref.read(syncManagerProvider).proposeLocalOp(op);
    _showSnack('$cell paftasındaki ${targets.length} mikro-mekan açıldı.');
  }

  Future<void> _bulkRevealAllMicro() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tüm Mikro-Mekanları Aç'),
        content: const Text(
          'Haritadaki tüm gizli mikro-mekanlar oyuncu modunda ve bağlı '
          'cihazlarda görünür hale getirilecek. Devam edilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hepsini Aç'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final world = ref.read(worldStateProvider);
    final targets = world.activePois
        .where(
          (p) =>
              p.tier == PoiTier.micro &&
              p.visibility == VisibilityScope.gmOnly,
        )
        .toList(growable: false);
    if (targets.isEmpty) {
      _showSnack('Açılacak gizli mikro-mekan yok.');
      return;
    }

    final actorId = ref.read(actorIdProvider);
    final op = MapOp(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      type: MapOpType.batchReveal,
      targetId: 'all_micro',
      visibility: VisibilityScope.player,
      before: {
        'scopeLabel': 'all_micro',
        'visibility': VisibilityScope.gmOnly.name,
        'previousVisibilities': {
          for (final t in targets) t.id: t.visibility.name,
        },
      },
      after: {
        'scopeLabel': 'all_micro',
        'visibility': VisibilityScope.player.name,
        'ids': [for (final t in targets) t.id],
      },
    );
    await ref.read(syncManagerProvider).proposeLocalOp(op);
    _showSnack('${targets.length} mikro-mekan oyuncu moduna açıldı.');
  }

  Future<void> _switchCampaign(String campaignId) async {
    final baseData = await ref.read(baseMapDataProvider.future);
    final hydrated = await ref
        .read(mapRepositoryProvider)
        .hydrateFromBase(baseData, campaignId: campaignId);
    await ref.read(appSettingsProvider.notifier).setActiveCampaignId(campaignId);
    ref
        .read(undoRedoControllerProvider)
        .replaceCommittedState(hydrated, clearStacks: true);
    _showSnack('Kampanya değiştirildi: $campaignId');
  }

  Future<void> _createCampaign() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yeni Kampanya'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Kampanya Adı',
            hintText: 'Örn. kuzey_seferi',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Oluştur'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty) return;
    final id = CoordConverter.normalizeTr(name).replaceAll(' ', '_');
    await _switchCampaign(id);
    await _refreshCampaigns();
  }

  Future<void> _exportJson() async {
    try {
      final campaignId = ref.read(activeCampaignIdProvider);
      final world = ref.read(worldStateProvider);
      final json = await ref.read(localStorageServiceProvider).exportBackupJson(
            LocalStorageService.campaignScope(campaignId),
            currentWorldState: world,
          );
      await shareBackupJson(campaignId, json);
    } catch (e) {
      _showSnack('Dışa aktarma hatası: $e');
    }
  }

  Future<void> _importJson() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        dialogTitle: 'Demirboğaz Yedek JSON Seç',
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final rawJson = utf8.decode(bytes);
      final campaignId = ref.read(activeCampaignIdProvider);
      await ref.read(localStorageServiceProvider).importBackupJson(
            LocalStorageService.campaignScope(campaignId),
            rawJson,
          );
      await _switchCampaign(campaignId);
      _showSnack('Yedek başarıyla içe aktarıldı.');
    } catch (e) {
      _showSnack('İçe aktarma hatası: $e');
    }
  }

  Future<void> _confirmDoubleReset() async {
    final step1 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Haritayı Sıfırla (1/2)'),
        content: const Text(
          'Aktif kampanyadaki tüm özel pinler, taşımalar ve yağma işaretleri '
          'silinecek. Devam edilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Evet, Devam Et'),
          ),
        ],
      ),
    );
    if (step1 != true || !mounted) return;

    final step2 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Son Onay (2/2)'),
        content: const Text(
          'Bu işlem geri alınamaz. Kampanya fabrika ayarlarına dönecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('İptal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Kalıcı Olarak Sıfırla'),
          ),
        ],
      ),
    );
    if (step2 != true || !mounted) return;

    final baseData = await ref.read(baseMapDataProvider.future);
    final campaignId = ref.read(activeCampaignIdProvider);
    final fresh = await ref
        .read(mapRepositoryProvider)
        .resetToFactory(baseData, campaignId: campaignId);
    ref
        .read(undoRedoControllerProvider)
        .replaceCommittedState(fresh, clearStacks: true);
    _showSnack('Kampanya fabrika veritabanına sıfırlandı.');
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final filter = ref.watch(filterStateProvider);
    final roleMode = ref.watch(roleModeProvider);
    final clientGmLocked = ref.watch(clientGmLockedProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);

    final isGm = roleMode == RoleMode.gm;
    final cell = widget.currentCenterCell;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            'Ayarlar',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),

          // --- Düzenleme & Rol ---
          const _SectionTitle('Düzenleme ve Rol'),
          SwitchListTile(
            key: const ValueKey('switch_edit_lock'),
            contentPadding: EdgeInsets.zero,
            secondary: Icon(
              settings.editLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
            ),
            title: const Text('Düzenleme Kilidi'),
            subtitle: Text(
              settings.editLocked
                  ? 'Açık: Haritaya yanlışlıkla pin eklenmez / silinmez.'
                  : 'Kapalı: Pin ekleme, taşıma ve silme etkin.',
            ),
            value: settings.editLocked,
            onChanged: (locked) => settingsNotifier.setEditLocked(locked),
          ),
          SwitchListTile(
            key: const ValueKey('switch_gm_mode'),
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.shield_rounded),
            title: const Text('GM Modu'),
            subtitle: Text(
              clientGmLocked
                  ? 'Ortak odaya oyuncu olarak bağlıyken kilitlidir.'
                  : (isGm ? 'Gizli GM katmanları açık.' : 'Oyuncu görünümü aktif.'),
            ),
            value: isGm,
            onChanged: clientGmLocked ? null : _toggleGmMode,
          ),
          if (isGm) ...[
            SwitchListTile(
              key: const ValueKey('switch_remember_gm'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Bu cihazda GM oturumunu hatırla'),
              subtitle: const Text(
                'Kapalıysa uygulama her açılışta Oyuncu Modu’nda başlar.',
              ),
              value: settings.rememberGmSession,
              onChanged: (v) => settingsNotifier.setRememberGmSession(v),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _promptCustomGmPassword,
                  icon: const Icon(Icons.password_rounded, size: 17),
                  label: const Text('Özel GM Şifresi'),
                ),
                if (settings.customGmPasswordHash != null)
                  TextButton(
                    onPressed: () async {
                      await settingsNotifier.resetGmPasswordToDefault();
                      _showSnack('GM şifresi varsayılana döndürüldü.');
                    },
                    child: const Text('Varsayılana Dön'),
                  ),
              ],
            ),
          ],

          const Divider(height: 24),

          // --- Görünüm & Katmanlar ---
          const _SectionTitle('Görünüm ve Katmanlar'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.contrast_rounded),
            title: const Text('Kartografik Siyah-Beyaz Mod'),
            value: settings.theme == MapTheme.bw,
            onChanged: (bw) =>
                settingsNotifier.setTheme(bw ? MapTheme.bw : MapTheme.color),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Metro Hatları (M1–M5)'),
            value: filter.showMetro,
            onChanged: (v) => settingsNotifier.setShowMetro(v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('5×5 Baskı Izgarası (A1–E5)'),
            value: filter.showGrid5x5,
            onChanged: (v) => settingsNotifier.setShowGrid5x5(v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Çete Etki Halkaları (GM)'),
            value: filter.showFactionHalos,
            onChanged: (v) => settingsNotifier.setShowFactionHalos(v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ekip / Parti Piyonu'),
            value: filter.showPartyToken,
            onChanged: (v) => settingsNotifier.setShowPartyToken(v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yağmalanmışları Gizle'),
            value: filter.hideLooted,
            onChanged: (v) =>
                ref.read(filterStateProvider.notifier).setHideLooted(v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Kilitliyken Yağma İşaretine İzin Ver'),
            value: settings.allowLootToggleWhileLocked,
            onChanged: (v) => settingsNotifier.setAllowLootToggleWhileLocked(v),
          ),

          if (isGm) ...[
            const Divider(height: 24),
            const _SectionTitle('GM Toplu Görünürlük'),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: () => _bulkRevealCell(cell),
              icon: const Icon(Icons.visibility_rounded, size: 18),
              label: Text('Bu Paftadaki ($cell) Mikro-Mekanları Oyunculara Aç'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _bulkRevealAllMicro,
              icon: const Icon(Icons.public_rounded, size: 18),
              label: const Text('Mikro-Mekanları Oyuncu Modunda da Göster'),
            ),
          ],

          const Divider(height: 24),

          // --- Kampanya & Yedekleme ---
          const _SectionTitle('Kampanya ve Yedekleme'),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _campaigns.contains(settings.activeCampaignId)
                      ? settings.activeCampaignId
                      : MapConstants.defaultCampaignId,
                  decoration: const InputDecoration(
                    labelText: 'Aktif Kampanya',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final c in _campaigns)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (val) {
                    if (val != null) _switchCampaign(val);
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Yeni kampanya oluştur',
                onPressed: _createCampaign,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF7F1D1D),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              PdfExportModal.show(context);
            },
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
            label: const Text('Haritayı PDF Olarak Çıkar (Tam / 5×5)'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _exportJson,
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: const Text('JSON Dışa Aktar'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _importJson,
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('JSON İçe Aktar'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFC62828),
            ),
            onPressed: _confirmDoubleReset,
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: const Text('Kampanyayı Fabrika Ayarına Sıfırla'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: const Color(0xFF475569),
          ),
    );
  }
}
