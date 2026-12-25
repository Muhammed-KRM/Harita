import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:material_ui/material_ui.dart';

/// POI oluşturma / düzenleme formunun sonucu.
class PoiFormResult {
  final String name;
  final String shortType;
  final String category;
  final String iconKey;
  final String? lootHint;
  final String? threat;
  final String? playerNote;
  final String? gmNote;
  final VisibilityScope visibility;

  const PoiFormResult({
    required this.name,
    required this.shortType,
    required this.category,
    required this.iconKey,
    this.lootHint,
    this.threat,
    this.playerNote,
    this.gmNote,
    required this.visibility,
  });
}

typedef _TypeOption = ({
  String label,
  String shortType,
  String category,
  String iconKey,
});

const List<_TypeOption> _poiTypeOptions = [
  (label: 'Eczane', shortType: 'Eczane', category: 'health', iconKey: 'cross'),
  (label: 'Nalbur', shortType: 'Nalbur', category: 'hardware', iconKey: 'wrench'),
  (label: 'Market', shortType: 'Market', category: 'food', iconKey: 'bag'),
  (label: 'Fırın', shortType: 'Fırın', category: 'food', iconKey: 'bag'),
  (label: 'Benzinlik', shortType: 'Benzinlik', category: 'fuel', iconKey: 'flame'),
  (label: 'Karakol', shortType: 'Karakol', category: 'security', iconKey: 'shield'),
  (label: 'Tamirhane', shortType: 'Tamirhane', category: 'auto', iconKey: 'gear'),
  (label: 'Sığınak', shortType: 'Sığınak', category: 'shelter', iconKey: 'shield'),
  (label: 'Su Kaynağı / Kuyu', shortType: 'Kuyu', category: 'water', iconKey: 'drop'),
  (label: 'Teknoloji / Telsiz', shortType: 'Teknik', category: 'tech', iconKey: 'chip'),
  (label: 'Gözcü / Ücra', shortType: 'Gözcü', category: 'remote', iconKey: 'flag'),
  (label: 'Özel...', shortType: 'Özel', category: 'service', iconKey: 'flag'),
];

/// Yeni POI ekleme veya mevcut POI düzenleme alt modal formu.
class PoiFormSheet extends StatefulWidget {
  final PoiModel? existing;
  final double initialX;
  final double initialY;
  final RoleMode roleMode;

  const PoiFormSheet({
    super.key,
    this.existing,
    required this.initialX,
    required this.initialY,
    required this.roleMode,
  });

  static Future<PoiFormResult?> show(
    BuildContext context, {
    PoiModel? existing,
    required double x,
    required double y,
    required RoleMode roleMode,
  }) {
    return showModalBottomSheet<PoiFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => PoiFormSheet(
        existing: existing,
        initialX: x,
        initialY: y,
        roleMode: roleMode,
      ),
    );
  }

  @override
  State<PoiFormSheet> createState() => _PoiFormSheetState();
}

class _PoiFormSheetState extends State<PoiFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _customTypeCtrl;
  late final TextEditingController _lootCtrl;
  late final TextEditingController _threatCtrl;
  late final TextEditingController _playerNoteCtrl;
  late final TextEditingController _gmNoteCtrl;

  late _TypeOption _selectedOption;
  late VisibilityScope _visibility;

  bool get _isGm => widget.roleMode == RoleMode.gm;
  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _lootCtrl = TextEditingController(text: e?.lootHint ?? '');
    _threatCtrl = TextEditingController(text: e?.threat ?? '');
    _playerNoteCtrl = TextEditingController(text: e?.playerNote ?? '');
    _gmNoteCtrl = TextEditingController(text: e?.gmNote ?? '');

    if (e != null) {
      _selectedOption = _poiTypeOptions.firstWhere(
        (opt) =>
            CoordConverter.normalizeTr(opt.shortType) ==
            CoordConverter.normalizeTr(e.shortType),
        orElse: () => _poiTypeOptions.last,
      );
      _customTypeCtrl = TextEditingController(
        text: _selectedOption.label == 'Özel...' ? e.shortType : '',
      );
      _visibility = e.visibility;
    } else {
      _selectedOption = _poiTypeOptions.first;
      _customTypeCtrl = TextEditingController();
      _visibility = _isGm ? VisibilityScope.gmOnly : VisibilityScope.player;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _customTypeCtrl.dispose();
    _lootCtrl.dispose();
    _threatCtrl.dispose();
    _playerNoteCtrl.dispose();
    _gmNoteCtrl.dispose();
    super.dispose();
  }

  String? _nullIfBlank(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final customLabel = _customTypeCtrl.text.trim();
    final shortType = _selectedOption.label == 'Özel...' && customLabel.isNotEmpty
        ? customLabel
        : _selectedOption.shortType;

    Navigator.of(context).pop(
      PoiFormResult(
        name: _nameCtrl.text.trim(),
        shortType: shortType,
        category: _selectedOption.category,
        iconKey: _selectedOption.iconKey,
        lootHint: _isGm ? _nullIfBlank(_lootCtrl.text) : widget.existing?.lootHint,
        threat: _isGm ? _nullIfBlank(_threatCtrl.text) : widget.existing?.threat,
        playerNote: _nullIfBlank(_playerNoteCtrl.text),
        gmNote: _isGm ? _nullIfBlank(_gmNoteCtrl.text) : widget.existing?.gmNote,
        visibility: _isGm
            ? _visibility
            : (widget.existing?.visibility ?? VisibilityScope.player),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cell = widget.existing?.cell ??
        CoordConverter.pixelToCell(widget.initialX, widget.initialY);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Mekanı Düzenle' : 'Yeni Pin Ekle',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('Pafta $cell'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Mekan Adı *',
                  hintText: 'Örn. Çınar Eczanesi',
                  border: OutlineInputBorder(),
                ),
                validator: (val) =>
                    val == null || val.trim().isEmpty ? 'Lütfen bir ad girin.' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<_TypeOption>(
                initialValue: _selectedOption,
                decoration: const InputDecoration(
                  labelText: 'Tür / Kategori',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final opt in _poiTypeOptions)
                    DropdownMenuItem(value: opt, child: Text(opt.label)),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedOption = val);
                },
              ),
              if (_selectedOption.label == 'Özel...') ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _customTypeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Özel Alt Tür',
                    hintText: 'Örn. Saha Kliniği, Ambar',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _playerNoteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Oyuncu Notu (Herkes Görür)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_isGm) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _lootCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ganimet İpucu (GM)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _threatCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tehdit Düzeyi (GM)',
                    hintText: 'Düşük / Orta / Yüksek',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _gmNoteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Gizli GM Notu',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Oyunculara Açık'),
                  subtitle: Text(
                    _visibility == VisibilityScope.player
                        ? 'Oyuncular bu noktayı görebilir.'
                        : 'Gizli GM: Yalnızca GM ekranında görünür.',
                  ),
                  value: _visibility == VisibilityScope.player,
                  onChanged: (isPublic) {
                    setState(() {
                      _visibility = isPublic
                          ? VisibilityScope.player
                          : VisibilityScope.gmOnly;
                    });
                  },
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Vazgeç'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submit,
                      child: Text(_isEditing ? 'Kaydet' : 'Pin Ekle'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
