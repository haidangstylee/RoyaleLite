import 'dart:math';

import 'package:flutter/material.dart';

import '../engine/arena_constants.dart';
import '../engine/game_engine.dart';
import '../models/card_model.dart';
import '../models/projectile_model.dart';
import '../models/spell_effect_model.dart';
import '../models/tower_model.dart';
import '../models/unit_model.dart';

class ArenaPainter extends CustomPainter {
  final GameEngine engine;

  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _strokePaint = Paint()..style = PaintingStyle.stroke;

  ArenaPainter({required this.engine}) : super(repaint: engine);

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
    _drawPlacementOverlay(canvas, size, sx, sy, unitScale);
    _drawTowers(canvas, sx, sy, unitScale);
    _drawUnits(canvas, sx, sy, unitScale, flyingPass: false);
    _drawUnits(canvas, sx, sy, unitScale, flyingPass: true);
    _drawProjectiles(canvas, sx, sy, unitScale);
    _drawEffects(canvas, sx, sy, unitScale);
    _drawFloatingTexts(canvas, sx, sy, unitScale);

    canvas.restore();
  }

  void _drawField(Canvas canvas, Size size, double sx, double sy) {
    const lightGrass = Color(0xFF5FA848);
    const darkGrass = Color(0xFF559B3E);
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

    _fillPaint.color = const Color(0xFFCBB68E).withAlpha(110);
    for (final bx in ArenaConstants.bridgeXs) {
      final pathRect = Rect.fromLTRB(
        (bx - 1.05) * sx,
        5.2 * sy,
        (bx + 1.05) * sx,
        (ArenaConstants.height - 5.2) * sy,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pathRect, Radius.circular(0.6 * sx)),
        _fillPaint,
      );
    }

    canvas.drawRect(
      Rect.fromLTRB(3.2 * sx, 2.2 * sy, 14.8 * sx, 3.3 * sy),
      _fillPaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(
        3.2 * sx,
        (ArenaConstants.height - 3.3) * sy,
        14.8 * sx,
        (ArenaConstants.height - 2.2) * sy,
      ),
      _fillPaint,
    );

    _strokePaint
      ..color = const Color(0xFF2F5E24)
      ..strokeWidth = 3.0;
    canvas.drawRect(Offset.zero & size, _strokePaint);
  }

  void _drawRiverAndBridges(Canvas canvas, Size size, double sx, double sy) {
    final top = ArenaConstants.riverTop * sy;
    final bottom = ArenaConstants.riverBottom * sy;
    final height = bottom - top;

    _fillPaint.color = const Color(0xFF3E6F2D);
    canvas.drawRect(
      Rect.fromLTWH(0, top - 3, size.width, height + 6),
      _fillPaint,
    );

    _fillPaint.color = const Color(0xFF2B88C9);
    canvas.drawRect(Rect.fromLTWH(0, top, size.width, height), _fillPaint);

    _strokePaint
      ..color = const Color(0xFF7DD3FC).withAlpha(140)
      ..strokeWidth = 1.6;
    final phase = (engine.matchTime * 1.8) % 2.4;
    for (var x = -1.0; x < ArenaConstants.width + 1.0; x += 2.4) {
      final wx = (x + phase) * sx;
      final wy = top + height * 0.36;
      canvas.drawLine(Offset(wx, wy), Offset(wx + sx * 0.9, wy), _strokePaint);
      canvas.drawLine(
        Offset(wx + sx * 0.7, top + height * 0.70),
        Offset(wx + sx * 1.5, top + height * 0.70),
        _strokePaint,
      );
    }

    for (final bx in ArenaConstants.bridgeXs) {
      final halfW = ArenaConstants.bridgeHalfWidth * sx;
      final rect =
          Rect.fromLTRB(bx * sx - halfW, top - 4, bx * sx + halfW, bottom + 4);
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));

      _fillPaint.color = const Color(0xFF8C5A2B);
      canvas.drawRRect(rrect, _fillPaint);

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

      final baseRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 1.85,
          height: r * 1.75,
        ),
        Radius.circular(r * 0.32),
      );
      _fillPaint.color = const Color(0xFFE2E8F0);
      canvas.drawRRect(baseRect, _fillPaint);
      _strokePaint
        ..color = const Color(0xFF334155)
        ..strokeWidth = 2.0;
      canvas.drawRRect(baseRect, _strokePaint);

      final innerRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy - r * 0.08),
          width: r * 1.38,
          height: r * 1.28,
        ),
        Radius.circular(r * 0.25),
      );
      _fillPaint.color = teamColor;
      canvas.drawRRect(innerRect, _fillPaint);

      if (tower.type == TowerType.king) {
        _fillPaint.color = roofColor;
        canvas.drawCircle(Offset(cx, cy - r * 0.08), r * 0.56, _fillPaint);

        _fillPaint.color = const Color(0xFFFACC15);
        final crownPath = Path()
          ..moveTo(cx - r * 0.36, cy + r * 0.06)
          ..lineTo(cx - r * 0.42, cy - r * 0.28)
          ..lineTo(cx - r * 0.16, cy - r * 0.10)
          ..lineTo(cx, cy - r * 0.36)
          ..lineTo(cx + r * 0.16, cy - r * 0.10)
          ..lineTo(cx + r * 0.42, cy - r * 0.28)
          ..lineTo(cx + r * 0.36, cy + r * 0.06)
          ..close();
        canvas.drawPath(crownPath, _fillPaint);

        if (!tower.isActive) {
          _drawSimpleText(
            canvas,
            'Zzz',
            Offset(cx + r * 0.55, cy - r * 0.72),
            const Color(0xFFE0F2FE),
            9.5,
          );
        }
      } else {
        final recoil = tower.recoilTimer > 0.0 ? r * 0.14 : 0.0;
        final dx = cos(tower.turretAngle);
        final dy = sin(tower.turretAngle);
        _strokePaint
          ..color = const Color(0xFF1E293B)
          ..strokeWidth = r * 0.26
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(cx - dx * recoil, cy - dy * recoil),
          Offset(cx + dx * (r * 0.62 - recoil), cy + dy * (r * 0.62 - recoil)),
          _strokePaint,
        );
        _fillPaint.color = const Color(0xFFFDE047);
        canvas.drawCircle(Offset(cx, cy - r * 0.05), r * 0.28, _fillPaint);
      }

      if (tower.stunTimer > 0.0) {
        _strokePaint
          ..color = const Color(0xFF38BDF8)
          ..strokeWidth = 2.5;
        canvas.drawCircle(Offset(cx, cy), r * 1.05, _strokePaint);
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
          center: Offset(cx, groundCy + (u.isFlying ? r * 0.15 : r * 0.42)),
          width: r * (u.isFlying ? 1.55 : 1.75),
          height: r * (u.isFlying ? 0.8 : 0.92),
        ),
        _fillPaint,
      );

      if (u.isDeploying) {
        _strokePaint
          ..color = (isPlayer ? const Color(0xFF38BDF8) : const Color(0xFFF87171))
              .withAlpha(200)
          ..strokeWidth = 2.0;
        canvas.drawCircle(Offset(cx, groundCy), r * 1.25, _strokePaint);
      }

      final bodyColor = u.hitFlashTimer > 0.0 ? Colors.white : u.primaryColor;
      final ringColor =
          isPlayer ? const Color(0xFF3B82F6) : const Color(0xFFEF4444);

      _fillPaint.color = ringColor;
      canvas.drawCircle(Offset(cx, cy), r * 1.06, _fillPaint);

      _fillPaint.color = bodyColor;
      canvas.drawCircle(Offset(cx, cy), r * 0.84, _fillPaint);

      _drawUnitDetail(canvas, u, cx, cy, r);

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
          ..strokeWidth = 2.0;
        canvas.drawCircle(Offset(cx, cy), r * 1.22, _strokePaint);
      }

      if (u.hpRatio < 0.999 || u.maxHp >= 650) {
        _drawHealthBar(
          canvas,
          cx: cx,
          top: cy - r - 7.5,
          width: max(18.0, r * 2.15),
          height: u.isSwarmMember ? 3.2 : 4.2,
          ratio: u.hpRatio,
          isPlayer: isPlayer,
        );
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
    if (u.unitCode == 'minion' || u.unitCode == 'baby_dragon') {
      final wingSpread = sin(engine.matchTime * 14.0 + u.uid) * r * 0.25;
      _fillPaint.color = u.secondaryColor;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx - r * 0.9, cy + wingSpread),
          width: r * 0.72,
          height: r * 0.42,
        ),
        _fillPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + r * 0.9, cy - wingSpread),
          width: r * 0.72,
          height: r * 0.42,
        ),
        _fillPaint,
      );
    }

    if (u.unitCode == 'mini_pekka') {
      _fillPaint.color = u.secondaryColor;
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, cy - r * 0.08),
          width: r * 0.95,
          height: r * 0.34,
        ),
        _fillPaint,
      );
      return;
    }

    if (u.unitCode == 'valkyrie') {
      _strokePaint
        ..color = u.secondaryColor
        ..strokeWidth = 2.0;
      canvas.drawCircle(Offset(cx, cy), r * 0.52, _strokePaint);
      return;
    }

    if (u.unitCode == 'skeleton') {
      _fillPaint.color = const Color(0xFFF8FAFC);
      canvas.drawCircle(Offset(cx, cy), r * 0.58, _fillPaint);
      return;
    }

    if (r >= 9.0) {
      _drawSimpleText(
        canvas,
        u.glyph,
        Offset(cx, cy),
        u.secondaryColor,
        (r * 0.72).clamp(7.0, 11.5),
      );
    } else {
      _fillPaint.color = u.secondaryColor;
      canvas.drawCircle(Offset(cx, cy), r * 0.36, _fillPaint);
    }
  }

  void _drawProjectiles(Canvas canvas, double sx, double sy, double unitScale) {
    for (final p in engine.projectiles) {
      final px = p.x * sx;
      final py = p.y * sy;

      if (p.isSpell) {
        if (p.kind == ProjectileKind.spellFireball) {
          _strokePaint
            ..color = const Color(0xFFF97316).withAlpha(135)
            ..strokeWidth = 1.6;
          canvas.drawCircle(
            Offset(p.targetX * sx, p.targetY * sy),
            p.splashRadius * unitScale,
            _strokePaint,
          );
          final arc = sin(p.progress * pi) * unitScale * 2.8;
          _fillPaint.color = const Color(0xFFDC2626);
          canvas.drawCircle(Offset(px, py - arc), unitScale * 0.62, _fillPaint);
          _fillPaint.color = const Color(0xFFFDE047);
          canvas.drawCircle(Offset(px, py - arc), unitScale * 0.34, _fillPaint);
        } else if (p.kind == ProjectileKind.spellArrows) {
          _strokePaint
            ..color = const Color(0xFFE0F2FE).withAlpha(130)
            ..strokeWidth = 1.6;
          canvas.drawCircle(
            Offset(p.targetX * sx, p.targetY * sy),
            p.splashRadius * unitScale,
            _strokePaint,
          );
          final arc = sin(p.progress * pi) * unitScale * 3.0;
          _fillPaint.color = const Color(0xFFE0F2FE);
          canvas.drawCircle(Offset(px, py - arc), unitScale * 0.28, _fillPaint);
        } else {
          _strokePaint
            ..color = const Color(0xFFFEF08A)
            ..strokeWidth = 3.0;
          canvas.drawLine(
            Offset(p.targetX * sx - 4, (p.targetY - 3.0) * sy),
            Offset(p.targetX * sx, p.targetY * sy),
            _strokePaint,
          );
        }
        continue;
      }

      switch (p.kind) {
        case ProjectileKind.towerShot:
          _fillPaint.color = const Color(0xFF0F172A);
          canvas.drawCircle(Offset(px, py), unitScale * 0.26, _fillPaint);
          _fillPaint.color = p.color;
          canvas.drawCircle(Offset(px, py), unitScale * 0.14, _fillPaint);
          break;
        case ProjectileKind.fireBreath:
          _fillPaint.color = const Color(0xFFF97316);
          canvas.drawCircle(Offset(px, py), unitScale * 0.32, _fillPaint);
          _fillPaint.color = const Color(0xFFFEF08A);
          canvas.drawCircle(Offset(px, py), unitScale * 0.16, _fillPaint);
          break;
        case ProjectileKind.magicOrb:
          _fillPaint.color = p.color;
          canvas.drawCircle(Offset(px, py), unitScale * 0.24, _fillPaint);
          break;
        default:
          final angle = atan2(p.targetY - p.startY, p.targetX - p.startX);
          _strokePaint
            ..color = const Color(0xFFF8FAFC)
            ..strokeWidth = 2.0;
          canvas.drawLine(
            Offset(px - cos(angle) * 6, py - sin(angle) * 6),
            Offset(px + cos(angle) * 6, py + sin(angle) * 6),
            _strokePaint,
          );
      }
    }
  }

  void _drawEffects(Canvas canvas, double sx, double sy, double unitScale) {
    for (final e in engine.effects) {
      final t = e.progress;
      final inv = 1.0 - t;
      final alpha = (inv * 210).round().clamp(0, 255);
      final center = Offset(e.x * sx, e.y * sy);
      final r = e.radius * unitScale;

      switch (e.kind) {
        case EffectKind.ring:
        case EffectKind.spawnPulse:
          _strokePaint
            ..color = e.color.withAlpha(alpha)
            ..strokeWidth = 2.4 * inv + 0.8;
          canvas.drawCircle(center, r * (0.35 + 0.65 * t), _strokePaint);
          break;

        case EffectKind.zapFlash:
          _fillPaint.color =
              const Color(0xFF38BDF8).withAlpha((inv * 120).round());
          canvas.drawCircle(center, r, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFFEF08A).withAlpha(alpha)
            ..strokeWidth = 2.8;
          canvas.drawCircle(center, r * (0.5 + 0.5 * t), _strokePaint);
          final bolt = Path()
            ..moveTo(center.dx - r * 0.15, center.dy - r * 1.4)
            ..lineTo(center.dx + r * 0.18, center.dy - r * 0.5)
            ..lineTo(center.dx - r * 0.12, center.dy - r * 0.35)
            ..lineTo(center.dx + r * 0.10, center.dy + r * 0.1);
          canvas.drawPath(bolt, _strokePaint);
          break;

        case EffectKind.fireExplosion:
        case EffectKind.deathBoom:
        case EffectKind.towerCollapse:
          _fillPaint.color = e.color.withAlpha((inv * 150).round());
          canvas.drawCircle(center, r * (0.45 + 0.55 * t), _fillPaint);
          _fillPaint.color =
              const Color(0xFFFEF08A).withAlpha((inv * 180).round());
          canvas.drawCircle(center, r * 0.45 * inv, _fillPaint);
          break;

        case EffectKind.arrowsRain:
          _fillPaint.color =
              const Color(0xFF0EA5E9).withAlpha((inv * 60).round());
          canvas.drawCircle(center, r, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFF8FAFC).withAlpha(alpha)
            ..strokeWidth = 1.6;
          for (var i = 0; i < 12; i++) {
            final angle = i * (2 * pi / 12) + 0.2;
            final dist = r * (0.24 + ((i * 37) % 100) / 145.0);
            final ax = center.dx + cos(angle) * dist;
            final ay = center.dy + sin(angle) * dist - inv * 18.0;
            canvas.drawLine(Offset(ax - 3, ay - 9), Offset(ax, ay), _strokePaint);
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
  bool shouldRepaint(covariant ArenaPainter oldDelegate) => false;
}
