import 'dart:ui';

import 'card_model.dart';

enum DecalKind { scorch, frost, poisonStain, rubble }

/// Vết lưu lại ngắn trên mặt cỏ sau phép thuật / vụ nổ / sập tháp
class GroundDecal {
  final DecalKind kind;
  final double x;
  final double y;
  final double radius;
  final double duration;
  final Team? team;
  double elapsed;

  GroundDecal({
    required this.kind,
    required this.x,
    required this.y,
    required this.radius,
    required this.duration,
    this.team,
  }) : elapsed = 0.0;

  double get progress => (elapsed / duration).clamp(0.0, 1.0);
  bool get isDone => elapsed >= duration;
}

enum ParticleShape { circle, spark, shard, square }

/// Hạt hiệu ứng (lửa, mảnh đá, mảnh băng, pháo hoa ăn mừng, tia điện, mảnh giáp)
class VfxParticle {
  final ParticleShape shape;
  double x;
  double y;
  double vx;
  double vy;
  double size;
  final Color color;
  final double duration;
  final double gravity;
  final double drag;
  double elapsed;

  VfxParticle({
    required this.shape,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.duration,
    this.gravity = 0.0,
    this.drag = 0.92,
  }) : elapsed = 0.0;

  double get progress => (elapsed / duration).clamp(0.0, 1.0);
  bool get isDone => elapsed >= duration;
}
