import 'dart:ui';

enum Team { player, ai }

enum CardCategory { tank, melee, ranged, swarm, flying, spell }

enum TargetPreference { groundOnly, groundAndAir, buildingsOnly }

enum MovementLayer { ground, flying }

enum SpellKind { none, arrows, fireball, zap }

/// Thông số đơn vị con (hỗ trợ Goblin Gang gồm cả cận chiến + ném giáo)
class SubUnitSpec {
  final String unitCode;
  final int count;
  final double hp;
  final double damage;
  final double attackInterval;
  final double moveSpeed;
  final double range;
  final double radius;
  final TargetPreference targetPreference;
  final MovementLayer movementLayer;
  final double splashRadius;
  final bool isSelfSplash;
  final bool canJumpRiver;
  final double projectileSpeed;
  final double deathDamage;
  final double deathSplashRadius;
  final double deathKnockback;
  final Color accentColor;

  const SubUnitSpec({
    required this.unitCode,
    required this.count,
    required this.hp,
    required this.damage,
    required this.attackInterval,
    required this.moveSpeed,
    required this.range,
    required this.radius,
    required this.targetPreference,
    required this.movementLayer,
    this.splashRadius = 0.0,
    this.isSelfSplash = false,
    this.canJumpRiver = false,
    this.projectileSpeed = 0.0,
    this.deathDamage = 0.0,
    this.deathSplashRadius = 0.0,
    this.deathKnockback = 0.0,
    this.accentColor = const Color(0xFFFFFFFF),
  });

  bool get isRanged => range > 1.8 && projectileSpeed > 0.0;
  bool get isSplash => splashRadius > 0.0;
}

class CardModel {
  final String id;
  final String name;
  final String shortName;
  final String roleLabel;
  final int elixir;
  final CardCategory category;
  final TargetPreference targetPreference;
  final MovementLayer movementLayer;
  final SpellKind spellKind;

  /// Thông số hiển thị & đại diện chính (với lính là đơn vị đầu tiên)
  final int spawnCount;
  final double hp;
  final double damage;
  final double attackInterval;
  final double moveSpeed;
  final double range;
  final double radius;
  final double splashRadius;
  final bool isSelfSplash;
  final bool canJumpRiver;
  final double projectileSpeed;

  /// Nhóm đơn vị sinh ra khi thả lá bài (hỗ trợ lá bài hỗn hợp như Goblin Gang)
  final List<SubUnitSpec> spawns;

  /// Thông số riêng cho phép thuật
  final double spellRadius;
  final double spellTravelTime;
  final double stunDuration;
  final double knockback;
  final double crownTowerDamageRatio;

  /// Thông số nổ khi chết (Mini Golem)
  final double deathDamage;
  final double deathSplashRadius;
  final double deathKnockback;

  /// Thời gian hồi trước khi lính bắt đầu hành động sau khi thả (giây)
  final double deployTime;

  /// Màu nhận diện vector (không cần ảnh ngoài)
  final Color primaryColor;
  final Color secondaryColor;
  final String glyph;

  const CardModel({
    required this.id,
    required this.name,
    required this.shortName,
    required this.roleLabel,
    required this.elixir,
    required this.category,
    required this.targetPreference,
    required this.movementLayer,
    this.spellKind = SpellKind.none,
    required this.spawnCount,
    required this.hp,
    required this.damage,
    required this.attackInterval,
    required this.moveSpeed,
    required this.range,
    required this.radius,
    this.splashRadius = 0.0,
    this.isSelfSplash = false,
    this.canJumpRiver = false,
    this.projectileSpeed = 0.0,
    this.spawns = const [],
    this.spellRadius = 0.0,
    this.spellTravelTime = 0.0,
    this.stunDuration = 0.0,
    this.knockback = 0.0,
    this.crownTowerDamageRatio = 1.0,
    this.deathDamage = 0.0,
    this.deathSplashRadius = 0.0,
    this.deathKnockback = 0.0,
    this.deployTime = 0.85,
    required this.primaryColor,
    required this.secondaryColor,
    required this.glyph,
  });

  bool get isSpell => category == CardCategory.spell;
  bool get isFlying => movementLayer == MovementLayer.flying;
  bool get isBuildingHunter =>
      targetPreference == TargetPreference.buildingsOnly;
  bool get isSwarm => spawnCount >= 4;
  bool get isSplashUnit => !isSpell && splashRadius > 0.0;
  bool get hitsAir => targetPreference == TargetPreference.groundAndAir;

  double get dps =>
      attackInterval > 0.0 ? (damage / attackInterval) : 0.0;

  double get crownTowerSpellDamage => damage * crownTowerDamageRatio;

  String get imageAsset => 'assets/cards/$id.jpg';

  /// Màu viền khung thẻ bài theo nhóm độ hiếm / vai trò
  Color get frameColor {
    switch (category) {
      case CardCategory.tank:
        return const Color(0xFFF59E0B);
      case CardCategory.melee:
        return const Color(0xFF94A3B8);
      case CardCategory.ranged:
        return const Color(0xFFA855F7);
      case CardCategory.swarm:
        return const Color(0xFF4ADE80);
      case CardCategory.flying:
        return const Color(0xFF38BDF8);
      case CardCategory.spell:
        return const Color(0xFFFB7185);
    }
  }

  String get targetLabel {
    switch (targetPreference) {
      case TargetPreference.groundOnly:
        return 'Mặt đất';
      case TargetPreference.groundAndAir:
        return 'Đất & Bay';
      case TargetPreference.buildingsOnly:
        return 'Công trình';
    }
  }
}
