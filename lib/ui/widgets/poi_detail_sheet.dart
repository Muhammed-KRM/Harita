import 'package:demirbogaz_app/core/constants/category_registry.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:material_ui/material_ui.dart';

/// Haritada bir POI'ye dokunulduğunda alttan açılan kompakt detay kartı.
///
/// - Oyuncu: ad, tür, pafta, oyuncu notu (+ izin açıksa yağmalandı işareti)
/// - GM: ganimet, tehdit, gizli GM notu, görünürlük anahtarı, yağmalandı
/// - Kilit açık (`editLocked == false`): Düzenle / Taşı / Sil
class PoiDetailSheet extends StatelessWidget {
  final PoiModel poi;
  final RoleMode roleMode;
  final bool editLocked;
  final bool allowLootWhileLocked;
  final bool canEditByPolicy;
  final VoidCallback? onToggleLooted;
  final VoidCallback? onToggleVisibility;
  final VoidCallback? onEdit;
  final VoidCallback? onMove;
  final VoidCallback? onDelete;
  final VoidCallback? onPingHere;

  const PoiDetailSheet({
    super.key,
    required this.poi,
    required this.roleMode,
    required this.editLocked,
    required this.allowLootWhileLocked,
    required this.canEditByPolicy,
    this.onToggleLooted,
    this.onToggleVisibility,
    this.onEdit,
    this.onMove,
    this.onDelete,
    this.onPingHere,
  });

  @override
  Widget build(BuildContext context) {
    final isGm = roleMode == RoleMode.gm;
    final canWrite = !editLocked && canEditByPolicy;
    final canToggleLoot = (canWrite || allowLootWhileLocked) && canEditByPolicy;
    final spec = CategoryRegistry.specForCategory(poi.category);
    final accent = poi.colorRgb != null && poi.colorRgb!.length == 3
        ? Color.fromARGB(255, poi.colorRgb![0], poi.colorRgb![1], poi.colorRgb![2])
        : Color(spec.colorHex);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: accent, width: 1.5),
                    ),
                    child: Icon(
                      poi.isLooted
                          ? Icons.check_circle_rounded
                          : Icons.place_rounded,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          poi.name,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _InfoPill(label: poi.shortType),
                            _InfoPill(label: 'Pafta ${poi.cell}'),
                            if (poi.isLooted)
                              const _InfoPill(
                                label: '✓ Yağmalandı',
                                color: Color(0xFF2E7D32),
                              ),
                            if (isGm && poi.visibility == VisibilityScope.gmOnly)
                              const _InfoPill(
                                label: 'Gizli GM',
                                color: Color(0xFF4527A0),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (onPingHere != null)
                    IconButton(
                      tooltip: 'Buraya Bak! (Ping)',
                      icon: const Icon(Icons.radar_rounded),
                      onPressed: onPingHere,
                    ),
                ],
              ),
              if (poi.landmark != null && poi.landmark!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                _SectionRow(
                  icon: Icons.location_city_rounded,
                  label: 'Nirengi Noktası',
                  value: poi.landmark!,
                ),
              ],
              if (poi.playerNote != null && poi.playerNote!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                _SectionRow(
                  icon: Icons.notes_rounded,
                  label: 'Oyuncu Notu',
                  value: poi.playerNote!,
                ),
              ],
              if (isGm) ...[
                const Divider(height: 20),
                Text(
                  'GM Bilgileri',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF4527A0),
                      ),
                ),
                const SizedBox(height: 6),
                if (poi.lootHint != null && poi.lootHint!.trim().isNotEmpty)
                  _SectionRow(
                    icon: Icons.inventory_2_rounded,
                    label: 'Ganimet İpucu',
                    value: poi.lootHint!,
                  ),
                if (poi.threat != null && poi.threat!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _SectionRow(
                    icon: Icons.warning_amber_rounded,
                    label: 'Tehdit',
                    value: poi.threat!,
                  ),
                ],
                if (poi.gmStatus != null && poi.gmStatus!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _SectionRow(
                    icon: Icons.shield_rounded,
                    label: 'Çete Durumu',
                    value: poi.gmStatus!,
                  ),
                ],
                if (poi.gmSecret != null && poi.gmSecret!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _SectionRow(
                    icon: Icons.lock_outline_rounded,
                    label: 'Gizli Bilgi',
                    value: poi.gmSecret!,
                  ),
                ],
                if (poi.gmNote != null && poi.gmNote!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _SectionRow(
                    icon: Icons.sticky_note_2_rounded,
                    label: 'GM Notu',
                    value: poi.gmNote!,
                  ),
                ],
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Oyunculara Açık'),
                  subtitle: Text(
                    poi.visibility == VisibilityScope.player
                        ? 'Oyuncu ekranlarında ve ortak odada görünür'
                        : 'Yalnızca GM ekranında görünür',
                  ),
                  value: poi.visibility == VisibilityScope.player,
                  onChanged: canEditByPolicy && onToggleVisibility != null
                      ? (_) => onToggleVisibility!()
                      : null,
                ),
              ],
              if (canToggleLoot && onToggleLooted != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Yağmalandı olarak işaretle'),
                  value: poi.isLooted,
                  onChanged: (_) => onToggleLooted!(),
                ),
              if (canWrite) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_rounded, size: 17),
                        label: const Text('Düzenle'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onMove,
                        icon: const Icon(Icons.open_with_rounded, size: 17),
                        label: const Text('Taşı'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: 'Sil',
                      color: const Color(0xFFC62828),
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final Color? color;

  const _InfoPill({required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? const Color(0xFF475569);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: c,
        ),
      ),
    );
  }
}

class _SectionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SectionRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF64748B)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              Text(value, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }
}
