import 'dart:math';

import 'package:flutter/material.dart';

import '../models/card_model.dart';
import 'unit_25d_painter.dart';

/// Hiển thị mặt thẻ bài đồng bộ 100% với nhân vật / phép thuật 2.5D trên sân đấu.
/// Được bọc trong RepaintBoundary để giữ 60fps mượt trên iPhone 6s.
class CardArtView extends StatelessWidget {
  final CardModel card;

  const CardArtView({
    super.key,
    required this.card,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _CardArtPainter(card: card),
        size: Size.infinite,
      ),
    );
  }
}

class _CardArtPainter extends CustomPainter {
  final CardModel card;
  final Paint _fill = Paint()..style = PaintingStyle.fill;
  final Paint _stroke = Paint()..style = PaintingStyle.stroke;
  late final Unit25dPainter _unitPainter = Unit25dPainter(_fill, _stroke);

  _CardArtPainter({required this.card});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final rect = Offset.zero & size;

    // 1. Nền 2.5D theo chủ đề thẻ bài
    _drawBackdrop(canvas, rect, size);

    // 2. Vẽ phép thuật / bình thuốc hoặc đúng nhân vật Unit25dPainter giống trên sân
    if (card.isSpell) {
      _drawSpellArt(canvas, size);
      return;
    }

    final unitCode =
        card.spawns.isNotEmpty ? card.spawns.first.unitCode : card.id;
    final cx = size.width * 0.5;
    final baseDim = min(size.width, size.height);

    // Bầy đàn / nhóm hiển thị đội hình thu nhỏ giống lúc thả trên sân
    if (card.id == 'skeleton_army') {
      _drawGroundShadow(canvas, cx - baseDim * 0.24, size.height * 0.78, baseDim * 0.24);
      _drawGroundShadow(canvas, cx + baseDim * 0.24, size.height * 0.78, baseDim * 0.24);
      _drawGroundShadow(canvas, cx, size.height * 0.86, baseDim * 0.28);
      final s = baseDim * 0.22;
      _unitPainter.drawPreview(canvas, unitCode: 'skeleton', cx: cx - baseDim * 0.24, footY: size.height * 0.77, scale: s);
      _unitPainter.drawPreview(canvas, unitCode: 'skeleton', cx: cx + baseDim * 0.24, footY: size.height * 0.77, scale: s, facingLeft: true);
      _unitPainter.drawPreview(canvas, unitCode: 'skeleton', cx: cx, footY: size.height * 0.86, scale: s * 1.15);
      return;
    }
    if (card.id == 'goblin_gang') {
      final s = baseDim * 0.24;
      _drawGroundShadow(canvas, cx - baseDim * 0.23, size.height * 0.79, baseDim * 0.26);
      _drawGroundShadow(canvas, cx + baseDim * 0.23, size.height * 0.83, baseDim * 0.26);
      _unitPainter.drawPreview(canvas, unitCode: 'goblin_spear', cx: cx - baseDim * 0.22, footY: size.height * 0.78, scale: s);
      _unitPainter.drawPreview(canvas, unitCode: 'goblin_stab', cx: cx + baseDim * 0.20, footY: size.height * 0.84, scale: s * 1.08, facingLeft: true);
      return;
    }
    if (card.id == 'archers') {
      final s = baseDim * 0.26;
      _drawGroundShadow(canvas, cx - baseDim * 0.20, size.height * 0.80, baseDim * 0.28);
      _drawGroundShadow(canvas, cx + baseDim * 0.20, size.height * 0.84, baseDim * 0.28);
      _unitPainter.drawPreview(canvas, unitCode: 'archer', cx: cx - baseDim * 0.19, footY: size.height * 0.79, scale: s * 0.96);
      _unitPainter.drawPreview(canvas, unitCode: 'archer', cx: cx + baseDim * 0.19, footY: size.height * 0.85, scale: s * 1.05, facingLeft: true);
      return;
    }
    if (card.id == 'barbarians') {
      final s = baseDim * 0.23;
      _drawGroundShadow(canvas, cx - baseDim * 0.24, size.height * 0.77, baseDim * 0.28);
      _drawGroundShadow(canvas, cx + baseDim * 0.24, size.height * 0.77, baseDim * 0.28);
      _drawGroundShadow(canvas, cx, size.height * 0.86, baseDim * 0.30);
      _unitPainter.drawPreview(canvas, unitCode: 'barbarian', cx: cx - baseDim * 0.23, footY: size.height * 0.76, scale: s * 0.94);
      _unitPainter.drawPreview(canvas, unitCode: 'barbarian', cx: cx + baseDim * 0.23, footY: size.height * 0.76, scale: s * 0.94, facingLeft: true);
      _unitPainter.drawPreview(canvas, unitCode: 'barbarian', cx: cx, footY: size.height * 0.86, scale: s * 1.12);
      return;
    }
    if (card.id == 'bats') {
      final s = baseDim * 0.24;
      _unitPainter.drawPreview(canvas, unitCode: 'bat', cx: cx - baseDim * 0.22, footY: size.height * 0.56, scale: s * 0.9, matchTime: 0.15, uid: 1);
      _unitPainter.drawPreview(canvas, unitCode: 'bat', cx: cx + baseDim * 0.22, footY: size.height * 0.56, scale: s * 0.9, facingLeft: true, matchTime: 0.65, uid: 2);
      _unitPainter.drawPreview(canvas, unitCode: 'bat', cx: cx, footY: size.height * 0.76, scale: s * 1.12, matchTime: 0.35, uid: 3);
      return;
    }
    if (card.id == 'guards') {
      final s = baseDim * 0.25;
      _drawGroundShadow(canvas, cx - baseDim * 0.23, size.height * 0.77, baseDim * 0.26);
      _drawGroundShadow(canvas, cx + baseDim * 0.23, size.height * 0.77, baseDim * 0.26);
      _drawGroundShadow(canvas, cx, size.height * 0.86, baseDim * 0.28);
      _unitPainter.drawPreview(canvas, unitCode: 'guard', cx: cx - baseDim * 0.22, footY: size.height * 0.76, scale: s * 0.94, hasShield: true);
      _unitPainter.drawPreview(canvas, unitCode: 'guard', cx: cx + baseDim * 0.22, footY: size.height * 0.76, scale: s * 0.94, hasShield: true, facingLeft: true);
      _unitPainter.drawPreview(canvas, unitCode: 'guard', cx: cx, footY: size.height * 0.86, scale: s * 1.12, hasShield: true);
      return;
    }
    if (card.id == 'minions') {
      final s = baseDim * 0.23;
      _unitPainter.drawPreview(canvas, unitCode: 'minion', cx: cx - baseDim * 0.24, footY: size.height * 0.62, scale: s * 0.9, matchTime: 0.2, uid: 1);
      _unitPainter.drawPreview(canvas, unitCode: 'minion', cx: cx + baseDim * 0.24, footY: size.height * 0.62, scale: s * 0.9, facingLeft: true, matchTime: 0.6, uid: 2);
      _unitPainter.drawPreview(canvas, unitCode: 'minion', cx: cx, footY: size.height * 0.80, scale: s * 1.08, matchTime: 0.3, uid: 3);
      return;
    }

    // Nhân vật đơn / Tank / Tướng / Bay
    final isWide = unitCode == 'prince' ||
        unitCode == 'dark_prince' ||
        unitCode == 'battle_ram' ||
        unitCode == 'royal_giant' ||
        unitCode == 'hog_rider';
    final isTall = unitCode == 'pekka' || unitCode == 'balloon';
    final isAir = card.isFlying;
    final scale = card.isBuilding
        ? baseDim * 0.34
        : isWide
            ? baseDim * 0.29
            : isTall
                ? baseDim * 0.30
                : baseDim * 0.33;
    final footY = isAir ? size.height * 0.84 : size.height * 0.86;
    final drawCx = (unitCode == 'royal_giant' || unitCode == 'dart_goblin')
        ? cx - baseDim * 0.05
        : cx;

    _drawGroundShadow(
      canvas,
      drawCx,
      isAir ? size.height * 0.89 : footY + scale * 0.08,
      baseDim * (isAir ? 0.34 : 0.48),
    );
    _unitPainter.drawPreview(
      canvas,
      unitCode: unitCode,
      cx: drawCx,
      footY: footY,
      scale: scale,
      isCharged: unitCode == 'prince' || unitCode == 'battle_ram',
      hasShield: unitCode == 'dark_prince',
      matchTime: 0.25,
    );
  }

  void _drawBackdrop(Canvas canvas, Rect rect, Size size) {
    final topColor = card.isSpell
        ? (Color.lerp(card.primaryColor, const Color(0xFF0F172A), 0.35) ??
            card.primaryColor)
        : card.isFlying
            ? const Color(0xFF38BDF8)
            : (Color.lerp(card.primaryColor, const Color(0xFF1E293B), 0.42) ??
                card.primaryColor);
    final bottomColor = card.isSpell
        ? (Color.lerp(card.secondaryColor, const Color(0xFF0F172A), 0.55) ??
            card.primaryColor)
        : card.isFlying
            ? const Color(0xFF1D4ED8)
            : const Color(0xFF4CA844);

    _fill.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [topColor, bottomColor],
    ).createShader(rect);
    canvas.drawRect(rect, _fill);
    _fill.shader = null;

    // Đường chân trời cỏ / mây nhẹ giống đấu trường
    if (!card.isSpell) {
      if (card.isFlying) {
        _fill.color = Colors.white.withAlpha(55);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(size.width * 0.2, size.height * 0.30),
            width: size.width * 0.55,
            height: size.height * 0.16,
          ),
          _fill,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(size.width * 0.82, size.height * 0.62),
            width: size.width * 0.52,
            height: size.height * 0.15,
          ),
          _fill,
        );
      } else {
        _fill.color = const Color(0xFF66B348).withAlpha(175);
        canvas.drawRect(
          Rect.fromLTWH(0, size.height * 0.72, size.width, size.height * 0.28),
          _fill,
        );
      }
    }

    // Quầng sáng trung tâm sau nhân vật giúp nổi bật viền tối 2.5D
    _fill.color = Colors.white.withAlpha(card.isSpell ? 40 : 48);
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.48),
      min(size.width, size.height) * 0.42,
      _fill,
    );
  }

  void _drawGroundShadow(Canvas canvas, double cx, double y, double width) {
    _fill.color = Colors.black.withAlpha(78);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, y),
        width: width,
        height: width * 0.26,
      ),
      _fill,
    );
  }

  void _drawSpellArt(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final r = min(size.width, size.height) * 0.34;

    switch (card.spellKind) {
      case SpellKind.arrows:
        for (var i = -1; i <= 1; i++) {
          final ox = i * r * 0.52;
          final oy = i.abs() * r * 0.18;
          final p1 = Offset(cx + ox - r * 0.65, cy + oy + r * 0.72);
          final p2 = Offset(cx + ox + r * 0.62, cy + oy - r * 0.68);
          _stroke
            ..color = const Color(0xFF0F172A)
            ..strokeWidth = max(3.2, r * 0.22)
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(p1, p2, _stroke);
          _stroke
            ..color = const Color(0xFFF8FAFC)
            ..strokeWidth = max(1.6, r * 0.11);
          canvas.drawLine(p1, p2, _stroke);
          _fill.color = const Color(0xFF38BDF8);
          canvas.drawCircle(p1, r * 0.14, _fill);
          _fill.color = Colors.white;
          canvas.drawCircle(p2, r * 0.14, _fill);
        }
        break;

      case SpellKind.fireball:
        // Đuôi sao chổi rực lửa
        for (var i = 3; i >= 1; i--) {
          _fill.color =
              const Color(0xFFF97316).withAlpha((185 - i * 40).clamp(40, 200));
          canvas.drawCircle(
            Offset(cx - i * r * 0.26, cy - i * r * 0.22),
            r * (0.95 - i * 0.14),
            _fill,
          );
        }
        _fill.color = const Color(0xFFDC2626);
        canvas.drawCircle(Offset(cx + r * 0.10, cy + r * 0.10), r * 0.92, _fill);
        _fill.color = const Color(0xFFF97316);
        canvas.drawCircle(Offset(cx + r * 0.10, cy + r * 0.10), r * 0.68, _fill);
        _fill.color = const Color(0xFFFEF9C3);
        canvas.drawCircle(Offset(cx + r * 0.10, cy + r * 0.10), r * 0.36, _fill);
        break;

      case SpellKind.zap:
        final bolt = Path()
          ..moveTo(cx + r * 0.18, cy - r * 1.15)
          ..lineTo(cx - r * 0.42, cy - r * 0.08)
          ..lineTo(cx + r * 0.06, cy - r * 0.04)
          ..lineTo(cx - r * 0.24, cy + r * 1.15)
          ..lineTo(cx + r * 0.46, cy - r * 0.20)
          ..lineTo(cx - r * 0.02, cy - r * 0.24)
          ..close();
        _fill.color = const Color(0xFF38BDF8);
        canvas.drawPath(bolt, _fill);
        _stroke
          ..color = const Color(0xFFFEF08A)
          ..strokeWidth = max(1.6, r * 0.12)
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(bolt, _stroke);
        _fill.color = Colors.white;
        canvas.drawCircle(Offset(cx, cy - r * 0.08), r * 0.24, _fill);
        break;

      case SpellKind.freeze:
        _drawCardPotion(canvas, Offset(cx, cy + r * 0.08), r * 0.96,
            const Color(0xFF38BDF8));
        _stroke
          ..color = Colors.white.withAlpha(220)
          ..strokeWidth = max(1.3, r * 0.09)
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 6; i++) {
          final a = i * (pi / 3);
          canvas.drawLine(
            Offset(cx + cos(a) * r * 0.85, cy + sin(a) * r * 0.85),
            Offset(cx + cos(a) * r * 1.25, cy + sin(a) * r * 1.25),
            _stroke,
          );
        }
        break;

      case SpellKind.rage:
        _stroke
          ..color = const Color(0xFFFDE047).withAlpha(210)
          ..strokeWidth = max(1.8, r * 0.12)
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: r * 1.15),
          0.3,
          pi * 1.15,
          false,
          _stroke,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: r * 1.15),
          pi + 0.3,
          pi * 0.85,
          false,
          _stroke,
        );
        _drawCardPotion(canvas, Offset(cx, cy + r * 0.08), r * 0.96,
            const Color(0xFFD946EF));
        break;

      case SpellKind.log:
        _fill.color = const Color(0xFF78350F);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: r * 2.1, height: r * 0.92),
            Radius.circular(r * 0.28),
          ),
          _fill,
        );
        _stroke
          ..color = const Color(0xFFFDE68A)
          ..strokeWidth = max(1.6, r * 0.12);
        canvas.drawLine(Offset(cx - r * 0.72, cy - r * 0.24), Offset(cx + r * 0.72, cy - r * 0.24), _stroke);
        _stroke
          ..color = const Color(0xFF0F172A)
          ..strokeWidth = max(1.4, r * 0.10);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: r * 2.1, height: r * 0.92),
            Radius.circular(r * 0.28),
          ),
          _stroke,
        );
        break;

      case SpellKind.tornado:
        _stroke
          ..color = const Color(0xFFCFFAFE)
          ..strokeWidth = max(2.2, r * 0.16)
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 3; i++) {
          final rr = r * (0.38 + i * 0.36);
          canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: rr), i * 1.4, pi * 1.3, false, _stroke);
        }
        break;

      case SpellKind.poison:
      case SpellKind.none:
        _fill.color = const Color(0xFF6EE7B7).withAlpha(175);
        canvas.drawCircle(Offset(cx - r * 0.72, cy - r * 0.62), r * 0.24, _fill);
        canvas.drawCircle(Offset(cx + r * 0.78, cy - r * 0.44), r * 0.20, _fill);
        _fill.color = const Color(0xFFC084FC).withAlpha(165);
        canvas.drawCircle(Offset(cx + r * 0.62, cy + r * 0.66), r * 0.22, _fill);
        _drawCardPotion(canvas, Offset(cx, cy + r * 0.08), r * 0.96,
            const Color(0xFF10B981));
        break;
    }
  }

  void _drawCardPotion(
    Canvas canvas,
    Offset center,
    double size,
    Color liquidColor,
  ) {
    _fill.color = liquidColor.withAlpha(90);
    canvas.drawCircle(center, size * 1.05, _fill);
    _fill.color = const Color(0xFFE0F2FE);
    canvas.drawCircle(Offset(center.dx, center.dy + size * 0.14), size * 0.68, _fill);
    _fill.color = liquidColor;
    canvas.drawCircle(Offset(center.dx, center.dy + size * 0.18), size * 0.54, _fill);
    _fill.color = const Color(0xFFE0F2FE);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - size * 0.48),
        width: size * 0.36,
        height: size * 0.36,
      ),
      _fill,
    );
    _fill.color = const Color(0xFFB45309);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - size * 0.72),
        width: size * 0.46,
        height: size * 0.22,
      ),
      _fill,
    );
    _stroke
      ..color = const Color(0xFF0F172A)
      ..strokeWidth = max(1.3, size * 0.08);
    canvas.drawCircle(Offset(center.dx, center.dy + size * 0.14), size * 0.68, _stroke);
    _fill.color = Colors.white.withAlpha(205);
    canvas.drawCircle(
      Offset(center.dx - size * 0.20, center.dy),
      size * 0.16,
      _fill,
    );
  }

  @override
  bool shouldRepaint(covariant _CardArtPainter oldDelegate) =>
      oldDelegate.card.id != card.id;
}
