import 'package:demirbogaz_app/core/utils/gm_auth_helper.dart';
import 'package:demirbogaz_app/domain/models/app_settings.dart';
import 'package:material_ui/material_ui.dart';

/// GM Modu'nu açmak için maskeli şifre doğrulama penceresi (`Zombi` veya özel
/// GM şifresi, tuzlu SHA-256 doğrulaması [GmAuthHelper.verifyPassword] ile).
class GmPasswordDialog extends StatefulWidget {
  final AppSettings settings;

  const GmPasswordDialog({
    super.key,
    required this.settings,
  });

  /// Doğru şifre girilirse `true`, iptal edilirse `false` döner.
  static Future<bool> show(
    BuildContext context, {
    required AppSettings settings,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => GmPasswordDialog(settings: settings),
    );
    return result ?? false;
  }

  @override
  State<GmPasswordDialog> createState() => _GmPasswordDialogState();
}

class _GmPasswordDialogState extends State<GmPasswordDialog> {
  final TextEditingController _passwordCtrl = TextEditingController();
  bool _obscure = true;
  String? _errorText;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _verify() {
    final input = _passwordCtrl.text;
    if (GmAuthHelper.verifyPassword(input, widget.settings)) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _errorText = 'Hatalı şifre! Lütfen tekrar deneyin.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.shield_rounded, size: 22),
          SizedBox(width: 8),
          Text('GM Modu Doğrulama'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Gizli mekanları, ganimet ipuçlarını ve çete halkalarını açmak için GM şifresini girin.',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('gm_password_field'),
            controller: _passwordCtrl,
            autofocus: true,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _verify(),
            decoration: InputDecoration(
              labelText: 'GM Şifresi',
              errorText: _errorText,
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Şifreyi göster' : 'Şifreyi gizle',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          key: const ValueKey('gm_password_submit'),
          onPressed: _verify,
          child: const Text('GM Modunu Aç'),
        ),
      ],
    );
  }
}
