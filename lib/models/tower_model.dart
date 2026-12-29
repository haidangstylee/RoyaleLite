import 'dart:math';

import 'card_model.dart';
import 'tower_skin.dart';

enum TowerType { princess, king }

class TowerModel {
  final String id;
  final Team team;
  final TowerType type;
  final int lane;
  final double x;
  final double y;
  final double radius;
  final double maxHp;
  final double damage;
  final double attackInterval;
  final double range;
  final QueenTowerMode queenMode;

  double hp;
  bool isActive;
  double attackCooldown;
  double hitFlashTimer;
  double recoilTimer;
  double kingActivateTimer;
  double turretAngle;
  double stunTimer;
  double freezeTimer;
  double slowTimer;
  double rageTimer;
  int? targetUid;
  bool hasAttackedCurrentTarget;
  bool isDestroyed;

  TowerModel({
    required this.id,
    required this.team,
    required this.type,
    required this.lane,
    required this.x,
    required this.y,
    required this.radius,
    required this.maxHp,
    required this.damage,
    required this.attackInterval,
    required this.range,
    required this.isActive,
    this.queenMode = QueenTowerMode.classic,
  })  : hp = maxHp,
        attackCooldown = 0.0,
        hitFlashTimer = 0.0,
        recoilTimer = 0.0,
        kingActivateTimer = 0.0,
        turretAngle = team == Team.player ? -pi / 2 : pi / 2,
        stunTimer = 0.0,
        freezeTimer = 0.0,
        slowTimer = 0.0,
        rageTimer = 0.0,
        hasAttackedCurrentTarget = false,
        isDestroyed = false;

  double get hpRatio => (hp / maxHp).clamp(0.0, 1.0);
  bool get isFrozen => freezeTimer > 0.0;
  bool get isSlowed => slowTimer > 0.0;
  bool get isRaged => rageTimer > 0.0;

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

  void applyDamage(double amount) {
    if (isDestroyed) return;
    hp -= amount;
    hitFlashTimer = 0.12;
    if (!isActive && type == TowerType.king) {
      kingActivateTimer = 0.45;
    }
    isActive = true;
    if (hp <= 0.0) {
      hp = 0.0;
      isDestroyed = true;
    }
  }

  void applyStun(double duration) {
    if (isDestroyed) return;
    if (duration > stunTimer) {
      stunTimer = duration;
    }
    targetUid = null;
    hasAttackedCurrentTarget = false;
    if (attackCooldown < 0.35) {
      attackCooldown = 0.35;
    }
  }

  void applyFreeze(double duration) {
    if (isDestroyed) return;
    if (duration > freezeTimer) {
      freezeTimer = duration;
    }
    targetUid = null;
    hasAttackedCurrentTarget = false;
  }

  void applySlow(double duration) {
    if (isDestroyed) return;
    if (duration > slowTimer) {
      slowTimer = duration;
    }
  }

  void applyRage(double duration) {
    if (isDestroyed) return;
    if (duration > rageTimer) {
      rageTimer = duration;
    }
  }
}
