import 'package:demirbogaz_app/core/constants/category_registry.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Yatay kaydırılabilir hızlı filtre chip şeridi (`Tümü`, `Eczane · 27`, ...).
class CategoryFilterChips extends ConsumerWidget {
  final bool isBw;

  const CategoryFilterChips({
    super.key,
    required this.isBw,
  });

  /// Üst şeritte gösterilecek sıralı chip anahtarları.
  static const List<String> orderedKeys = [
    'eczane',
    'nalbur',
    'market',
    'benzinlik',
    'karakol',
    'tamir',
    'saglik',
    'teknoloji',
    'su',
    'ucra',
    'ceteler',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(filterStateProvider);
    final counts = ref.watch(filterMatchCountsProvider);
    final isAllActive = filter.activeFilterKeys.isEmpty;

    final specs = orderedKeys
        .map(CategoryRegistry.findFilterChip)
        .whereType<CategorySpec>()
        .toList(growable: false);

    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          _buildChip(
            key: const ValueKey('chip_tumu'),
            label: 'Tümü',
            selected: isAllActive,
            dotColor: isBw ? Colors.black : const Color(0xFF1E5B8A),
            onTap: () => ref.read(filterStateProvider.notifier).clearFilters(),
          ),
          const SizedBox(width: 6),
          for (final spec in specs) ...[
            _buildChip(
              key: ValueKey('chip_${spec.key}'),
              label: '${spec.labelTr} · ${counts[spec.key] ?? 0}',
              selected: filter.activeFilterKeys.contains(spec.key),
              dotColor: isBw ? Colors.black : Color(spec.colorHex),
              onTap: () =>
                  ref.read(filterStateProvider.notifier).toggleKey(spec.key),
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  Widget _buildChip({
    required Key key,
    required String label,
    required bool selected,
    required Color dotColor,
    required VoidCallback onTap,
  }) {
    final bg = selected
        ? (isBw ? Colors.black : const Color(0xFF1E5B8A))
        : Colors.white.withValues(alpha: isBw ? 0.98 : 0.93);
    final fg = selected ? Colors.white : const Color(0xFF1E293B);
    final borderColor = selected
        ? (isBw ? Colors.black : const Color(0xFF1E5B8A))
        : (isBw ? const Color(0xFF111111) : const Color(0x28000000));

    return Material(
      key: key,
      elevation: isBw ? 0 : (selected ? 3 : 2),
      shadowColor: Colors.black26,
      color: bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: borderColor,
              width: isBw ? 1.4 : 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'DemirbogazSans',
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
