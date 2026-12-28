import 'package:flutter/material.dart';

enum TowerMotif {
  classic,
  golden,
  frost,
  inferno,
  emerald,
  obsidian,
  sakura,
  steampunk,
  cyber,
  pirate,
}

class TowerSkin {
  final String id;
  final String name;
  final String tagline;
  final TowerMotif motif;
  final Color stoneTop;
  final Color stoneWall;
  final Color archColor;
  final Color merlonColor;
  final Color trimColor;
  final Color emblemColor;
  final Color barrelColor;
  final Color barrelTrim;

  const TowerSkin({
    required this.id,
    required this.name,
    required this.tagline,
    required this.motif,
    required this.stoneTop,
    required this.stoneWall,
    required this.archColor,
    required this.merlonColor,
    required this.trimColor,
    required this.emblemColor,
    required this.barrelColor,
    required this.barrelTrim,
  });
}

class TowerSkinCatalog {
  TowerSkinCatalog._();

  static const String defaultPlayerId = 'classic';
  static const String defaultOpponentId = 'classic';

  static const List<TowerSkin> all = [
    TowerSkin(
      id: 'classic',
      name: 'Cổ điển',
      tagline: 'Thành đá xám hoàng gia',
      motif: TowerMotif.classic,
      stoneTop: Color(0xFFCBD5E1),
      stoneWall: Color(0xFF64748B),
      archColor: Color(0xFF334155),
      merlonColor: Color(0xFFF1F5F9),
      trimColor: Color(0xFF1E293B),
      emblemColor: Color(0xFFFACC15),
      barrelColor: Color(0xFF0F172A),
      barrelTrim: Color(0xFF64748B),
    ),
    TowerSkin(
      id: 'golden',
      name: 'Hoàng kim',
      tagline: 'Cẩm thạch dát vàng rực',
      motif: TowerMotif.golden,
      stoneTop: Color(0xFFFEF3C7),
      stoneWall: Color(0xFFB45309),
      archColor: Color(0xFF78350F),
      merlonColor: Color(0xFFFDE047),
      trimColor: Color(0xFF92400E),
      emblemColor: Color(0xFFFFFFFF),
      barrelColor: Color(0xFFB45309),
      barrelTrim: Color(0xFFFDE047),
    ),
    TowerSkin(
      id: 'frost',
      name: 'Băng giá',
      tagline: 'Pháo đài pha lê tuyết',
      motif: TowerMotif.frost,
      stoneTop: Color(0xFFE0F2FE),
      stoneWall: Color(0xFF0284C7),
      archColor: Color(0xFF0C4A6E),
      merlonColor: Color(0xFFFFFFFF),
      trimColor: Color(0xFF0369A1),
      emblemColor: Color(0xFFBAE6FD),
      barrelColor: Color(0xFF075985),
      barrelTrim: Color(0xFFE0F2FE),
    ),
    TowerSkin(
      id: 'inferno',
      name: 'Hỏa ngục',
      tagline: 'Hắc diện thạch dung nham',
      motif: TowerMotif.inferno,
      stoneTop: Color(0xFF57534E),
      stoneWall: Color(0xFF1C1917),
      archColor: Color(0xFFEA580C),
      merlonColor: Color(0xFFF97316),
      trimColor: Color(0xFF451A03),
      emblemColor: Color(0xFFFDE047),
      barrelColor: Color(0xFF292524),
      barrelTrim: Color(0xFFF97316),
    ),
    TowerSkin(
      id: 'emerald',
      name: 'Lục bảo',
      tagline: 'Thành đá rêu rừng cổ',
      motif: TowerMotif.emerald,
      stoneTop: Color(0xFFA7F3D0),
      stoneWall: Color(0xFF065F46),
      archColor: Color(0xFF022C22),
      merlonColor: Color(0xFF34D399),
      trimColor: Color(0xFF064E3B),
      emblemColor: Color(0xFFFDE047),
      barrelColor: Color(0xFF064E3B),
      barrelTrim: Color(0xFF6EE7B7),
    ),
    TowerSkin(
      id: 'obsidian',
      name: 'Bóng đêm',
      tagline: 'Hắc thành cổ tự tím',
      motif: TowerMotif.obsidian,
      stoneTop: Color(0xFF475569),
      stoneWall: Color(0xFF1E1B4B),
      archColor: Color(0xFF581C87),
      merlonColor: Color(0xFFC084FC),
      trimColor: Color(0xFF0F172A),
      emblemColor: Color(0xFFE879F9),
      barrelColor: Color(0xFF0F172A),
      barrelTrim: Color(0xFFE879F9),
    ),
    TowerSkin(
      id: 'sakura',
      name: 'Anh đào',
      tagline: 'Cổ tháp Á Đông hồng phấn',
      motif: TowerMotif.sakura,
      stoneTop: Color(0xFFFCE7F3),
      stoneWall: Color(0xFF9D174D),
      archColor: Color(0xFF500724),
      merlonColor: Color(0xFFF9A8D4),
      trimColor: Color(0xFF831843),
      emblemColor: Color(0xFFFDE047),
      barrelColor: Color(0xFF701A75),
      barrelTrim: Color(0xFFFBCFE8),
    ),
    TowerSkin(
      id: 'steampunk',
      name: 'Cơ khí',
      tagline: 'Động cơ đồng & bánh răng',
      motif: TowerMotif.steampunk,
      stoneTop: Color(0xFFFDBA74),
      stoneWall: Color(0xFF78350F),
      archColor: Color(0xFF451A03),
      merlonColor: Color(0xFFD97706),
      trimColor: Color(0xFF292524),
      emblemColor: Color(0xFFFEF08A),
      barrelColor: Color(0xFF44403C),
      barrelTrim: Color(0xFFF59E0B),
    ),
    TowerSkin(
      id: 'cyber',
      name: 'Công nghệ',
      tagline: 'Lõi titan đèn neon xanh',
      motif: TowerMotif.cyber,
      stoneTop: Color(0xFF334155),
      stoneWall: Color(0xFF0F172A),
      archColor: Color(0xFF0891B2),
      merlonColor: Color(0xFF22D3EE),
      trimColor: Color(0xFF0284C7),
      emblemColor: Color(0xFF67E8F9),
      barrelColor: Color(0xFF1E293B),
      barrelTrim: Color(0xFF22D3EE),
    ),
    TowerSkin(
      id: 'pirate',
      name: 'Hải tặc',
      tagline: 'Pháo đài gỗ mũi tàu',
      motif: TowerMotif.pirate,
      stoneTop: Color(0xFFD97706),
      stoneWall: Color(0xFF713F12),
      archColor: Color(0xFF1C1917),
      merlonColor: Color(0xFFFDE68A),
      trimColor: Color(0xFF451A03),
      emblemColor: Color(0xFFF8FAFC),
      barrelColor: Color(0xFF1C1917),
      barrelTrim: Color(0xFFFACC15),
    ),
  ];

  static bool isValidId(String id) {
    for (final s in all) {
      if (s.id == id) return true;
    }
    return false;
  }

  static TowerSkin byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return all.first;
  }
}
