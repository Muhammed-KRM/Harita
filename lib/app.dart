import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:demirbogaz_app/ui/screens/map_home_screen.dart';
import 'package:demirbogaz_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _UndoIntent extends Intent {
  const _UndoIntent();
}

class _RedoIntent extends Intent {
  const _RedoIntent();
}

class _CancelToolIntent extends Intent {
  const _CancelToolIntent();
}

/// Kök uygulama widget'ı (`MaterialApp` + Renkli/S-B tema + masaüstü klavye
/// kısayolları: `Ctrl+Z`, `Ctrl+Y`, `Ctrl+Shift+Z`, `Esc`).
class DemirbogazApp extends ConsumerStatefulWidget {
  const DemirbogazApp({super.key});

  @override
  ConsumerState<DemirbogazApp> createState() => _DemirbogazAppState();
}

class _DemirbogazAppState extends ConsumerState<DemirbogazApp> {
  final GlobalKey<MapHomeScreenState> _homeKey = GlobalKey<MapHomeScreenState>();

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(appSettingsProvider.select((s) => s.theme));
    final theme =
        themeMode == MapTheme.bw ? AppTheme.bwTheme() : AppTheme.colorTheme();

    return MaterialApp(
      title: 'Demirboğaz v2',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.keyZ, control: true):
              _UndoIntent(),
          SingleActivator(LogicalKeyboardKey.keyY, control: true):
              _RedoIntent(),
          SingleActivator(
            LogicalKeyboardKey.keyZ,
            control: true,
            shift: true,
          ): _RedoIntent(),
          SingleActivator(LogicalKeyboardKey.escape): _CancelToolIntent(),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            _UndoIntent: CallbackAction<_UndoIntent>(
              onInvoke: (_) => _homeKey.currentState?.triggerUndo(),
            ),
            _RedoIntent: CallbackAction<_RedoIntent>(
              onInvoke: (_) => _homeKey.currentState?.triggerRedo(),
            ),
            _CancelToolIntent: CallbackAction<_CancelToolIntent>(
              onInvoke: (_) => _homeKey.currentState?.cancelActiveTool(),
            ),
          },
          child: Focus(
            autofocus: true,
            child: MapHomeScreen(key: _homeKey),
          ),
        ),
      ),
    );
  }
}
