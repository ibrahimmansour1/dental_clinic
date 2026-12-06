// GENERATED from prototype data/skins.json. Do not edit by hand.
import 'dart:ui';

enum SkinGroup { classic, pastel, luxe }

class Skin {
  final String key, nameAr, nameEn; final SkinGroup group;
  final Color accent, accentDark, bg, bgDark; final Color? ink;
  const Skin(this.key, this.nameAr, this.nameEn, this.group, this.accent, this.accentDark, this.bg, this.bgDark, [this.ink]);
  /// Luxe skins are dark-only (the prototype forces dark mode for them).
  bool get darkOnly => group == SkinGroup.luxe;
}

Color _c(String h) => Color(int.parse('FF${h.substring(1)}', radix: 16));

final List<Skin> kSkins = [
  Skin('teal', 'تركواز', 'Teal', SkinGroup.classic, _c('#0b7a83'), _c('#52d3da'), _c('#edf4f4'), _c('#0a181b')),
  Skin('royal', 'ملكي', 'Royal', SkinGroup.classic, _c('#2f55d4'), _c('#8eaaff'), _c('#eef1fa'), _c('#0c1124')),
  Skin('emerald', 'زمردي', 'Emerald', SkinGroup.classic, _c('#1b7f4f'), _c('#62d79d'), _c('#eef5f0'), _c('#0a1a11')),
  Skin('plum', 'بنفسجي', 'Plum', SkinGroup.classic, _c('#7a3fa0'), _c('#cba0ee'), _c('#f3eff7'), _c('#150f1b')),
  Skin('bronze', 'برونزي', 'Bronze', SkinGroup.classic, _c('#9c5a0b'), _c('#f2b862'), _c('#f6f1e8'), _c('#181208')),
  Skin('graphite', 'جرافيت', 'Graphite', SkinGroup.classic, _c('#34454d'), _c('#b4c8d0'), _c('#f0f2f3'), _c('#0f1214')),
  Skin('rose', 'وردي', 'Rose', SkinGroup.classic, _c('#b83a6b'), _c('#ff9cc0'), _c('#f8eef2'), _c('#1a0d13')),
  Skin('ocean', 'محيطي', 'Ocean', SkinGroup.classic, _c('#0a6fa8'), _c('#6cc4f5'), _c('#edf5fa'), _c('#08161f')),
  Skin('sage', 'أخضر هادئ', 'Sage', SkinGroup.classic, _c('#5f7f5a'), _c('#b2d6a8'), _c('#f0f4ee'), _c('#10170f')),
  Skin('coral', 'مرجاني', 'Coral', SkinGroup.classic, _c('#d1553f'), _c('#ffa08c'), _c('#f9efec'), _c('#1c0f0c')),
  Skin('indigo', 'نيلي', 'Indigo', SkinGroup.classic, _c('#4b3fb5'), _c('#a99cff'), _c('#f0eff9'), _c('#0f0d22')),
  Skin('sand', 'رملي', 'Sand', SkinGroup.classic, _c('#8a6d3b'), _c('#e6c88f'), _c('#f6f2ea'), _c('#17130b')),
  Skin('crimson', 'قرمزي', 'Crimson', SkinGroup.classic, _c('#b3262e'), _c('#ff8a8f'), _c('#f8eeee'), _c('#1b0c0d')),
  Skin('steel', 'فولاذي', 'Steel', SkinGroup.classic, _c('#4a6a85'), _c('#a8c6e0'), _c('#eff3f6'), _c('#0d1319')),
  Skin('p-sun', 'أبيض وأصفر', 'White & Yellow', SkinGroup.pastel, _c('#b98900'), _c('#ffd666'), _c('#fffbea'), _c('#1a1500')),
  Skin('p-lemon', 'ليموني', 'Lemon', SkinGroup.pastel, _c('#7d8a12'), _c('#d9e56b'), _c('#fbfcea'), _c('#14160a')),
  Skin('p-peach', 'خوخي', 'Peach', SkinGroup.pastel, _c('#d9744a'), _c('#ffb394'), _c('#fff3ec'), _c('#1c0f09')),
  Skin('p-mint', 'نعناعي', 'Mint', SkinGroup.pastel, _c('#1f9d7a'), _c('#7fe3c4'), _c('#eefaf5'), _c('#08171a')),
  Skin('p-lav', 'لافندر', 'Lavender', SkinGroup.pastel, _c('#7b5cc4'), _c('#c3acff'), _c('#f4f0fc'), _c('#120e1d')),
  Skin('p-sky', 'سماوي فاتح', 'Light Sky', SkinGroup.pastel, _c('#1e88c9'), _c('#7cc7f5'), _c('#eef7fd'), _c('#08141c')),
  Skin('p-blush', 'بينك هادي', 'Soft Pink', SkinGroup.pastel, _c('#c2577a'), _c('#ffa7c2'), _c('#fdf0f4'), _c('#1a0c12')),
  Skin('p-ivory', 'عاجي وذهبي', 'Ivory & Gold', SkinGroup.pastel, _c('#a07d1c'), _c('#e8cd7a'), _c('#fbf7ec'), _c('#17130a')),
  Skin('p-pist', 'فستقي', 'Pistachio', SkinGroup.pastel, _c('#6b8f3a'), _c('#bfe08a'), _c('#f4f8ea'), _c('#0f1608')),
  Skin('p-lilac', 'ليلكي', 'Lilac', SkinGroup.pastel, _c('#9a58b5'), _c('#dba6f0'), _c('#f8eefc'), _c('#170d1c')),
  Skin('p-apricot', 'مشمشي', 'Apricot', SkinGroup.pastel, _c('#d98a1f'), _c('#ffc977'), _c('#fff6e6'), _c('#1b1204')),
  Skin('p-glass', 'أخضر بحري', 'Sea Glass', SkinGroup.pastel, _c('#2f8f8b'), _c('#86dcd7'), _c('#eef8f7'), _c('#071716')),
  Skin('p-cloud', 'أبيض وأزرق', 'White & Blue', SkinGroup.pastel, _c('#3568d4'), _c('#9db9ff'), _c('#f5f8ff'), _c('#0b1022')),
  Skin('p-terra', 'طوبي', 'Terracotta', SkinGroup.pastel, _c('#b4573a'), _c('#f0a58c'), _c('#fbf1ec'), _c('#1a0e09')),
  Skin('p-honey', 'عسلي', 'Honey', SkinGroup.pastel, _c('#c27c0e'), _c('#f5c46b'), _c('#fff8e8'), _c('#1a1103')),
  Skin('p-cw', 'أبيض ومرجاني', 'White & Coral', SkinGroup.pastel, _c('#e0553f'), _c('#ff9b88'), _c('#fff5f2'), _c('#1c0e0b')),
  Skin('p-olive', 'زيتوني وكريمي', 'Olive & Cream', SkinGroup.pastel, _c('#6f7a3a'), _c('#c9d487'), _c('#f8f6ea'), _c('#13150a')),
  Skin('p-rg', 'روز جولد فاتح', 'Light Rose Gold', SkinGroup.pastel, _c('#b5736a'), _c('#efb6ac'), _c('#fdf4f2'), _c('#1a0f0d')),
  Skin('p-pearl', 'لؤلؤي', 'Pearl', SkinGroup.pastel, _c('#5d6b7a'), _c('#b9c6d3'), _c('#f7f8fa'), _c('#101316')),
  Skin('p-turq', 'أبيض وفيروزي', 'White & Turquoise', SkinGroup.pastel, _c('#0aa5a5'), _c('#6fe3e0'), _c('#effbfb'), _c('#071819')),
  Skin('p-orange', 'أبيض وبرتقالي', 'White & Orange', SkinGroup.pastel, _c('#e0731a'), _c('#ffb26b'), _c('#fff4e8'), _c('#1c0f03')),
  Skin('p-yg', 'أصفر وأخضر', 'Yellow & Green', SkinGroup.pastel, _c('#8a9a1a'), _c('#e2ee6e'), _c('#fafbe8'), _c('#141706')),
  Skin('p-yb', 'أصفر وأزرق', 'Yellow & Blue', SkinGroup.pastel, _c('#2f6fb0'), _c('#f5d768'), _c('#fffbe6'), _c('#0b1220')),
  Skin('p-pg', 'وردي وأخضر', 'Pink & Green', SkinGroup.pastel, _c('#c25a86'), _c('#9fe0b8'), _c('#fbf1f5'), _c('#0f1a14')),
  Skin('nx-gold', 'أسود وذهبي', 'Black & Gold', SkinGroup.luxe, _c('#d4af37'), _c('#d4af37'), _c('#0b0b0c'), _c('#0b0b0c'),_c('#f3ecd9')),
  Skin('nx-turq', 'أسود وفيروزي', 'Black & Turquoise', SkinGroup.luxe, _c('#2dd4c4'), _c('#2dd4c4'), _c('#08090a'), _c('#08090a'),_c('#e6f4f2')),
  Skin('nx-rose', 'أسود وروز جولد', 'Black & Rose Gold', SkinGroup.luxe, _c('#e0a899'), _c('#e0a899'), _c('#0c0909'), _c('#0c0909'),_c('#f6e9e4')),
  Skin('nx-emer', 'أسود وزمردي', 'Black & Emerald', SkinGroup.luxe, _c('#3ddc97'), _c('#3ddc97'), _c('#080b09'), _c('#080b09'),_c('#e5f3ec')),
  Skin('nx-silver', 'أسود وفضي', 'Black & Silver', SkinGroup.luxe, _c('#c9ced6'), _c('#c9ced6'), _c('#0a0a0b'), _c('#0a0a0b'),_c('#eef0f3')),
  Skin('nx-copper', 'أسود ونحاسي', 'Black & Copper', SkinGroup.luxe, _c('#d98a54'), _c('#d98a54'), _c('#0d0907'), _c('#0d0907'),_c('#f3e6dc')),
  Skin('nx-violet', 'أسود وبنفسجي', 'Black & Violet', SkinGroup.luxe, _c('#b794f6'), _c('#b794f6'), _c('#0a080d'), _c('#0a080d'),_c('#eee8f8')),
  Skin('nx-ruby', 'أسود وياقوتي', 'Black & Ruby', SkinGroup.luxe, _c('#f0566a'), _c('#f0566a'), _c('#0d0708'), _c('#0d0708'),_c('#f6e6e8')),
  Skin('nx-sapph', 'أسود وأزرق ملكي', 'Black & Sapphire', SkinGroup.luxe, _c('#5aa9ff'), _c('#5aa9ff'), _c('#07090d'), _c('#07090d'),_c('#e6eef9')),
  Skin('nx-champ', 'أسود وشامبانيا', 'Black & Champagne', SkinGroup.luxe, _c('#e8d5a8'), _c('#e8d5a8'), _c('#0c0b09'), _c('#0c0b09'),_c('#f5efe2')),
  Skin('nx-orange', 'جرافيت وبرتقالي', 'Graphite & Orange', SkinGroup.luxe, _c('#ff9142'), _c('#ff9142'), _c('#0e0f11'), _c('#0e0f11'),_c('#f1ece6')),
  Skin('nv-gold', 'كحلي وذهبي', 'Navy & Gold', SkinGroup.luxe, _c('#e0b84f'), _c('#e0b84f'), _c('#070d1a'), _c('#070d1a'),_c('#e9edf6')),
  Skin('nv-cyan', 'كحلي وسماوي', 'Navy & Cyan', SkinGroup.luxe, _c('#35d0e8'), _c('#35d0e8'), _c('#06101c'), _c('#06101c'),_c('#e3f1f6')),
  Skin('bg-gold', 'عنابي وذهبي', 'Burgundy & Gold', SkinGroup.luxe, _c('#d9b45a'), _c('#d9b45a'), _c('#170a0e'), _c('#170a0e'),_c('#f5e8e3')),
  Skin('fr-gold', 'أخضر غامق وذهبي', 'Forest & Gold', SkinGroup.luxe, _c('#d6b25a'), _c('#d6b25a'), _c('#07130d'), _c('#07130d'),_c('#e9f1ea')),
  Skin('es-cream', 'بني وكريمي', 'Espresso & Cream', SkinGroup.luxe, _c('#e6cfa8'), _c('#e6cfa8'), _c('#14100d'), _c('#14100d'),_c('#f3ebe0')),
  Skin('pl-gold', 'برقوقي وذهبي', 'Plum & Gold', SkinGroup.luxe, _c('#d9b56a'), _c('#d9b56a'), _c('#120a17'), _c('#120a17'),_c('#f0e8f5')),
  Skin('mn-mint', 'ليلي ونعناعي', 'Midnight & Mint', SkinGroup.luxe, _c('#6ee7c8'), _c('#6ee7c8'), _c('#071512'), _c('#071512'),_c('#e3f4ef')),
];
