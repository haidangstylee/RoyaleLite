import 'dart:ui';

class FloatingTextModel {
  final String text;
  final double x;
  double y;
  final Color color;
  final double fontSize;
  final double duration;
  final bool isBold;
  double elapsed;

  FloatingTextModel({
    required this.text,
    required this.x,
    required this.y,
    required this.color,
    this.fontSize = 11.5,
    this.duration = 0.72,
    this.isBold = true,
  }) : elapsed = 0.0;

  double get progress => (elapsed / duration).clamp(0.0, 1.0);
  bool get isDone => elapsed >= duration;
}
