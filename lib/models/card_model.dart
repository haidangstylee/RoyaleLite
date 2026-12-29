import 'dart:ui';

enum Team { player, ai }

enum CardCategory { tank, melee, ranged, swarm, flying, spell, building }

enum TargetPreference { groundOnly, groundAndAir, buildingsOnly }

enum MovementLayer { ground, flying }

enum SpellKind { none, arrows, fireball, zap, freeze, rage, poison, log, tornado }

/// Thông số đơn vị con (hỗ trợ Goblin Gang hỗn hợp, Battle Ram thả quân khi vỡ,
/// Prince đột kích x2, Dark Prince có khiên, Ice Wizard/Ice Golem làm chậm...)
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
  final double deathSlowDuration;
  final double deathBombDelay;
  final double stealthDelay;
  final double slowOnHitDuration;
  final double shieldHp;
  final double chargeDistance;
  final double chargeMultiplier;
  final String? deathSpawnCardId;
  final int deathSpawnCount;
  final Color accentColor;
  final bool isBuilding;
  final double lifetime;
  final double minRange;
  final bool hiddenWhenIdle;
  final bool rampDamage;
  final double reflectDamage;
  final double reflectRadius;
  final double reflectStunDuration;
  final bool suicideSplash;
  final double deathRageDuration;
  final double deathElixirBonus;
  final double periodicSpawnInterval;
  final String? periodicSpawnUnitCode;
  final int periodicSpawnCount;
  final double periodicElixirGain;
  final double spawnDamage;
  final double spawnSplashRadius;
  final double freezeOnHitDuration;
  final double jumpMinRange;
  final double jumpMaxRange;
  final double jumpWindupDuration;
  final double jumpAirDuration;
  final double jumpDamageMultiplier;
  final double jumpSplashRadius;
  final bool isDashLeap;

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
    this.deathSlowDuration = 0.0,
    this.deathBombDelay = 0.0,
    this.stealthDelay = 0.0,
    this.slowOnHitDuration = 0.0,
    this.shieldHp = 0.0,
    this.chargeDistance = 0.0,
    this.chargeMultiplier = 1.0,
    this.deathSpawnCardId,
    this.deathSpawnCount = 0,
    this.accentColor = const Color(0xFFFFFFFF),
    this.isBuilding = false,
    this.lifetime = 0.0,
    this.minRange = 0.0,
    this.hiddenWhenIdle = false,
    this.rampDamage = false,
    this.reflectDamage = 0.0,
    this.reflectRadius = 0.0,
    this.reflectStunDuration = 0.0,
    this.suicideSplash = false,
    this.deathRageDuration = 0.0,
    this.deathElixirBonus = 0.0,
    this.periodicSpawnInterval = 0.0,
    this.periodicSpawnUnitCode,
    this.periodicSpawnCount = 0,
    this.periodicElixirGain = 0.0,
    this.spawnDamage = 0.0,
    this.spawnSplashRadius = 0.0,
    this.freezeOnHitDuration = 0.0,
    this.jumpMinRange = 0.0,
    this.jumpMaxRange = 0.0,
    this.jumpWindupDuration = 0.0,
    this.jumpAirDuration = 0.0,
    this.jumpDamageMultiplier = 1.0,
    this.jumpSplashRadius = 0.0,
    this.isDashLeap = false,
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

  final List<SubUnitSpec> spawns;

  /// Thông số phép thuật
  final double spellRadius;
  final double spellTravelTime;
  final double stunDuration;
  final double freezeDuration;
  final double spellDuration; // cho Rage / Poison vùng tồn tại lâu
  final double knockback;
  final double crownTowerDamageRatio;

  /// Thông số đặc biệt
  final double deathDamage;
  final double deathSplashRadius;
  final double deathKnockback;
  final double shieldHp;
  final double chargeMultiplier;
  final double slowOnHitDuration;
  final double deployTime;
  final double lifetime;
  final double pullDuration;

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
    this.freezeDuration = 0.0,
    this.spellDuration = 0.0,
    this.knockback = 0.0,
    this.crownTowerDamageRatio = 1.0,
    this.deathDamage = 0.0,
    this.deathSplashRadius = 0.0,
    this.deathKnockback = 0.0,
    this.shieldHp = 0.0,
    this.chargeMultiplier = 1.0,
    this.slowOnHitDuration = 0.0,
    this.deployTime = 0.85,
    this.lifetime = 0.0,
    this.pullDuration = 0.0,
    required this.primaryColor,
    required this.secondaryColor,
    required this.glyph,
  });

  bool get isSpell => category == CardCategory.spell;
  bool get isBuilding => category == CardCategory.building;
  bool get isFlying => movementLayer == MovementLayer.flying;
  bool get isBuildingHunter =>
      targetPreference == TargetPreference.buildingsOnly;
  bool get isSwarm => spawnCount >= 4;
  bool get isSplashUnit => !isSpell && splashRadius > 0.0;
  bool get hitsAir => targetPreference == TargetPreference.groundAndAir;

  double get dps => attackInterval > 0.0 ? (damage / attackInterval) : 0.0;
  double get crownTowerSpellDamage => damage * crownTowerDamageRatio;

  /// Thẻ càng nhiều Elixir → thời gian xuất hiện (triệu hồi) càng lâu.
  double get effectiveDeployTime {
    if (isSpell) return 0.0;
    return 0.45 + (elixir - 1) * 0.32;
  }

  /// Độ trễ trước đòn đánh/chiêu đầu tiên sau khi xuất hiện (tăng theo Elixir).
  double get firstAttackDelay {
    if (isSpell) return 0.0;
    return (elixir * 0.14).clamp(0.20, 1.05);
  }

  /// Phép thuật / bình thuốc càng nhiều Elixir → thời gian bay & chờ kích hoạt càng rõ rệt.
  double get effectiveSpellTravelTime {
    if (!isSpell) return 0.0;
    final scaled = 0.55 + (elixir - 1) * 0.30;
    return scaled > spellTravelTime ? scaled : spellTravelTime;
  }

  String get imageAsset => 'assets/cards/$id.jpg';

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
      case CardCategory.building:
        return const Color(0xFF14B8A6);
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
