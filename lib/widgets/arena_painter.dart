import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../engine/arena_constants.dart';
import '../engine/game_engine.dart';
import '../models/card_model.dart';
import '../models/projectile_model.dart';
import '../models/spell_effect_model.dart';
import '../models/tower_model.dart';
import '../models/unit_model.dart';
import '../models/vfx_model.dart';

class ArenaPainter extends CustomPainter {
  final GameEngine engine;
  final Map<String, ui.Image> cardImages;

  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _strokePaint = Paint()..style = PaintingStyle.stroke;
  final Paint _imagePaint = Paint()..filterQuality = FilterQuality.medium;

  ArenaPainter({
    required this.engine,
    this.cardImages = const {},
  }) : super(repaint: engine);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / ArenaConstants.width;
    final sy = size.height / ArenaConstants.height;
    final unitScale = min(sx, sy);

    canvas.save();

    if (engine.screenShakeTimer > 0.0) {
      final amp = engine.screenShakeIntensity * (engine.screenShakeTimer * 3.0);
      final dx = (sin(engine.matchTime * 68.0) * amp).clamp(-8.0, 8.0);
      final dy = (cos(engine.matchTime * 79.0) * amp).clamp(-8.0, 8.0);
      canvas.translate(dx, dy);
    }

    _drawField(canvas, size, sx, sy);
    _drawRiverAndBridges(canvas, size, sx, sy);
    _drawDecals(canvas, sx, sy, unitScale);
    _drawActiveZones(canvas, sx, sy, unitScale);
    _drawPlacementOverlay(canvas, size, sx, sy, unitScale);
    _drawTowers(canvas, sx, sy, unitScale);
    _drawUnits(canvas, sx, sy, unitScale, flyingPass: false);
    _drawUnits(canvas, sx, sy, unitScale, flyingPass: true);
    _drawProjectiles(canvas, sx, sy, unitScale);
    _drawEffects(canvas, sx, sy, unitScale);
    _drawParticles(canvas, sx, sy);
    _drawArenaProps(canvas, size, sx, sy, unitScale);
    _drawFloatingTexts(canvas, sx, sy, unitScale);

    if (engine.impactFlashTimer > 0.0) {
      final flashAlpha =
          ((engine.impactFlashTimer / 0.18).clamp(0.0, 1.0) * 58).round();
      _fillPaint.color = engine.impactFlashColor.withAlpha(flashAlpha);
      canvas.drawRect(Offset.zero & size, _fillPaint);
    }

    canvas.restore();
  }

  void _drawField(Canvas canvas, Size size, double sx, double sy) {
    const lightGrass = Color(0xFF66B348);
    const darkGrass = Color(0xFF569E3D);
    _fillPaint.color = darkGrass;
    canvas.drawRect(Offset.zero & size, _fillPaint);

    _fillPaint.color = lightGrass;
    const cols = 18;
    const rows = 24;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if ((r + c).isEven) {
          canvas.drawRect(
            Rect.fromLTWH(c * sx, r * sy, sx + 0.5, sy + 0.5),
            _fillPaint,
          );
        }
      }
    }

    // Lối đá cát vàng & thảm hoàng gia nối các tháp
    _fillPaint.color = const Color(0xFFD9BE8A).withAlpha(155);
    for (final bx in ArenaConstants.bridgeXs) {
      final pathRect = Rect.fromLTRB(
        (bx - 1.15) * sx,
        4.6 * sy,
        (bx + 1.15) * sx,
        (ArenaConstants.height - 4.6) * sy,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pathRect, Radius.circular(0.55 * sx)),
        _fillPaint,
      );
    }

    canvas.drawRect(
      Rect.fromLTRB(2.8 * sx, 2.0 * sy, 15.2 * sx, 3.6 * sy),
      _fillPaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(
        2.8 * sx,
        (ArenaConstants.height - 3.6) * sy,
        15.2 * sx,
        (ArenaConstants.height - 2.0) * sy,
      ),
      _fillPaint,
    );

    // Thảm đỏ (AI) / xanh dương (Bạn) dọc trước tháp vua
    _fillPaint.color = const Color(0xFFDC2626).withAlpha(115);
    canvas.drawRect(
      Rect.fromLTRB(4.8 * sx, 2.35 * sy, 13.2 * sx, 3.25 * sy),
      _fillPaint,
    );
    _fillPaint.color = const Color(0xFF2563EB).withAlpha(115);
    canvas.drawRect(
      Rect.fromLTRB(
        4.8 * sx,
        (ArenaConstants.height - 3.25) * sy,
        13.2 * sx,
        (ArenaConstants.height - 2.35) * sy,
      ),
      _fillPaint,
    );

    // Đường viền đá lót & hoa cỏ li ti tạo chiều sâu mặt sân
    _strokePaint
      ..color = const Color(0xFFB4955F).withAlpha(110)
      ..strokeWidth = 1.2;
    for (final bx in ArenaConstants.bridgeXs) {
      for (var gy = 5.4; gy < ArenaConstants.height - 5.2; gy += 1.6) {
        if (gy > ArenaConstants.riverTop - 0.5 &&
            gy < ArenaConstants.riverBottom + 0.5) {
          continue;
        }
        canvas.drawLine(
          Offset((bx - 0.95) * sx, gy * sy),
          Offset((bx + 0.95) * sx, gy * sy),
          _strokePaint,
        );
      }
    }
    // Bụi hoa trắng / vàng nhỏ điểm xuyết trên nền cỏ (cố định deterministic)
    for (var i = 0; i < 16; i++) {
      final side = i.isEven ? 1.3 + (i * 0.13) % 1.4 : 15.6 + (i * 0.17) % 1.4;
      final fy = 2.6 + ((i * 3.7) % 18.8);
      if (fy > ArenaConstants.riverTop - 0.6 &&
          fy < ArenaConstants.riverBottom + 0.6) {
        continue;
      }
      _fillPaint.color =
          i % 3 == 0 ? const Color(0xFFFEF08A) : Colors.white.withAlpha(190);
      canvas.drawCircle(Offset(side * sx, fy * sy), 1.6, _fillPaint);
    }

    // Bệ đá tròn 2.5D trang trí dưới vị trí các tháp
    for (final t in engine.towers) {
      _fillPaint.color = const Color(0xFF475569).withAlpha(115);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(t.x * sx, t.y * sy + 3.5),
          width: t.radius * min(sx, sy) * 2.42,
          height: t.radius * min(sx, sy) * 2.12,
        ),
        _fillPaint,
      );
      _fillPaint.color = const Color(0xFFCBD5E1).withAlpha(120);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(t.x * sx, t.y * sy),
          width: t.radius * min(sx, sy) * 2.34,
          height: t.radius * min(sx, sy) * 2.02,
        ),
        _fillPaint,
      );
    }

    // Tường đá bao quanh đấu trường kiểu Clash Royale
    _strokePaint
      ..color = const Color(0xFF64748B)
      ..strokeWidth = 6.0;
    canvas.drawRect(Offset.zero & size, _strokePaint);
    _strokePaint
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 2.5;
    canvas.drawRect(Offset.zero & size, _strokePaint);

    // 4 trụ góc đá nhỏ
    _fillPaint.color = const Color(0xFFCBD5E1);
    const corner = 12.0;
    canvas.drawRect(const Rect.fromLTWH(0, 0, corner, corner), _fillPaint);
    canvas.drawRect(
      Rect.fromLTWH(size.width - corner, 0, corner, corner),
      _fillPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - corner, corner, corner),
      _fillPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width - corner, size.height - corner, corner, corner),
      _fillPaint,
    );
  }

  void _drawRiverAndBridges(Canvas canvas, Size size, double sx, double sy) {
    final top = ArenaConstants.riverTop * sy;
    final bottom = ArenaConstants.riverBottom * sy;
    final height = bottom - top;

    _fillPaint.color = const Color(0xFF3E6F2D);
    canvas.drawRect(
      Rect.fromLTWH(0, top - 4, size.width, height + 8),
      _fillPaint,
    );
    // Vách đất sâu 2.5D hai bờ sông
    _fillPaint.color = const Color(0xFF1E3A5F);
    canvas.drawRect(Rect.fromLTWH(0, top, size.width, 6.0), _fillPaint);

    _fillPaint.color = const Color(0xFF2B88C9);
    canvas.drawRect(
      Rect.fromLTWH(0, top + 5.0, size.width, height - 5.0),
      _fillPaint,
    );
    // Bọt sóng trắng dọc bờ trên & bờ dưới
    _strokePaint
      ..color = Colors.white.withAlpha(95)
      ..strokeWidth = 1.6;
    canvas.drawLine(
      Offset(0, top + 6.2),
      Offset(size.width, top + 6.2),
      _strokePaint,
    );
    canvas.drawLine(
      Offset(0, bottom - 2.0),
      Offset(size.width, bottom - 2.0),
      _strokePaint,
    );

    _strokePaint
      ..color = const Color(0xFF7DD3FC).withAlpha(155)
      ..strokeWidth = 1.6;
    final phase = (engine.matchTime * 1.8) % 2.4;
    for (var x = -1.0; x < ArenaConstants.width + 1.0; x += 2.4) {
      final wx = (x + phase) * sx;
      final wy = top + height * 0.42;
      canvas.drawLine(Offset(wx, wy), Offset(wx + sx * 0.9, wy), _strokePaint);
      canvas.drawLine(
        Offset(wx + sx * 0.7, top + height * 0.74),
        Offset(wx + sx * 1.5, top + height * 0.74),
        _strokePaint,
      );
    }

    for (final bx in ArenaConstants.bridgeXs) {
      final halfW = ArenaConstants.bridgeHalfWidth * sx;
      final rect =
          Rect.fromLTRB(bx * sx - halfW, top - 4, bx * sx + halfW, bottom + 4);
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));

      // Bóng cầu đổ xuống mặt nước (2.5D độ cao)
      _fillPaint.color = const Color(0xFF0C4A6E).withAlpha(150);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.translate(3.0, 5.5),
          const Radius.circular(4),
        ),
        _fillPaint,
      );

      _fillPaint.color = const Color(0xFF8C5A2B);
      canvas.drawRRect(rrect, _fillPaint);
      // Cạnh gỗ mặt trước cầu dày 2.5D
      _fillPaint.color = const Color(0xFF533316);
      canvas.drawRect(
        Rect.fromLTRB(rect.left, rect.bottom - 4.0, rect.right, rect.bottom),
        _fillPaint,
      );

      _strokePaint
        ..color = const Color(0xFF533316)
        ..strokeWidth = 1.4;
      const planks = 5;
      for (var i = 1; i < planks; i++) {
        final py = top + (height / planks) * i;
        canvas.drawLine(
          Offset(rect.left + 2, py),
          Offset(rect.right - 2, py),
          _strokePaint,
        );
      }

      _fillPaint.color = const Color(0xFF6B421D);
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, 4.5, rect.height),
        _fillPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(rect.right - 4.5, rect.top, 4.5, rect.height),
        _fillPaint,
      );
      // Đinh tán đồng đầu cầu
      _fillPaint.color = const Color(0xFFFDE68A);
      canvas.drawCircle(Offset(rect.left + 2.2, rect.top + 3.0), 1.8, _fillPaint);
      canvas.drawCircle(Offset(rect.right - 2.2, rect.top + 3.0), 1.8, _fillPaint);
      canvas.drawCircle(Offset(rect.left + 2.2, rect.bottom - 3.0), 1.8, _fillPaint);
      canvas.drawCircle(Offset(rect.right - 2.2, rect.bottom - 3.0), 1.8, _fillPaint);
    }
  }

  void _drawDecals(
    Canvas canvas,
    double sx,
    double sy,
    double unitScale,
  ) {
    for (final d in engine.decals) {
      final alpha = ((1.0 - d.progress) * 145).round().clamp(0, 200);
      final center = Offset(d.x * sx, d.y * sy);
      final r = d.radius * unitScale;
      switch (d.kind) {
        case DecalKind.scorch:
          _fillPaint.color = const Color(0xFF1C1917).withAlpha(alpha);
          canvas.drawCircle(center, r, _fillPaint);
          _fillPaint.color =
              const Color(0xFF451A03).withAlpha((alpha * 0.7).round());
          canvas.drawCircle(center, r * 0.65, _fillPaint);
          break;
        case DecalKind.frost:
          _fillPaint.color = const Color(0xFFBAE6FD).withAlpha(alpha);
          canvas.drawCircle(center, r, _fillPaint);
          break;
        case DecalKind.poisonStain:
          _fillPaint.color =
              const Color(0xFF9D174D).withAlpha((alpha * 0.75).round());
          canvas.drawCircle(center, r, _fillPaint);
          break;
        case DecalKind.rubble:
          _fillPaint.color = const Color(0xFF334155).withAlpha(115);
          canvas.drawCircle(center, r, _fillPaint);
          break;
      }
    }
  }

  void _drawParticles(Canvas canvas, double sx, double sy) {
    for (final p in engine.particles) {
      final inv = (1.0 - p.progress).clamp(0.0, 1.0);
      final alpha = (inv * 255).round();
      final pos = Offset(p.x * sx, p.y * sy);
      final sz = p.size * (0.45 + 0.55 * inv);
      _fillPaint.color = p.color.withAlpha(alpha);
      switch (p.shape) {
        case ParticleShape.circle:
          canvas.drawCircle(pos, sz * 0.6, _fillPaint);
          break;
        case ParticleShape.square:
          canvas.drawRect(
            Rect.fromCenter(center: pos, width: sz * 1.15, height: sz * 0.85),
            _fillPaint,
          );
          break;
        case ParticleShape.spark:
          _strokePaint
            ..color = p.color.withAlpha(alpha)
            ..strokeWidth = max(1.2, sz * 0.45);
          canvas.drawLine(
            pos,
            Offset(pos.dx - p.vx * 1.2, pos.dy - p.vy * 1.2),
            _strokePaint,
          );
          break;
        case ParticleShape.shard:
          final path = Path()
            ..moveTo(pos.dx, pos.dy - sz)
            ..lineTo(pos.dx + sz * 0.75, pos.dy)
            ..lineTo(pos.dx, pos.dy + sz)
            ..lineTo(pos.dx - sz * 0.75, pos.dy)
            ..close();
          canvas.drawPath(path, _fillPaint);
          break;
      }
    }
  }

  void _drawArenaProps(
    Canvas canvas,
    Size size,
    double sx,
    double sy,
    double unitScale,
  ) {
    // Cây xanh trang trí dọc 2 biên tường thành (không che khuất lối đi)
    const leftTreeYs = [1.2, 8.2, 15.8, 22.8];
    for (final ty in leftTreeYs) {
      _drawTree(canvas, 0.52 * sx, ty * sy, unitScale * 0.58);
      _drawTree(canvas, (ArenaConstants.width - 0.52) * sx, ty * sy,
          unitScale * 0.58);
    }

    // Cờ phướn bay theo gió ở 4 góc thành (đỏ AI phía trên, xanh Bạn phía dưới)
    final wave = sin(engine.matchTime * 3.8) * 3.0;
    _drawPennant(
        canvas, 10, 12, const Color(0xFFEF4444), wave, faceRight: true);
    _drawPennant(canvas, size.width - 10, 12, const Color(0xFFEF4444), wave,
        faceRight: false);
    _drawPennant(canvas, 10, size.height - 14, const Color(0xFF3B82F6), wave,
        faceRight: true);
    _drawPennant(canvas, size.width - 10, size.height - 14,
        const Color(0xFF3B82F6), wave,
        faceRight: false);
  }

  void _drawTree(Canvas canvas, double cx, double cy, double r) {
    _fillPaint.color = Colors.black.withAlpha(55);
    canvas.drawCircle(Offset(cx + 1.5, cy + 2.5), r * 1.05, _fillPaint);
    _fillPaint.color = const Color(0xFF2D6A2E);
    canvas.drawCircle(Offset(cx, cy), r, _fillPaint);
    _fillPaint.color = const Color(0xFF4CA844);
    canvas.drawCircle(Offset(cx - r * 0.16, cy - r * 0.18), r * 0.68, _fillPaint);
  }

  void _drawPennant(
    Canvas canvas,
    double x,
    double y,
    Color color,
    double wave, {
    required bool faceRight,
  }) {
    final dir = faceRight ? 1.0 : -1.0;
    final flag = Path()
      ..moveTo(x, y - 4)
      ..lineTo(x + dir * 13, y + wave * 0.4)
      ..lineTo(x, y + 4)
      ..close();
    _fillPaint.color = color;
    canvas.drawPath(flag, _fillPaint);
    _strokePaint
      ..color = const Color(0xFFFACC15)
      ..strokeWidth = 1.6;
    canvas.drawLine(Offset(x, y - 5), Offset(x, y + 8), _strokePaint);
  }

  void _drawActiveZones(
    Canvas canvas,
    double sx,
    double sy,
    double unitScale,
  ) {
    for (final z in engine.activeZones) {
      final center = Offset(z.x * sx, z.y * sy);
      final r = z.radius * unitScale;
      final fade = (1.0 - z.progress).clamp(0.15, 1.0);
      final pulse = 0.94 + sin(engine.matchTime * 8.0) * 0.06;

      if (z.kind == ZoneKind.rage) {
        _fillPaint.color =
            const Color(0xFFC026D3).withAlpha((fade * 65).round());
        canvas.drawCircle(center, r * pulse, _fillPaint);
        _strokePaint
          ..color = const Color(0xFFF5D0FE).withAlpha((fade * 205).round())
          ..strokeWidth = 2.6;
        canvas.drawCircle(center, r * pulse, _strokePaint);
        _strokePaint
          ..color = const Color(0xFFFDE047).withAlpha((fade * 195).round())
          ..strokeWidth = 2.0;
        for (var i = 0; i < 4; i++) {
          final a = engine.matchTime * 2.6 + i * (pi / 2);
          final rx = center.dx + cos(a) * r * 0.56;
          final ry = center.dy + sin(a) * r * 0.56;
          canvas.drawLine(Offset(rx, ry + 5), Offset(rx, ry - 7), _strokePaint);
        }
      } else {
        _fillPaint.color =
            const Color(0xFF059669).withAlpha((fade * 66).round());
        canvas.drawCircle(center, r, _fillPaint);
        _strokePaint
          ..color = const Color(0xFF6EE7B7).withAlpha((fade * 200).round())
          ..strokeWidth = 2.2;
        canvas.drawCircle(center, r * pulse, _strokePaint);
        _strokePaint
          ..color = const Color(0xFFC084FC).withAlpha((fade * 170).round())
          ..strokeWidth = 1.8;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r * 0.72),
          engine.matchTime * 1.9,
          pi * 1.2,
          false,
          _strokePaint,
        );
        // Bong bóng độc nổi liên tục
        _fillPaint.color =
            const Color(0xFFA7F3D0).withAlpha((fade * 165).round());
        for (var i = 0; i < 5; i++) {
          final a = engine.matchTime * 1.5 + i * (2 * pi / 5);
          final dist = r * (0.28 + ((i * 29) % 52) / 100.0);
          canvas.drawCircle(
            Offset(center.dx + cos(a) * dist, center.dy + sin(a) * dist),
            unitScale * (0.14 + 0.08 * sin(engine.matchTime * 5 + i).abs()),
            _fillPaint,
          );
        }
      }
    }
  }

  void _drawPlacementOverlay(
    Canvas canvas,
    Size size,
    double sx,
    double sy,
    double unitScale,
  ) {
    final selectedIdx = engine.selectedHandIndex;
    if (selectedIdx == null) return;
    final card = engine.playerDeck.cardAt(selectedIdx);

    if (!card.isSpell) {
      final aiLeftDown = engine.findTowerById('ai_left')?.isDestroyed ?? false;
      final aiRightDown = engine.findTowerById('ai_right')?.isDestroyed ?? false;

      _fillPaint.color = const Color(0xFFDC2626).withAlpha(65);
      final leftMaxY = (aiLeftDown
              ? ArenaConstants.playerExtendedMinY
              : ArenaConstants.riverBottom) *
          sy;
      final rightMaxY = (aiRightDown
              ? ArenaConstants.playerExtendedMinY
              : ArenaConstants.riverBottom) *
          sy;

      canvas.drawRect(
        Rect.fromLTRB(0, 0, (ArenaConstants.width / 2) * sx, leftMaxY),
        _fillPaint,
      );
      canvas.drawRect(
        Rect.fromLTRB((ArenaConstants.width / 2) * sx, 0, size.width, rightMaxY),
        _fillPaint,
      );

      _strokePaint
        ..color = const Color(0xFFFEE2E2).withAlpha(185)
        ..strokeWidth = 2.0;
      canvas.drawLine(
        Offset(0, leftMaxY),
        Offset(size.width / 2, leftMaxY),
        _strokePaint,
      );
      canvas.drawLine(
        Offset(size.width / 2, rightMaxY),
        Offset(size.width, rightMaxY),
        _strokePaint,
      );
    }

    final px = engine.previewX;
    final py = engine.previewY;
    if (px == null || py == null) return;

    final valid = engine.isValidPlacement(Team.player, card, px, py);
    final center = Offset(px * sx, py * sy);
    final previewRadius =
        (card.isSpell ? card.spellRadius : max(0.85, card.radius * 1.4)) *
            unitScale;

    _fillPaint.color = (valid ? const Color(0xFF38BDF8) : const Color(0xFFEF4444))
        .withAlpha(card.isSpell ? 55 : 70);
    canvas.drawCircle(center, previewRadius, _fillPaint);

    _strokePaint
      ..color = valid ? const Color(0xFFE0F2FE) : const Color(0xFFFECACA)
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, previewRadius, _strokePaint);
  }

  void _drawTowers(Canvas canvas, double sx, double sy, double unitScale) {
    for (final tower in engine.towers) {
      final cx = tower.x * sx;
      final cy = tower.y * sy;
      final r = tower.radius * unitScale;

      if (tower.isDestroyed) {
        _fillPaint.color = const Color(0xFF475569).withAlpha(180);
        canvas.drawCircle(Offset(cx, cy), r * 0.72, _fillPaint);
        _fillPaint.color = const Color(0xFF334155);
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(cx - r * 0.25, cy + r * 0.15),
            width: r * 0.45,
            height: r * 0.3,
          ),
          _fillPaint,
        );
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(cx + r * 0.22, cy - r * 0.12),
            width: r * 0.4,
            height: r * 0.28,
          ),
          _fillPaint,
        );
        continue;
      }

      _fillPaint.color = Colors.black.withAlpha(75);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy + r * 0.42),
          width: r * 2.15,
          height: r * 1.45,
        ),
        _fillPaint,
      );

      final isPlayer = tower.team == Team.player;
      final teamColor = tower.hitFlashTimer > 0.0
          ? Colors.white
          : isPlayer
              ? const Color(0xFF2563EB)
              : const Color(0xFFDC2626);
      final roofColor =
          isPlayer ? const Color(0xFF1D4ED8) : const Color(0xFF991B1B);

      // Thân tường đá mặt trước 2.5D giúp tháp đứng cao nổi khối
      final wallDepth = r * 0.44;
      final wallRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy + wallDepth * 0.56),
          width: r * 1.92,
          height: r * 1.82,
        ),
        Radius.circular(r * 0.28),
      );
      _fillPaint.color = const Color(0xFF64748B);
      canvas.drawRRect(wallRect, _fillPaint);
      // Cổng vòm nhỏ mặt trước & cờ hiệu đội trên tường
      _fillPaint.color = const Color(0xFF334155);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, cy + r * 0.96),
            width: r * 0.44,
            height: r * 0.34,
          ),
          Radius.circular(r * 0.14),
        ),
        _fillPaint,
      );
      _fillPaint.color =
          isPlayer ? const Color(0xFF1D4ED8) : const Color(0xFF991B1B);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx - r * 0.54, cy + r * 0.94),
          width: r * 0.26,
          height: r * 0.28,
        ),
        _fillPaint,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx + r * 0.54, cy + r * 0.94),
          width: r * 0.26,
          height: r * 0.28,
        ),
        _fillPaint,
      );

      final baseRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 1.92,
          height: r * 1.82,
        ),
        Radius.circular(r * 0.28),
      );
      _fillPaint.color = const Color(0xFFCBD5E1);
      canvas.drawRRect(baseRect, _fillPaint);
      _strokePaint
        ..color = const Color(0xFF1E293B)
        ..strokeWidth = 2.0;
      canvas.drawRRect(baseRect, _strokePaint);

      // Lỗ châu mai đá 4 góc
      _fillPaint.color = const Color(0xFFF1F5F9);
      final merlon = r * 0.34;
      canvas.drawRect(Rect.fromLTWH(cx - r * 0.92, cy - r * 0.88, merlon, merlon), _fillPaint);
      canvas.drawRect(Rect.fromLTWH(cx + r * 0.92 - merlon, cy - r * 0.88, merlon, merlon), _fillPaint);
      canvas.drawRect(Rect.fromLTWH(cx - r * 0.92, cy + r * 0.88 - merlon, merlon, merlon), _fillPaint);
      canvas.drawRect(Rect.fromLTWH(cx + r * 0.92 - merlon, cy + r * 0.88 - merlon, merlon, merlon), _fillPaint);

      final innerRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy - r * 0.06),
          width: r * 1.38,
          height: r * 1.28,
        ),
        Radius.circular(r * 0.22),
      );
      _fillPaint.color = teamColor;
      canvas.drawRRect(innerRect, _fillPaint);

      if (tower.type == TowerType.king) {
        _fillPaint.color = roofColor;
        canvas.drawCircle(Offset(cx, cy - r * 0.06), r * 0.58, _fillPaint);

        // Vương miện vàng kèm ngọc
        _fillPaint.color = const Color(0xFFFACC15);
        final crownPath = Path()
          ..moveTo(cx - r * 0.38, cy + r * 0.08)
          ..lineTo(cx - r * 0.44, cy - r * 0.28)
          ..lineTo(cx - r * 0.17, cy - r * 0.10)
          ..lineTo(cx, cy - r * 0.38)
          ..lineTo(cx + r * 0.17, cy - r * 0.10)
          ..lineTo(cx + r * 0.44, cy - r * 0.28)
          ..lineTo(cx + r * 0.38, cy + r * 0.08)
          ..close();
        canvas.drawPath(crownPath, _fillPaint);
        _strokePaint
          ..color = const Color(0xFF92400E)
          ..strokeWidth = 1.2;
        canvas.drawPath(crownPath, _strokePaint);
        _fillPaint.color = isPlayer ? const Color(0xFF38BDF8) : const Color(0xFFFB7185);
        canvas.drawCircle(Offset(cx, cy - r * 0.05), r * 0.11, _fillPaint);

        if (!tower.isActive) {
          _drawSimpleText(
            canvas,
            'Zzz',
            Offset(cx + r * 0.58, cy - r * 0.72),
            const Color(0xFFE0F2FE),
            9.5,
            shadowAlpha: 180,
          );
        }
      } else {
        final recoil = tower.recoilTimer > 0.0 ? r * 0.14 : 0.0;
        final dx = cos(tower.turretAngle);
        final dy = sin(tower.turretAngle);
        _strokePaint
          ..color = const Color(0xFF0F172A)
          ..strokeWidth = r * 0.30
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(cx - dx * recoil, cy - dy * recoil),
          Offset(cx + dx * (r * 0.68 - recoil), cy + dy * (r * 0.68 - recoil)),
          _strokePaint,
        );
        _strokePaint
          ..color = const Color(0xFF64748B)
          ..strokeWidth = r * 0.14;
        canvas.drawLine(
          Offset(cx - dx * recoil, cy - dy * recoil),
          Offset(cx + dx * (r * 0.60 - recoil), cy + dy * (r * 0.60 - recoil)),
          _strokePaint,
        );
        _fillPaint.color = const Color(0xFFFDE047);
        canvas.drawCircle(Offset(cx, cy - r * 0.04), r * 0.28, _fillPaint);
        _strokePaint
          ..color = const Color(0xFF92400E)
          ..strokeWidth = 1.2;
        canvas.drawCircle(Offset(cx, cy - r * 0.04), r * 0.28, _strokePaint);
      }

      if (tower.stunTimer > 0.0) {
        _strokePaint
          ..color = const Color(0xFF38BDF8)
          ..strokeWidth = 2.5;
        canvas.drawCircle(Offset(cx, cy), r * 1.05, _strokePaint);
      }

      if (tower.isFrozen) {
        _fillPaint.color = const Color(0xFF7DD3FC).withAlpha(115);
        canvas.drawRRect(baseRect, _fillPaint);
        _strokePaint
          ..color = const Color(0xFFE0F2FE)
          ..strokeWidth = 2.4;
        canvas.drawRRect(baseRect, _strokePaint);
        // Tinh thể băng nhọn quanh chân tháp
        _fillPaint.color = const Color(0xFFE0F2FE).withAlpha(220);
        for (var i = 0; i < 4; i++) {
          final sxp = cx + (i - 1.5) * r * 0.52;
          final crystal = Path()
            ..moveTo(sxp - 4, cy + r * 0.88)
            ..lineTo(sxp, cy + r * 0.36)
            ..lineTo(sxp + 4, cy + r * 0.88)
            ..close();
          canvas.drawPath(crystal, _fillPaint);
        }
      } else if (tower.isRaged) {
        _strokePaint
          ..color = const Color(0xFFE879F9).withAlpha(210)
          ..strokeWidth = 2.8;
        canvas.drawCircle(Offset(cx, cy), r * 1.12, _strokePaint);
      } else if (tower.isSlowed) {
        _strokePaint
          ..color = const Color(0xFF38BDF8).withAlpha(180)
          ..strokeWidth = 2.2;
        canvas.drawCircle(Offset(cx, cy), r * 1.08, _strokePaint);
      }

      _drawHealthBar(
        canvas,
        cx: cx,
        top: isPlayer ? cy + r * 0.96 : cy - r * 1.24,
        width: r * (tower.type == TowerType.king ? 2.1 : 1.95),
        height: 6.0,
        ratio: tower.hpRatio,
        isPlayer: isPlayer,
        label: '${tower.hp.ceil()}',
      );
    }
  }

  void _drawUnits(
    Canvas canvas,
    double sx,
    double sy,
    double unitScale, {
    required bool flyingPass,
  }) {
    for (final u in engine.units) {
      if (u.isFlying != flyingPass) continue;

      final isPlayer = u.team == Team.player;
      final cx = u.x * sx;
      final groundCy = u.y * sy;
      final r = u.radius * unitScale;

      final bob = u.isDeploying
          ? 0.0
          : (u.isFlying
              ? sin(engine.matchTime * 6.5 + u.uid) * 3.0
              : sin(u.walkPhase).abs() * 1.8);
      final jumpHeight = u.riverJumpTimer > 0.0
          ? sin((u.riverJumpTimer / 0.55) * pi) * unitScale * 0.85
          : 0.0;
      final cy =
          groundCy - (u.isFlying ? unitScale * 0.65 : 0.0) - bob - jumpHeight;

      _fillPaint.color = Colors.black.withAlpha(u.isFlying ? 55 : 70);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, groundCy + (u.isFlying ? r * 0.18 : r * 0.55)),
          width: r * (u.isFlying ? 1.98 : 2.28),
          height: r * (u.isFlying ? 1.02 : 1.18),
        ),
        _fillPaint,
      );

      if (u.isDeploying) {
        final ringRect = Rect.fromCircle(
          center: Offset(cx, groundCy),
          radius: r * 1.28,
        );
        _strokePaint
          ..color = Colors.black.withAlpha(115)
          ..strokeWidth = 3.2;
        canvas.drawCircle(Offset(cx, groundCy), r * 1.28, _strokePaint);
        _strokePaint
          ..color = isPlayer ? const Color(0xFF38BDF8) : const Color(0xFFF87171)
          ..strokeWidth = 2.4;
        canvas.drawArc(
          ringRect,
          -pi / 2,
          2 * pi * u.deployProgress,
          false,
          _strokePaint,
        );
        // Điểm đầu vàng báo hiệu tiến độ triệu hồi
        final headAngle = -pi / 2 + 2 * pi * u.deployProgress;
        _fillPaint.color = const Color(0xFFFDE047);
        canvas.drawCircle(
          Offset(
            cx + cos(headAngle) * r * 1.28,
            groundCy + sin(headAngle) * r * 1.28,
          ),
          2.2,
          _fillPaint,
        );
      }

      final bodyColor = u.hitFlashTimer > 0.0 ? Colors.white : u.primaryColor;
      final ringColor =
          isPlayer ? const Color(0xFF2563EB) : const Color(0xFFDC2626);
      final portrait = cardImages[u.cardId];

      if (portrait != null) {
        // Tăng kích thước hình lính trên đấu trường +30% (giữ nguyên trụ)
        final tokenR = (u.isSwarmMember ? r * 1.18 : r * 1.15) * 1.30;
        final fx = cos(u.facingAngle);
        final fy = sin(u.facingAngle);
        final px = -fy;
        final py = fx;

        // Cánh vỗ phía sau chân dung đối với lính bay
        if (u.unitCode == 'minion' ||
            u.unitCode == 'baby_dragon' ||
            u.unitCode == 'bat' ||
            u.unitCode == 'mega_minion') {
          final wingSpread = sin(engine.matchTime * 13.0 + u.uid) * tokenR * 0.25;
          _fillPaint.color = u.unitCode == 'baby_dragon'
              ? const Color(0xFF10B981)
              : u.unitCode == 'bat'
                  ? const Color(0xFF581C87)
                  : const Color(0xFF312E81);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(cx - tokenR * 0.92, cy + wingSpread),
              width: tokenR * 0.85,
              height: tokenR * 0.44,
            ),
            _fillPaint,
          );
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(cx + tokenR * 0.92, cy - wingSpread),
              width: tokenR * 0.85,
              height: tokenR * 0.44,
            ),
            _fillPaint,
          );
        }

        // Hào quang trạng thái (Rage / Charged / Slow / Freeze)
        if (u.isRaged) {
          _strokePaint
            ..color = const Color(0xFFE879F9).withAlpha(220)
            ..strokeWidth = 2.8;
          canvas.drawCircle(Offset(cx, cy), tokenR + 4.4, _strokePaint);
        }
        if (u.isCharged) {
          _strokePaint
            ..color = const Color(0xFFFDE047)
            ..strokeWidth = 2.8;
          canvas.drawCircle(Offset(cx, cy), tokenR + 4.8, _strokePaint);
        }

        // Giáo / dao nhỏ giúp phân biệt Goblin cận chiến và ném giáo
        if (u.unitCode == 'goblin_spear') {
          _strokePaint
            ..color = const Color(0xFFD97706)
            ..strokeWidth = max(1.6, tokenR * 0.20)
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(
            Offset(cx + px * tokenR * 0.65, cy + py * tokenR * 0.65),
            Offset(
              cx + px * tokenR * 0.50 + fx * tokenR * 1.38,
              cy + py * tokenR * 0.50 + fy * tokenR * 1.38,
            ),
            _strokePaint,
          );
        } else if (u.unitCode == 'goblin_stab') {
          _strokePaint
            ..color = const Color(0xFFE2E8F0)
            ..strokeWidth = max(1.4, tokenR * 0.18)
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(
            Offset(cx + px * tokenR * 0.65, cy + py * tokenR * 0.65),
            Offset(
              cx + px * tokenR * 0.55 + fx * tokenR * 0.98,
              cy + py * tokenR * 0.55 + fy * tokenR * 0.98,
            ),
            _strokePaint,
          );
        }

        // Đế trụ nổi 2.5D dưới quân cờ (lính mặt đất bật cao rõ khối khỏi mặt cỏ)
        final tokenDepth = u.isFlying ? 0.0 : (u.isSwarmMember ? 3.2 : 5.2);
        final pedestalColor =
            isPlayer ? const Color(0xFF1E3A8A) : const Color(0xFF7F1D1D);
        if (tokenDepth > 0.0) {
          _fillPaint.color = pedestalColor;
          canvas.drawCircle(
            Offset(cx, cy + tokenDepth),
            tokenR + 2.0,
            _fillPaint,
          );
          canvas.drawRect(
            Rect.fromLTRB(
              cx - tokenR - 2.0,
              cy,
              cx + tokenR + 2.0,
              cy + tokenDepth,
            ),
            _fillPaint,
          );
        }

        // Vòng viền phe xanh / đỏ nổi bật kiểu mặt quân cờ 2.5D
        _fillPaint.color = ringColor;
        canvas.drawCircle(Offset(cx, cy), tokenR + 2.0, _fillPaint);
        _fillPaint.color = Colors.white.withAlpha(240);
        canvas.drawCircle(Offset(cx, cy), tokenR + 0.5, _fillPaint);

        // Vẽ trực tiếp ảnh tròn đã pre-clip (1 GPU quad duy nhất, giữ mượt 60fps)
        final srcRect = Rect.fromLTWH(
          0,
          0,
          portrait.width.toDouble(),
          portrait.height.toDouble(),
        );
        final dstRect = Rect.fromCircle(
          center: Offset(cx, cy),
          radius: tokenR - 0.8,
        );
        canvas.drawImageRect(portrait, srcRect, dstRect, _imagePaint);

        // Vệt bóng kính vòm 2.5D trên nửa trên mặt quân cờ
        _strokePaint
          ..color = Colors.white.withAlpha(95)
          ..strokeWidth = max(1.4, tokenR * 0.14)
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: tokenR * 0.72),
          -pi * 0.85,
          pi * 0.55,
          false,
          _strokePaint,
        );

        // Nháy trắng / băng / chậm phủ nhẹ trên chân dung
        if (u.hitFlashTimer > 0.0) {
          _fillPaint.color = Colors.white.withAlpha(170);
          canvas.drawCircle(Offset(cx, cy), tokenR, _fillPaint);
        } else if (u.isFrozen) {
          _fillPaint.color = const Color(0xFF7DD3FC).withAlpha(145);
          canvas.drawCircle(Offset(cx, cy), tokenR, _fillPaint);
        } else if (u.isSlowed) {
          _fillPaint.color = const Color(0xFF38BDF8).withAlpha(80);
          canvas.drawCircle(Offset(cx, cy), tokenR, _fillPaint);
        }
      } else {
        _fillPaint.color = ringColor;
        canvas.drawCircle(Offset(cx, cy), r * 1.06, _fillPaint);

        _fillPaint.color = bodyColor;
        canvas.drawCircle(Offset(cx, cy), r * 0.84, _fillPaint);

        _drawUnitDetail(canvas, u, cx, cy, r);
      }

      if (u.attackAnimTimer > 0.0 && !u.isRanged) {
        final slashAngle = u.facingAngle;
        _strokePaint
          ..color = Colors.white.withAlpha(190)
          ..strokeWidth = u.isSplash ? 2.6 : 2.0;
        canvas.drawArc(
          Rect.fromCircle(
            center: Offset(cx, cy),
            radius: r * (u.isSplash ? 1.8 : 1.35),
          ),
          slashAngle - 0.85,
          1.7,
          false,
          _strokePaint,
        );
      }

      if (u.isStunned) {
        _strokePaint
          ..color = const Color(0xFF7DD3FC)
          ..strokeWidth = 2.2;
        canvas.drawCircle(Offset(cx, cy), r * 1.58, _strokePaint);
      }

      if (u.hpRatio < 0.999 || u.maxHp >= 650 || u.hasShield) {
        final barRadius = portrait != null
            ? (u.isSwarmMember ? r * 1.18 : r * 1.15) * 1.30
            : r;
        _drawHealthBar(
          canvas,
          cx: cx,
          top: cy - barRadius - 7.5,
          width: max(20.0, barRadius * 2.02),
          height: u.isSwarmMember ? 3.2 : 4.2,
          ratio: u.hpRatio,
          isPlayer: isPlayer,
        );
        if (u.hasShield) {
          final sw = max(18.0, barRadius * 2.05);
          _fillPaint.color = const Color(0xFF0F172A).withAlpha(220);
          canvas.drawRect(Rect.fromLTWH(cx - sw / 2, cy - barRadius - 11.2, sw, 3.0), _fillPaint);
          _fillPaint.color = const Color(0xFFE2E8F0);
          canvas.drawRect(Rect.fromLTWH(cx - sw / 2 + 0.5, cy - barRadius - 10.7, (sw - 1) * u.shieldRatio, 2.0), _fillPaint);
        }
      }
    }
  }

  void _drawUnitDetail(
    Canvas canvas,
    UnitModel u,
    double cx,
    double cy,
    double r,
  ) {
    final fx = cos(u.facingAngle);
    final fy = sin(u.facingAngle);
    final px = -fy;
    final py = fx;

    switch (u.unitCode) {
      case 'giant':
        // Vai rộng áo da + thắt lưng vàng + nắm đấm to
        _fillPaint.color = const Color(0xFFD97706);
        canvas.drawCircle(Offset(cx - r * 0.55, cy + r * 0.15), r * 0.34, _fillPaint);
        canvas.drawCircle(Offset(cx + r * 0.55, cy + r * 0.15), r * 0.34, _fillPaint);
        _fillPaint.color = const Color(0xFFF5CBA7);
        canvas.drawCircle(Offset(cx, cy - r * 0.08), r * 0.54, _fillPaint);
        _fillPaint.color = const Color(0xFF92400E);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy + r * 0.02), radius: r * 0.44),
          0.15,
          pi - 0.3,
          true,
          _fillPaint,
        );
        _fillPaint.color = const Color(0xFF0F172A);
        canvas.drawCircle(Offset(cx - r * 0.18, cy - r * 0.16), r * 0.09, _fillPaint);
        canvas.drawCircle(Offset(cx + r * 0.18, cy - r * 0.16), r * 0.09, _fillPaint);
        return;

      case 'hog_rider':
        // Lưng lợn rừng nâu + ngà trắng + búa gỗ
        _fillPaint.color = const Color(0xFF78350F);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy + r * 0.1), width: r * 1.45, height: r * 1.15),
          _fillPaint,
        );
        _fillPaint.color = const Color(0xFFF8FAFC);
        canvas.drawCircle(Offset(cx + fx * r * 0.55 + px * r * 0.28, cy + fy * r * 0.55 + py * r * 0.28), r * 0.14, _fillPaint);
        canvas.drawCircle(Offset(cx + fx * r * 0.55 - px * r * 0.28, cy + fy * r * 0.55 - py * r * 0.28), r * 0.14, _fillPaint);
        _fillPaint.color = const Color(0xFF9A6338);
        canvas.drawCircle(Offset(cx, cy - r * 0.12), r * 0.42, _fillPaint);
        _fillPaint.color = const Color(0xFF1E293B);
        canvas.drawRect(Rect.fromCenter(center: Offset(cx, cy - r * 0.36), width: r * 0.24, height: r * 0.36), _fillPaint);
        _strokePaint
          ..color = const Color(0xFFFDE68A)
          ..strokeWidth = r * 0.22;
        canvas.drawLine(
          Offset(cx + px * r * 0.52, cy + py * r * 0.52),
          Offset(cx + px * r * 0.65 + fx * r * 0.48, cy + py * r * 0.65 + fy * r * 0.48),
          _strokePaint,
        );
        return;

      case 'mini_golem':
        // Đá tảng xám + lõi pha lê xanh phát sáng
        _fillPaint.color = const Color(0xFF334155);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: r * 1.5, height: r * 1.38),
            Radius.circular(r * 0.32),
          ),
          _fillPaint,
        );
        _fillPaint.color = const Color(0xFF38BDF8);
        canvas.drawCircle(Offset(cx, cy + r * 0.04), r * 0.32, _fillPaint);
        canvas.drawCircle(Offset(cx - r * 0.28, cy - r * 0.24), r * 0.12, _fillPaint);
        canvas.drawCircle(Offset(cx + r * 0.28, cy - r * 0.24), r * 0.12, _fillPaint);
        return;

      case 'knight':
        // Mũ sắt sáng + ria vàng + kiếm bạc
        _strokePaint
          ..color = const Color(0xFFE2E8F0)
          ..strokeWidth = r * 0.22
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(cx + px * r * 0.52, cy + py * r * 0.52),
          Offset(cx + px * r * 0.42 + fx * r * 0.85, cy + py * r * 0.42 + fy * r * 0.85),
          _strokePaint,
        );
        _fillPaint.color = const Color(0xFFF5CBA7);
        canvas.drawCircle(Offset(cx, cy + r * 0.06), r * 0.46, _fillPaint);
        _fillPaint.color = const Color(0xFFCBD5E1);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy - r * 0.05), radius: r * 0.54),
          pi,
          pi,
          true,
          _fillPaint,
        );
        _fillPaint.color = const Color(0xFFD97706);
        canvas.drawRect(Rect.fromCenter(center: Offset(cx, cy + r * 0.18), width: r * 0.56, height: r * 0.18), _fillPaint);
        return;

      case 'valkyrie':
        // Tóc đỏ rực + vòng rìu đôi màu cam
        _strokePaint
          ..color = const Color(0xFFFDBA74)
          ..strokeWidth = r * 0.22;
        canvas.drawCircle(Offset(cx, cy), r * 0.62, _strokePaint);
        _fillPaint.color = const Color(0xFFF5CBA7);
        canvas.drawCircle(Offset(cx, cy), r * 0.42, _fillPaint);
        _fillPaint.color = const Color(0xFFEA580C);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy - r * 0.06), radius: r * 0.50),
          pi * 0.9,
          pi * 1.2,
          true,
          _fillPaint,
        );
        return;

      case 'mini_pekka':
        // Mũ sắt đen + cặp sừng + kính cyan sáng + kiếm năng lượng
        _fillPaint.color = const Color(0xFF94A3B8);
        canvas.drawCircle(Offset(cx - r * 0.5, cy - r * 0.48), r * 0.20, _fillPaint);
        canvas.drawCircle(Offset(cx + r * 0.5, cy - r * 0.48), r * 0.20, _fillPaint);
        _fillPaint.color = const Color(0xFF0F172A);
        canvas.drawCircle(Offset(cx, cy), r * 0.58, _fillPaint);
        _fillPaint.color = const Color(0xFF22D3EE);
        canvas.drawRect(
          Rect.fromCenter(center: Offset(cx, cy - r * 0.05), width: r * 0.88, height: r * 0.24),
          _fillPaint,
        );
        _strokePaint
          ..color = const Color(0xFF67E8F9)
          ..strokeWidth = r * 0.22;
        canvas.drawLine(
          Offset(cx + px * r * 0.55, cy + py * r * 0.55),
          Offset(cx + px * r * 0.42 + fx * r * 0.9, cy + py * r * 0.42 + fy * r * 0.9),
          _strokePaint,
        );
        return;

      case 'archer':
        // Mũ trùm hồng + cung gỗ
        _fillPaint.color = const Color(0xFFEC4899);
        canvas.drawCircle(Offset(cx, cy), r * 0.56, _fillPaint);
        _fillPaint.color = const Color(0xFFFCE7F3);
        canvas.drawCircle(Offset(cx + fx * r * 0.14, cy + fy * r * 0.14), r * 0.34, _fillPaint);
        _strokePaint
          ..color = const Color(0xFFFDE68A)
          ..strokeWidth = r * 0.18;
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx + fx * r * 0.38, cy + fy * r * 0.38), radius: r * 0.45),
          u.facingAngle - 1.1,
          2.2,
          false,
          _strokePaint,
        );
        return;

      case 'musketeer':
        // Mũ ba góc tím + lông vũ trắng + nòng súng đồng
        _strokePaint
          ..color = const Color(0xFFFBBF24)
          ..strokeWidth = r * 0.24
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(cx, cy),
          Offset(cx + fx * r * 1.05, cy + fy * r * 1.05),
          _strokePaint,
        );
        _fillPaint.color = const Color(0xFF581C87);
        canvas.drawCircle(Offset(cx, cy), r * 0.58, _fillPaint);
        _fillPaint.color = const Color(0xFFF8FAFC);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx - r * 0.22, cy - r * 0.28), width: r * 0.55, height: r * 0.24),
          _fillPaint,
        );
        return;

      case 'wizard':
        // Mũ choàng xanh lam + quả cầu lửa quanh tay
        _fillPaint.color = const Color(0xFF1E40AF);
        canvas.drawCircle(Offset(cx, cy), r * 0.60, _fillPaint);
        _fillPaint.color = const Color(0xFFF5CBA7);
        canvas.drawCircle(Offset(cx + fx * r * 0.16, cy + fy * r * 0.16), r * 0.34, _fillPaint);
        _fillPaint.color = const Color(0xFFF97316);
        canvas.drawCircle(Offset(cx + fx * r * 0.65 + px * r * 0.38, cy + fy * r * 0.65 + py * r * 0.38), r * 0.24, _fillPaint);
        _fillPaint.color = const Color(0xFFFEF08A);
        canvas.drawCircle(Offset(cx + fx * r * 0.65 + px * r * 0.38, cy + fy * r * 0.65 + py * r * 0.38), r * 0.12, _fillPaint);
        return;

      case 'skeleton':
        // Hộp sọ trắng + hốc mắt đen nhỏ
        _fillPaint.color = const Color(0xFFF8FAFC);
        canvas.drawCircle(Offset(cx, cy), r * 0.60, _fillPaint);
        _fillPaint.color = const Color(0xFF0F172A);
        canvas.drawCircle(Offset(cx - r * 0.18, cy - r * 0.08), r * 0.12, _fillPaint);
        canvas.drawCircle(Offset(cx + r * 0.18, cy - r * 0.08), r * 0.12, _fillPaint);
        return;

      case 'goblin_stab':
      case 'goblin_spear':
        // Mặt xanh lá + tai nhọn + dao / giáo
        _fillPaint.color = const Color(0xFF4ADE80);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: r * 1.48, height: r * 0.56),
          _fillPaint,
        );
        canvas.drawCircle(Offset(cx, cy), r * 0.50, _fillPaint);
        _strokePaint
          ..color = u.unitCode == 'goblin_spear'
              ? const Color(0xFFD97706)
              : const Color(0xFFE2E8F0)
          ..strokeWidth = r * 0.18;
        canvas.drawLine(
          Offset(cx + px * r * 0.42, cy + py * r * 0.42),
          Offset(cx + px * r * 0.35 + fx * r * (u.unitCode == 'goblin_spear' ? 1.15 : 0.72),
              cy + py * r * 0.35 + fy * r * (u.unitCode == 'goblin_spear' ? 1.15 : 0.72)),
          _strokePaint,
        );
        return;

      case 'minion':
        final wingSpread = sin(engine.matchTime * 14.0 + u.uid) * r * 0.28;
        _fillPaint.color = const Color(0xFF312E81);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx - r * 0.88, cy + wingSpread), width: r * 0.82, height: r * 0.42),
          _fillPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx + r * 0.88, cy - wingSpread), width: r * 0.82, height: r * 0.42),
          _fillPaint,
        );
        _fillPaint.color = const Color(0xFF6366F1);
        canvas.drawCircle(Offset(cx, cy), r * 0.54, _fillPaint);
        _fillPaint.color = const Color(0xFFFDE047);
        canvas.drawCircle(Offset(cx - r * 0.18, cy - r * 0.08), r * 0.13, _fillPaint);
        canvas.drawCircle(Offset(cx + r * 0.18, cy - r * 0.08), r * 0.13, _fillPaint);
        return;

      case 'baby_dragon':
        final wingSpread = sin(engine.matchTime * 11.0 + u.uid) * r * 0.28;
        _fillPaint.color = const Color(0xFF10B981);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx - r * 0.92, cy + wingSpread), width: r * 0.92, height: r * 0.52),
          _fillPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx + r * 0.92, cy - wingSpread), width: r * 0.92, height: r * 0.52),
          _fillPaint,
        );
        _fillPaint.color = const Color(0xFF059669);
        canvas.drawCircle(Offset(cx, cy), r * 0.62, _fillPaint);
        _fillPaint.color = const Color(0xFFFDE68A);
        canvas.drawCircle(Offset(cx - r * 0.34, cy - r * 0.44), r * 0.15, _fillPaint);
        canvas.drawCircle(Offset(cx + r * 0.34, cy - r * 0.44), r * 0.15, _fillPaint);
        _fillPaint.color = const Color(0xFFFBBF24);
        canvas.drawCircle(Offset(cx - r * 0.20, cy - r * 0.06), r * 0.14, _fillPaint);
        canvas.drawCircle(Offset(cx + r * 0.20, cy - r * 0.06), r * 0.14, _fillPaint);
        return;

      default:
        _drawSimpleText(
          canvas,
          u.glyph,
          Offset(cx, cy),
          u.secondaryColor,
          (r * 0.72).clamp(7.0, 11.5),
        );
    }
  }

  void _drawProjectiles(Canvas canvas, double sx, double sy, double unitScale) {
    for (final p in engine.projectiles) {
      final px = p.x * sx;
      final py = p.y * sy;
      final angle = atan2(p.targetY - p.startY, p.targetX - p.startX);
      final dx = cos(angle);
      final dy = sin(angle);

      if (p.isSpell) {
        final targetOff = Offset(p.targetX * sx, p.targetY * sy);
        final sr = p.splashRadius * unitScale;
        if (p.kind == ProjectileKind.spellFireball) {
          _fillPaint.color = const Color(0xFFF97316).withAlpha(42);
          canvas.drawCircle(targetOff, sr, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFF97316).withAlpha(190)
            ..strokeWidth = 2.0;
          canvas.drawCircle(targetOff, sr, _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha(170)
            ..strokeWidth = 1.6;
          canvas.drawCircle(targetOff, sr * (1.0 - p.progress * 0.65), _strokePaint);

          final arc = sin(p.progress * pi) * unitScale * 3.0;
          // Đuôi sao chổi lửa 4 lớp
          for (var i = 3; i >= 1; i--) {
            final tp = (p.progress - i * 0.06).clamp(0.0, 1.0);
            final tx = (p.startX + (p.targetX - p.startX) * tp) * sx;
            final ty = (p.startY + (p.targetY - p.startY) * tp) * sy -
                sin(tp * pi) * unitScale * 3.0;
            _fillPaint.color =
                const Color(0xFFF97316).withAlpha((185 - i * 42).clamp(30, 200));
            canvas.drawCircle(
              Offset(tx, ty),
              unitScale * (0.58 - i * 0.11),
              _fillPaint,
            );
          }
          _fillPaint.color = const Color(0xFFDC2626);
          canvas.drawCircle(Offset(px, py - arc), unitScale * 0.72, _fillPaint);
          _fillPaint.color = const Color(0xFFF97316);
          canvas.drawCircle(Offset(px, py - arc), unitScale * 0.50, _fillPaint);
          _fillPaint.color = const Color(0xFFFEF9C3);
          canvas.drawCircle(Offset(px, py - arc), unitScale * 0.28, _fillPaint);
        } else if (p.kind == ProjectileKind.spellArrows) {
          _fillPaint.color = const Color(0xFF38BDF8).withAlpha(32);
          canvas.drawCircle(targetOff, sr, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFE0F2FE).withAlpha(175)
            ..strokeWidth = 1.8;
          canvas.drawCircle(targetOff, sr, _strokePaint);
          final arc = sin(p.progress * pi) * unitScale * 3.3;
          _strokePaint
            ..color = const Color(0xFFF8FAFC)
            ..strokeWidth = 2.0;
          for (var i = 0; i < 8; i++) {
            final ox = (i - 3.5) * unitScale * 0.26;
            final oy = ((i % 3) - 1) * unitScale * 0.22;
            final ax = px + ox;
            final ay = py - arc + oy;
            canvas.drawLine(
              Offset(ax - dx * 9, ay - dy * 9 - 4),
              Offset(ax + dx * 6, ay + dy * 6),
              _strokePaint,
            );
          }
        } else if (p.kind == ProjectileKind.spellFreeze) {
          _fillPaint.color = const Color(0xFF7DD3FC).withAlpha(55);
          canvas.drawCircle(targetOff, sr * (0.4 + 0.6 * p.progress), _fillPaint);
          _strokePaint
            ..color = const Color(0xFFE0F2FE).withAlpha(220)
            ..strokeWidth = 2.4;
          canvas.drawCircle(targetOff, sr, _strokePaint);
          for (var i = 0; i < 6; i++) {
            final a = i * (pi / 3) + p.progress * 0.8;
            canvas.drawLine(
              targetOff,
              Offset(
                targetOff.dx + cos(a) * sr * 0.85,
                targetOff.dy + sin(a) * sr * 0.85,
              ),
              _strokePaint,
            );
          }
        } else if (p.kind == ProjectileKind.spellRage) {
          _fillPaint.color = const Color(0xFFD946EF).withAlpha(48);
          canvas.drawCircle(targetOff, sr, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFF0ABFC).withAlpha(215)
            ..strokeWidth = 2.4;
          canvas.drawArc(
            Rect.fromCircle(center: targetOff, radius: sr * 0.88),
            p.progress * 6.0,
            pi * 1.35,
            false,
            _strokePaint,
          );
          _strokePaint.color = const Color(0xFFFDE047).withAlpha(190);
          canvas.drawArc(
            Rect.fromCircle(center: targetOff, radius: sr * 0.56),
            -p.progress * 7.0,
            pi * 1.15,
            false,
            _strokePaint,
          );
        } else if (p.kind == ProjectileKind.spellPoison) {
          _fillPaint.color = const Color(0xFF10B981).withAlpha(42);
          canvas.drawCircle(targetOff, sr, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFA855F7).withAlpha(200)
            ..strokeWidth = 2.2;
          canvas.drawCircle(targetOff, sr, _strokePaint);
        } else {
          // Zap charging lightning streak
          _strokePaint
            ..color = const Color(0xFF38BDF8).withAlpha(220)
            ..strokeWidth = 5.2
            ..strokeCap = StrokeCap.round;
          final bolt = Path()
            ..moveTo(targetOff.dx - 10, targetOff.dy - sr * 2.2)
            ..lineTo(targetOff.dx + 8, targetOff.dy - sr * 1.2)
            ..lineTo(targetOff.dx - 6, targetOff.dy - sr * 0.7)
            ..lineTo(targetOff.dx, targetOff.dy);
          canvas.drawPath(bolt, _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFEF08A)
            ..strokeWidth = 2.4;
          canvas.drawPath(bolt, _strokePaint);
        }
        continue;
      }

      switch (p.kind) {
        case ProjectileKind.towerShot:
          _fillPaint.color = const Color(0xFF0F172A);
          canvas.drawCircle(Offset(px, py), unitScale * 0.25, _fillPaint);
          _fillPaint.color = p.color;
          canvas.drawCircle(Offset(px, py), unitScale * 0.13, _fillPaint);
          break;
        case ProjectileKind.cannonBall:
          // Đuôi khói đại bác Royal Giant
          _fillPaint.color = const Color(0xFFCBD5E1).withAlpha(110);
          canvas.drawCircle(
            Offset(px - dx * 9, py - dy * 9),
            unitScale * 0.28,
            _fillPaint,
          );
          _fillPaint.color = const Color(0xFF94A3B8).withAlpha(75);
          canvas.drawCircle(
            Offset(px - dx * 16, py - dy * 16),
            unitScale * 0.22,
            _fillPaint,
          );
          _fillPaint.color = const Color(0xFF0F172A);
          canvas.drawCircle(Offset(px, py), unitScale * 0.42, _fillPaint);
          _fillPaint.color = const Color(0xFFFDE047).withAlpha(190);
          canvas.drawCircle(
            Offset(px + 2, py - 2),
            unitScale * 0.14,
            _fillPaint,
          );
          break;
        case ProjectileKind.bomb:
          _fillPaint.color = const Color(0xFF0F172A);
          canvas.drawCircle(Offset(px, py), unitScale * 0.36, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFFDE047)
            ..strokeWidth = 1.8;
          canvas.drawLine(
            Offset(px + 2, py - 4),
            Offset(px + 6, py - 9),
            _strokePaint,
          );
          _fillPaint.color = const Color(0xFFF97316);
          canvas.drawCircle(Offset(px + 6, py - 9), unitScale * 0.20, _fillPaint);
          _fillPaint.color = const Color(0xFFFEF9C3);
          canvas.drawCircle(Offset(px + 6, py - 9), unitScale * 0.10, _fillPaint);
          break;
        case ProjectileKind.iceShard:
          for (var i = 1; i <= 2; i++) {
            _fillPaint.color = const Color(0xFF7DD3FC).withAlpha(140 - i * 45);
            canvas.drawCircle(
              Offset(px - dx * i * 7, py - dy * i * 7),
              unitScale * (0.24 - i * 0.05),
              _fillPaint,
            );
          }
          final shard = Path()
            ..moveTo(px + dx * 8, py + dy * 8)
            ..lineTo(px - dy * 4.5, py + dx * 4.5)
            ..lineTo(px - dx * 8, py - dy * 8)
            ..lineTo(px + dy * 4.5, py - dx * 4.5)
            ..close();
          _fillPaint.color = const Color(0xFF38BDF8);
          canvas.drawPath(shard, _fillPaint);
          _fillPaint.color = const Color(0xFFE0F2FE);
          canvas.drawCircle(Offset(px, py), unitScale * 0.14, _fillPaint);
          break;
        case ProjectileKind.fireBreath:
          for (var i = 1; i <= 3; i++) {
            _fillPaint.color =
                const Color(0xFFF97316).withAlpha((165 - i * 42).clamp(25, 180));
            canvas.drawCircle(
              Offset(px - dx * i * 6.5, py - dy * i * 6.5),
              unitScale * (0.34 - i * 0.07),
              _fillPaint,
            );
          }
          _fillPaint.color = const Color(0xFFEA580C);
          canvas.drawCircle(Offset(px, py), unitScale * 0.40, _fillPaint);
          _fillPaint.color = const Color(0xFFFDE047);
          canvas.drawCircle(Offset(px, py), unitScale * 0.22, _fillPaint);
          break;
        case ProjectileKind.magicOrb:
          for (var i = 1; i <= 2; i++) {
            _fillPaint.color = p.color.withAlpha(140 - i * 45);
            canvas.drawCircle(
              Offset(px - dx * i * 6.5, py - dy * i * 6.5),
              unitScale * (0.28 - i * 0.06),
              _fillPaint,
            );
          }
          _fillPaint.color = p.color;
          canvas.drawCircle(Offset(px, py), unitScale * 0.34, _fillPaint);
          _fillPaint.color = const Color(0xFFFEF9C3);
          canvas.drawCircle(Offset(px, py), unitScale * 0.16, _fillPaint);
          break;
        default:
          // Arrow / Spear / Dart có vệt tốc độ
          _strokePaint
            ..color = (p.kind == ProjectileKind.dart
                    ? const Color(0xFFFDE047)
                    : const Color(0xFFBAE6FD))
                .withAlpha(145)
            ..strokeWidth = p.kind == ProjectileKind.dart ? 2.0 : 1.6;
          canvas.drawLine(
            Offset(px - dx * 15, py - dy * 15),
            Offset(px - dx * 4, py - dy * 4),
            _strokePaint,
          );
          _strokePaint
            ..color = p.kind == ProjectileKind.dart
                ? const Color(0xFFFDE047)
                : const Color(0xFFF8FAFC)
            ..strokeWidth = p.kind == ProjectileKind.dart ? 2.6 : 2.2;
          canvas.drawLine(
            Offset(px - dx * 7, py - dy * 7),
            Offset(px + dx * 7, py + dy * 7),
            _strokePaint,
          );
          _fillPaint.color = Colors.white;
          canvas.drawCircle(
            Offset(px + dx * 7, py + dy * 7),
            1.8,
            _fillPaint,
          );
      }
    }
  }

  void _drawEffects(Canvas canvas, double sx, double sy, double unitScale) {
    for (final e in engine.effects) {
      final t = e.progress;
      final inv = 1.0 - t;
      final alpha = (inv * 235).round().clamp(0, 255);
      final center = Offset(e.x * sx, e.y * sy);
      final r = e.radius * unitScale;

      switch (e.kind) {
        case EffectKind.ring:
          _strokePaint
            ..color = e.color.withAlpha(alpha)
            ..strokeWidth = 3.2 * inv + 1.0;
          canvas.drawCircle(center, r * (0.30 + 0.70 * t), _strokePaint);
          _strokePaint
            ..color = Colors.white.withAlpha((inv * 155).round())
            ..strokeWidth = 1.4;
          canvas.drawCircle(center, r * (0.20 + 0.58 * t), _strokePaint);
          break;

        case EffectKind.spawnPulse:
          _strokePaint
            ..color = e.color.withAlpha(alpha)
            ..strokeWidth = 3.4 * inv + 1.0;
          canvas.drawCircle(center, r * (0.28 + 0.72 * t), _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha((inv * 190).round())
            ..strokeWidth = 2.0 * inv + 0.6;
          canvas.drawCircle(center, r * (0.12 + 0.90 * t), _strokePaint);
          break;

        case EffectKind.shieldBreak:
          _strokePaint
            ..color = const Color(0xFFF8FAFC).withAlpha(alpha)
            ..strokeWidth = 3.6 * inv + 1.0;
          canvas.drawCircle(center, r * (0.35 + 0.65 * t), _strokePaint);
          for (var i = 0; i < 6; i++) {
            final a = i * (pi / 3) + 0.25;
            final p1 = Offset(
              center.dx + cos(a) * r * (0.28 + 0.35 * t),
              center.dy + sin(a) * r * (0.28 + 0.35 * t),
            );
            final p2 = Offset(
              center.dx + cos(a) * r * (0.55 + 0.55 * t),
              center.dy + sin(a) * r * (0.55 + 0.55 * t),
            );
            canvas.drawLine(p1, p2, _strokePaint);
          }
          break;

        case EffectKind.chargeBurst:
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha(alpha)
            ..strokeWidth = 3.4 * inv + 1.0;
          canvas.drawCircle(center, r * (0.35 + 0.65 * t), _strokePaint);
          for (var i = 0; i < 8; i++) {
            final a = i * (pi / 4);
            canvas.drawLine(
              Offset(
                center.dx + cos(a) * r * 0.25,
                center.dy + sin(a) * r * 0.25,
              ),
              Offset(
                center.dx + cos(a) * r * (0.65 + 0.45 * t),
                center.dy + sin(a) * r * (0.65 + 0.45 * t),
              ),
              _strokePaint,
            );
          }
          break;

        case EffectKind.slashArc:
          const sweep = 1.65;
          final arcRect = Rect.fromCircle(
            center: center,
            radius: r * (0.72 + 0.30 * t),
          );
          _strokePaint
            ..color = e.color.withAlpha(alpha)
            ..strokeWidth = (6.2 * inv + 1.8)
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            arcRect,
            e.angle - sweep * 0.5 + t * 0.25,
            sweep,
            false,
            _strokePaint,
          );
          _strokePaint
            ..color = Colors.white.withAlpha((inv * 230).round())
            ..strokeWidth = 2.6 * inv + 0.8;
          canvas.drawArc(
            arcRect,
            e.angle - sweep * 0.36 + t * 0.25,
            sweep * 0.72,
            false,
            _strokePaint,
          );
          break;

        // Vòng gió lốc xoáy phụ khi Valkyrie / Dark Prince xoay rìu
        case EffectKind.spinSlash:
          final rot = t * pi * 2.4;
          final arcRect = Rect.fromCircle(center: center, radius: r * 0.90);
          _fillPaint.color = e.color.withAlpha((inv * 80).round());
          canvas.drawCircle(center, r * 0.94, _fillPaint);
          _strokePaint
            ..color = Colors.white.withAlpha((inv * 145).round())
            ..strokeWidth = 2.2;
          canvas.drawCircle(center, r * (0.45 + 0.58 * t), _strokePaint);
          _strokePaint
            ..color = e.color.withAlpha(alpha)
            ..strokeWidth = 5.8 * inv + 1.5
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(arcRect, rot, pi * 0.82, false, _strokePaint);
          canvas.drawArc(arcRect, rot + pi, pi * 0.82, false, _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFEF9C3).withAlpha((inv * 235).round())
            ..strokeWidth = 2.6 * inv + 0.7;
          canvas.drawArc(arcRect, rot + 0.14, pi * 0.58, false, _strokePaint);
          canvas.drawArc(
            arcRect,
            rot + pi + 0.14,
            pi * 0.58,
            false,
            _strokePaint,
          );
          break;

        case EffectKind.impactStar:
          _fillPaint.color =
              const Color(0xFFFEF9C3).withAlpha((inv * 210).round());
          canvas.drawCircle(center, r * 0.35 * inv + 2.0, _fillPaint);
          _strokePaint
            ..color = e.color.withAlpha(alpha)
            ..strokeWidth = 3.0 * inv + 0.8
            ..strokeCap = StrokeCap.round;
          for (var i = 0; i < 8; i++) {
            final a = i * (pi / 4) + 0.18;
            final outer = r * (0.45 + 0.62 * t);
            canvas.drawLine(
              Offset(
                center.dx + cos(a) * r * 0.18,
                center.dy + sin(a) * r * 0.18,
              ),
              Offset(center.dx + cos(a) * outer, center.dy + sin(a) * outer),
              _strokePaint,
            );
          }
          break;

        case EffectKind.hitSparks:
          _strokePaint
            ..color = e.color.withAlpha(alpha)
            ..strokeWidth = 2.2 * inv + 0.6
            ..strokeCap = StrokeCap.round;
          for (var i = 0; i < 5; i++) {
            final a = e.angle + (i - 2) * 0.42;
            final dist1 = r * (0.20 + 0.40 * t);
            final dist2 = r * (0.55 + 0.65 * t);
            canvas.drawLine(
              Offset(center.dx + cos(a) * dist1, center.dy + sin(a) * dist1),
              Offset(center.dx + cos(a) * dist2, center.dy + sin(a) * dist2),
              _strokePaint,
            );
          }
          break;

        case EffectKind.rageBurst:
          _fillPaint.color =
              const Color(0xFFD946EF).withAlpha((inv * 95).round());
          canvas.drawCircle(center, r * (0.45 + 0.55 * t), _fillPaint);
          _strokePaint
            ..color = const Color(0xFFF0ABFC).withAlpha(alpha)
            ..strokeWidth = 3.6 * inv + 1.0;
          canvas.drawCircle(center, r * (0.35 + 0.65 * t), _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha((inv * 220).round())
            ..strokeWidth = 2.2 * inv + 0.6;
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r * 0.72),
            t * 5.0,
            pi * 1.3,
            false,
            _strokePaint,
          );
          break;

        case EffectKind.poisonCloud:
          _fillPaint.color =
              const Color(0xFF10B981).withAlpha((inv * 115).round());
          canvas.drawCircle(center, r * (0.45 + 0.55 * t), _fillPaint);
          _fillPaint.color =
              const Color(0xFFA855F7).withAlpha((inv * 90).round());
          canvas.drawCircle(center, r * (0.3 + 0.45 * t), _fillPaint);
          _strokePaint
            ..color = const Color(0xFF6EE7B7).withAlpha(alpha)
            ..strokeWidth = 2.6 * inv + 0.8;
          canvas.drawCircle(center, r * (0.5 + 0.5 * t), _strokePaint);
          break;

        case EffectKind.freezeBlast:
        case EffectKind.frostNova:
          _fillPaint.color =
              const Color(0xFF7DD3FC).withAlpha((inv * 145).round());
          canvas.drawCircle(center, r * (0.45 + 0.55 * t), _fillPaint);
          _strokePaint
            ..color = const Color(0xFFE0F2FE).withAlpha(alpha)
            ..strokeWidth = 2.8 * inv + 1.0;
          canvas.drawCircle(center, r * (0.50 + 0.50 * t), _strokePaint);
          for (var i = 0; i < 6; i++) {
            final a = i * (pi / 3) + 0.2 * t;
            final len = r * (0.48 + 0.56 * t);
            final tx = center.dx + cos(a) * len;
            final ty = center.dy + sin(a) * len;
            canvas.drawLine(center, Offset(tx, ty), _strokePaint);
            // Nhánh bông tuyết chữ V
            canvas.drawLine(
              Offset(center.dx + cos(a) * len * 0.65,
                  center.dy + sin(a) * len * 0.65),
              Offset(center.dx + cos(a + 0.42) * len * 0.86,
                  center.dy + sin(a + 0.42) * len * 0.86),
              _strokePaint,
            );
            canvas.drawLine(
              Offset(center.dx + cos(a) * len * 0.65,
                  center.dy + sin(a) * len * 0.65),
              Offset(center.dx + cos(a - 0.42) * len * 0.86,
                  center.dy + sin(a - 0.42) * len * 0.86),
              _strokePaint,
            );
          }
          break;

        case EffectKind.zapFlash:
          _fillPaint.color =
              const Color(0xFF38BDF8).withAlpha((inv * 145).round());
          canvas.drawCircle(center, r, _fillPaint);
          _strokePaint
            ..color = const Color(0xFF7DD3FC).withAlpha(alpha)
            ..strokeWidth = 4.8 * inv + 1.2;
          canvas.drawCircle(center, r * (0.45 + 0.55 * t), _strokePaint);
          final boltMain = Path()
            ..moveTo(center.dx - r * 0.22, center.dy - r * 1.65)
            ..lineTo(center.dx + r * 0.22, center.dy - r * 0.72)
            ..lineTo(center.dx - r * 0.14, center.dy - r * 0.50)
            ..lineTo(center.dx + r * 0.18, center.dy + r * 0.12);
          final boltBranch = Path()
            ..moveTo(center.dx + r * 0.18, center.dy - r * 0.70)
            ..lineTo(center.dx + r * 0.58, center.dy - r * 0.24)
            ..moveTo(center.dx - r * 0.14, center.dy - r * 0.48)
            ..lineTo(center.dx - r * 0.56, center.dy - r * 0.08);
          _strokePaint
            ..color = const Color(0xFF38BDF8).withAlpha(alpha)
            ..strokeWidth = 5.4 * inv + 1.4;
          canvas.drawPath(boltMain, _strokePaint);
          canvas.drawPath(boltBranch, _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFEF9C3).withAlpha(alpha)
            ..strokeWidth = 2.4 * inv + 0.8;
          canvas.drawPath(boltMain, _strokePaint);
          canvas.drawPath(boltBranch, _strokePaint);
          break;

        case EffectKind.fireRing:
          _strokePaint
            ..color = e.color.withAlpha(alpha)
            ..strokeWidth = 4.2 * inv + 1.0;
          canvas.drawCircle(center, r * (0.35 + 0.65 * t), _strokePaint);
          _fillPaint.color =
              const Color(0xFFFDE047).withAlpha((inv * 155).round());
          canvas.drawCircle(center, r * 0.42 * inv, _fillPaint);
          break;

        case EffectKind.fireExplosion:
        case EffectKind.deathBoom:
        case EffectKind.towerCollapse:
          _strokePaint
            ..color = e.color.withAlpha((inv * 225).round())
            ..strokeWidth = 4.6 * inv + 1.2;
          canvas.drawCircle(center, r * (0.50 + 0.62 * t), _strokePaint);
          _fillPaint.color = e.color.withAlpha((inv * 165).round());
          canvas.drawCircle(center, r * (0.42 + 0.54 * t), _fillPaint);
          _fillPaint.color =
              const Color(0xFFFEF9C3).withAlpha((inv * 220).round());
          canvas.drawCircle(center, r * 0.52 * inv, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha((inv * 200).round())
            ..strokeWidth = 2.4 * inv + 0.6;
          for (var i = 0; i < 8; i++) {
            final a = i * (pi / 4) + t * 0.25;
            canvas.drawLine(
              Offset(center.dx + cos(a) * r * 0.35,
                  center.dy + sin(a) * r * 0.35),
              Offset(center.dx + cos(a) * r * (0.78 + 0.38 * t),
                  center.dy + sin(a) * r * (0.78 + 0.38 * t)),
              _strokePaint,
            );
          }
          break;

        case EffectKind.arrowsRain:
          _fillPaint.color =
              const Color(0xFF0EA5E9).withAlpha((inv * 72).round());
          canvas.drawCircle(center, r, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFE0F2FE).withAlpha((inv * 150).round())
            ..strokeWidth = 1.6;
          canvas.drawCircle(center, r * (0.55 + 0.45 * t), _strokePaint);
          _strokePaint
            ..color = const Color(0xFFF8FAFC).withAlpha(alpha)
            ..strokeWidth = 2.0;
          for (var i = 0; i < 20; i++) {
            final a = i * (2 * pi / 20) + 0.15;
            final dist = r * (0.16 + ((i * 37) % 100) / 130.0);
            final ax = center.dx + cos(a) * dist;
            final ay = center.dy + sin(a) * dist - inv * 24.0;
            canvas.drawLine(
              Offset(ax - 4, ay - 12),
              Offset(ax, ay),
              _strokePaint,
            );
          }
          break;
      }
    }
  }

  void _drawFloatingTexts(
    Canvas canvas,
    double sx,
    double sy,
    double unitScale,
  ) {
    for (final f in engine.floatingTexts) {
      final alpha = ((1.0 - f.progress) * 255).round().clamp(0, 255);
      _drawSimpleText(
        canvas,
        f.text,
        Offset(f.x * sx, f.y * sy),
        f.color.withAlpha(alpha),
        f.fontSize,
        shadowAlpha: (alpha * 0.75).round(),
      );
    }
  }

  void _drawHealthBar(
    Canvas canvas, {
    required double cx,
    required double top,
    required double width,
    required double height,
    required double ratio,
    required bool isPlayer,
    String? label,
  }) {
    final bgRect = Rect.fromLTWH(cx - width / 2, top, width, height);
    _fillPaint.color = const Color(0xFF0F172A).withAlpha(220);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, Radius.circular(height / 2)),
      _fillPaint,
    );

    final fillWidth = (width - 2.0) * ratio.clamp(0.0, 1.0);
    if (fillWidth > 0) {
      _fillPaint.color =
          isPlayer ? const Color(0xFF38BDF8) : const Color(0xFFEF4444);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            cx - width / 2 + 1.0,
            top + 1.0,
            fillWidth,
            height - 2.0,
          ),
          Radius.circular((height - 2.0) / 2),
        ),
        _fillPaint,
      );
    }

    if (label != null) {
      _drawSimpleText(
        canvas,
        label,
        Offset(cx, top - 6.0),
        Colors.white,
        8.8,
        shadowAlpha: 210,
      );
    }
  }

  void _drawSimpleText(
    Canvas canvas,
    String text,
    Offset center,
    Color color,
    double fontSize, {
    int shadowAlpha = 0,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          shadows: shadowAlpha > 0
              ? [
                  Shadow(
                    color: Colors.black.withAlpha(shadowAlpha),
                    blurRadius: 0,
                    offset: const Offset(0.8, 0.8),
                  ),
                ]
              : null,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant ArenaPainter oldDelegate) =>
      oldDelegate.cardImages.length != cardImages.length ||
      oldDelegate.engine != engine;
}
