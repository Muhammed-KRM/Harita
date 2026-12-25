import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/export/map_pdf_exporter.dart';
import 'package:demirbogaz_app/export/pdf_save_helper.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Haritanın canlı son durumunu (eklenen/taşınan/düzenlenen/silinen pinler,
/// yağmalanmış `✓` işaretleri, `Ekip` Parti Piyonu, aktif Oyuncu/GM modu ve
/// Renkli/S-B teması) PDF olarak dışa aktaran modal.
class PdfExportModal extends ConsumerStatefulWidget {
  const PdfExportModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const PdfExportModal(),
    );
  }

  @override
  ConsumerState<PdfExportModal> createState() => _PdfExportModalState();
}

class _PdfExportModalState extends ConsumerState<PdfExportModal> {
  PdfExportFormat _format = PdfExportFormat.grid5x5A4;
  bool _includeOverviewCover = false;
  bool _seamlessPosterMode = false;
  bool _includeMicroPois = true;
  bool _exporting = false;
  int _progressDone = 0;
  int _progressTotal = 1;
  String _progressLabel = '';
  String? _statusMessage;
  bool _isError = false;

  Future<void> _startExport() async {
    if (_exporting) return;
    final world = ref.read(worldStateProvider);
    final settings = ref.read(appSettingsProvider);
    final filter = ref.read(filterStateProvider);
    final roleMode = ref.read(roleModeProvider);
    final metroLines = ref.read(metroLinesProvider);
    final metroStations = ref.read(metroStationsProvider);
    final agParks = ref.read(agParksProvider);
    final geoLabels = ref.read(geoLabelsProvider);

    final options = PdfExportOptions(
      format: _format,
      includeOverviewCover:
          _format == PdfExportFormat.grid5x5A4 && _includeOverviewCover,
      seamlessPosterMode:
          _format == PdfExportFormat.grid5x5A4 && _seamlessPosterMode,
      includeMicroPois: _includeMicroPois,
      opChangeCount: world.appliedOpIds.length,
    );

    setState(() {
      _exporting = true;
      _isError = false;
      _statusMessage = null;
      _progressDone = 0;
      _progressTotal = options.totalMapPages;
      _progressLabel = 'Hazırlanıyor...';
    });

    try {
      final bytes = await MapPdfExporter.export(
        worldState: world,
        metroLines: metroLines,
        metroStations: metroStations,
        agParks: agParks,
        geoLabels: geoLabels,
        roleMode: roleMode,
        theme: settings.theme,
        filterState: filter,
        options: options,
        onProgress: (done, total, label) {
          if (!mounted) return;
          setState(() {
            _progressDone = done;
            _progressTotal = total;
            _progressLabel = label;
          });
        },
      );

      final filename = MapPdfExporter.buildFilename(
        format: _format,
        roleMode: roleMode,
        theme: settings.theme,
        includeOverviewCover: options.includeOverviewCover,
      );

      final saveRes = await saveOrDownloadPdf(bytes: bytes, filename: filename);
      if (!mounted) return;
      final sizeMb = (bytes.length / (1024 * 1024)).toStringAsFixed(2);
      setState(() {
        _exporting = false;
        _isError = false;
        _statusMessage = '${saveRes.message} ($sizeMb MB)';
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _exporting = false;
        _isError = true;
        _statusMessage = 'PDF oluşturulamadı: $err';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final roleMode = ref.watch(roleModeProvider);
    final world = ref.watch(worldStateProvider);

    final roleText = roleMode == RoleMode.gm ? 'GM' : 'Oyuncu';
    final themeText = settings.theme == MapTheme.bw ? 'Siyah-Beyaz' : 'Renkli';
    final customCount =
        world.activePois.where((p) => p.isCustom && !p.isDeleted).length;
    final lootedCount = world.activePois.where((p) => p.isLooted).length;
    final opCount = world.appliedOpIds.length;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        0,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: Color(0xFF7F1D1D),
                ),
                const SizedBox(width: 8),
                Text(
                  'Haritayı PDF Olarak Çıkar',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Text(
                'Aktif Görünüm: $roleText · $themeText · '
                'Harita Değişikliği: $opCount işlem '
                '(+$customCount özel pin, $lootedCount yağmalanmış) — '
                'son haline göre üretilir.',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF334155),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _FormatCard(
              selected: _format == PdfExportFormat.singleFullMap,
              icon: Icons.map_rounded,
              title: 'Tam Harita (Tek Parça PDF)',
              subtitle:
                  'Tek büyük yatay poster sayfasında tüm Demirboğaz ve güncel işaretler.',
              onTap: _exporting
                  ? null
                  : () => setState(
                        () => _format = PdfExportFormat.singleFullMap,
                      ),
            ),
            const SizedBox(height: 8),
            _FormatCard(
              selected: _format == PdfExportFormat.grid5x5A4,
              icon: Icons.grid_view_rounded,
              title: '5×5 Bölünmüş A4 (25 Parça PDF)',
              subtitle:
                  'A4 yatay kağıtlara bölünmüş 25 pafta (A1–E5); masada birleştirmeye hazır.',
              onTap: _exporting
                  ? null
                  : () => setState(
                        () => _format = PdfExportFormat.grid5x5A4,
                      ),
            ),
            const SizedBox(height: 10),
            if (_format == PdfExportFormat.grid5x5A4) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Başta 1 Sayfa Genel İndeks Haritası Ekle'),
                subtitle: const Text('Kapalı = tam 25 sayfa · Açık = 26 sayfa'),
                value: _includeOverviewCover,
                onChanged: _exporting
                    ? null
                    : (v) => setState(() => _includeOverviewCover = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Yapıştırmalık Kesim Çizgili Poster Düzeni'),
                subtitle: const Text(
                  'Daha dar kenar boşluğu ve köşe L kesim işaretleri',
                ),
                value: _seamlessPosterMode,
                onChanged: _exporting
                    ? null
                    : (v) => setState(() => _seamlessPosterMode = v),
              ),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Mikro-Mekanları Dahil Et'),
              subtitle: const Text(
                'Açık/özel eklenen mikro pinler her zaman dahil edilir',
              ),
              value: _includeMicroPois,
              onChanged: _exporting
                  ? null
                  : (v) => setState(() => _includeMicroPois = v),
            ),
            if (_exporting) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: _progressTotal > 0
                    ? (_progressDone / _progressTotal).clamp(0.0, 1.0)
                    : null,
              ),
              const SizedBox(height: 6),
              Text(
                '$_progressLabel ($_progressDone / $_progressTotal)',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
              ),
            ],
            if (_statusMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _isError
                      ? const Color(0xFFFEF2F2)
                      : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _isError
                        ? const Color(0xFFFCA5A5)
                        : const Color(0xFF86EFAC),
                  ),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    fontSize: 12,
                    color: _isError
                        ? const Color(0xFF991B1B)
                        : const Color(0xFF166534),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const ValueKey('btn_generate_pdf'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF7F1D1D),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: _exporting ? null : _startExport,
              icon: _exporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.download_rounded),
              label: Text(
                _exporting ? 'PDF Oluşturuluyor...' : 'PDF Oluştur ve İndir',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormatCard extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _FormatCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
        selected ? const Color(0xFF7F1D1D) : const Color(0xFFCBD5E1);
    final bgColor = selected ? const Color(0xFFFEF2F2) : Colors.white;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: selected ? 1.8 : 1.0),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 26,
              color: selected ? const Color(0xFF7F1D1D) : const Color(0xFF475569),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? const Color(0xFF7F1D1D) : const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}
