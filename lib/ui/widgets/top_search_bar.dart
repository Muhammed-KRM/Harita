import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Üst yüzen Google-Haritalar tarzı Türkçe diakritik duyarsız canlı arama
/// çubuğu ve açılır sonuç listesi.
class TopSearchBar extends ConsumerStatefulWidget {
  final ValueChanged<PoiModel> onSelectPoi;
  final bool isBw;

  const TopSearchBar({
    super.key,
    required this.onSelectPoi,
    required this.isBw,
  });

  @override
  ConsumerState<TopSearchBar> createState() => _TopSearchBarState();
}

class _TopSearchBarState extends ConsumerState<TopSearchBar> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _showDropdown = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) {
        setState(() => _showDropdown = _focusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(filterStateProvider);
    final roleMode = ref.watch(roleModeProvider);
    final world = ref.watch(worldStateProvider);
    final query = filter.searchQuery;

    // Dışarıdan temizlendiğinde alanı senkron tut.
    if (_controller.text != query && !_focusNode.hasFocus) {
      _controller.text = query;
    }

    final trimmed = query.trim();
    final matches = trimmed.isEmpty
        ? const <PoiModel>[]
        : world.activePois
            .where((poi) {
              if (roleMode == RoleMode.player &&
                  poi.visibility == VisibilityScope.gmOnly) {
                return false;
              }
              return poi.matchesTurkishQuery(
                trimmed,
                includeGmFields: roleMode == RoleMode.gm,
              );
            })
            .take(8)
            .toList(growable: false);

    final borderColor =
        widget.isBw ? const Color(0xFF111111) : const Color(0x22000000);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          elevation: widget.isBw ? 0 : 4,
          shadowColor: Colors.black26,
          color: Colors.white.withValues(alpha: widget.isBw ? 0.98 : 0.95),
          borderRadius: BorderRadius.circular(28),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: borderColor,
                width: widget.isBw ? 1.5 : 0.8,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: widget.isBw ? Colors.black : const Color(0xFF475569),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(
                      fontFamily: 'DemirbogazSans',
                      fontSize: 14,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'Demirboğaz’da ara (eczane, pafta C3...)',
                      hintStyle: TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    onChanged: (val) {
                      ref.read(filterStateProvider.notifier).setSearchQuery(val);
                      setState(() => _showDropdown = true);
                    },
                  ),
                ),
                if (trimmed.isNotEmpty)
                  IconButton(
                    iconSize: 18,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    tooltip: 'Aramayı temizle',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _controller.clear();
                      ref.read(filterStateProvider.notifier).setSearchQuery('');
                      setState(() => _showDropdown = false);
                    },
                  ),
                if (roleMode == RoleMode.gm)
                  Container(
                    margin: const EdgeInsets.only(left: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: widget.isBw
                          ? Colors.black
                          : const Color(0xFF4527A0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'GM',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (_showDropdown && trimmed.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            constraints: const BoxConstraints(maxHeight: 280),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor,
                width: widget.isBw ? 1.5 : 0.8,
              ),
              boxShadow: widget.isBw
                  ? null
                  : const [
                      BoxShadow(
                        color: Color(0x26000000),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
            ),
            child: matches.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'Eşleşen mekan bulunamadı.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    shrinkWrap: true,
                    itemCount: matches.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final poi = matches[index];
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          poi.visibility == VisibilityScope.gmOnly
                              ? Icons.visibility_off_rounded
                              : Icons.place_rounded,
                          size: 18,
                          color: widget.isBw
                              ? Colors.black
                              : (poi.visibility == VisibilityScope.gmOnly
                                  ? const Color(0xFF4527A0)
                                  : const Color(0xFF1E5B8A)),
                        ),
                        title: Text(
                          poi.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${poi.shortType} · Pafta ${poi.cell}'
                          '${poi.isLooted ? ' · Yağmalandı' : ''}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        onTap: () {
                          _focusNode.unfocus();
                          setState(() => _showDropdown = false);
                          widget.onSelectPoi(poi);
                        },
                      );
                    },
                  ),
          ),
      ],
    );
  }
}
