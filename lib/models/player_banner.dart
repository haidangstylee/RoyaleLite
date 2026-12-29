import 'package:flutter/material.dart';

import 'ai_character.dart';
import 'card_catalog.dart';

enum BannerPattern { stripes, rays, diamonds, stars, waves }

class BannerBgStyle {
  final String id;
  final String name;
  final Color topColor;
  final Color bottomColor;
  final Color patternColor;
  final BannerPattern pattern;

  const BannerBgStyle({
    required this.id,
    required this.name,
    required this.topColor,
    required this.bottomColor,
    required this.patternColor,
    required this.pattern,
  });
}

class BannerFrameStyle {
  final String id;
  final String name;
  final Color outerColor;
  final Color innerColor;
  final Color glowColor;

  const BannerFrameStyle({
    required this.id,
    required this.name,
    required this.outerColor,
    required this.innerColor,
    required this.glowColor,
  });
}

class BannerTitleOption {
  final String id;
  final String label;

  const BannerTitleOption(this.id, this.label);
}

class PlayerBannerConfig {
  final String bgId;
  final String frameId;
  final String cardId;
  final String titleId;

  const PlayerBannerConfig({
    required this.bgId,
    required this.frameId,
    required this.cardId,
    required this.titleId,
  });

  BannerBgStyle get bg => PlayerBannerCatalog.bgById(bgId);
  BannerFrameStyle get frame => PlayerBannerCatalog.frameById(frameId);
  BannerTitleOption get title => PlayerBannerCatalog.titleById(titleId);

  PlayerBannerConfig copyWith({
    String? bgId,
    String? frameId,
    String? cardId,
    String? titleId,
  }) {
    return PlayerBannerConfig(
      bgId: bgId ?? this.bgId,
      frameId: frameId ?? this.frameId,
      cardId: cardId ?? this.cardId,
      titleId: titleId ?? this.titleId,
    );
  }
}

class PlayerBannerCatalog {
  PlayerBannerCatalog._();

  static const String playerName = 'Harry Dan';

  static const String defaultBgId = 'royal_blue';
  static const String defaultFrameId = 'royal_gold';
  static const String defaultCardId = 'pekka';
  static const String defaultTitleId = 'king_arena';

  static const List<BannerBgStyle> backgrounds = [
    BannerBgStyle(
      id: 'royal_blue',
      name: 'Hoàng gia xanh',
      topColor: Color(0xFF1D4ED8),
      bottomColor: Color(0xFF0F172A),
      patternColor: Color(0xFF60A5FA),
      pattern: BannerPattern.rays,
    ),
    BannerBgStyle(
      id: 'inferno_red',
      name: 'Dung nham',
      topColor: Color(0xFFB91C1C),
      bottomColor: Color(0xFF2B0A0A),
      patternColor: Color(0xFFF97316),
      pattern: BannerPattern.stripes,
    ),
    BannerBgStyle(
      id: 'frozen_ice',
      name: 'Băng tuyết',
      topColor: Color(0xFF0284C7),
      bottomColor: Color(0xFF0C2B42),
      patternColor: Color(0xFFBAE6FD),
      pattern: BannerPattern.diamonds,
    ),
    BannerBgStyle(
      id: 'sakura_pink',
      name: 'Anh đào',
      topColor: Color(0xFFBE185D),
      bottomColor: Color(0xFF33112B),
      patternColor: Color(0xFFF9A8D4),
      pattern: BannerPattern.stars,
    ),
    BannerBgStyle(
      id: 'imperial_gold',
      name: 'Hoàng kim',
      topColor: Color(0xFFB45309),
      bottomColor: Color(0xFF2E1A04),
      patternColor: Color(0xFFFDE047),
      pattern: BannerPattern.rays,
    ),
    BannerBgStyle(
      id: 'jade_emerald',
      name: 'Ngọc bích',
      topColor: Color(0xFF0F766E),
      bottomColor: Color(0xFF072826),
      patternColor: Color(0xFF5EEAD4),
      pattern: BannerPattern.waves,
    ),
    BannerBgStyle(
      id: 'crystal_dusk',
      name: 'Tím pha lê',
      topColor: Color(0xFF6D28D9),
      bottomColor: Color(0xFF1E103A),
      patternColor: Color(0xFFE879F9),
      pattern: BannerPattern.diamonds,
    ),
    BannerBgStyle(
      id: 'obsidian_storm',
      name: 'Bão sấm',
      topColor: Color(0xFF334155),
      bottomColor: Color(0xFF090D16),
      patternColor: Color(0xFF38BDF8),
      pattern: BannerPattern.stripes,
    ),
  ];

  static const List<BannerFrameStyle> frames = [
    BannerFrameStyle(
      id: 'royal_gold',
      name: 'Vàng hoàng kim',
      outerColor: Color(0xFFFACC15),
      innerColor: Color(0xFFFEF08A),
      glowColor: Color(0xFFF59E0B),
    ),
    BannerFrameStyle(
      id: 'classic_blue',
      name: 'Xanh cổ điển',
      outerColor: Color(0xFF38BDF8),
      innerColor: Color(0xFFBAE6FD),
      glowColor: Color(0xFF0284C7),
    ),
    BannerFrameStyle(
      id: 'crimson_fire',
      name: 'Lửa đỏ',
      outerColor: Color(0xFFEF4444),
      innerColor: Color(0xFFFCA5A5),
      glowColor: Color(0xFFDC2626),
    ),
    BannerFrameStyle(
      id: 'frost_cyan',
      name: 'Băng lam',
      outerColor: Color(0xFF67E8F9),
      innerColor: Color(0xFFE0F2FE),
      glowColor: Color(0xFF06B6D4),
    ),
    BannerFrameStyle(
      id: 'jade_green',
      name: 'Ngọc lục bảo',
      outerColor: Color(0xFF34D399),
      innerColor: Color(0xFFA7F3D0),
      glowColor: Color(0xFF059669),
    ),
    BannerFrameStyle(
      id: 'amethyst_purple',
      name: 'Tím hoàng gia',
      outerColor: Color(0xFFC084FC),
      innerColor: Color(0xFFF3E8FF),
      glowColor: Color(0xFF9333EA),
    ),
  ];

  static const List<BannerTitleOption> titles = [
    BannerTitleOption('king_arena', 'Vua Chiến Trường'),
    BannerTitleOption('tower_hunter', 'Thợ Săn Trụ'),
    BannerTitleOption('spell_master', 'Cao Thủ Phép'),
    BannerTitleOption('two_lane_legend', 'Huyền Thoại 2 Làn'),
    BannerTitleOption('royal_warlord', 'Chiến Thần Hoàng Gia'),
    BannerTitleOption('counter_pro', 'Bậc Thầy Khắc Chế'),
    BannerTitleOption('night_shadow', 'Sát Thủ Bóng Đêm'),
    BannerTitleOption('iron_fortress', 'Pháo Đài Bất Bại'),
    BannerTitleOption('blitz_king', 'Tốc Chiến Bão Táp'),
    BannerTitleOption('immortal_crown', 'Vương Giả Bất Diệt'),
  ];

  static const PlayerBannerConfig defaultConfig = PlayerBannerConfig(
    bgId: defaultBgId,
    frameId: defaultFrameId,
    cardId: defaultCardId,
    titleId: defaultTitleId,
  );

  static bool isValidBg(String id) => backgrounds.any((b) => b.id == id);
  static bool isValidFrame(String id) => frames.any((f) => f.id == id);
  static bool isValidTitle(String id) => titles.any((t) => t.id == id);
  static bool isValidCard(String id) =>
      CardCatalog.allCards.any((c) => c.id == id);

  static BannerBgStyle bgById(String id) {
    for (final b in backgrounds) {
      if (b.id == id) return b;
    }
    return backgrounds.first;
  }

  static BannerFrameStyle frameById(String id) {
    for (final f in frames) {
      if (f.id == id) return f;
    }
    return frames.first;
  }

  static BannerTitleOption titleById(String id) {
    for (final t in titles) {
      if (t.id == id) return t;
    }
    return titles.first;
  }

  /// Tạo bảng banner hiển thị cho nhân vật AI dựa trên màu & lá tủ (không lộ phong cách chơi)
  static ({
    BannerBgStyle bg,
    BannerFrameStyle frame,
    String cardId,
  }) forAiCharacter(
    AiCharacter ch, {
    required bool isBlueTeam,
  }) {
    final baseBg = isBlueTeam ? bgById('royal_blue') : bgById('inferno_red');
    final pattern = BannerPattern.values[ch.id.hashCode.abs() % BannerPattern.values.length];
    final bg = BannerBgStyle(
      id: 'ai_${ch.id}',
      name: ch.name,
      topColor: Color.lerp(baseBg.topColor, ch.color, 0.42) ?? baseBg.topColor,
      bottomColor: baseBg.bottomColor,
      patternColor: Color.lerp(ch.color, Colors.white, 0.25) ?? ch.color,
      pattern: pattern,
    );
    final frame = isBlueTeam ? frameById('classic_blue') : frameById('crimson_fire');
    final cardId = ch.signatureCards.isNotEmpty && isValidCard(ch.signatureCards.first)
        ? ch.signatureCards.first
        : defaultCardId;
    return (bg: bg, frame: frame, cardId: cardId);
  }
}
