import 'dart:ui';

import 'card_model.dart';

enum EffectKind {
  ring,
  zapFlash,
  zapArc,
  fireExplosion,
  fireRing,
  arrowsRain,
  spawnPulse,
  deathBoom,
  towerCollapse,
  freezeBlast,
  frostNova,
  shieldBreak,
  chargeBurst,
  slashArc,
  spinSlash,
  impactStar,
  rageBurst,
  poisonCloud,
  hitSparks,
}

class SpellEffectModel {
  final EffectKind kind;
  final double x;
  final double y;
  final double radius;
  final Color color;
  final double duration;
  final double angle;
  final double endX;
  final double endY;
  double elapsed;

  SpellEffectModel({
    required this.kind,
    required this.x,
    required this.y,
    required this.radius,
    required this.color,
    required this.duration,
    this.angle = 0.0,
    this.endX = 0.0,
    this.endY = 0.0,
  }) : elapsed = 0.0;

  double get progress => (elapsed / duration).clamp(0.0, 1.0);
  bool get isDone => elapsed >= duration;
}

enum ZoneKind { rage, poison, tornado, deathBomb }

/// Vùng phép duy trì theo thời gian (Rage tăng tốc đồng minh, Poison rút máu địch)
class ActiveSpellZone {
  final ZoneKind kind;
  final Team team;
  final double x;
  final double y;
  final double radius;
  final double duration;
  final double damagePerTick;
  final double crownTowerRatio;
  final double knockback;
  double elapsed;
  double tickTimer;

  ActiveSpellZone({
    required this.kind,
    required this.team,
    required this.x,
    required this.y,
    required this.radius,
    required this.duration,
    this.damagePerTick = 0.0,
    this.crownTowerRatio = 0.35,
    this.knockback = 0.0,
  })  : elapsed = 0.0,
        tickTimer = 0.0;

  double get progress => (elapsed / duration).clamp(0.0, 1.0);
  bool get isDone => elapsed >= duration;
}
