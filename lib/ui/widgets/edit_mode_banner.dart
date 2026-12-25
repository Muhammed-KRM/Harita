import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:material_ui/material_ui.dart';

/// Yalnızca `editLocked == false` olduğunda üstte beliren ince kehribar
/// düzenleme şeridi (`[+ Pin Ekle] [↶] [↷] [Kilitle]`).
class EditModeBanner extends StatelessWidget {
  final EditorTool activeTool;
  final bool canUndo;
  final bool canRedo;
  final bool isBw;
  final VoidCallback onAddPinTap;
  final VoidCallback onUndoTap;
  final VoidCallback onRedoTap;
  final VoidCallback onLockTap;

  const EditModeBanner({
    super.key,
    required this.activeTool,
    required this.canUndo,
    required this.canRedo,
    required this.isBw,
    required this.onAddPinTap,
    required this.onUndoTap,
    required this.onRedoTap,
    required this.onLockTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isBw ? Colors.black : const Color(0xFFFFB300);
    final fg = isBw ? Colors.white : const Color(0xFF1F2937);
    final isAdding = activeTool == EditorTool.addPin;

    return Material(
      key: const ValueKey('edit_mode_banner'),
      elevation: isBw ? 0 : 4,
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: isBw
              ? Border.all(color: Colors.white, width: 1.2)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.edit_location_alt_rounded, size: 16, color: fg),
            const SizedBox(width: 6),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: isAdding ? bg : fg,
                backgroundColor: isAdding ? fg : Colors.transparent,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: onAddPinTap,
              icon: const Icon(Icons.add_location_alt_rounded, size: 16),
              label: Text(
                isAdding ? 'Haritaya Dokun' : '+ Pin Ekle',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              key: const ValueKey('banner_undo_btn'),
              tooltip: 'Geri Al (Ctrl+Z)',
              iconSize: 19,
              visualDensity: VisualDensity.compact,
              color: fg,
              disabledColor: fg.withValues(alpha: 0.35),
              onPressed: canUndo ? onUndoTap : null,
              icon: const Icon(Icons.undo_rounded),
            ),
            IconButton(
              key: const ValueKey('banner_redo_btn'),
              tooltip: 'İleri Al (Ctrl+Y)',
              iconSize: 19,
              visualDensity: VisualDensity.compact,
              color: fg,
              disabledColor: fg.withValues(alpha: 0.35),
              onPressed: canRedo ? onRedoTap : null,
              icon: const Icon(Icons.redo_rounded),
            ),
            const SizedBox(width: 2),
            TextButton.icon(
              key: const ValueKey('banner_lock_btn'),
              style: TextButton.styleFrom(
                foregroundColor: bg,
                backgroundColor: fg,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              onPressed: onLockTap,
              icon: const Icon(Icons.lock_rounded, size: 14),
              label: const Text(
                'Kilitle',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
