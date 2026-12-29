import 'dart:ui';

import 'card_model.dart';

enum ProjectileKind {
  arrow,
  towerShot,
  spear,
  magicOrb,
  fireBreath,
  iceShard,
  bomb,
  dart,
  cannonBall,
  mortarShell,
  xbowBolt,
  boomerangAxe,
  pellet,
  spellArrows,
  spellFireball,
  spellFreeze,
  spellRage,
  spellPoison,
  spellLog,
  spellTornado,
}

class ProjectileModel {
  final int uid;
  final Team team;
  final ProjectileKind kind;
  final Color color;
  final double startX;
  final double startY;
  double x;
  double y;
  double targetX;
  double targetY;
  final double speed;
  final double damage;
  final double splashRadius;
  final double knockback;
  final double stunDuration;
  final double freezeDuration;
  final double slowDuration;
  final double zoneDuration;
  final double crownTowerDamageRatio;
  final bool isSpell;
  final double travelDuration;
  double elapsed;
  final int? targetUid;
  final String? targetTowerId;
  final int? sourceUid;
  final String? sourceTowerId;
  final double maxRange;
  final Set<int>? sharedReflectOnce;
  int boomerangPhase;
  double phaseTimer;
  final Set<int> hitUnitIds = <int>{};
  final Set<String> hitTowerIds = <String>{};
  bool isDone;

  ProjectileModel({
    required this.uid,
    required this.team,
    required this.kind,
    required this.color,
    required this.startX,
    required this.startY,
    required this.targetX,
    required this.targetY,
    required this.speed,
    required this.damage,
    this.splashRadius = 0.0,
    this.knockback = 0.0,
    this.stunDuration = 0.0,
    this.freezeDuration = 0.0,
    this.slowDuration = 0.0,
    this.zoneDuration = 0.0,
    this.crownTowerDamageRatio = 1.0,
    this.isSpell = false,
    this.travelDuration = 0.0,
    this.targetUid,
    this.targetTowerId,
    this.sourceUid,
    this.sourceTowerId,
    this.maxRange = 0.0,
    this.sharedReflectOnce,
  })  : x = startX,
        y = startY,
        elapsed = 0.0,
        boomerangPhase = 0,
        phaseTimer = 0.0,
        isDone = false;

  bool get isBoomerang => kind == ProjectileKind.boomerangAxe;

  double get progress =>
      travelDuration > 0.0 ? (elapsed / travelDuration).clamp(0.0, 1.0) : 0.0;
}
