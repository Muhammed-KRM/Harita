import 'package:demirbogaz_app/domain/enums/map_enums.dart';

/// Bir POI kategorisi veya hızlı alt-tür filtresinin görsel ve metin tanımı.
class CategorySpec {
  final String key;
  final String labelTr;
  final int colorHex;
  final String iconKey;
  final BwShape bwShape;

  /// Gerçek veritabanındaki `category` alanları.
  final Set<String> matchCategories;

  /// Gerçek veritabanındaki `short_type` alanları (küçük/normalize).
  final Set<String> matchShortTypes;

  /// Tier filtresi (ör. 'çeteler' chip'i için).
  final PoiTier? matchTier;

  const CategorySpec({
    required this.key,
    required this.labelTr,
    required this.colorHex,
    required this.iconKey,
    required this.bwShape,
    this.matchCategories = const {},
    this.matchShortTypes = const {},
    this.matchTier,
  });
}

/// Tüm Demirboğaz v2 kategorileri ve üst şerit filtre chip'leri sözlüğü.
class CategoryRegistry {
  CategoryRegistry._();

  /// Ana filtre chip'leri (sıralı — UI yatay şeridinde kullanılır).
  static const List<CategorySpec> filterChips = [
    CategorySpec(
      key: 'eczane',
      labelTr: 'Eczane',
      colorHex: 0xFFE53935,
      iconKey: 'cross',
      bwShape: BwShape.square,
      matchShortTypes: {'eczane'},
    ),
    CategorySpec(
      key: 'nalbur',
      labelTr: 'Nalbur',
      colorHex: 0xFF6D4C41,
      iconKey: 'wrench',
      bwShape: BwShape.pentagon,
      matchShortTypes: {'nalbur'},
    ),
    CategorySpec(
      key: 'market',
      labelTr: 'Market',
      colorHex: 0xFFFB8C00,
      iconKey: 'bag',
      bwShape: BwShape.circle,
      matchShortTypes: {'market', 'bakkal', 'bufe'},
    ),
    CategorySpec(
      key: 'benzinlik',
      labelTr: 'Benzinlik',
      colorHex: 0xFFD84315,
      iconKey: 'flame',
      bwShape: BwShape.diamond,
      matchCategories: {'fuel'},
      matchShortTypes: {'benzinlik'},
    ),
    CategorySpec(
      key: 'karakol',
      labelTr: 'Karakol',
      colorHex: 0xFF1E88E5,
      iconKey: 'shield',
      bwShape: BwShape.triangle,
      matchCategories: {'security'},
      matchShortTypes: {'karakol'},
    ),
    CategorySpec(
      key: 'tamir',
      labelTr: 'Tamir',
      colorHex: 0xFF546E7A,
      iconKey: 'gear',
      bwShape: BwShape.pentagon,
      matchCategories: {'auto'},
      matchShortTypes: {'tamirhane', 'oto parca'},
    ),
    CategorySpec(
      key: 'saglik',
      labelTr: 'Sağlık',
      colorHex: 0xFFC62828,
      iconKey: 'cross',
      bwShape: BwShape.square,
      matchCategories: {'health'},
    ),
    CategorySpec(
      key: 'teknoloji',
      labelTr: 'Teknoloji',
      colorHex: 0xFF00897B,
      iconKey: 'chip',
      bwShape: BwShape.diamond,
      matchCategories: {'tech'},
    ),
    CategorySpec(
      key: 'su',
      labelTr: 'Su',
      colorHex: 0xFF0288D1,
      iconKey: 'drop',
      bwShape: BwShape.circle,
      matchCategories: {'water'},
    ),
    CategorySpec(
      key: 'ucra',
      labelTr: 'Ücra',
      colorHex: 0xFF5E35B1,
      iconKey: 'flag',
      bwShape: BwShape.dashedCircle,
      matchCategories: {'remote'},
    ),
    CategorySpec(
      key: 'ceteler',
      labelTr: 'Çeteler',
      colorHex: 0xFF212121,
      iconKey: 'shield',
      bwShape: BwShape.doubleSquare,
      matchTier: PoiTier.faction,
    ),
    CategorySpec(
      key: 'siginak',
      labelTr: 'Sığınak',
      colorHex: 0xFF2E7D32,
      iconKey: 'shield',
      bwShape: BwShape.doubleSquare,
      matchCategories: {'shelter'},
      matchShortTypes: {'siginak'},
    ),
    CategorySpec(
      key: 'gida',
      labelTr: 'Gıda',
      colorHex: 0xFFF57C00,
      iconKey: 'bag',
      bwShape: BwShape.circle,
      matchCategories: {'food'},
    ),
    CategorySpec(
      key: 'hirdavat',
      labelTr: 'Hırdavat',
      colorHex: 0xFF795548,
      iconKey: 'wrench',
      bwShape: BwShape.pentagon,
      matchCategories: {'hardware'},
    ),
  ];

  /// Tüm veritabanı kategorileri için renk, ikon ve S-B şekil kodu tanımı.
  static const Map<String, CategorySpec> byCategory = {
    'faction': CategorySpec(
      key: 'faction',
      labelTr: 'Çete Üssü',
      colorHex: 0xFF263238,
      iconKey: 'shield',
      bwShape: BwShape.doubleSquare,
      matchTier: PoiTier.faction,
    ),
    'health': CategorySpec(
      key: 'health',
      labelTr: 'Sağlık',
      colorHex: 0xFFC62828,
      iconKey: 'cross',
      bwShape: BwShape.square,
      matchCategories: {'health'},
    ),
    'food': CategorySpec(
      key: 'food',
      labelTr: 'Gıda',
      colorHex: 0xFFEF6C00,
      iconKey: 'bag',
      bwShape: BwShape.circle,
      matchCategories: {'food'},
    ),
    'hardware': CategorySpec(
      key: 'hardware',
      labelTr: 'Hırdavat / Nalbur',
      colorHex: 0xFF6D4C41,
      iconKey: 'wrench',
      bwShape: BwShape.pentagon,
      matchCategories: {'hardware'},
    ),
    'fuel': CategorySpec(
      key: 'fuel',
      labelTr: 'Yakıt',
      colorHex: 0xFFD84315,
      iconKey: 'flame',
      bwShape: BwShape.diamond,
      matchCategories: {'fuel'},
    ),
    'energy': CategorySpec(
      key: 'energy',
      labelTr: 'Enerji',
      colorHex: 0xFFF9A825,
      iconKey: 'bolt',
      bwShape: BwShape.diamond,
      matchCategories: {'energy'},
    ),
    'security': CategorySpec(
      key: 'security',
      labelTr: 'Güvenlik',
      colorHex: 0xFF1565C0,
      iconKey: 'shield',
      bwShape: BwShape.triangle,
      matchCategories: {'security'},
    ),
    'auto': CategorySpec(
      key: 'auto',
      labelTr: 'Oto / Tamir',
      colorHex: 0xFF455A64,
      iconKey: 'gear',
      bwShape: BwShape.pentagon,
      matchCategories: {'auto'},
    ),
    'tech': CategorySpec(
      key: 'tech',
      labelTr: 'Teknoloji',
      colorHex: 0xFF00796B,
      iconKey: 'chip',
      bwShape: BwShape.diamond,
      matchCategories: {'tech'},
    ),
    'water': CategorySpec(
      key: 'water',
      labelTr: 'Su Kaynağı',
      colorHex: 0xFF0288D1,
      iconKey: 'drop',
      bwShape: BwShape.circle,
      matchCategories: {'water'},
    ),
    'public': CategorySpec(
      key: 'public',
      labelTr: 'Kamu',
      colorHex: 0xFF3949AB,
      iconKey: 'columns',
      bwShape: BwShape.triangle,
      matchCategories: {'public'},
    ),
    'service': CategorySpec(
      key: 'service',
      labelTr: 'Hizmet',
      colorHex: 0xFF8E24AA,
      iconKey: 'building',
      bwShape: BwShape.circle,
      matchCategories: {'service'},
    ),
    'shelter': CategorySpec(
      key: 'shelter',
      labelTr: 'Sığınak',
      colorHex: 0xFF2E7D32,
      iconKey: 'shield',
      bwShape: BwShape.doubleSquare,
      matchCategories: {'shelter'},
    ),
    'logistics': CategorySpec(
      key: 'logistics',
      labelTr: 'Lojistik / Depo',
      colorHex: 0xFF5D4037,
      iconKey: 'warehouse',
      bwShape: BwShape.pentagon,
      matchCategories: {'logistics'},
    ),
    'salvage': CategorySpec(
      key: 'salvage',
      labelTr: 'Hurda / Kurtarma',
      colorHex: 0xFF757575,
      iconKey: 'crate',
      bwShape: BwShape.pentagon,
      matchCategories: {'salvage'},
    ),
    'remote': CategorySpec(
      key: 'remote',
      labelTr: 'Ücra Nokta',
      colorHex: 0xFF5E35B1,
      iconKey: 'flag',
      bwShape: BwShape.dashedCircle,
      matchCategories: {'remote'},
    ),
    'commercial': CategorySpec(
      key: 'commercial',
      labelTr: 'Ticari',
      colorHex: 0xFFE65100,
      iconKey: 'bag',
      bwShape: BwShape.circle,
      matchCategories: {'commercial'},
    ),
    'industry': CategorySpec(
      key: 'industry',
      labelTr: 'Sanayi',
      colorHex: 0xFF4E342E,
      iconKey: 'factory',
      bwShape: BwShape.pentagon,
      matchCategories: {'industry'},
    ),
  };

  /// Yeni özel POI ekleme formunda sunulan kısa tür seçenekleri.
  static const List<({String shortType, String category, String iconKey})>
      quickPoiPresets = [
    (shortType: 'Eczane', category: 'health', iconKey: 'cross'),
    (shortType: 'Nalbur', category: 'hardware', iconKey: 'wrench'),
    (shortType: 'Market', category: 'food', iconKey: 'bag'),
    (shortType: 'Benzinlik', category: 'fuel', iconKey: 'flame'),
    (shortType: 'Karakol', category: 'security', iconKey: 'shield'),
    (shortType: 'Sığınak', category: 'shelter', iconKey: 'shield'),
    (shortType: 'Tamirhane', category: 'auto', iconKey: 'gear'),
    (shortType: 'Kuyu', category: 'water', iconKey: 'drop'),
    (shortType: 'Teknik', category: 'tech', iconKey: 'chip'),
    (shortType: 'Gözcü', category: 'remote', iconKey: 'flag'),
  ];

  static final Map<String, CategorySpec> _chipIndex = {
    for (final spec in filterChips) spec.key: spec,
  };

  /// Verilen chip anahtarına göre filtre tanımını döner.
  static CategorySpec? findFilterChip(String key) =>
      _chipIndex[key.toLowerCase()];

  /// Verilen kategoriye göre görsel tanımı döner; bilinmiyorsa varsayılanı verir.
  static CategorySpec specForCategory(String category) {
    final normalized = category.toLowerCase();
    return byCategory[normalized] ??
        const CategorySpec(
          key: 'custom',
          labelTr: 'Özel Nokta',
          colorHex: 0xFF455A64,
          iconKey: 'flag',
          bwShape: BwShape.circle,
        );
  }
}
