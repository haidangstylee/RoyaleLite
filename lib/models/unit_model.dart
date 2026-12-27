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
  final Color primaryColor;
  final Color secondaryColor;

  /// Trạng thái động trong vòng lặp 60fps
  double deployTimer;
  double attackCooldown;
  double stunTimer;
  double hitFlashTimer;
  double attackAnimTimer;
  double riverJumpTimer;
  double walkPhase;
  double knockbackVx;
  double knockbackVy;
  double facingAngle;
  int? targetUid;
  String? targetTowerId;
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
    required this.primaryColor,
    required this.secondaryColor,
    required this.deployTimer,
    required this.facingAngle,
  })  : hp = maxHp,
        attackCooldown = 0.25,
        stunTimer = 0.0,
        hitFlashTimer = 0.0,
        attackAnimTimer = 0.0,
        riverJumpTimer = 0.0,
        walkPhase = 0.0,
        knockbackVx = 0.0,
        knockbackVy = 0.0,
        isDead = false;

  bool get isFlying => movementLayer == MovementLayer.flying;
  bool get isRanged => range > 1.8 && projectileSpeed > 0.0;
  bool get isSplash => splashRadius > 0.0;
  bool get hitsAir => targetPreference == TargetPreference.groundAndAir;
  bool get isBuildingHunter =>
      targetPreference == TargetPreference.buildingsOnly;
  bool get isDeploying => deployTimer > 0.0;
  bool get isStunned => stunTimer > 0.0;
  bool get isSwarmMember => maxHp <= 130.0;
  double get hpRatio => (hp / maxHp).clamp(0.0, 1.0);

  double distanceTo(double ox, double oy) {
    final dx = x - ox;
    final dy = y - oy;
    return sqrt(dx * dx + dy * dy);
  }

  void applyDamage(double amount) {
    if (isDead) return;
    hp -= amount;
    hitFlashTimer = 0.11;
    if (hp <= 0.0) {
      hp = 0.0;
      isDead = true;
    }
  }

  void applyStun(double duration) {
    if (isDead) return;
    if (duration > stunTimer) {
      stunTimer = duration;
    }
    if (attackCooldown < 0.35) {
      attackCooldown = 0.35;
    }
  }

  void applyKnockback(double fromX, double fromY, double strength) {
    if (isDead || strength <= 0.0) return;
    final resist = maxHp >= 1800
        ? 0.22
        : maxHp >= 900
            ? 0.55
            : 1.0;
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
