import 'dart:math';
import 'dart:ui';

import 'card_model.dart';

class UnitModel {
  final int uid;
  final String cardId;
  final String unitCode;
  final String glyph;
  final Team team;
  final CardCategory category;
  final TargetPreference targetPreference;
  final MovementLayer movementLayer;

  double x;
  double y;
  double hp;
  final double maxHp;
  double shieldHp;
  final double maxShieldHp;
  final double damage;
  final double attackInterval;
  final double moveSpeed;
  final double range;
  final double radius;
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
  final double chargeDistance;
  final double chargeMultiplier;
  final String? deathSpawnCardId;
  final int deathSpawnCount;
  final Color primaryColor;
  final Color secondaryColor;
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

  /// Trạng thái động trong vòng lặp 60fps
  final double totalDeployDuration;
  double deployTimer;
  double attackCooldown;
  double stunTimer;
  double freezeTimer;
  double slowTimer;
  double scorchTimer;
  double burnTimer;
  double burnTickTimer;
  double rageTimer;
  double hitFlashTimer;
  double attackAnimTimer;
  double riverJumpTimer;
  double walkPhase;
  double walkDistanceCharged;
  bool isCharged;
  bool isHidden;
  bool isStealthed;
  double stealthTimer;
  double beamChargeTime;
  double periodicTimer;
  bool spawnImpactDone;
  double beamTargetX;
  double beamTargetY;
  bool hasActiveBeam;
  double knockbackVx;
  double knockbackVy;
  double facingAngle;
  int? targetUid;
  String? targetTowerId;
  bool hasAttackedCurrentTarget;
  double leapWindupTimer;
  double leapAirTimer;
  double leapStartX;
  double leapStartY;
  double leapTargetX;
  double leapTargetY;
  int? leapTargetUid;
  String? leapTargetTowerId;
  int attackCount;
  bool isDead;

  UnitModel({
    required this.uid,
    required this.cardId,
    required this.unitCode,
    required this.glyph,
    required this.team,
    required this.category,
    required this.targetPreference,
    required this.movementLayer,
    required this.x,
    required this.y,
    required this.maxHp,
    this.shieldHp = 0.0,
    required this.damage,
    required this.attackInterval,
    required this.moveSpeed,
    required this.range,
    required this.radius,
    required this.splashRadius,
    required this.isSelfSplash,
    required this.canJumpRiver,
    required this.projectileSpeed,
    required this.deathDamage,
    required this.deathSplashRadius,
    required this.deathKnockback,
    this.deathSlowDuration = 0.0,
    this.deathBombDelay = 0.0,
    this.stealthDelay = 0.0,
    this.slowOnHitDuration = 0.0,
    this.chargeDistance = 0.0,
    this.chargeMultiplier = 1.0,
    this.deathSpawnCardId,
    this.deathSpawnCount = 0,
    required this.primaryColor,
    required this.secondaryColor,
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
    required this.deployTimer,
    double initialAttackCooldown = 0.25,
    required this.facingAngle,
  })  : hp = maxHp,
        maxShieldHp = shieldHp,
        totalDeployDuration = deployTimer,
        attackCooldown = initialAttackCooldown,
        stunTimer = 0.0,
        freezeTimer = 0.0,
        slowTimer = 0.0,
        scorchTimer = 0.0,
        burnTimer = 0.0,
        burnTickTimer = 0.0,
        rageTimer = 0.0,
        hitFlashTimer = 0.0,
        attackAnimTimer = 0.0,
        riverJumpTimer = 0.0,
        walkPhase = 0.0,
        walkDistanceCharged = 0.0,
        isCharged = false,
        isHidden = hiddenWhenIdle,
        isStealthed = stealthDelay > 0.0,
        stealthTimer = 0.0,
        beamChargeTime = 0.0,
        periodicTimer = periodicSpawnInterval * 0.55,
        spawnImpactDone = spawnDamage <= 0.0,
        beamTargetX = x,
        beamTargetY = y,
        hasActiveBeam = false,
        knockbackVx = 0.0,
        knockbackVy = 0.0,
        hasAttackedCurrentTarget = false,
        leapWindupTimer = 0.0,
        leapAirTimer = 0.0,
        leapStartX = x,
        leapStartY = y,
        leapTargetX = x,
        leapTargetY = y,
        attackCount = 0,
        isDead = false;

  bool get canLeap => jumpMaxRange > 0.0 && jumpAirDuration > 0.0;
  bool get isJumpWindup => leapWindupTimer > 0.0;
  bool get isLeaping => leapAirTimer > 0.0;
  bool get isDashing => isLeaping && isDashLeap;
  bool get isUntargetable => isHidden || isDashing || isStealthed;
  double get leapProgress => jumpAirDuration > 0.0
      ? (1.0 - (leapAirTimer / jumpAirDuration)).clamp(0.0, 1.0)
      : 0.0;
  double get windupProgress => jumpWindupDuration > 0.0
      ? (1.0 - (leapWindupTimer / jumpWindupDuration)).clamp(0.0, 1.0)
      : 0.0;

  bool get isFlying => movementLayer == MovementLayer.flying;
  bool get isRanged => range > 1.8 && projectileSpeed > 0.0;
  bool get isSplash => splashRadius > 0.0;
  bool get hitsAir => targetPreference == TargetPreference.groundAndAir;
  bool get isBuildingHunter =>
      targetPreference == TargetPreference.buildingsOnly;
  bool get isDeploying => deployTimer > 0.0;
  double get deployProgress => totalDeployDuration > 0.0
      ? (1.0 - (deployTimer / totalDeployDuration)).clamp(0.0, 1.0)
      : 1.0;
  bool get isStunned => stunTimer > 0.0;
  bool get isFrozen => freezeTimer > 0.0;
  bool get isSlowed => slowTimer > 0.0;
  bool get isScorched => scorchTimer > 0.0;
  bool get isBurning => burnTimer > 0.0;
  bool get isRaged => rageTimer > 0.0;
  bool get hasShield => shieldHp > 0.0;
  bool get isSwarmMember => maxHp <= 130.0;
  double get hpRatio => (hp / maxHp).clamp(0.0, 1.0);
  double get shieldRatio =>
      maxShieldHp > 0.0 ? (shieldHp / maxShieldHp).clamp(0.0, 1.0) : 0.0;

  double get effectiveMoveSpeed {
    var spd = moveSpeed;
    if (isCharged) spd *= 1.48;
    if (isSlowed) spd *= 0.65;
    if (isRaged) spd *= 1.35;
    return spd;
  }

  double get effectiveAttackSpeedMultiplier {
    var m = 1.0;
    if (isSlowed) m *= 0.68;
    if (isRaged) m *= 1.35;
    return m;
  }

  double distanceTo(double ox, double oy) {
    final dx = x - ox;
    final dy = y - oy;
    return sqrt(dx * dx + dy * dy);
  }

  /// Trả về `true` nếu khiên vừa bị phá vỡ trong đòn này (để phát SFX vỡ khiên)
  bool applyDamage(double amount) {
    if (isDead) return false;
    hitFlashTimer = 0.11;
    if (shieldHp > 0.0) {
      shieldHp -= amount;
      if (shieldHp <= 0.0) {
        shieldHp = 0.0;
        return true; // shield broke!
      }
      return false;
    }
    hp -= amount;
    if (hp <= 0.0) {
      hp = 0.0;
      isDead = true;
    }
    return false;
  }

  void applyStun(double duration) {
    if (isDead) return;
    if (duration > stunTimer) {
      stunTimer = duration;
    }
    isCharged = false;
    walkDistanceCharged = 0.0;
    beamChargeTime = 0.0;
    hasActiveBeam = false;
    targetUid = null;
    targetTowerId = null;
    hasAttackedCurrentTarget = false;
    if (attackCooldown < 0.35) {
      attackCooldown = 0.35;
    }
  }

  void applyFreeze(double duration) {
    if (isDead) return;
    if (duration > freezeTimer) {
      freezeTimer = duration;
    }
    isCharged = false;
    walkDistanceCharged = 0.0;
    beamChargeTime = 0.0;
    hasActiveBeam = false;
    targetUid = null;
    targetTowerId = null;
    hasAttackedCurrentTarget = false;
  }

  void applySlow(double duration) {
    if (isDead) return;
    if (duration > slowTimer) {
      slowTimer = duration;
    }
  }

  void applyScorch(double duration) {
    if (isDead) return;
    if (duration > scorchTimer) {
      scorchTimer = duration;
    }
  }

  void applyBurn(double duration) {
    if (isDead) return;
    if (duration > burnTimer) {
      burnTimer = duration;
    }
  }

  void applyRage(double duration) {
    if (isDead) return;
    if (duration > rageTimer) {
      rageTimer = duration;
    }
  }

  void applyKnockback(
    double fromX,
    double fromY,
    double strength, {
    bool forceHeavy = false,
  }) {
    if (isDead || isBuilding || strength <= 0.0) return;
    final resist = forceHeavy
        ? 1.0
        : (maxHp >= 1800
            ? 0.22
            : maxHp >= 900
                ? 0.55
                : 1.0);
    final dx = x - fromX;
    final dy = y - fromY;
    final len = sqrt(dx * dx + dy * dy);
    final nx = len > 0.001 ? dx / len : 0.0;
    final ny = len > 0.001 ? dy / len : (team == Team.player ? 1.0 : -1.0);
    final impulse = strength * resist * 5.2;
    knockbackVx += nx * impulse;
    knockbackVy += ny * impulse;
  }
}
