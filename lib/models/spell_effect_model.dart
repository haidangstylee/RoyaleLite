import 'dart:ui';

enum EffectKind {
  ring,
  zapFlash,
  fireExplosion,
  arrowsRain,
  spawnPulse,
  deathBoom,
  towerCollapse,
}

class SpellEffectModel {
  final EffectKind kind;
  final double x;
  final double y;
  final double radius;
  final Color color;
  final double duration;
  double elapsed;

  SpellEffectModel({
    required this.kind,
    required this.x,
    required this.y,
    required this.radius,
    required this.color,
    required this.duration,
  }) : elapsed = 0.0;

  double get progress => (elapsed / duration).clamp(0.0, 1.0);
  bool get isDone => elapsed >= duration;
}
