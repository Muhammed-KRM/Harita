import 'package:material_ui/material_ui.dart';

/// Sağ kenarda yüzen kompakt Google-Haritalar tarzı kontrol sütunu.
class FloatingMapControls extends StatelessWidget {
  final bool isBw;
  final bool isRulerActive;
  final bool isRoomActive;
  final int connectedPeerCount;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onResetCity;
  final VoidCallback onToggleRuler;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenSync;
  final VoidCallback onOpenPdfExport;
  final VoidCallback onOpenSettings;

  const FloatingMapControls({
    super.key,
    required this.isBw,
    required this.isRulerActive,
    required this.isRoomActive,
    required this.connectedPeerCount,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onResetCity,
    required this.onToggleRuler,
    required this.onToggleTheme,
    required this.onOpenSync,
    required this.onOpenPdfExport,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ControlCard(
          isBw: isBw,
          children: [
            _IconControl(
              icon: Icons.add_rounded,
              tooltip: 'Yakınlaştır',
              isBw: isBw,
              onTap: onZoomIn,
            ),
            SizedBox(
              width: 40,
              height: 1,
              child: ColoredBox(
                color: isBw ? Colors.black : const Color(0x18000000),
              ),
            ),
            _IconControl(
              icon: Icons.remove_rounded,
              tooltip: 'Uzaklaştır',
              isBw: isBw,
              onTap: onZoomOut,
            ),
          ],
        ),
        const SizedBox(height: 8),
        _IconControl(
          icon: Icons.my_location_rounded,
          tooltip: 'Tüm Şehre Dön',
          isBw: isBw,
          standalone: true,
          onTap: onResetCity,
        ),
        const SizedBox(height: 8),
        _IconControl(
          icon: Icons.straighten_rounded,
          tooltip: 'Mesafe Cetveli',
          isBw: isBw,
          standalone: true,
          active: isRulerActive,
          onTap: onToggleRuler,
        ),
        const SizedBox(height: 8),
        _IconControl(
          icon: isBw ? Icons.palette_outlined : Icons.contrast_rounded,
          tooltip: isBw ? 'Renkli Harita' : 'Siyah-Beyaz Mod',
          isBw: isBw,
          standalone: true,
          onTap: onToggleTheme,
        ),
        const SizedBox(height: 8),
        Stack(
          clipBehavior: Clip.none,
          children: [
            _IconControl(
              icon: Icons.qr_code_2_rounded,
              tooltip: 'Ortak Oturum (LAN / QR)',
              isBw: isBw,
              standalone: true,
              active: isRoomActive,
              onTap: onOpenSync,
            ),
            if (isRoomActive)
              Positioned(
                right: 3,
                top: 3,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: isBw ? Colors.black : const Color(0xFF16A34A),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _IconControl(
          key: const ValueKey('btn_open_pdf_export'),
          icon: Icons.picture_as_pdf_rounded,
          tooltip: 'PDF Çıktı / Yazdır',
          isBw: isBw,
          standalone: true,
          onTap: onOpenPdfExport,
        ),
        const SizedBox(height: 8),
        _IconControl(
          key: const ValueKey('btn_open_settings'),
          icon: Icons.settings_rounded,
          tooltip: 'Ayarlar',
          isBw: isBw,
          standalone: true,
          onTap: onOpenSettings,
        ),
      ],
    );
  }
}

class _ControlCard extends StatelessWidget {
  final bool isBw;
  final List<Widget> children;

  const _ControlCard({required this.isBw, required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: isBw ? 0 : 3,
      shadowColor: Colors.black26,
      color: Colors.white.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isBw ? const Color(0xFF111111) : const Color(0x20000000),
            width: isBw ? 1.4 : 0.7,
          ),
        ),
        child: SizedBox(
          width: 42,
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }
}

class _IconControl extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isBw;
  final bool standalone;
  final bool active;
  final VoidCallback onTap;

  const _IconControl({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.isBw,
    this.standalone = false,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? (isBw ? Colors.black : const Color(0xFF1E5B8A))
        : Colors.white.withValues(alpha: 0.95);
    final fg = active
        ? Colors.white
        : (isBw ? const Color(0xFF111111) : const Color(0xFF1E293B));

    final child = InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(icon, size: 20, color: fg),
      ),
    );

    if (!standalone) {
      return Tooltip(message: tooltip, child: child);
    }

    return Tooltip(
      message: tooltip,
      child: Material(
        elevation: isBw ? 0 : 3,
        shadowColor: Colors.black26,
        color: bg,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isBw ? const Color(0xFF111111) : const Color(0x20000000),
              width: isBw ? 1.4 : 0.7,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
