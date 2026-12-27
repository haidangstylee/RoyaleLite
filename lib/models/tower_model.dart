import 'dart:math';

import 'card_model.dart';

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

  double hp;
  bool isActive;
  double attackCooldown;
  double hitFlashTimer;
  double recoilTimer;
  double turretAngle;
  double stunTimer;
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
  })  : hp = maxHp,
        attackCooldown = 0.0,
        hitFlashTimer = 0.0,
        recoilTimer = 0.0,
        turretAngle = team == Team.player ? -pi / 2 : pi / 2,
        stunTimer = 0.0,
        isDestroyed = false;

  double get hpRatio => (hp / maxHp).clamp(0.0, 1.0);

  double distanceTo(double ox, double oy) {
    final dx = x - ox;
    final dy = y - oy;
    return sqrt(dx * dx + dy * dy);
  }

  void applyDamage(double amount) {
    if (isDestroyed) return;
    hp -= amount;
    hitFlashTimer = 0.12;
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
    if (attackCooldown < 0.35) {
      attackCooldown = 0.35;
    }
  }
}
