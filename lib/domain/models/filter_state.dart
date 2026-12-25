/// Harita görünürlük, arama ve katman filtre durumu.
class FilterState {
  final Set<String> activeFilterKeys;
  final String searchQuery;
  final bool hideLooted;
  final bool showMetro;
  final bool showGrid5x5;
  final bool showFactionHalos;
  final bool showPartyToken;

  const FilterState({
    this.activeFilterKeys = const {},
    this.searchQuery = '',
    this.hideLooted = false,
    this.showMetro = true,
    this.showGrid5x5 = false,
    this.showFactionHalos = true,
    this.showPartyToken = true,
  });

  /// Arama veya kategori filtresi aktifse Zoom LOD kuralını ezer (`overrideLOD`).
  bool get isFiltering =>
      activeFilterKeys.isNotEmpty || searchQuery.trim().isNotEmpty;

  FilterState copyWith({
    Set<String>? activeFilterKeys,
    String? searchQuery,
    bool? hideLooted,
    bool? showMetro,
    bool? showGrid5x5,
    bool? showFactionHalos,
    bool? showPartyToken,
  }) {
    return FilterState(
      activeFilterKeys: activeFilterKeys ?? this.activeFilterKeys,
      searchQuery: searchQuery ?? this.searchQuery,
      hideLooted: hideLooted ?? this.hideLooted,
      showMetro: showMetro ?? this.showMetro,
      showGrid5x5: showGrid5x5 ?? this.showGrid5x5,
      showFactionHalos: showFactionHalos ?? this.showFactionHalos,
      showPartyToken: showPartyToken ?? this.showPartyToken,
    );
  }

  FilterState toggleKey(String key) {
    final normalized = key.toLowerCase();
    final next = Set<String>.from(activeFilterKeys);
    if (!next.remove(normalized)) {
      next.add(normalized);
    }
    return copyWith(activeFilterKeys: next);
  }

  FilterState clearFilters() => copyWith(
        activeFilterKeys: const {},
        searchQuery: '',
      );
}
