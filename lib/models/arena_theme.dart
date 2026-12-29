import 'package:flutter/material.dart';

enum ArenaPropKind {
  meadowTree,
  snowPine,
  cactus,
  lavaRock,
  sakuraTree,
  swampBush,
  autumnTree,
  jadePillar,
  palmTree,
  crystalCluster,
}

class ArenaTheme {
  final String id;
  final String name;
  final String emoji;
  final Color lightGrass;
  final Color darkGrass;
  final Color pathColor;
  final Color pathLineColor;
  final Color aiCarpet;
  final Color playerCarpet;
  final Color bankColor;
  final Color riverEdge;
  final Color riverFill;
  final Color riverWave;
  final Color wallOuter;
  final Color wallInner;
  final Color cornerStone;
  final Color towerBaseShadow;
  final Color towerBaseTop;
  final Color accentDotA;
  final Color accentDotB;
  final Color propDark;
  final Color propLight;
  final ArenaPropKind propKind;
  final bool hasRiverLilies;
  final bool hasIceCracks;
  final bool hasFireflies;

  const ArenaTheme({
    required this.id,
    required this.name,
    required this.emoji,
    required this.lightGrass,
    required this.darkGrass,
    required this.pathColor,
    required this.pathLineColor,
    required this.aiCarpet,
    required this.playerCarpet,
    required this.bankColor,
    required this.riverEdge,
    required this.riverFill,
    required this.riverWave,
    required this.wallOuter,
    required this.wallInner,
    required this.cornerStone,
    required this.towerBaseShadow,
    required this.towerBaseTop,
    required this.accentDotA,
    required this.accentDotB,
    required this.propDark,
    required this.propLight,
    required this.propKind,
    this.hasRiverLilies = false,
    this.hasIceCracks = false,
    this.hasFireflies = false,
  });
}

class ArenaThemeCatalog {
  ArenaThemeCatalog._();

  static const String randomId = 'random';

  static const List<ArenaTheme> all = [
    ArenaTheme(
      id: 'royal_meadow',
      name: 'Thảo nguyên Hoàng gia',
      emoji: '🌿',
      lightGrass: Color(0xFF66B348),
      darkGrass: Color(0xFF569E3D),
      pathColor: Color(0xFFD9BE8A),
      pathLineColor: Color(0xFFB4955F),
      aiCarpet: Color(0xFFDC2626),
      playerCarpet: Color(0xFF2563EB),
      bankColor: Color(0xFF3E6F2D),
      riverEdge: Color(0xFF1E3A5F),
      riverFill: Color(0xFF2B88C9),
      riverWave: Color(0xFF7DD3FC),
      wallOuter: Color(0xFF64748B),
      wallInner: Color(0xFF1E293B),
      cornerStone: Color(0xFFCBD5E1),
      towerBaseShadow: Color(0xFF475569),
      towerBaseTop: Color(0xFFCBD5E1),
      accentDotA: Color(0xFFFEF08A),
      accentDotB: Color(0xFFFFFFFF),
      propDark: Color(0xFF2D6A2E),
      propLight: Color(0xFF4CA844),
      propKind: ArenaPropKind.meadowTree,
    ),
    ArenaTheme(
      id: 'frozen_peak',
      name: 'Băng tuyết Hoàng gia',
      emoji: '❄️',
      lightGrass: Color(0xFFDCEEFB),
      darkGrass: Color(0xFFC6E0F5),
      pathColor: Color(0xFF9FB8CC),
      pathLineColor: Color(0xFF7B99B2),
      aiCarpet: Color(0xFFBE123C),
      playerCarpet: Color(0xFF1D4ED8),
      bankColor: Color(0xFF8AB4CE),
      riverEdge: Color(0xFF3B6E96),
      riverFill: Color(0xFF56A8DC),
      riverWave: Color(0xFFE0F2FE),
      wallOuter: Color(0xFF7C9CB5),
      wallInner: Color(0xFF274258),
      cornerStone: Color(0xFFE2F1FC),
      towerBaseShadow: Color(0xFF52718B),
      towerBaseTop: Color(0xFFE2EEF8),
      accentDotA: Color(0xFFE0F2FE),
      accentDotB: Color(0xFFBAE6FD),
      propDark: Color(0xFF2F5E73),
      propLight: Color(0xFFEAF6FF),
      propKind: ArenaPropKind.snowPine,
      hasIceCracks: true,
    ),
    ArenaTheme(
      id: 'desert_oasis',
      name: 'Sa mạc Kim tự tháp',
      emoji: '🏜️',
      lightGrass: Color(0xFFE6BE78),
      darkGrass: Color(0xFFD6AA62),
      pathColor: Color(0xFFC68D47),
      pathLineColor: Color(0xFF9B682C),
      aiCarpet: Color(0xFFB91C1C),
      playerCarpet: Color(0xFF0369A1),
      bankColor: Color(0xFF9E7B42),
      riverEdge: Color(0xFF0E6470),
      riverFill: Color(0xFF14B8A6),
      riverWave: Color(0xFF99F6E4),
      wallOuter: Color(0xFFB4854E),
      wallInner: Color(0xFF5A3E1F),
      cornerStone: Color(0xFFF3D59E),
      towerBaseShadow: Color(0xFF7A5A32),
      towerBaseTop: Color(0xFFE9CFA0),
      accentDotA: Color(0xFFFDE68A),
      accentDotB: Color(0xFFF59E0B),
      propDark: Color(0xFF2D7A47),
      propLight: Color(0xFF4CA867),
      propKind: ArenaPropKind.cactus,
    ),
    ArenaTheme(
      id: 'volcano_lava',
      name: 'Núi lửa Dung nham',
      emoji: '🌋',
      lightGrass: Color(0xFF5C4B49),
      darkGrass: Color(0xFF4C3C3A),
      pathColor: Color(0xFF7A5F57),
      pathLineColor: Color(0xFF9E4832),
      aiCarpet: Color(0xFFEF4444),
      playerCarpet: Color(0xFF2563EB),
      bankColor: Color(0xFF3A2926),
      riverEdge: Color(0xFF7F1D1D),
      riverFill: Color(0xFFEA580C),
      riverWave: Color(0xFFFDE047),
      wallOuter: Color(0xFF44403C),
      wallInner: Color(0xFF1C1917),
      cornerStone: Color(0xFF78716C),
      towerBaseShadow: Color(0xFF292524),
      towerBaseTop: Color(0xFF78716C),
      accentDotA: Color(0xFFFB923C),
      accentDotB: Color(0xFFF59E0B),
      propDark: Color(0xFF292524),
      propLight: Color(0xFFEA580C),
      propKind: ArenaPropKind.lavaRock,
    ),
    ArenaTheme(
      id: 'sakura_grove',
      name: 'Rừng Hoa Anh đào',
      emoji: '🌸',
      lightGrass: Color(0xFF7AB88E),
      darkGrass: Color(0xFF69A57C),
      pathColor: Color(0xFFE7D3CE),
      pathLineColor: Color(0xFFBE9EA0),
      aiCarpet: Color(0xFFDB2777),
      playerCarpet: Color(0xFF2563EB),
      bankColor: Color(0xFF4A7E5E),
      riverEdge: Color(0xFF33617A),
      riverFill: Color(0xFF4DA6CC),
      riverWave: Color(0xFFFCE7F3),
      wallOuter: Color(0xFF8C7A82),
      wallInner: Color(0xFF3B2F37),
      cornerStone: Color(0xFFF3DCE3),
      towerBaseShadow: Color(0xFF5D4C55),
      towerBaseTop: Color(0xFFEADDE1),
      accentDotA: Color(0xFFF9A8D4),
      accentDotB: Color(0xFFFCE7F3),
      propDark: Color(0xFFBE4B7E),
      propLight: Color(0xFFF9A8D4),
      propKind: ArenaPropKind.sakuraTree,
    ),
    ArenaTheme(
      id: 'moonlit_swamp',
      name: 'Đầm lầy Đêm trăng',
      emoji: '🌙',
      lightGrass: Color(0xFF45665E),
      darkGrass: Color(0xFF38544E),
      pathColor: Color(0xFF6C6875),
      pathLineColor: Color(0xFF504B59),
      aiCarpet: Color(0xFFDC2626),
      playerCarpet: Color(0xFF3B82F6),
      bankColor: Color(0xFF273D38),
      riverEdge: Color(0xFF1A3038),
      riverFill: Color(0xFF1F6E78),
      riverWave: Color(0xFF67E8F9),
      wallOuter: Color(0xFF4C5166),
      wallInner: Color(0xFF1E2233),
      cornerStone: Color(0xFF8C96B0),
      towerBaseShadow: Color(0xFF2B3144),
      towerBaseTop: Color(0xFF848DA4),
      accentDotA: Color(0xFFFDE047),
      accentDotB: Color(0xFFA7F3D0),
      propDark: Color(0xFF1F3B36),
      propLight: Color(0xFF3E7266),
      propKind: ArenaPropKind.swampBush,
      hasFireflies: true,
    ),
    ArenaTheme(
      id: 'autumn_woods',
      name: 'Khu rừng Mùa thu',
      emoji: '🍂',
      lightGrass: Color(0xFFA8A64E),
      darkGrass: Color(0xFF939140),
      pathColor: Color(0xFFC89D72),
      pathLineColor: Color(0xFF926640),
      aiCarpet: Color(0xFFB91C1C),
      playerCarpet: Color(0xFF1D4ED8),
      bankColor: Color(0xFF6B682C),
      riverEdge: Color(0xFF284863),
      riverFill: Color(0xFF3A7CB0),
      riverWave: Color(0xFFBAE6FD),
      wallOuter: Color(0xFF7D634E),
      wallInner: Color(0xFF38291E),
      cornerStone: Color(0xFFD6BCA1),
      towerBaseShadow: Color(0xFF574334),
      towerBaseTop: Color(0xFFD1B79E),
      accentDotA: Color(0xFFF97316),
      accentDotB: Color(0xFFFACC15),
      propDark: Color(0xFFB45309),
      propLight: Color(0xFFFB923C),
      propKind: ArenaPropKind.autumnTree,
    ),
    ArenaTheme(
      id: 'jade_temple',
      name: 'Thành trì Ngọc bích',
      emoji: '🏯',
      lightGrass: Color(0xFF62A995),
      darkGrass: Color(0xFF519280),
      pathColor: Color(0xFFCADCD3),
      pathLineColor: Color(0xFF8AA89C),
      aiCarpet: Color(0xFFE11D48),
      playerCarpet: Color(0xFF0284C7),
      bankColor: Color(0xFF376E5E),
      riverEdge: Color(0xFF124D52),
      riverFill: Color(0xFF0D9488),
      riverWave: Color(0xFF5EEAD4),
      wallOuter: Color(0xFF5B8A82),
      wallInner: Color(0xFF1B3A36),
      cornerStone: Color(0xFFB8E2D7),
      towerBaseShadow: Color(0xFF355E58),
      towerBaseTop: Color(0xFFBFDDD4),
      accentDotA: Color(0xFFF9A8D4),
      accentDotB: Color(0xFFD1FAE5),
      propDark: Color(0xFF1F6E65),
      propLight: Color(0xFF5EEAD4),
      propKind: ArenaPropKind.jadePillar,
      hasRiverLilies: true,
    ),
    ArenaTheme(
      id: 'tropical_beach',
      name: 'Bãi biển Nhiệt đới',
      emoji: '🏝️',
      lightGrass: Color(0xFFECDCAA),
      darkGrass: Color(0xFFDDC892),
      pathColor: Color(0xFFCBB17D),
      pathLineColor: Color(0xFF9F8757),
      aiCarpet: Color(0xFFEA580C),
      playerCarpet: Color(0xFF0284C7),
      bankColor: Color(0xFFBEA770),
      riverEdge: Color(0xFF0F766E),
      riverFill: Color(0xFF06B6D4),
      riverWave: Color(0xFFE0F7FA),
      wallOuter: Color(0xFF8E7A56),
      wallInner: Color(0xFF423522),
      cornerStone: Color(0xFFF4E6C5),
      towerBaseShadow: Color(0xFF8A754D),
      towerBaseTop: Color(0xFFEBE0C5),
      accentDotA: Color(0xFFFCE7F3),
      accentDotB: Color(0xFFFFFFFF),
      propDark: Color(0xFF166534),
      propLight: Color(0xFF4ADE80),
      propKind: ArenaPropKind.palmTree,
    ),
    ArenaTheme(
      id: 'crystal_dusk',
      name: 'Hoàng hôn Pha lê',
      emoji: '🔮',
      lightGrass: Color(0xFF5B568A),
      darkGrass: Color(0xFF4D4879),
      pathColor: Color(0xFF8D84A8),
      pathLineColor: Color(0xFF675D82),
      aiCarpet: Color(0xFFE11D48),
      playerCarpet: Color(0xFF38BDF8),
      bankColor: Color(0xFF39345B),
      riverEdge: Color(0xFF4A255E),
      riverFill: Color(0xFF8B5CF6),
      riverWave: Color(0xFFF5D0FE),
      wallOuter: Color(0xFF685D88),
      wallInner: Color(0xFF251F3B),
      cornerStone: Color(0xFFC4B5FD),
      towerBaseShadow: Color(0xFF3E355E),
      towerBaseTop: Color(0xFFB8ABE2),
      accentDotA: Color(0xFFF0ABFC),
      accentDotB: Color(0xFFBAE6FD),
      propDark: Color(0xFF6D28D9),
      propLight: Color(0xFFE879F9),
      propKind: ArenaPropKind.crystalCluster,
    ),
  ];

  static bool isValidId(String id) {
    if (id == randomId) return true;
    for (final t in all) {
      if (t.id == id) return true;
    }
    return false;
  }

  static ArenaTheme byId(String id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return all.first;
  }
}
