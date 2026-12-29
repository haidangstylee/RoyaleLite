import 'dart:math';

import 'package:flutter/material.dart';

import '../engine/arena_constants.dart';
import '../engine/game_engine.dart';
import '../engine/storage_service.dart';
import '../models/arena_theme.dart';
import '../models/card_model.dart';
import '../models/game_state.dart';
import '../models/projectile_model.dart';
import '../models/spell_effect_model.dart';
import '../models/tower_model.dart';
import '../models/tower_skin.dart';
import '../models/unit_model.dart';
import '../models/vfx_model.dart';
import 'tower_skin_painter.dart';
import 'unit_25d_painter.dart';

class ArenaPainter extends CustomPainter {
  final GameEngine engine;
  final TowerSkin playerTowerSkin;
  final TowerSkin opponentTowerSkin;

  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _strokePaint = Paint()..style = PaintingStyle.stroke;
  late final Unit25dPainter _unitPainter =
      Unit25dPainter(_fillPaint, _strokePaint);
  final List<UnitModel> _sortedUnits = [];

  ArenaPainter({
    required this.engine,
    required this.playerTowerSkin,
    required this.opponentTowerSkin,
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
    final theme = engine.arenaTheme;
    _fillPaint.color = theme.darkGrass;
    canvas.drawRect(Offset.zero & size, _fillPaint);

    _fillPaint.color = theme.lightGrass;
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

    // Lối đá & thảm hoàng gia nối các tháp
    _fillPaint.color = theme.pathColor.withAlpha(155);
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
    _fillPaint.color = theme.aiCarpet.withAlpha(115);
    canvas.drawRect(
      Rect.fromLTRB(4.8 * sx, 2.35 * sy, 13.2 * sx, 3.25 * sy),
      _fillPaint,
    );
    _fillPaint.color = theme.playerCarpet.withAlpha(115);
    canvas.drawRect(
      Rect.fromLTRB(
        4.8 * sx,
        (ArenaConstants.height - 3.25) * sy,
        13.2 * sx,
        (ArenaConstants.height - 2.35) * sy,
      ),
      _fillPaint,
    );

    // Đường viền đá lót & hoa cỏ/tuyết/cánh hoa li ti tạo chiều sâu mặt sân
    _strokePaint
      ..color = theme.pathLineColor.withAlpha(110)
      ..strokeWidth = 1.2;
    for (final bx in ArenaConstants.bridgeXs) {
      for (var gy = 4.6; gy < ArenaConstants.height - 4.4; gy += 1.6) {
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
    for (var i = 0; i < 16; i++) {
      final side = i.isEven ? 1.3 + (i * 0.13) % 1.4 : 15.6 + (i * 0.17) % 1.4;
      final fy = 2.6 + ((i * 3.7) % 18.8);
      if (fy > ArenaConstants.riverTop - 0.6 &&
          fy < ArenaConstants.riverBottom + 0.6) {
        continue;
      }
      _fillPaint.color =
          i % 3 == 0 ? theme.accentDotA : theme.accentDotB.withAlpha(190);
      canvas.drawCircle(Offset(side * sx, fy * sy), 1.65, _fillPaint);
    }

    // Bệ đá tròn 2.5D trang trí dưới vị trí các tháp
    for (final t in engine.towers) {
      _fillPaint.color = theme.towerBaseShadow.withAlpha(115);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(t.x * sx, t.y * sy + 3.5),
          width: t.radius * min(sx, sy) * 2.42,
          height: t.radius * min(sx, sy) * 2.12,
        ),
        _fillPaint,
      );
      _fillPaint.color = theme.towerBaseTop.withAlpha(120);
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
      ..color = theme.wallOuter
      ..strokeWidth = 6.0;
    canvas.drawRect(Offset.zero & size, _strokePaint);
    _strokePaint
      ..color = theme.wallInner
      ..strokeWidth = 2.5;
    canvas.drawRect(Offset.zero & size, _strokePaint);

    // 4 trụ góc đá nhỏ
    _fillPaint.color = theme.cornerStone;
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
    final theme = engine.arenaTheme;
    final top = ArenaConstants.riverTop * sy;
    final bottom = ArenaConstants.riverBottom * sy;
    final height = bottom - top;

    _fillPaint.color = theme.bankColor;
    canvas.drawRect(
      Rect.fromLTWH(0, top - 4, size.width, height + 8),
      _fillPaint,
    );
    // Vách đất sâu 2.5D hai bờ sông
    _fillPaint.color = theme.riverEdge;
    canvas.drawRect(Rect.fromLTWH(0, top, size.width, 6.0), _fillPaint);

    _fillPaint.color = theme.riverFill;
    canvas.drawRect(
      Rect.fromLTWH(0, top + 5.0, size.width, height - 5.0),
      _fillPaint,
    );
    // Bọt sóng dọc bờ trên & bờ dưới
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

    if (theme.hasIceCracks) {
      // Cá bơi mờ bên dưới lớp băng nứt
      _drawRiverFish(canvas, size, sx, sy, top, bottom, height, underIce: true);
      _strokePaint
        ..color = Colors.white.withAlpha(115)
        ..strokeWidth = 1.2;
      for (var i = 0; i < 5; i++) {
        final cx = (1.8 + i * 3.4) * sx;
        final cy = top + height * (i.isEven ? 0.45 : 0.66);
        canvas.drawLine(Offset(cx, cy), Offset(cx + 12, cy - 6), _strokePaint);
        canvas.drawLine(Offset(cx + 12, cy - 6), Offset(cx + 22, cy + 4), _strokePaint);
      }
    }

    _strokePaint
      ..color = theme.riverWave.withAlpha(155)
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
    if (theme.hasRiverLilies) {
      for (var i = 0; i < 4; i++) {
        final lx = (1.5 + i * 4.4) * sx;
        final ly = top + height * (i.isEven ? 0.56 : 0.42);
        _fillPaint.color = const Color(0xFF15803D).withAlpha(205);
        canvas.drawCircle(Offset(lx, ly), 6.2, _fillPaint);
        _fillPaint.color = const Color(0xFFF9A8D4);
        canvas.drawCircle(Offset(lx, ly), 2.4, _fillPaint);
      }
    }
    // Lấp lánh nhẹ trên mặt sông
    _fillPaint.color = theme.riverWave.withAlpha(185);
    for (var i = 0; i < 6; i++) {
      final twinkle = sin(engine.matchTime * 4.2 + i * 1.7);
      if (twinkle <= 0.15) continue;
      final gx = ((i * 3.1 + 1.2) % ArenaConstants.width) * sx;
      final gy = top + height * (0.28 + (i % 3) * 0.24);
      canvas.drawCircle(Offset(gx, gy), twinkle * 2.2, _fillPaint);
    }

    // Cá bơi theo cảnh (vẽ trước cầu để chui qua gầm cầu); núi lửa dùng bong bóng dung nham
    if (theme.id == 'volcano_lava') {
      _drawLavaBubbles(canvas, sx, top, height);
    } else if (!theme.hasIceCracks) {
      _drawRiverFish(canvas, size, sx, sy, top, bottom, height, underIce: false);
    }

    for (final bx in ArenaConstants.bridgeXs) {
      _drawThemedBridge(canvas, theme, bx, top, bottom, height, sx);
    }
  }

  void _drawLavaBubbles(
    Canvas canvas,
    double sx,
    double top,
    double height,
  ) {
    for (var i = 0; i < 5; i++) {
      final cycle = (engine.matchTime * (0.42 + i * 0.06) + i * 0.37) % 1.0;
      final bx = ((2.2 + i * 3.6 + sin(engine.matchTime * 0.5 + i) * 0.45) %
              ArenaConstants.width) *
          sx;
      final by = top + 5.0 + (height - 10.0) * (0.28 + (i % 3) * 0.25);
      if (cycle < 0.72) {
        final grow = cycle / 0.72;
        final rad = 2.0 + grow * 4.4;
        _fillPaint.color =
            const Color(0xFFF97316).withAlpha((155 + grow * 80).round());
        canvas.drawCircle(Offset(bx, by), rad, _fillPaint);
        _fillPaint.color =
            const Color(0xFFFEF08A).withAlpha((170 + grow * 75).round());
        canvas.drawCircle(Offset(bx - rad * 0.22, by - rad * 0.22), rad * 0.42, _fillPaint);
      } else {
        final pop = (cycle - 0.72) / 0.28;
        final rad = 6.4 + pop * 5.2;
        _strokePaint
          ..color = const Color(0xFFFDE047).withAlpha(((1.0 - pop) * 195).round())
          ..strokeWidth = 1.6 * (1.0 - pop * 0.6);
        canvas.drawCircle(Offset(bx, by), rad, _strokePaint);
      }
    }
  }

  void _drawRiverFish(
    Canvas canvas,
    Size size,
    double sx,
    double sy,
    double top,
    double bottom,
    double height, {
    required bool underIce,
  }) {
    final theme = engine.arenaTheme;
    final List<Color> bodyColors;
    final List<Color> spotColors;
    int baseAlpha = underIce ? 105 : 210;

    switch (theme.id) {
      case 'frozen_peak':
        bodyColors = const [
          Color(0xFF7DD3FC),
          Color(0xFFBAE6FD),
          Color(0xFF38BDF8),
        ];
        spotColors = const [Color(0xFFE0F2FE)];
        break;
      case 'desert_oasis':
      case 'tropical_beach':
        bodyColors = const [
          Color(0xFFFACC15),
          Color(0xFFFB923C),
          Color(0xFF38BDF8),
        ];
        spotColors = const [Color(0xFFFEF9C3)];
        break;
      case 'moonlit_swamp':
        bodyColors = const [
          Color(0xFF2DD4BF),
          Color(0xFF67E8F9),
          Color(0xFF5EEAD4),
        ];
        spotColors = const [Color(0xFFA7F3D0)];
        baseAlpha = 175;
        break;
      case 'crystal_dusk':
        bodyColors = const [
          Color(0xFFE879F9),
          Color(0xFFC084FC),
          Color(0xFFF472B6),
        ];
        spotColors = const [Color(0xFFFCE7F3)];
        baseAlpha = 190;
        break;
      case 'sakura_grove':
      case 'jade_temple':
        bodyColors = const [
          Color(0xFFF8FAFC),
          Color(0xFFFB923C),
          Color(0xFFEF4444),
        ];
        spotColors = const [Color(0xFFEF4444), Color(0xFFFEF08A)];
        break;
      default:
        bodyColors = const [
          Color(0xFFF97316),
          Color(0xFFEF4444),
          Color(0xFFFDE047),
        ];
        spotColors = const [Color(0xFFFFFFFF), Color(0xFFDC2626)];
        break;
    }

    final gfx = StorageService.instance.graphicsQuality;
    final spanW = ArenaConstants.width + 2.8;
    final fishCount = gfx.riverFishCount;
    final jumperStep = fishCount >= 9 ? 2 : (fishCount >= 7 ? 2 : 3);
    for (var i = 0; i < fishCount; i++) {
      final dir = i.isEven ? 1.0 : -1.0;
      final speed = 0.72 + (i % 3) * 0.24;
      final rawX = (i * (spanW / fishCount) + engine.matchTime * speed * dir) % spanW;
      final ax = (rawX < 0 ? rawX + spanW : rawX) - 1.4;
      final fx = ax * sx;
      final laneFrac = 0.28 + ((i * 2) % 5) * 0.13;
      final bob = sin(engine.matchTime * 1.9 + i * 2.1) * (height * 0.055);
      final fy = top + 5.0 + (height - 10.0) * laneFrac + bob;
      final fLen = (6.8 + (i % 2) * 1.8) * (sx / 20.0).clamp(0.85, 1.85);
      final fWid = fLen * 0.42;
      final bodyColor = bodyColors[i % bodyColors.length];
      final spotColor = spotColors[i % spotColors.length];
      final wag = sin(engine.matchTime * (7.5 + i * 0.9) + i * 1.7) * fWid * 0.55;

      // Cảnh cá nhảy vòng cung lên mặt nước (chỉ ở sông nước mở, tránh nhảy xuyên gầm cầu)
      var leapHeight = 0.0;
      var leapPitch = 0.0;
      var nearBridge = false;
      for (final bx in ArenaConstants.bridgeXs) {
        if ((ax - bx).abs() < ArenaConstants.bridgeHalfWidth + 0.75) {
          nearBridge = true;
          break;
        }
      }
      final isJumper = (i % jumperStep == 0) && (i ~/ jumperStep) < gfx.jumpingFishCount;
      if (!underIce && !nearBridge && isJumper) {
        final period = 4.4 + (i % 3) * 1.1;
        final offsetT = 1.1 + i * 1.3;
        final cycleT = (engine.matchTime + offsetT) % period;
        const jumpDur = 0.78;
        if (cycleT < jumpDur) {
          final lp = cycleT / jumpDur;
          leapHeight = sin(lp * pi) * (height * 0.68);
          leapPitch = -cos(lp * pi) * 0.62;
          // Bọt nước văng khi bật lên và khi rơi xuống mặt sông
          if (lp < 0.28) {
            final sp = lp / 0.28;
            _strokePaint
              ..color = Colors.white.withAlpha(((1.0 - sp) * 200).round())
              ..strokeWidth = 1.4;
            canvas.drawCircle(
              Offset(fx - dir * fLen * 0.25, fy),
              fLen * (0.45 + sp * 1.15),
              _strokePaint,
            );
            _fillPaint.color =
                Colors.white.withAlpha(((1.0 - sp) * 215).round());
            for (var d = 0; d < 3; d++) {
              final ang = -pi * 0.25 - d * 0.72;
              canvas.drawCircle(
                Offset(
                  fx + cos(ang) * fLen * (0.5 + sp * 0.9),
                  fy + sin(ang) * fLen * (0.4 + sp * 0.8),
                ),
                1.5,
                _fillPaint,
              );
            }
          }
        } else if (cycleT < jumpDur + 0.48) {
          final lp = (cycleT - jumpDur) / 0.48;
          _strokePaint
            ..color = Colors.white.withAlpha(((1.0 - lp) * 210).round())
            ..strokeWidth = 1.6 * (1.0 - lp * 0.5);
          canvas.drawCircle(
            Offset(fx, fy),
            fLen * (0.4 + lp * 1.55),
            _strokePaint,
          );
          _fillPaint.color = Colors.white.withAlpha(((1.0 - lp) * 200).round());
          for (var d = 0; d < 4; d++) {
            final ang = -pi * (0.18 + d * 0.22);
            canvas.drawCircle(
              Offset(
                fx + cos(ang) * fLen * (0.6 + lp * 1.15),
                fy + sin(ang) * fLen * (0.5 + lp * 1.0),
              ),
              1.6 * (1.0 - lp * 0.45),
              _fillPaint,
            );
          }
        }
      }

      // Vòng gợn sóng nhỏ thỉnh thoảng quanh cá (chỉ 2 con, ngoài băng, lúc đang bơi)
      if (!underIce && leapHeight <= 0.5 && i < 2) {
        final rip = (engine.matchTime * 0.55 + i * 0.47) % 1.0;
        if (rip < 0.65) {
          final rp = rip / 0.65;
          _strokePaint
            ..color = theme.riverWave.withAlpha(((1.0 - rp) * 95).round())
            ..strokeWidth = 1.0;
          canvas.drawCircle(Offset(fx, fy), fLen * (0.65 + rp * 1.25), _strokePaint);
        }
      }

      // Bóng cá nằm lại trên mặt nước (thu nhỏ & mờ dần khi cá nhảy cao)
      final leapNorm = (leapHeight / max(1.0, height * 0.68)).clamp(0.0, 1.0);
      final shScale = 1.0 - leapNorm * 0.42;
      _fillPaint.color =
          const Color(0xFF0F172A).withAlpha(((underIce ? 26 : 58) * (1.0 - leapNorm * 0.45)).round());
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(fx + 1.0, fy + 2.2),
          width: fLen * shScale,
          height: fWid * shScale,
        ),
        _fillPaint,
      );

      final fishScale = 1.0 + leapNorm * 0.28;
      canvas.save();
      canvas.translate(fx, fy - leapHeight);
      if (dir < 0) canvas.scale(-1.0, 1.0);
      canvas.scale(fishScale, fishScale);
      canvas.rotate(leapHeight > 0.5
          ? leapPitch
          : cos(engine.matchTime * 1.9 + i * 2.1) * 0.10);

      // Đuôi tam giác vẫy
      final tail = Path()
        ..moveTo(-fLen * 0.36, 0)
        ..lineTo(-fLen * 0.92, -fWid * 0.58 + wag)
        ..lineTo(-fLen * 0.92, fWid * 0.58 + wag)
        ..close();
      _fillPaint.color = bodyColor.withAlpha((baseAlpha * 0.88).round());
      canvas.drawPath(tail, _fillPaint);

      // Thân cá
      _fillPaint.color = bodyColor.withAlpha(leapHeight > 0.5 ? 250 : baseAlpha);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: fLen, height: fWid),
        _fillPaint,
      );

      // Ánh sáng lấp lánh trên lưng cá khi vọt khỏi mặt nước
      if (leapHeight > 0.5) {
        _fillPaint.color = Colors.white.withAlpha(190);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -fWid * 0.22),
            width: fLen * 0.65,
            height: fWid * 0.28,
          ),
          _fillPaint,
        );
      }

      // Đốm Koi / vây lưng sáng
      if (i != 2 || theme.id == 'sakura_grove' || theme.id == 'jade_temple') {
        _fillPaint.color = spotColor.withAlpha((baseAlpha * 0.88).round());
        canvas.drawCircle(Offset(fLen * 0.08, -fWid * 0.06), fWid * 0.28, _fillPaint);
      }

      // Chấm đầu nổi
      _fillPaint.color = Colors.white.withAlpha((baseAlpha * 0.42).round());
      canvas.drawCircle(Offset(fLen * 0.28, -fWid * 0.12), fWid * 0.14, _fillPaint);

      canvas.restore();
    }
  }

  void _drawThemedBridge(
    Canvas canvas,
    ArenaTheme theme,
    double bx,
    double top,
    double bottom,
    double height,
    double sx,
  ) {
    final halfW = ArenaConstants.bridgeHalfWidth * sx;
    final rect =
        Rect.fromLTRB(bx * sx - halfW, top - 4, bx * sx + halfW, bottom + 4);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));

    // Bóng cầu đổ xuống mặt nước (2.5D độ cao)
    _fillPaint.color = theme.bridgeShadow.withAlpha(155);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.translate(3.0, 5.5),
        const Radius.circular(4),
      ),
      _fillPaint,
    );

    // Mặt cầu chính
    _fillPaint.color = theme.bridgeDeck;
    canvas.drawRRect(rrect, _fillPaint);

    // Cạnh mặt trước cầu dày 2.5D
    _fillPaint.color = theme.bridgeFront;
    canvas.drawRect(
      Rect.fromLTRB(rect.left, rect.bottom - 4.0, rect.right, rect.bottom),
      _fillPaint,
    );

    // Ván / đá lát theo kiểu cầu từng khung cảnh
    _strokePaint
      ..color = theme.bridgeFront
      ..strokeWidth = 1.4;
    const planks = 5;
    switch (theme.bridgeStyle) {
      case BridgeStyle.iceStone:
      case BridgeStyle.sandstone:
      case BridgeStyle.jadeMarble:
      case BridgeStyle.crystalStone:
        // Đá phiến xếp so le
        for (var i = 1; i < planks; i++) {
          final py = top + (height / planks) * i;
          canvas.drawLine(
            Offset(rect.left + 3, py),
            Offset(rect.right - 3, py),
            _strokePaint,
          );
          final splitX = i.isEven
              ? rect.left + rect.width * 0.36
              : rect.left + rect.width * 0.64;
          final prevY = top + (height / planks) * (i - 1);
          canvas.drawLine(
            Offset(splitX, prevY + 1),
            Offset(splitX, py - 1),
            _strokePaint,
          );
        }
        break;
      case BridgeStyle.lavaBasalt:
        for (var i = 1; i < planks; i++) {
          final py = top + (height / planks) * i;
          canvas.drawLine(
            Offset(rect.left + 3, py),
            Offset(rect.right - 3, py),
            _strokePaint,
          );
        }
        // Khe nứt dung nham phát sáng
        final glow = 165 + (sin(engine.matchTime * 3.8 + bx) * 55).round();
        _strokePaint
          ..color = theme.bridgeTrim.withAlpha(glow)
          ..strokeWidth = 1.5;
        canvas.drawLine(
          Offset(rect.left + rect.width * 0.28, top + height * 0.22),
          Offset(rect.left + rect.width * 0.56, top + height * 0.42),
          _strokePaint,
        );
        canvas.drawLine(
          Offset(rect.left + rect.width * 0.56, top + height * 0.42),
          Offset(rect.left + rect.width * 0.72, top + height * 0.68),
          _strokePaint,
        );
        _strokePaint
          ..color = const Color(0xFFFEF08A).withAlpha((glow * 0.85).round())
          ..strokeWidth = 0.8;
        canvas.drawLine(
          Offset(rect.left + rect.width * 0.34, top + height * 0.27),
          Offset(rect.left + rect.width * 0.54, top + height * 0.41),
          _strokePaint,
        );
        break;
      case BridgeStyle.woodClassic:
      case BridgeStyle.sakuraLacquer:
      case BridgeStyle.mossySwamp:
      case BridgeStyle.autumnWood:
      case BridgeStyle.beachBamboo:
        for (var i = 1; i < planks; i++) {
          final py = top + (height / planks) * i;
          canvas.drawLine(
            Offset(rect.left + 2, py),
            Offset(rect.right - 2, py),
            _strokePaint,
          );
        }
        break;
    }

    // Lan can 2 bên
    _fillPaint.color = theme.bridgeRail;
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, 4.5, rect.height),
      _fillPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.right - 4.5, rect.top, 4.5, rect.height),
      _fillPaint,
    );

    // Điểm nhấn đặc trưng từng kiểu cầu
    switch (theme.bridgeStyle) {
      case BridgeStyle.iceStone:
        _fillPaint.color = theme.bridgeTrim.withAlpha(220);
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top, 4.5, rect.height * 0.35),
          _fillPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(rect.right - 4.5, rect.bottom - rect.height * 0.32, 4.5,
              rect.height * 0.32),
          _fillPaint,
        );
        break;
      case BridgeStyle.sandstone:
        _strokePaint
          ..color = theme.bridgeTrim.withAlpha(185)
          ..strokeWidth = 1.2;
        canvas.drawLine(
          Offset(rect.left + 6, rect.top + 3),
          Offset(rect.right - 6, rect.top + 3),
          _strokePaint,
        );
        canvas.drawLine(
          Offset(rect.left + 6, rect.bottom - 5.5),
          Offset(rect.right - 6, rect.bottom - 5.5),
          _strokePaint,
        );
        break;
      case BridgeStyle.sakuraLacquer:
        _fillPaint.color = theme.bridgeTrim;
        canvas.drawCircle(Offset(rect.left + 6.5, rect.top + 9), 2.1, _fillPaint);
        canvas.drawCircle(
            Offset(rect.right - 7.0, rect.top + height * 0.55), 2.0, _fillPaint);
        canvas.drawCircle(
            Offset(rect.left + 8.0, rect.bottom - 9.5), 1.9, _fillPaint);
        break;
      case BridgeStyle.mossySwamp:
        _fillPaint.color = theme.bridgeTrim.withAlpha(185);
        canvas.drawCircle(Offset(rect.left + 4.5, rect.top + 8), 3.0, _fillPaint);
        canvas.drawCircle(
            Offset(rect.right - 4.5, rect.top + height * 0.45), 3.2, _fillPaint);
        canvas.drawCircle(
            Offset(rect.left + 6.0, rect.bottom - 7.5), 2.6, _fillPaint);
        break;
      case BridgeStyle.autumnWood:
        _fillPaint.color = theme.bridgeTrim;
        canvas.drawCircle(Offset(rect.left + 7.5, rect.top + 10), 2.2, _fillPaint);
        _fillPaint.color = const Color(0xFFFACC15);
        canvas.drawCircle(
            Offset(rect.right - 7.5, rect.top + height * 0.62), 2.2, _fillPaint);
        _fillPaint.color = const Color(0xFFEF4444);
        canvas.drawCircle(
            Offset(rect.left + 9.0, rect.bottom - 9.0), 1.9, _fillPaint);
        break;
      case BridgeStyle.beachBamboo:
        // Dây thừng buộc đầu tre
        _strokePaint
          ..color = theme.bridgeTrim
          ..strokeWidth = 2.0;
        canvas.drawLine(
          Offset(rect.left + 0.5, rect.top + 5.5),
          Offset(rect.left + 5.5, rect.top + 5.5),
          _strokePaint,
        );
        canvas.drawLine(
          Offset(rect.right - 5.5, rect.top + 5.5),
          Offset(rect.right - 0.5, rect.top + 5.5),
          _strokePaint,
        );
        canvas.drawLine(
          Offset(rect.left + 0.5, rect.bottom - 7.0),
          Offset(rect.left + 5.5, rect.bottom - 7.0),
          _strokePaint,
        );
        canvas.drawLine(
          Offset(rect.right - 5.5, rect.bottom - 7.0),
          Offset(rect.right - 0.5, rect.bottom - 7.0),
          _strokePaint,
        );
        break;
      case BridgeStyle.crystalStone:
        _strokePaint
          ..color = const Color(0xFFBAE6FD).withAlpha(200)
          ..strokeWidth = 1.4;
        canvas.drawLine(
          Offset(rect.left + 2.2, rect.top + 8),
          Offset(rect.left + 2.2, rect.bottom - 8),
          _strokePaint,
        );
        canvas.drawLine(
          Offset(rect.right - 2.2, rect.top + 8),
          Offset(rect.right - 2.2, rect.bottom - 8),
          _strokePaint,
        );
        break;
      case BridgeStyle.woodClassic:
      case BridgeStyle.lavaBasalt:
      case BridgeStyle.jadeMarble:
        break;
    }

    // Đinh tán / chốt đầu cầu
    final rivetColor = theme.bridgeStyle == BridgeStyle.mossySwamp
        ? const Color(0xFF94A3B8)
        : theme.bridgeTrim;
    final rivetR = theme.bridgeStyle == BridgeStyle.jadeMarble ? 2.3 : 1.8;
    _fillPaint.color = rivetColor;
    canvas.drawCircle(Offset(rect.left + 2.2, rect.top + 3.0), rivetR, _fillPaint);
    canvas.drawCircle(
        Offset(rect.right - 2.2, rect.top + 3.0), rivetR, _fillPaint);
    canvas.drawCircle(
        Offset(rect.left + 2.2, rect.bottom - 3.0), rivetR, _fillPaint);
    canvas.drawCircle(
        Offset(rect.right - 2.2, rect.bottom - 3.0), rivetR, _fillPaint);
  }

  void _drawDecals(
    Canvas canvas,
    double sx,
    double sy,
    double unitScale,
  ) {
    for (final d in engine.decals) {
      final inv = 1.0 - d.progress;
      final alpha = (inv * 155).round().clamp(0, 210);
      final center = Offset(d.x * sx, d.y * sy);
      final r = d.radius * unitScale;
      switch (d.kind) {
        case DecalKind.scorch:
          // Vết cháy hình sao lởm chởm + tàn lửa âm ỉ lúc mới nổ
          final crater = Path();
          const pts = 12;
          for (var i = 0; i < pts; i++) {
            final a = i * (2 * pi / pts);
            final rr = r * (i.isEven ? 1.04 : 0.72);
            final px = center.dx + cos(a) * rr;
            final py = center.dy + sin(a) * rr * 0.88;
            if (i == 0) {
              crater.moveTo(px, py);
            } else {
              crater.lineTo(px, py);
            }
          }
          crater.close();
          _fillPaint.color = const Color(0xFF1C1917).withAlpha(alpha);
          canvas.drawPath(crater, _fillPaint);
          _fillPaint.color =
              const Color(0xFF451A03).withAlpha((alpha * 0.75).round());
          canvas.drawCircle(center, r * 0.58, _fillPaint);
          if (d.progress < 0.38) {
            final emberA = ((1.0 - d.progress / 0.38) * 145).round();
            _fillPaint.color = const Color(0xFFF97316).withAlpha(emberA);
            canvas.drawCircle(center, r * 0.30, _fillPaint);
          }
          break;
        case DecalKind.frost:
          // Mảng băng lục giác pha lê
          final hex = Path();
          for (var i = 0; i < 6; i++) {
            final a = i * (pi / 3) + 0.15;
            final px = center.dx + cos(a) * r;
            final py = center.dy + sin(a) * r * 0.86;
            if (i == 0) {
              hex.moveTo(px, py);
            } else {
              hex.lineTo(px, py);
            }
          }
          hex.close();
          _fillPaint.color = const Color(0xFFBAE6FD).withAlpha(alpha);
          canvas.drawPath(hex, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFE0F2FE).withAlpha((alpha * 1.15).clamp(0, 255).round())
            ..strokeWidth = 1.6;
          canvas.drawPath(hex, _strokePaint);
          break;
        case DecalKind.poisonStain:
          _fillPaint.color =
              const Color(0xFF065F46).withAlpha((alpha * 0.70).round());
          canvas.drawCircle(center, r * 0.92, _fillPaint);
          _fillPaint.color =
              const Color(0xFF9D174D).withAlpha((alpha * 0.65).round());
          canvas.drawCircle(center.translate(r * 0.28, -r * 0.14), r * 0.52, _fillPaint);
          canvas.drawCircle(center.translate(-r * 0.26, r * 0.18), r * 0.44, _fillPaint);
          break;
        case DecalKind.rubble:
          final dissolveTeam = engine.sandDissolveTeam;
          final isDissolvingRubble =
              dissolveTeam != null && d.team == dissolveTeam;
          final fade = isDissolvingRubble
              ? (1.0 - engine.sandDissolveProgress).clamp(0.0, 1.0)
              : 1.0;
          if (fade <= 0.01) break;
          _fillPaint.color =
              const Color(0xFF334155).withAlpha((128 * fade).round());
          canvas.drawCircle(center, r, _fillPaint);
          _fillPaint.color =
              const Color(0xFF64748B).withAlpha((115 * fade).round());
          canvas.drawRect(
            Rect.fromCenter(
                center: center.translate(-r * 0.25, r * 0.1),
                width: r * 0.45,
                height: r * 0.26),
            _fillPaint,
          );
          if (isDissolvingRubble) {
            final edgeY = center.dy - r * 0.75 +
                engine.sandDissolveProgress * (r * 1.55);
            _drawSandEdge(canvas, center.dx, edgeY, r * 0.9, 4);
          }
          break;
      }
    }
  }

  void _drawParticles(Canvas canvas, double sx, double sy) {
    for (final p in engine.particles) {
      final inv = (1.0 - p.progress).clamp(0.0, 1.0);
      final alpha = (inv * 255).round();
      final pos = Offset(p.x * sx, p.y * sy);
      final sz = p.size * (0.42 + 0.58 * inv);
      switch (p.shape) {
        case ParticleShape.circle:
          _fillPaint.color = p.color.withAlpha((alpha * 0.42).round());
          canvas.drawCircle(pos, sz * 1.05, _fillPaint);
          _fillPaint.color = p.color.withAlpha(alpha);
          canvas.drawCircle(pos, sz * 0.58, _fillPaint);
          break;
        case ParticleShape.square:
          canvas.save();
          canvas.translate(pos.dx, pos.dy);
          canvas.rotate(p.progress * 4.5 + p.x);
          _fillPaint.color = p.color.withAlpha(alpha);
          canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: sz * 1.25, height: sz * 0.85),
            _fillPaint,
          );
          canvas.restore();
          break;
        case ParticleShape.spark:
          _strokePaint
            ..color = p.color.withAlpha((alpha * 0.55).round())
            ..strokeWidth = max(2.2, sz * 0.82)
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(
            pos,
            Offset(pos.dx - p.vx * 1.85, pos.dy - p.vy * 1.85),
            _strokePaint,
          );
          _strokePaint
            ..color = Colors.white.withAlpha((alpha * 0.92).round())
            ..strokeWidth = max(1.0, sz * 0.36);
          canvas.drawLine(
            pos,
            Offset(pos.dx - p.vx * 1.15, pos.dy - p.vy * 1.15),
            _strokePaint,
          );
          break;
        case ParticleShape.shard:
          final path = Path()
            ..moveTo(pos.dx, pos.dy - sz * 1.18)
            ..lineTo(pos.dx + sz * 0.82, pos.dy)
            ..lineTo(pos.dx, pos.dy + sz * 1.18)
            ..lineTo(pos.dx - sz * 0.82, pos.dy)
            ..close();
          _fillPaint.color = p.color.withAlpha(alpha);
          canvas.drawPath(path, _fillPaint);
          _strokePaint
            ..color = Colors.white.withAlpha((alpha * 0.65).round())
            ..strokeWidth = 0.8;
          canvas.drawPath(path, _strokePaint);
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
    final theme = engine.arenaTheme;
    // Đạo cụ trang trí dọc 2 biên tường thành (lùi vào trong để không chạm cờ góc)
    const propYs = [2.2, 8.2, 15.8, 21.8];
    for (final ty in propYs) {
      _drawThemedProp(canvas, 0.52 * sx, ty * sy, unitScale * 0.58, theme);
      _drawThemedProp(
        canvas,
        (ArenaConstants.width - 0.52) * sx,
        ty * sy,
        unitScale * 0.58,
        theme,
      );
    }

    if (theme.hasFireflies) {
      for (var i = 0; i < 6; i++) {
        final fx = (i.isEven ? 1.1 : ArenaConstants.width - 1.1) * sx +
            sin(engine.matchTime * 1.8 + i * 2.1) * 8.0;
        final fy = (3.4 + i * 3.1) * sy +
            cos(engine.matchTime * 1.3 + i * 1.4) * 6.0;
        final pulse = 0.45 + 0.55 * sin(engine.matchTime * 4.2 + i * 2.3);
        _fillPaint.color = const Color(0xFFFDE047).withAlpha((pulse * 210).round());
        canvas.drawCircle(Offset(fx, fy), 2.2, _fillPaint);
      }
    }

    // Hạt thời tiết / không khí riêng cho 10 khung cảnh (chạy thuần toán học 60fps)
    _drawAmbientWeather(canvas, size, sx, sy, theme);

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

  void _drawAmbientWeather(
    Canvas canvas,
    Size size,
    double sx,
    double sy,
    ArenaTheme theme,
  ) {
    final t = engine.matchTime;
    final w = size.width;
    final h = size.height;
    final gfx = StorageService.instance.graphicsQuality;
    final wf = gfx.weatherFactor;
    final vScale = (min(sx, sy) / 21.0).clamp(1.0, 1.75);

    if (gfx.richGlow) {
      // Ánh sáng khí quyển xiên nhẹ (chỉ bật ở Cao / Ultra, giữ nguyên hiệu năng iPhone 6s)
      final tint = (theme.id == 'frozen_peak' || theme.id == 'moonlit_swamp')
          ? const Color(0xFFBAE6FD)
          : theme.id == 'volcano_lava'
              ? const Color(0xFFFB923C)
              : theme.id == 'crystal_dusk'
                  ? const Color(0xFFE879F9)
                  : const Color(0xFFFEF3C7);
      _fillPaint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          tint.withAlpha(gfx == GraphicsQuality.ultra ? 26 : 16),
          Colors.transparent,
          Colors.black.withAlpha(gfx == GraphicsQuality.ultra ? 30 : 18),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _fillPaint);
      _fillPaint.shader = null;
    }

    switch (theme.id) {
      case 'royal_meadow':
        // Phấn hoa / hạt nắng vàng trắng bay chậm ngang sân
        final n = (10 * wf).round();
        for (var i = 0; i < n; i++) {
          final px = ((i * 53.0 + t * (10.0 + (i % 3) * 4.0)) % (w + 20.0)) - 10.0;
          final py = ((i * 71.0 + sin(t * 1.1 + i) * 14.0 + t * 4.0) % h);
          final alpha = (75 + ((sin(t * 2.2 + i * 1.7) * 0.5 + 0.5) * 95)).round();
          _fillPaint.color =
              (i.isEven ? const Color(0xFFFEF08A) : const Color(0xFFFFFFFF))
                  .withAlpha(alpha);
          canvas.drawCircle(Offset(px, py), (i % 3 == 0 ? 2.1 : 1.5) * vScale, _fillPaint);
        }
        break;
      case 'frozen_peak':
        // Tuyết rơi chéo 2 lớp xa/gần
        final n = (14 * wf).round();
        for (var i = 0; i < n; i++) {
          final far = i % 2 == 0;
          final spd = far ? 18.0 : 30.0;
          final px = ((i * 47.0 + t * (far ? 7.0 : 12.0) + sin(t * 1.6 + i) * 8.0) %
                  (w + 16.0)) -
              8.0;
          final py = ((i * 61.0 + t * spd) % (h + 16.0)) - 8.0;
          _fillPaint.color = Colors.white.withAlpha(far ? 130 : 205);
          canvas.drawCircle(Offset(px, py), (far ? 1.5 : 2.3) * vScale, _fillPaint);
        }
        break;
      case 'desert_oasis':
        // Cát bụi bay xiên + vệt gió vàng mờ
        _strokePaint
          ..color = const Color(0xFFFDE68A).withAlpha(55)
          ..strokeWidth = 1.4 * vScale
          ..strokeCap = StrokeCap.round;
        final streaks = (3 * wf).round().clamp(3, 7);
        for (var i = 0; i < streaks; i++) {
          final wx = ((i * 140.0 + t * (58.0 + i * 11.0)) % (w + 90.0)) - 60.0;
          final wy = h * (0.14 + (i * 0.72) / max(1, streaks));
          canvas.drawLine(Offset(wx, wy), Offset(wx + 42.0 * vScale, wy - 4.0), _strokePaint);
        }
        final n = (12 * wf).round();
        for (var i = 0; i < n; i++) {
          final px = ((i * 43.0 + t * (34.0 + (i % 3) * 10.0)) % (w + 16.0)) - 8.0;
          final py = ((i * 67.0 + t * 9.0) % h);
          _fillPaint.color =
              const Color(0xFFFDE68A).withAlpha(90 + (i % 3) * 30);
          canvas.drawCircle(Offset(px, py), (1.4 + (i % 2) * 0.7) * vScale, _fillPaint);
        }
        break;
      case 'volcano_lava':
        // Tàn lửa đỏ-cam-vàng bay bốc lên từ dưới
        final n = (12 * wf).round();
        for (var i = 0; i < n; i++) {
          final rise = (i * 59.0 + t * (24.0 + (i % 3) * 10.0)) % (h + 20.0);
          final py = h + 10.0 - rise;
          final px = ((i * 41.0 + sin(t * 2.4 + i * 1.9) * 16.0) % w + w) % w;
          final twinkle = 0.55 + 0.45 * sin(t * 6.0 + i * 2.3);
          _fillPaint.color = (i % 3 == 0
                  ? const Color(0xFFFEF08A)
                  : i % 3 == 1
                      ? const Color(0xFFFB923C)
                      : const Color(0xFFEF4444))
              .withAlpha((twinkle * 215).round());
          canvas.drawCircle(Offset(px, py), (1.6 + (i % 2) * 0.9) * vScale, _fillPaint);
        }
        break;
      case 'sakura_grove':
        // Cánh hoa anh đào hồng xoay nghiêng bay chéo
        final n = (12 * wf).round();
        for (var i = 0; i < n; i++) {
          final px = ((i * 51.0 + t * (19.0 + (i % 3) * 5.0)) % (w + 20.0)) - 10.0;
          final py = ((i * 63.0 + t * (16.0 + (i % 2) * 7.0) +
                  sin(t * 1.8 + i) * 10.0) %
              (h + 20.0)) -
              10.0;
          canvas.save();
          canvas.translate(px, py);
          canvas.rotate(t * (1.2 + (i % 3) * 0.4) + i);
          _fillPaint.color = (i.isEven
                  ? const Color(0xFFF9A8D4)
                  : const Color(0xFFFCE7F3))
              .withAlpha(195);
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: 5.2 * vScale, height: 2.8 * vScale),
            _fillPaint,
          );
          canvas.restore();
        }
        break;
      case 'moonlit_swamp':
        // Thêm đom đóm trôi nhẹ giữa sương tối (ngoài 6 con dọc bờ)
        final n = (6 * wf).round();
        for (var i = 0; i < n; i++) {
          final fx = (3.2 + (i * 2.6) % (ArenaConstants.width - 6.0)) * sx +
              sin(t * 1.2 + i * 1.9) * 14.0;
          final fy = ((4.5 + i * 2.9) % (ArenaConstants.height - 6.0)) * sy +
              cos(t * 1.0 + i * 1.5) * 10.0;
          final pulse = 0.4 + 0.6 * sin(t * 3.5 + i * 2.0);
          _fillPaint.color = (i.isEven
                  ? const Color(0xFF67E8F9)
                  : const Color(0xFFFDE047))
              .withAlpha((pulse * 145).round());
          canvas.drawCircle(Offset(fx, fy), 2.0 * vScale, _fillPaint);
        }
        break;
      case 'autumn_woods':
        // Lá thu cam/vàng/đỏ rơi chao liệng
        final n = (10 * wf).round();
        for (var i = 0; i < n; i++) {
          final px = ((i * 57.0 + t * (16.0 + (i % 3) * 4.5) +
                  sin(t * 1.5 + i * 1.3) * 12.0) %
              (w + 20.0)) -
              10.0;
          final py = ((i * 73.0 + t * (15.0 + (i % 2) * 6.0)) % (h + 20.0)) - 10.0;
          canvas.save();
          canvas.translate(px, py);
          canvas.rotate(sin(t * 2.0 + i) * 0.9 + i * 0.6);
          _fillPaint.color = (i % 3 == 0
                  ? const Color(0xFFFB923C)
                  : i % 3 == 1
                      ? const Color(0xFFFACC15)
                      : const Color(0xFFDC2626))
              .withAlpha(190);
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: 5.6 * vScale, height: 2.9 * vScale),
            _fillPaint,
          );
          canvas.restore();
        }
        break;
      case 'jade_temple':
        // Đốm sương ngọc bích & vài cánh sen hồng trôi dịu
        final n = (10 * wf).round();
        for (var i = 0; i < n; i++) {
          final px = ((i * 49.0 + t * (11.0 + (i % 3) * 3.0)) % (w + 20.0)) - 10.0;
          final py = ((i * 69.0 + sin(t * 1.1 + i * 1.8) * 14.0 + t * 5.0) % h);
          final alpha = (85 + ((sin(t * 2.4 + i) * 0.5 + 0.5) * 90)).round();
          _fillPaint.color = (i % 3 == 0
                  ? const Color(0xFFF9A8D4)
                  : const Color(0xFF99F6E4))
              .withAlpha(alpha);
          if (i % 3 == 0) {
            canvas.save();
            canvas.translate(px, py);
            canvas.rotate(t * 0.8 + i);
            canvas.drawOval(
              Rect.fromCenter(center: Offset.zero, width: 4.8 * vScale, height: 2.4 * vScale),
              _fillPaint,
            );
            canvas.restore();
          } else {
            canvas.drawCircle(Offset(px, py), 1.9 * vScale, _fillPaint);
          }
        }
        break;
      case 'tropical_beach':
        // Nắng lấp lánh vàng-trắng + vệt gió biển nhẹ
        _strokePaint
          ..color = const Color(0xFFE0F7FA).withAlpha(65)
          ..strokeWidth = 1.4 * vScale
          ..strokeCap = StrokeCap.round;
        final streaks = (2 * wf).round().clamp(2, 5);
        for (var i = 0; i < streaks; i++) {
          final wx = ((i * 190.0 + t * (48.0 + i * 12.0)) % (w + 90.0)) - 55.0;
          final wy = h * (0.20 + (i * 0.65) / max(1, streaks));
          canvas.drawLine(Offset(wx, wy), Offset(wx + 44.0 * vScale, wy), _strokePaint);
        }
        final n = (10 * wf).round();
        for (var i = 0; i < n; i++) {
          final twinkle = sin(t * 3.6 + i * 1.9);
          if (twinkle <= 0.1) continue;
          final px = ((i * 53.0 + 18.0) % (w - 24.0)) + 12.0;
          final py = ((i * 79.0 + 24.0) % (h - 28.0)) + 14.0;
          _fillPaint.color = (i.isEven
                  ? const Color(0xFFFFFFFF)
                  : const Color(0xFFFEF08A))
              .withAlpha((twinkle * 165).round());
          canvas.drawCircle(Offset(px, py), (1.4 + twinkle * 1.4) * vScale, _fillPaint);
        }
        break;
      case 'crystal_dusk':
        // Tinh thể hồng-tím-xanh hình thoi nhấp nháy lơ lửng
        final n = (12 * wf).round();
        for (var i = 0; i < n; i++) {
          final rise = (i * 57.0 + t * (8.0 + (i % 3) * 3.5)) % (h + 18.0);
          final py = h + 9.0 - rise;
          final px = ((i * 47.0 + sin(t * 1.3 + i * 2.1) * 12.0) % w + w) % w;
          final twinkle = 0.45 + 0.55 * sin(t * 4.0 + i * 1.7);
          final sz = (2.0 + (i % 2) * 1.1) * vScale;
          canvas.save();
          canvas.translate(px, py);
          canvas.rotate(pi / 4 + t * 0.5);
          _fillPaint.color = (i % 3 == 0
                  ? const Color(0xFFF0ABFC)
                  : i % 3 == 1
                      ? const Color(0xFFBAE6FD)
                      : const Color(0xFFC4B5FD))
              .withAlpha((twinkle * 195).round());
          canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: sz, height: sz),
            _fillPaint,
          );
          canvas.restore();
        }
        break;
    }
  }

  void _drawThemedProp(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    ArenaTheme theme,
  ) {
    _fillPaint.color = Colors.black.withAlpha(55);
    canvas.drawCircle(Offset(cx + 1.5, cy + 2.5), r * 1.02, _fillPaint);

    switch (theme.propKind) {
      case ArenaPropKind.meadowTree:
      case ArenaPropKind.sakuraTree:
      case ArenaPropKind.autumnTree:
        _fillPaint.color = theme.propDark;
        canvas.drawCircle(Offset(cx, cy), r, _fillPaint);
        _fillPaint.color = theme.propLight;
        canvas.drawCircle(
          Offset(cx - r * 0.16, cy - r * 0.18),
          r * 0.68,
          _fillPaint,
        );
        break;
      case ArenaPropKind.snowPine:
        final tri = Path()
          ..moveTo(cx, cy - r * 1.15)
          ..lineTo(cx - r * 0.95, cy + r * 0.72)
          ..lineTo(cx + r * 0.95, cy + r * 0.72)
          ..close();
        _fillPaint.color = theme.propDark;
        canvas.drawPath(tri, _fillPaint);
        final cap = Path()
          ..moveTo(cx, cy - r * 1.15)
          ..lineTo(cx - r * 0.45, cy - r * 0.18)
          ..lineTo(cx + r * 0.45, cy - r * 0.18)
          ..close();
        _fillPaint.color = theme.propLight;
        canvas.drawPath(cap, _fillPaint);
        break;
      case ArenaPropKind.cactus:
        _fillPaint.color = theme.propDark;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: r * 0.66, height: r * 1.45),
            Radius.circular(r * 0.35),
          ),
          _fillPaint,
        );
        _fillPaint.color = theme.propLight;
        canvas.drawCircle(Offset(cx - r * 0.42, cy - r * 0.1), r * 0.28, _fillPaint);
        canvas.drawCircle(Offset(cx + r * 0.42, cy - r * 0.22), r * 0.26, _fillPaint);
        break;
      case ArenaPropKind.lavaRock:
        final rock = Path()
          ..moveTo(cx - r * 0.85, cy + r * 0.6)
          ..lineTo(cx - r * 0.5, cy - r * 0.68)
          ..lineTo(cx + r * 0.35, cy - r * 0.82)
          ..lineTo(cx + r * 0.9, cy + r * 0.42)
          ..close();
        _fillPaint.color = theme.propDark;
        canvas.drawPath(rock, _fillPaint);
        _strokePaint
          ..color = theme.propLight.withAlpha(205)
          ..strokeWidth = 1.6;
        canvas.drawLine(
          Offset(cx - r * 0.25, cy - r * 0.35),
          Offset(cx + r * 0.22, cy + r * 0.28),
          _strokePaint,
        );
        break;
      case ArenaPropKind.swampBush:
        _fillPaint.color = theme.propDark;
        canvas.drawCircle(Offset(cx - r * 0.32, cy + r * 0.12), r * 0.62, _fillPaint);
        canvas.drawCircle(Offset(cx + r * 0.32, cy + r * 0.12), r * 0.56, _fillPaint);
        _fillPaint.color = theme.propLight;
        canvas.drawCircle(Offset(cx, cy - r * 0.24), r * 0.62, _fillPaint);
        break;
      case ArenaPropKind.jadePillar:
        _fillPaint.color = theme.propDark;
        canvas.drawRect(
          Rect.fromCenter(center: Offset(cx, cy), width: r * 1.15, height: r * 1.15),
          _fillPaint,
        );
        _fillPaint.color = theme.propLight;
        canvas.drawCircle(Offset(cx, cy), r * 0.38, _fillPaint);
        break;
      case ArenaPropKind.palmTree:
        _fillPaint.color = theme.propDark;
        for (var i = 0; i < 5; i++) {
          final a = i * (2 * pi / 5);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(cx + cos(a) * r * 0.48, cy + sin(a) * r * 0.48),
              width: r * 0.85,
              height: r * 0.36,
            ),
            _fillPaint,
          );
        }
        _fillPaint.color = theme.propLight;
        canvas.drawCircle(Offset(cx, cy), r * 0.26, _fillPaint);
        break;
      case ArenaPropKind.crystalCluster:
        final shard = Path()
          ..moveTo(cx, cy - r * 1.05)
          ..lineTo(cx + r * 0.58, cy + r * 0.15)
          ..lineTo(cx, cy + r * 0.82)
          ..lineTo(cx - r * 0.58, cy + r * 0.15)
          ..close();
        _fillPaint.color = theme.propDark;
        canvas.drawPath(shard, _fillPaint);
        _fillPaint.color = theme.propLight.withAlpha(210);
        canvas.drawCircle(Offset(cx - r * 0.12, cy - r * 0.22), r * 0.24, _fillPaint);
        break;
    }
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
      final fade = z.kind == ZoneKind.poison
          ? (1.0 - z.progress).clamp(0.0, 1.0)
          : (1.0 - z.progress).clamp(0.15, 1.0);
      final pulse = 0.94 + sin(engine.matchTime * 8.0) * 0.06;

      if (z.kind == ZoneKind.rage) {
        _fillPaint.color =
            const Color(0xFFC026D3).withAlpha((fade * 74).round());
        canvas.drawCircle(center, r * pulse, _fillPaint);
        _strokePaint
          ..color = const Color(0xFFF5D0FE).withAlpha((fade * 225).round())
          ..strokeWidth = 2.8;
        canvas.drawCircle(center, r * pulse, _strokePaint);
        _strokePaint
          ..color = const Color(0xFFE879F9).withAlpha((fade * 200).round())
          ..strokeWidth = 2.2;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r * 0.74),
          engine.matchTime * 3.4,
          pi * 1.15,
          false,
          _strokePaint,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r * 0.74),
          engine.matchTime * 3.4 + pi,
          pi * 0.75,
          false,
          _strokePaint,
        );
        // Mũi tên tăng tốc vút lên quanh vòng Rage
        _strokePaint
          ..color = const Color(0xFFFDE047).withAlpha((fade * 220).round())
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 5; i++) {
          final a = engine.matchTime * 2.8 + i * (2 * pi / 5);
          final lift = ((engine.matchTime * 2.2 + i * 0.2) % 1.0) * 10.0;
          final rx = center.dx + cos(a) * r * 0.54;
          final ry = center.dy + sin(a) * r * 0.54 - lift;
          final chev = Path()
            ..moveTo(rx - 4, ry + 3)
            ..lineTo(rx, ry - 3)
            ..lineTo(rx + 4, ry + 3);
          canvas.drawPath(chev, _strokePaint);
        }
      } else if (z.kind == ZoneKind.deathBomb) {
        final t = z.progress;
        final urgent = t >= 0.67;
        final warnFlash = urgent ? (0.5 + 0.5 * sin(engine.matchTime * 36.0)) : 0.0;
        final jitterX = urgent ? sin(engine.matchTime * 60.0) * 1.8 : 0.0;

        // Vòng cảnh báo đỏ/cam co dần theo ngòi nổ 1.5s
        _fillPaint.color =
            const Color(0xFFEF4444).withAlpha((30 + warnFlash * 46).round());
        canvas.drawCircle(center, r, _fillPaint);
        _strokePaint
          ..color = const Color(0xFFF97316).withAlpha(180)
          ..strokeWidth = 1.8;
        canvas.drawCircle(center, r, _strokePaint);
        _strokePaint
          ..color = const Color(0xFFFEE082).withAlpha(220)
          ..strokeWidth = 2.6;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r),
          -pi / 2,
          2 * pi * (1.0 - t),
          false,
          _strokePaint,
        );

        // Quả bom rơi nằm trên mặt đất
        final bc = center.translate(jitterX, -2.0);
        final br = max(7.5, unitScale * 0.50);
        _fillPaint.color = Colors.black.withAlpha(90);
        canvas.drawOval(
          Rect.fromCenter(center: center.translate(0, 5), width: br * 2.1, height: br * 0.9),
          _fillPaint,
        );
        _fillPaint.color = urgent && warnFlash > 0.55
            ? const Color(0xFFDC2626)
            : const Color(0xFF1E293B);
        canvas.drawCircle(bc, br, _fillPaint);
        _strokePaint
          ..color = const Color(0xFF0F172A)
          ..strokeWidth = 1.8;
        canvas.drawCircle(bc, br, _strokePaint);
        _fillPaint.color = const Color(0xFF94A3B8).withAlpha(190);
        canvas.drawCircle(bc.translate(-br * 0.30, -br * 0.30), br * 0.25, _fillPaint);
        // Dây ngòi cháy tóe lửa trên đỉnh bom
        final tip = bc.translate(br * 0.55, -br * 1.15);
        _strokePaint
          ..color = const Color(0xFFFDE68A)
          ..strokeWidth = 1.8;
        canvas.drawLine(bc.translate(0, -br * 0.92), tip, _strokePaint);
        _fillPaint.color = const Color(0xFFF97316);
        canvas.drawCircle(tip, 3.6 + sin(engine.matchTime * 40.0).abs() * 1.6, _fillPaint);
        _fillPaint.color = const Color(0xFFFEF9C3);
        canvas.drawCircle(tip, 1.9, _fillPaint);
      } else if (z.kind == ZoneKind.tornado) {
        _fillPaint.color =
            const Color(0xFF06B6D4).withAlpha((fade * 58).round());
        canvas.drawCircle(center, r, _fillPaint);
        _strokePaint
          ..color = const Color(0xFFCFFAFE).withAlpha((fade * 220).round())
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 3; i++) {
          final ringR = r * (0.34 + i * 0.28);
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: ringR),
            engine.matchTime * (5.2 - i * 0.8) + i * 1.6,
            pi * 1.25,
            false,
            _strokePaint,
          );
        }
      } else {
        _fillPaint.color =
            const Color(0xFF059669).withAlpha((fade * 74).round());
        canvas.drawCircle(center, r, _fillPaint);
        _fillPaint.color =
            const Color(0xFF7E22CE).withAlpha((fade * 42).round());
        canvas.drawCircle(
          center.translate(sin(engine.matchTime * 1.8) * 6, cos(engine.matchTime * 1.4) * 5),
          r * 0.74,
          _fillPaint,
        );
        _strokePaint
          ..color = const Color(0xFF6EE7B7).withAlpha((fade * 220).round())
          ..strokeWidth = 2.4;
        canvas.drawCircle(center, r * pulse, _strokePaint);
        _strokePaint
          ..color = const Color(0xFFC084FC).withAlpha((fade * 195).round())
          ..strokeWidth = 2.0;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r * 0.72),
          engine.matchTime * 2.1,
          pi * 1.25,
          false,
          _strokePaint,
        );
        // Bong bóng độc xanh-tím nổi vỡ liên tục trong vùng Poison
        for (var i = 0; i < 10; i++) {
          final a = engine.matchTime * 1.8 + i * (2 * pi / 10);
          final dist = r * (0.18 + ((i * 31) % 68) / 100.0);
          final lift = ((engine.matchTime * 1.9 + i * 0.17) % 1.0) * 6.0;
          _fillPaint.color = (i.isEven
                  ? const Color(0xFFA7F3D0)
                  : const Color(0xFFD8B4FE))
              .withAlpha((fade * 200).round());
          canvas.drawCircle(
            Offset(center.dx + cos(a) * dist, center.dy + sin(a) * dist - lift),
            unitScale * (0.17 + 0.11 * sin(engine.matchTime * 6 + i).abs()),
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
    if (engine.isAiVsAi) return;

    final selectedIdx = engine.selectedHandIndex;
    if (selectedIdx == null) return;
    final card = engine.playerDeck.cardAt(selectedIdx);

    final isLog = card.spellKind == SpellKind.log;
    final isOwnHalfOnly = !card.isSpell || isLog;

    if (isOwnHalfOnly) {
      final aiLeftDown = engine.findTowerById('ai_left')?.isDestroyed ?? false;
      final aiRightDown = engine.findTowerById('ai_right')?.isDestroyed ?? false;

      _fillPaint.color = const Color(0xFFDC2626).withAlpha(65);
      final leftMaxY = (!isLog && aiLeftDown
              ? ArenaConstants.playerExtendedMinY
              : ArenaConstants.riverBottom) *
          sy;
      final rightMaxY = (!isLog && aiRightDown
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

    // Hiển thị lưới các ô hợp lệ để thả thẻ chính xác từng ô
    for (var row = 0; row < ArenaConstants.rows; row++) {
      final ty = row + 0.5;
      for (var col = 0; col < ArenaConstants.cols; col++) {
        final tx = col + 0.5;
        if (!engine.isValidPlacement(Team.player, card, tx, ty)) continue;
        final rect = Rect.fromLTWH(col * sx, row * sy, sx, sy);
        if (isOwnHalfOnly) {
          _fillPaint.color = const Color(0xFFE0F2FE)
              .withAlpha((row + col).isEven ? 34 : 18);
          canvas.drawRect(rect, _fillPaint);
        }
        _strokePaint
          ..color = !isOwnHalfOnly
              ? Colors.white.withAlpha(56)
              : const Color(0xFFE0F2FE).withAlpha(88)
          ..strokeWidth = !isOwnHalfOnly ? 0.75 : 0.9;
        canvas.drawRect(rect, _strokePaint);
      }
    }

    final px = engine.previewX;
    final py = engine.previewY;
    if (px == null || py == null) return;

    final (snapX, snapY) = ArenaConstants.snapToTile(px, py);
    final valid = engine.isValidPlacement(Team.player, card, snapX, snapY);
    final center = Offset(snapX * sx, snapY * sy);
    final tileRect = Rect.fromCenter(center: center, width: sx, height: sy);
    final pulse = 0.5 + 0.5 * sin(engine.matchTime * 10.0);

    // Tô sáng ô mục tiêu sẽ thả thẻ (khớp chính xác tọa độ snap)
    final tileFillColor =
        valid ? const Color(0xFF38BDF8) : const Color(0xFFEF4444);
    final tileBorderColor =
        valid ? const Color(0xFFFEF08A) : const Color(0xFFFECACA);
    _fillPaint.color = tileFillColor.withAlpha((72 + pulse * 38).round());
    canvas.drawRect(tileRect, _fillPaint);
    _strokePaint
      ..color = valid ? const Color(0xFFE0F2FE) : const Color(0xFFFECACA)
      ..strokeWidth = 1.8;
    canvas.drawRect(tileRect, _strokePaint);

    // 4 góc chữ L nổi bật quanh ô đích để nhìn rõ kể cả khi có ngón tay che gần đó
    final cornerLen = min(sx, sy) * 0.34;
    final out = tileRect.inflate(1.2);
    _strokePaint
      ..color = tileBorderColor
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(out.topLeft, out.topLeft.translate(cornerLen, 0), _strokePaint);
    canvas.drawLine(out.topLeft, out.topLeft.translate(0, cornerLen), _strokePaint);
    canvas.drawLine(out.topRight, out.topRight.translate(-cornerLen, 0), _strokePaint);
    canvas.drawLine(out.topRight, out.topRight.translate(0, cornerLen), _strokePaint);
    canvas.drawLine(out.bottomLeft, out.bottomLeft.translate(cornerLen, 0), _strokePaint);
    canvas.drawLine(out.bottomLeft, out.bottomLeft.translate(0, -cornerLen), _strokePaint);
    canvas.drawLine(out.bottomRight, out.bottomRight.translate(-cornerLen, 0), _strokePaint);
    canvas.drawLine(out.bottomRight, out.bottomRight.translate(0, -cornerLen), _strokePaint);

    if (!valid) {
      final xr = min(sx, sy) * 0.24;
      _strokePaint
        ..color = const Color(0xFFFEE2E2)
        ..strokeWidth = 2.4;
      canvas.drawLine(center.translate(-xr, -xr), center.translate(xr, xr), _strokePaint);
      canvas.drawLine(center.translate(xr, -xr), center.translate(-xr, xr), _strokePaint);
    }

    // Đường lăn phía trước cho The Log hoặc vòng tầm ảnh hưởng cho phép / lính
    if (isLog) {
      final endY = max(0.8, snapY - 8.2) * sy;
      final halfW = card.spellRadius * sx;
      final laneRect = Rect.fromLTRB(
        center.dx - halfW,
        endY,
        center.dx + halfW,
        center.dy,
      );
      _fillPaint.color = (valid ? const Color(0xFFF59E0B) : const Color(0xFFEF4444))
          .withAlpha(46);
      canvas.drawRect(laneRect, _fillPaint);
      _strokePaint
        ..color = (valid ? const Color(0xFFFDE68A) : const Color(0xFFFECACA))
            .withAlpha(210)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawRect(laneRect, _strokePaint);
      final laneLen = center.dy - endY;
      for (var k = 1; k <= 3; k++) {
        final cyArrow = center.dy - laneLen * (k * 0.24) - (pulse * 6.0);
        if (cyArrow < endY + 8) continue;
        final aw = halfW * 0.34;
        canvas.drawLine(
          Offset(center.dx - aw, cyArrow + 7),
          Offset(center.dx, cyArrow - 3),
          _strokePaint,
        );
        canvas.drawLine(
          Offset(center.dx + aw, cyArrow + 7),
          Offset(center.dx, cyArrow - 3),
          _strokePaint,
        );
      }
    } else {
      final previewRadius =
          (card.isSpell ? card.spellRadius : max(0.55, card.radius)) * unitScale;
      _fillPaint.color = tileFillColor.withAlpha(card.isSpell ? 46 : 36);
      canvas.drawCircle(center, previewRadius, _fillPaint);
      _strokePaint
        ..color = (valid ? const Color(0xFFE0F2FE) : const Color(0xFFFECACA))
            .withAlpha(card.isSpell ? 215 : 175)
        ..strokeWidth = card.isSpell ? 2.2 : 1.5;
      canvas.drawCircle(center, previewRadius, _strokePaint);
    }
  }

  void _drawSandEdge(
    Canvas canvas,
    double cx,
    double edgeY,
    double halfSpan,
    int dots,
  ) {
    final t = engine.matchTime;
    for (var i = 0; i < dots; i++) {
      final frac = dots <= 1 ? 0.5 : i / (dots - 1);
      final dx = (frac - 0.5) * 2.0 * halfSpan;
      final jitterY = sin(t * 22.0 + i * 2.7 + cx * 0.05) * 2.2;
      final r = 1.6 + (i % 3) * 0.8;
      _fillPaint.color = i.isEven
          ? const Color(0xFFFDE68A).withAlpha(225)
          : const Color(0xFFD4A359).withAlpha(215);
      canvas.drawCircle(Offset(cx + dx, edgeY + jitterY), r, _fillPaint);
    }
  }

  void _drawTowers(Canvas canvas, double sx, double sy, double unitScale) {
    final dissolveTeam = engine.sandDissolveTeam;
    final dissolveP = engine.sandDissolveProgress;

    for (final tower in engine.towers) {
      final cx = tower.x * sx;
      final cy = tower.y * sy;
      final r = tower.radius * unitScale;
      final isDissolving = dissolveTeam != null && tower.team == dissolveTeam;
      if (isDissolving && dissolveP >= 1.0) continue;

      if (tower.isDestroyed) {
        final topY = cy - r * 0.85;
        final botY = cy + r * 0.90;
        final clipTop = isDissolving ? topY + dissolveP * (botY - topY) : topY;
        if (isDissolving) {
          canvas.save();
          canvas.clipRect(Rect.fromLTRB(cx - r * 1.4, clipTop, cx + r * 1.4, botY + 8.0));
        }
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
        if (isDissolving) {
          canvas.restore();
          _drawSandEdge(canvas, cx, clipTop, r * 0.78, 6);
        }
        continue;
      }

      final isPlayer = tower.team == Team.player;
      final skin = isPlayer ? playerTowerSkin : opponentTowerSkin;
      final recoil = tower.recoilTimer > 0.0 ? r * 0.14 : 0.0;
      final baseRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 1.92,
          height: r * 1.82,
        ),
        Radius.circular(r * 0.28),
      );

      final isKing = tower.type == TowerType.king;
      final isKingActive = isKing && tower.isActive;
      var kingPop = 1.0;
      if (isKingActive && tower.kingActivateTimer > 0.0) {
        final p = (1.0 - (tower.kingActivateTimer / 0.45)).clamp(0.0, 1.0);
        kingPop = p < 0.55
            ? 0.45 + (p / 0.55) * 0.78
            : 1.23 - ((p - 0.55) / 0.45) * 0.23;
      }

      final topY = cy - r * 1.38;
      final botY = cy + r * 1.22;
      final clipTop = isDissolving ? topY + dissolveP * (botY - topY) : topY;
      if (isDissolving) {
        canvas.save();
        canvas.clipRect(
          Rect.fromLTRB(cx - r * 1.65, clipTop, cx + r * 1.65, botY + 8.0),
        );
      }

      TowerSkinPainter.drawTowerBody(
        canvas: canvas,
        fill: _fillPaint,
        stroke: _strokePaint,
        skin: skin,
        cx: cx,
        cy: cy,
        r: r,
        isPlayer: isPlayer,
        isKing: isKing,
        isKingActive: isKingActive,
        kingActivatePop: kingPop,
        hitFlash: tower.hitFlashTimer > 0.0,
        turretAngle: tower.turretAngle,
        recoil: recoil,
      );

      if (!isDissolving) {
        if (isKing && !tower.isActive) {
          _drawSimpleText(
            canvas,
            'Zzz',
            Offset(cx + r * 0.58, cy - r * 0.72),
            const Color(0xFFE0F2FE),
            9.5,
            shadowAlpha: 180,
          );
        } else if (tower.recoilTimer > 0.07) {
          final dx = cos(tower.turretAngle);
          final dy = sin(tower.turretAngle);
          final oy = isKing ? cy - r * 0.05 : cy;
          final dist = isKing
              ? (r * 0.88 * kingPop - recoil)
              : (r * 0.76 - recoil);
          final mx = cx + dx * dist;
          final my = oy + dy * dist;
          _fillPaint.color = const Color(0xFFF97316).withAlpha(215);
          canvas.drawCircle(Offset(mx, my), r * (isKing ? 0.34 : 0.28), _fillPaint);
          _fillPaint.color = const Color(0xFFFEF9C3);
          canvas.drawCircle(Offset(mx, my), r * (isKing ? 0.17 : 0.14), _fillPaint);
        }

        if (tower.hpRatio < 0.45) {
          for (var i = 0; i < 2; i++) {
            final sp = (engine.matchTime * 1.4 + i * 0.5 + cx * 0.01) % 1.0;
            _fillPaint.color =
                const Color(0xFF334155).withAlpha(((1.0 - sp) * 145).round());
            canvas.drawCircle(
              Offset(cx + sin(sp * 5.0 + i) * r * 0.3, cy - r * 0.35 - sp * r * 0.9),
              r * (0.18 + sp * 0.22),
              _fillPaint,
            );
          }
        }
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

      if (isDissolving) {
        canvas.restore();
        _drawSandEdge(canvas, cx, clipTop, r * 0.96, 8);
      } else {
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
  }

  void _drawUnits(
    Canvas canvas,
    double sx,
    double sy,
    double unitScale, {
    required bool flyingPass,
  }) {
    _sortedUnits.clear();
    for (final u in engine.units) {
      if (u.isFlying == flyingPass) _sortedUnits.add(u);
    }
    if (_sortedUnits.length > 1) {
      _sortedUnits.sort((a, b) => a.y.compareTo(b.y));
    }

    final dissolveTeam = engine.sandDissolveTeam;
    final dissolveP = engine.sandDissolveProgress;

    for (final u in _sortedUnits) {
      final isPlayer = u.team == Team.player;
      final isDissolving = dissolveTeam != null && u.team == dissolveTeam;
      if (isDissolving && dissolveP >= 1.0) continue;
      final cx = u.x * sx;
      final groundCy = u.y * sy;
      final r = u.radius * unitScale;

      if (u.isDeploying && !isDissolving) {
        _unitPainter.drawGroundDeploySeal(
          canvas,
          u,
          cx,
          groundCy,
          r,
          engine.matchTime,
        );
      }

      // Vòng sét từ trường quanh Electro Giant (bán kính 2.85 ô = +30%)
      if (u.reflectRadius > 0.0 && !u.isDeploying && !u.isDead && !isDissolving) {
        final auraR = u.reflectRadius * unitScale;
        final pulse = 0.5 + 0.5 * sin(engine.matchTime * 8.0 + u.uid);
        _fillPaint.color = const Color(0xFF38BDF8)
            .withAlpha((24 + pulse * 18).round());
        canvas.drawCircle(Offset(cx, groundCy), auraR, _fillPaint);
        _strokePaint
          ..color = Color.lerp(
            const Color(0xFF38BDF8),
            const Color(0xFFFDE047),
            pulse * 0.55,
          )!
              .withAlpha(155)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 6; i++) {
          final startAng = engine.matchTime * 2.2 + i * (pi / 3);
          canvas.drawArc(
            Rect.fromCircle(center: Offset(cx, groundCy), radius: auraR),
            startAng,
            pi * 0.21,
            false,
            _strokePaint,
          );
        }
      }

      // Nhân vật 2.5D toàn thân không còn vòng tròn bao quanh (cắt dọc khi hóa cát phe thua)
      final hoverLift = u.isFlying ? unitScale * 0.92 : 0.0;
      final clipTopY = groundCy - hoverLift - r * 2.35 - 6.0;
      final clipBotY = groundCy + r * 0.95;
      final currentClipTop =
          isDissolving ? clipTopY + dissolveP * (clipBotY - clipTopY) : clipTopY;
      if (isDissolving) {
        canvas.save();
        canvas.clipRect(
          Rect.fromLTRB(cx - r * 3.0, currentClipTop, cx + r * 3.0, clipBotY + 12.0),
        );
      }
      final headTopOffset = _unitPainter.drawUnit(
        canvas,
        u,
        cx,
        groundCy,
        r,
        unitScale,
        engine.matchTime,
      );
      if (isDissolving) {
        canvas.restore();
        _drawSandEdge(canvas, cx, currentClipTop, r * 0.85, u.isSwarmMember ? 3 : 5);
        continue;
      }

      // Tia lửa tăng dần trực tiếp của Inferno Tower / Inferno Dragon
      if (u.hasActiveBeam && u.rampDamage && !u.isDead && !u.isFrozen && !u.isStunned) {
        final isDragon = u.unitCode == 'inferno_dragon';
        final Color tierColor;
        final double beamW;
        double chargeP = 0.0;
        if (isDragon) {
          chargeP = (u.beamChargeTime / 4.5).clamp(0.0, 1.0);
          tierColor = chargeP < 0.55
              ? (Color.lerp(
                    const Color(0xFFFB923C),
                    const Color(0xFFF97316),
                    chargeP / 0.55,
                  ) ??
                  const Color(0xFFF97316))
              : (Color.lerp(
                    const Color(0xFFF97316),
                    const Color(0xFFFEF08A),
                    (chargeP - 0.55) / 0.45,
                  ) ??
                  const Color(0xFFFEF08A));
          beamW = 2.0 + chargeP * 4.8;
        } else {
          tierColor = u.beamChargeTime >= 2.4
              ? const Color(0xFFFEF08A)
              : u.beamChargeTime >= 1.0
                  ? const Color(0xFFF97316)
                  : const Color(0xFFFB923C);
          beamW = u.beamChargeTime >= 2.4
              ? 5.6
              : u.beamChargeTime >= 1.0
                  ? 3.8
                  : 2.2;
        }
        final src = Offset(cx, groundCy - r * 1.15);
        final dst = Offset(u.beamTargetX * sx, u.beamTargetY * sy);
        _strokePaint
          ..color = tierColor.withAlpha(185)
          ..strokeWidth = beamW + 2.4
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(src, dst, _strokePaint);
        _strokePaint
          ..color = Colors.white.withAlpha(235)
          ..strokeWidth = beamW * 0.55;
        canvas.drawLine(src, dst, _strokePaint);

        if (isDragon || u.unitCode == 'inferno_tower') {
          // Điểm sáng tụ năng lượng tại mục tiêu phình dần theo charge
          final orbP = isDragon
              ? chargeP
              : (u.beamChargeTime / 2.4).clamp(0.0, 1.0);
          final pulse = 0.90 + 0.16 * sin(engine.matchTime * 18.0);
          final orbR = (3.4 + orbP * 6.8) * pulse;
          _fillPaint.color =
              tierColor.withAlpha((140 + orbP * 85).round().clamp(0, 255));
          canvas.drawCircle(dst, orbR, _fillPaint);
          _fillPaint.color = Colors.white.withAlpha(235);
          canvas.drawCircle(dst, orbR * 0.48, _fillPaint);
        }
      }

      // Thanh máu LUÔN hiển thị để phân biệt rõ 2 phe (xanh / đỏ), ẩn khi Tesla đang lặn
      if (u.isHidden) continue;
      final barWidth = u.isSwarmMember
          ? 16.5
          : (u.maxHp >= 1400 ? 34.0 : 25.0);
      final barHeight = u.isSwarmMember ? 3.2 : 4.2;
      final barTop = groundCy - headTopOffset - (u.hasShield ? 10.5 : 7.5);
      _drawHealthBar(
        canvas,
        cx: cx,
        top: barTop,
        width: barWidth,
        height: barHeight,
        ratio: u.hpRatio,
        isPlayer: isPlayer,
        opacity: u.isStealthed ? 0.45 : 1.0,
      );
      if (u.hasShield) {
        _fillPaint.color = const Color(0xFF0F172A).withAlpha(225);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - barWidth / 2, barTop - 4.2, barWidth, 3.2),
            const Radius.circular(1.6),
          ),
          _fillPaint,
        );
        _fillPaint.color = const Color(0xFFE2E8F0);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              cx - barWidth / 2 + 0.6,
              barTop - 3.6,
              max(0.0, (barWidth - 1.2) * u.shieldRatio),
              2.0,
            ),
            const Radius.circular(1.0),
          ),
          _fillPaint,
        );
      }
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

          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha(220)
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCircle(center: targetOff, radius: sr),
            -pi / 2,
            2 * pi * p.progress,
            false,
            _strokePaint,
          );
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
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha(215)
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCircle(center: targetOff, radius: sr),
            -pi / 2,
            2 * pi * p.progress,
            false,
            _strokePaint,
          );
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
          _fillPaint.color = const Color(0xFF7DD3FC).withAlpha(46);
          canvas.drawCircle(targetOff, sr * (0.4 + 0.6 * p.progress), _fillPaint);
          _strokePaint
            ..color = const Color(0xFFE0F2FE).withAlpha(135)
            ..strokeWidth = 2.0;
          canvas.drawCircle(targetOff, sr, _strokePaint);
          // Vòng đếm thời gian chờ bình Freeze vỡ
          _strokePaint
            ..color = const Color(0xFF38BDF8)
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCircle(center: targetOff, radius: sr),
            -pi / 2,
            2 * pi * p.progress,
            false,
            _strokePaint,
          );
          for (var i = 0; i < 6; i++) {
            final a = i * (pi / 3) + p.progress * 0.8;
            canvas.drawLine(
              targetOff,
              Offset(
                targetOff.dx + cos(a) * sr * 0.85,
                targetOff.dy + sin(a) * sr * 0.85,
              ),
              _strokePaint..strokeWidth = 1.6,
            );
          }
          _drawPotionBottle(
            canvas,
            Offset(px, py - sin(p.progress * pi) * unitScale * 3.2),
            unitScale * 0.62,
            const Color(0xFF38BDF8),
            p.progress * pi * 4.0,
          );
        } else if (p.kind == ProjectileKind.spellRage) {
          _fillPaint.color = const Color(0xFFD946EF).withAlpha(42);
          canvas.drawCircle(targetOff, sr, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFF0ABFC).withAlpha(140)
            ..strokeWidth = 2.0;
          canvas.drawCircle(targetOff, sr, _strokePaint);
          // Vòng đếm thời gian chờ bình Rage kích hoạt
          _strokePaint
            ..color = const Color(0xFFE879F9)
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCircle(center: targetOff, radius: sr),
            -pi / 2,
            2 * pi * p.progress,
            false,
            _strokePaint,
          );
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha(205)
            ..strokeWidth = 2.0;
          canvas.drawArc(
            Rect.fromCircle(center: targetOff, radius: sr * 0.56),
            -p.progress * 7.0,
            pi * 1.15,
            false,
            _strokePaint,
          );
          _drawPotionBottle(
            canvas,
            Offset(px, py - sin(p.progress * pi) * unitScale * 2.9),
            unitScale * 0.58,
            const Color(0xFFD946EF),
            p.progress * pi * 4.2,
          );
        } else if (p.kind == ProjectileKind.spellLog) {
          // Khúc gỗ gai 2.5D đang lăn thực sự kèm vệt bụi & gai thép xoay quanh thân
          final dir = p.targetY < p.startY ? -1.0 : 1.0;
          final rollPhase = p.progress * pi * 10.0 * dir;
          final logW = sr * 2.04;
          final logH = unitScale * 0.94;
          final bounce = (sin(p.progress * pi * 6.0).abs()) * unitScale * 0.14;
          final logY = py - bounce;
          final startPy = p.startY * sy;

          // Vệt lăn bụi & rãnh cỏ mờ phía sau khúc gỗ
          final trailTop = min(startPy, py);
          final trailBot = max(startPy, py);
          _fillPaint.color = const Color(0xFF92400E).withAlpha(46);
          canvas.drawRect(
            Rect.fromLTRB(px - sr * 0.92, trailTop, px + sr * 0.92, trailBot),
            _fillPaint,
          );
          _strokePaint
            ..color = const Color(0xFFFDE68A).withAlpha(115)
            ..strokeWidth = 1.6;
          canvas.drawLine(
            Offset(px - sr * 0.56, trailTop + 4),
            Offset(px - sr * 0.56, trailBot - 4),
            _strokePaint,
          );
          canvas.drawLine(
            Offset(px + sr * 0.56, trailTop + 4),
            Offset(px + sr * 0.56, trailBot - 4),
            _strokePaint,
          );

          // Luồng bụi gió tạt ra 2 bên đầu khúc gỗ
          final dustAlpha = (145 * (1.0 - p.progress * 0.45)).round().clamp(40, 160);
          _fillPaint.color = const Color(0xFFE7E5E4).withAlpha(dustAlpha);
          final dustOffY = py - dir * logH * 0.36;
          canvas.drawCircle(
            Offset(px - logW * 0.54, dustOffY),
            unitScale * (0.28 + 0.10 * sin(p.progress * 26.0).abs()),
            _fillPaint,
          );
          canvas.drawCircle(
            Offset(px + logW * 0.54, dustOffY),
            unitScale * (0.28 + 0.10 * cos(p.progress * 26.0).abs()),
            _fillPaint,
          );

          // Bóng đổ tiếp đất co giãn theo độ nảy
          _fillPaint.color = Colors.black.withAlpha((105 - bounce * 4).round().clamp(55, 110));
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(px, py + logH * 0.32),
              width: logW * 1.02,
              height: logH * 0.62,
            ),
            _fillPaint,
          );

          // Thân gỗ trụ tròn 2.5D với mảng sáng tối
          final bodyRect = Rect.fromCenter(
            center: Offset(px, logY),
            width: logW,
            height: logH,
          );
          final bodyRR = RRect.fromRectAndRadius(bodyRect, Radius.circular(logH * 0.38));
          _fillPaint.color = const Color(0xFF451A03);
          canvas.drawRRect(bodyRR, _fillPaint);
          _fillPaint.color = const Color(0xFF78350F);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(bodyRect.left + 2, bodyRect.top + 1, bodyRect.width - 4, logH * 0.72),
              Radius.circular(logH * 0.34),
            ),
            _fillPaint,
          );
          _fillPaint.color = const Color(0xFF92400E);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(bodyRect.left + 4, bodyRect.top + 2, bodyRect.width - 8, logH * 0.36),
              Radius.circular(logH * 0.24),
            ),
            _fillPaint,
          );

          // Vết vân vỏ gỗ & gai thép quay vòng theo chu kỳ lăn
          const barkLines = 3;
          for (var i = 0; i < barkLines; i++) {
            final ang = rollPhase + i * (2 * pi / barkLines);
            final sinA = sin(ang);
            final bandY = logY + sinA * (logH * 0.40);
            if (cos(ang) > -0.25) {
              _strokePaint
                ..color = const Color(0xFF451A03).withAlpha((150 * (cos(ang) + 0.3)).round().clamp(40, 210))
                ..strokeWidth = 2.0;
              canvas.drawLine(
                Offset(bodyRect.left + logH * 0.34, bandY),
                Offset(bodyRect.right - logH * 0.34, bandY),
                _strokePaint,
              );
              // Các gai thép gắn quanh hàng vân vỏ
              for (var k = -2; k <= 2; k++) {
                final sxSpike = px + k * (logW * 0.16) + (i.isEven ? logW * 0.04 : -logW * 0.04);
                final spikeLen = unitScale * 0.24 * (0.65 + 0.35 * cos(ang));
                _fillPaint.color = const Color(0xFFE2E8F0);
                final tipY = bandY + (sinA >= 0 ? spikeLen : -spikeLen);
                final tri = Path()
                  ..moveTo(sxSpike - 3.2, bandY)
                  ..lineTo(sxSpike + 3.2, bandY)
                  ..lineTo(sxSpike, tipY)
                  ..close();
                canvas.drawPath(tri, _fillPaint);
                _strokePaint
                  ..color = const Color(0xFF334155)
                  ..strokeWidth = 1.0;
                canvas.drawPath(tri, _strokePaint);
              }
            }
          }

          // Viền tối thân gỗ & 2 mặt cắt tròn hai đầu có vân vòng tuổi
          _strokePaint
            ..color = const Color(0xFF1C1917)
            ..strokeWidth = 1.8;
          canvas.drawRRect(bodyRR, _strokePaint);
          for (final endSide in const [-1.0, 1.0]) {
            final endCenter = Offset(px + endSide * (logW * 0.48), logY);
            final endOval = Rect.fromCenter(
              center: endCenter,
              width: logH * 0.34,
              height: logH * 0.90,
            );
            _fillPaint.color = const Color(0xFFFDE68A);
            canvas.drawOval(endOval, _fillPaint);
            _strokePaint
              ..color = const Color(0xFF78350F)
              ..strokeWidth = 1.2;
            canvas.drawOval(endOval, _strokePaint);
            _strokePaint
              ..color = const Color(0xFFB45309)
              ..strokeWidth = 0.9;
            canvas.drawOval(
              Rect.fromCenter(center: endCenter, width: logH * 0.16, height: logH * 0.44),
              _strokePaint,
            );
          }

          // 2 đai sắt cố định quanh thân gỗ
          _strokePaint
            ..color = const Color(0xFF94A3B8)
            ..strokeWidth = 2.6;
          for (final bandX in const [-0.28, 0.28]) {
            canvas.drawLine(
              Offset(px + bandX * logW, bodyRect.top + 1),
              Offset(px + bandX * logW, bodyRect.bottom - 1),
              _strokePaint,
            );
          }
        } else if (p.kind == ProjectileKind.spellTornado) {
          _fillPaint.color = const Color(0xFF06B6D4).withAlpha(42);
          canvas.drawCircle(targetOff, sr, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFCFFAFE)
            ..strokeWidth = 2.8
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCircle(center: targetOff, radius: sr),
            -pi / 2,
            2 * pi * p.progress,
            false,
            _strokePaint,
          );
        } else if (p.kind == ProjectileKind.spellPoison) {
          _fillPaint.color = const Color(0xFF10B981).withAlpha(38);
          canvas.drawCircle(targetOff, sr, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFA855F7).withAlpha(130)
            ..strokeWidth = 2.0;
          canvas.drawCircle(targetOff, sr, _strokePaint);
          // Vòng đếm thời gian chờ bình Poison vỡ
          _strokePaint
            ..color = const Color(0xFF34D399)
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCircle(center: targetOff, radius: sr),
            -pi / 2,
            2 * pi * p.progress,
            false,
            _strokePaint,
          );
          _drawPotionBottle(
            canvas,
            Offset(px, py - sin(p.progress * pi) * unitScale * 3.2),
            unitScale * 0.62,
            const Color(0xFF10B981),
            p.progress * pi * 4.0,
          );
        } else {
          // Zap charging ring + lightning streak
          _fillPaint.color = const Color(0xFF38BDF8).withAlpha(36);
          canvas.drawCircle(targetOff, sr, _fillPaint);
          _strokePaint
            ..color = const Color(0xFF7DD3FC)
            ..strokeWidth = 2.8
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCircle(center: targetOff, radius: sr),
            -pi / 2,
            2 * pi * p.progress,
            false,
            _strokePaint,
          );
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
        case ProjectileKind.mortarShell:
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
        case ProjectileKind.xbowBolt:
          _strokePaint
            ..color = const Color(0xFFE879F9)
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(
            Offset(px - dx * 8, py - dy * 8),
            Offset(px + dx * 6, py + dy * 6),
            _strokePaint,
          );
          break;
        case ProjectileKind.pellet:
          _fillPaint.color = const Color(0xFFFDE047).withAlpha(140);
          canvas.drawCircle(Offset(px - dx * 4, py - dy * 4), unitScale * 0.14, _fillPaint);
          _fillPaint.color = const Color(0xFF1E293B);
          canvas.drawCircle(Offset(px, py), unitScale * 0.22, _fillPaint);
          _fillPaint.color = const Color(0xFFFDE68A);
          canvas.drawCircle(Offset(px + 1, py - 1), unitScale * 0.10, _fillPaint);
          break;
        case ProjectileKind.boomerangAxe:
          // Bóng đổ dưới đất
          _fillPaint.color = Colors.black.withAlpha(68);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(px, py + 7),
              width: unitScale * 1.45,
              height: unitScale * 0.62,
            ),
            _fillPaint,
          );
          // Vệt xoáy ánh sáng tím-bạc
          final spinAng = p.elapsed * 22.0;
          _strokePaint
            ..color = const Color(0xFFD8B4FE).withAlpha(165)
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCircle(center: Offset(px, py - 4), radius: unitScale * 0.92),
            spinAng,
            pi * 1.15,
            false,
            _strokePaint,
          );
          canvas.save();
          canvas.translate(px, py - 4);
          canvas.rotate(spinAng);
          final axR = unitScale * 0.78;
          // Cán gỗ
          _strokePaint
            ..color = const Color(0xFF78350F)
            ..strokeWidth = max(2.2, unitScale * 0.20)
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(Offset(0, -axR * 0.78), Offset(0, axR * 0.78), _strokePaint);
          // 2 lưỡi rìu cong bạc viền tím đối xứng
          for (final side in const [-1.0, 1.0]) {
            final blade = Path()
              ..moveTo(0, -axR * 0.24)
              ..quadraticBezierTo(side * axR * 0.96, -axR * 0.62, side * axR * 0.88, 0)
              ..quadraticBezierTo(side * axR * 0.96, axR * 0.62, 0, axR * 0.24)
              ..close();
            _fillPaint.color = const Color(0xFFE2E8F0);
            canvas.drawPath(blade, _fillPaint);
            _strokePaint
              ..color = const Color(0xFFA855F7)
              ..strokeWidth = 1.6;
            canvas.drawPath(blade, _strokePaint);
          }
          _fillPaint.color = const Color(0xFF581C87);
          canvas.drawCircle(Offset.zero, unitScale * 0.20, _fillPaint);
          canvas.restore();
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
          for (var i = 1; i <= 3; i++) {
            _fillPaint.color = const Color(0xFF7DD3FC).withAlpha(165 - i * 42);
            canvas.drawCircle(
              Offset(px - dx * i * 6.5, py - dy * i * 6.5),
              unitScale * (0.28 - i * 0.05),
              _fillPaint,
            );
          }
          final spinA = engine.matchTime * 12.0;
          _strokePaint
            ..color = Colors.white.withAlpha(235)
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round;
          for (var i = 0; i < 3; i++) {
            final a = spinA + i * (pi / 3);
            canvas.drawLine(
              Offset(px - cos(a) * 7.5, py - sin(a) * 7.5),
              Offset(px + cos(a) * 7.5, py + sin(a) * 7.5),
              _strokePaint,
            );
          }
          final shard = Path()
            ..moveTo(px + dx * 9.5, py + dy * 9.5)
            ..lineTo(px - dy * 5.2, py + dx * 5.2)
            ..lineTo(px - dx * 9.5, py - dy * 9.5)
            ..lineTo(px + dy * 5.2, py - dx * 5.2)
            ..close();
          _fillPaint.color = const Color(0xFF38BDF8);
          canvas.drawPath(shard, _fillPaint);
          _fillPaint.color = const Color(0xFFE0F2FE);
          canvas.drawCircle(Offset(px, py), unitScale * 0.17, _fillPaint);
          break;
        case ProjectileKind.fireBreath:
          for (var i = 1; i <= 4; i++) {
            _fillPaint.color = (i == 1
                    ? const Color(0xFFEF4444)
                    : const Color(0xFFF97316))
                .withAlpha((185 - i * 38).clamp(30, 195));
            canvas.drawCircle(
              Offset(px - dx * i * 6.5, py - dy * i * 6.5),
              unitScale * (0.40 - i * 0.065),
              _fillPaint,
            );
          }
          _fillPaint.color = const Color(0xFFDC2626);
          canvas.drawCircle(Offset(px, py), unitScale * 0.46, _fillPaint);
          _fillPaint.color = const Color(0xFFF97316);
          canvas.drawCircle(Offset(px, py), unitScale * 0.34, _fillPaint);
          _fillPaint.color = const Color(0xFFFEF08A);
          canvas.drawCircle(Offset(px, py), unitScale * 0.20, _fillPaint);
          break;
        case ProjectileKind.magicOrb:
          for (var i = 1; i <= 3; i++) {
            _fillPaint.color = p.color.withAlpha(175 - i * 44);
            canvas.drawCircle(
              Offset(px - dx * i * 6.5, py - dy * i * 6.5),
              unitScale * (0.35 - i * 0.065),
              _fillPaint,
            );
          }
          _fillPaint.color = const Color(0xFFDC2626).withAlpha(115);
          canvas.drawCircle(Offset(px, py), unitScale * 0.48, _fillPaint);
          _fillPaint.color = p.color;
          canvas.drawCircle(Offset(px, py), unitScale * 0.38, _fillPaint);
          _fillPaint.color = const Color(0xFFFEF9C3);
          canvas.drawCircle(Offset(px, py), unitScale * 0.19, _fillPaint);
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

  void _drawPotionBottle(
    Canvas canvas,
    Offset center,
    double size,
    Color liquidColor,
    double spin,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(spin);
    // Hào quang phát sáng quanh bình thuốc
    _fillPaint.color = liquidColor.withAlpha(88);
    canvas.drawCircle(Offset.zero, size * 1.05, _fillPaint);
    // Thân bình thủy tinh tròn
    _fillPaint.color = const Color(0xFFE0F2FE);
    canvas.drawCircle(Offset(0, size * 0.14), size * 0.62, _fillPaint);
    _fillPaint.color = liquidColor;
    canvas.drawCircle(Offset(0, size * 0.18), size * 0.48, _fillPaint);
    // Cổ bình & nút bần gỗ
    _fillPaint.color = const Color(0xFFE0F2FE);
    canvas.drawRect(
      Rect.fromCenter(center: Offset(0, -size * 0.44), width: size * 0.34, height: size * 0.36),
      _fillPaint,
    );
    _fillPaint.color = const Color(0xFFB45309);
    canvas.drawRect(
      Rect.fromCenter(center: Offset(0, -size * 0.66), width: size * 0.42, height: size * 0.22),
      _fillPaint,
    );
    _strokePaint
      ..color = const Color(0xFF0F172A)
      ..strokeWidth = 1.4;
    canvas.drawCircle(Offset(0, size * 0.14), size * 0.62, _strokePaint);
    _fillPaint.color = Colors.white.withAlpha(200);
    canvas.drawCircle(Offset(-size * 0.18, 0), size * 0.15, _fillPaint);
    canvas.restore();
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
          final oval = Rect.fromCenter(
            center: center,
            width: r * (0.65 + 1.55 * t),
            height: r * (0.36 + 0.80 * t),
          );
          _strokePaint
            ..color = e.color.withAlpha(alpha)
            ..strokeWidth = 3.6 * inv + 1.0;
          canvas.drawOval(oval, _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha((inv * 210).round())
            ..strokeWidth = 2.0 * inv + 0.6;
          for (var i = 0; i < 6; i++) {
            final a = i * (pi / 3) + t * 1.4;
            final bx = center.dx + cos(a) * r * (0.45 + 0.55 * t);
            final by = center.dy + sin(a) * r * 0.28;
            canvas.drawLine(
              Offset(bx, by),
              Offset(bx, by - r * (0.7 + 1.0 * inv)),
              _strokePaint,
            );
          }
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

        // Vòng gió lốc xoáy cường hóa khi Valkyrie / Dark Prince xoay rìu
        case EffectKind.spinSlash:
          final rot = t * pi * 4.8;
          final arcRect = Rect.fromCircle(center: center, radius: r * 0.94);
          final innerRect = Rect.fromCircle(center: center, radius: r * 0.66);
          _fillPaint.color = e.color.withAlpha((inv * 92).round());
          canvas.drawCircle(center, r * 0.98, _fillPaint);
          _strokePaint
            ..color = Colors.white.withAlpha((inv * 165).round())
            ..strokeWidth = 2.4;
          canvas.drawCircle(center, r * (0.42 + 0.64 * t), _strokePaint);
          _strokePaint
            ..color = e.color.withAlpha(alpha)
            ..strokeWidth = 6.8 * inv + 1.8
            ..strokeCap = StrokeCap.round;
          for (var i = 0; i < 3; i++) {
            final a0 = rot + i * (2 * pi / 3);
            canvas.drawArc(arcRect, a0, pi * 0.56, false, _strokePaint);
          }
          _strokePaint
            ..color = const Color(0xFFFEF9C3).withAlpha((inv * 240).round())
            ..strokeWidth = 3.0 * inv + 0.9;
          for (var i = 0; i < 3; i++) {
            final a0 = -rot * 0.75 + i * (2 * pi / 3) + 0.25;
            canvas.drawArc(innerRect, a0, pi * 0.48, false, _strokePaint);
          }
          // Tia lửa văng quanh chu vi vòng xoay
          _fillPaint.color = const Color(0xFFFEF08A).withAlpha((inv * 235).round());
          for (var i = 0; i < 6; i++) {
            final sa = rot * 1.1 + i * (pi / 3);
            canvas.drawCircle(
              Offset(
                center.dx + cos(sa) * r * (0.86 + 0.24 * t),
                center.dy + sin(sa) * r * (0.86 + 0.24 * t),
              ),
              2.6 * inv + 0.8,
              _fillPaint,
            );
          }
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
              const Color(0xFFD946EF).withAlpha((inv * 115).round());
          canvas.drawCircle(center, r * (0.45 + 0.58 * t), _fillPaint);
          _strokePaint
            ..color = const Color(0xFFF0ABFC).withAlpha(alpha)
            ..strokeWidth = 4.2 * inv + 1.0;
          canvas.drawCircle(center, r * (0.35 + 0.68 * t), _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha((inv * 230).round())
            ..strokeWidth = 2.6 * inv + 0.8;
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r * 0.72),
            t * 5.8,
            pi * 1.35,
            false,
            _strokePaint,
          );
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r * 0.50),
            -t * 6.5,
            pi * 1.20,
            false,
            _strokePaint,
          );
          break;

        case EffectKind.poisonCloud:
          _fillPaint.color =
              const Color(0xFF10B981).withAlpha((inv * 135).round());
          canvas.drawCircle(center, r * (0.45 + 0.56 * t), _fillPaint);
          _fillPaint.color =
              const Color(0xFFA855F7).withAlpha((inv * 105).round());
          canvas.drawCircle(center.translate(r * 0.16, -r * 0.12), r * (0.32 + 0.44 * t), _fillPaint);
          _fillPaint.color =
              const Color(0xFF059669).withAlpha((inv * 95).round());
          canvas.drawCircle(center.translate(-r * 0.18, r * 0.14), r * (0.28 + 0.36 * t), _fillPaint);
          _strokePaint
            ..color = const Color(0xFF6EE7B7).withAlpha(alpha)
            ..strokeWidth = 3.0 * inv + 0.8;
          canvas.drawCircle(center, r * (0.50 + 0.52 * t), _strokePaint);
          break;

        case EffectKind.freezeBlast:
        case EffectKind.frostNova:
          _fillPaint.color =
              const Color(0xFF7DD3FC).withAlpha((inv * 165).round());
          canvas.drawCircle(center, r * (0.45 + 0.58 * t), _fillPaint);
          _strokePaint
            ..color = const Color(0xFFE0F2FE).withAlpha(alpha)
            ..strokeWidth = 3.2 * inv + 1.0;
          canvas.drawCircle(center, r * (0.50 + 0.52 * t), _strokePaint);
          // 6 gai tinh thể băng vút lên dọc rìa vùng đóng băng
          for (var i = 0; i < 6; i++) {
            final a = i * (pi / 3) + 0.2 * t;
            final len = r * (0.48 + 0.58 * t);
            final tx = center.dx + cos(a) * len;
            final ty = center.dy + sin(a) * len;
            final bx = center.dx + cos(a) * r * (0.62 + 0.28 * t);
            final by = center.dy + sin(a) * r * (0.62 + 0.28 * t);
            final spike = Path()
              ..moveTo(bx - 4, by)
              ..lineTo(bx, by - (14 + 12 * inv))
              ..lineTo(bx + 4, by)
              ..close();
            _fillPaint.color = const Color(0xFFE0F2FE).withAlpha((inv * 220).round());
            canvas.drawPath(spike, _fillPaint);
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
          // Bông tuyết nhỏ lấp lánh rơi nhẹ trong vùng Freeze/FrostNova
          _fillPaint.color = Colors.white.withAlpha((inv * 215).round());
          for (var i = 0; i < 8; i++) {
            final sa = i * (pi / 4) + t * 0.8;
            final sd = r * (0.28 + ((i * 19) % 58) / 100.0);
            canvas.drawCircle(
              Offset(center.dx + cos(sa) * sd, center.dy + sin(sa) * sd + t * 8.0),
              2.2 * inv + 0.6,
              _fillPaint,
            );
          }
          break;

        case EffectKind.zapFlash:
          _fillPaint.color =
              const Color(0xFF38BDF8).withAlpha((inv * 165).round());
          canvas.drawCircle(center, r * (0.88 + 0.22 * t), _fillPaint);
          _fillPaint.color =
              const Color(0xFFFEF9C3).withAlpha((inv * 195).round());
          canvas.drawCircle(center, r * 0.42 * inv, _fillPaint);
          _strokePaint
            ..color = const Color(0xFF7DD3FC).withAlpha(alpha)
            ..strokeWidth = 5.4 * inv + 1.4;
          canvas.drawCircle(center, r * (0.45 + 0.65 * t), _strokePaint);
          final boltMain = Path()
            ..moveTo(center.dx - r * 0.24, center.dy - r * 2.05)
            ..lineTo(center.dx + r * 0.26, center.dy - r * 0.92)
            ..lineTo(center.dx - r * 0.16, center.dy - r * 0.56)
            ..lineTo(center.dx + r * 0.20, center.dy + r * 0.12);
          final boltSideL = Path()
            ..moveTo(center.dx - r * 0.66, center.dy - r * 1.45)
            ..lineTo(center.dx - r * 0.22, center.dy - r * 0.66)
            ..lineTo(center.dx - r * 0.52, center.dy - r * 0.08);
          final boltSideR = Path()
            ..moveTo(center.dx + r * 0.68, center.dy - r * 1.38)
            ..lineTo(center.dx + r * 0.22, center.dy - r * 0.72)
            ..lineTo(center.dx + r * 0.58, center.dy - r * 0.14);
          _strokePaint
            ..color = const Color(0xFF38BDF8).withAlpha(alpha)
            ..strokeWidth = 6.0 * inv + 1.4;
          canvas.drawPath(boltMain, _strokePaint);
          canvas.drawPath(boltSideL, _strokePaint);
          canvas.drawPath(boltSideR, _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFEF9C3).withAlpha(alpha)
            ..strokeWidth = 2.6 * inv + 0.8;
          canvas.drawPath(boltMain, _strokePaint);
          canvas.drawPath(boltSideL, _strokePaint);
          canvas.drawPath(boltSideR, _strokePaint);
          break;

        case EffectKind.zapArc:
          final dst = Offset(e.endX * sx, e.endY * sy);
          final adx = dst.dx - center.dx;
          final ady = dst.dy - center.dy;
          final alen = sqrt(adx * adx + ady * ady);
          final nx = alen > 1.0 ? -ady / alen : 0.0;
          final ny = alen > 1.0 ? adx / alen : 1.0;
          final jag = (alen * 0.14).clamp(4.0, 14.0);
          final arc = Path()
            ..moveTo(center.dx, center.dy - 8)
            ..lineTo(center.dx + adx * 0.28 + nx * jag, center.dy - 8 + ady * 0.28 + ny * jag)
            ..lineTo(center.dx + adx * 0.56 - nx * jag * 0.85, center.dy - 4 + ady * 0.56 - ny * jag * 0.85)
            ..lineTo(center.dx + adx * 0.80 + nx * jag * 0.65, center.dy - 2 + ady * 0.80 + ny * jag * 0.65)
            ..lineTo(dst.dx, dst.dy - 4);
          _strokePaint
            ..color = const Color(0xFF38BDF8).withAlpha(alpha)
            ..strokeWidth = 5.4 * inv + 1.5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round;
          canvas.drawPath(arc, _strokePaint);
          // Tia sét nhánh phụ chẻ ra từ giữa cung
          final branch = Path()
            ..moveTo(center.dx + adx * 0.56 - nx * jag * 0.85,
                center.dy - 4 + ady * 0.56 - ny * jag * 0.85)
            ..lineTo(center.dx + adx * 0.72 - nx * jag * 1.45,
                center.dy - 2 + ady * 0.72 - ny * jag * 1.45);
          _strokePaint
            ..color = const Color(0xFF7DD3FC).withAlpha((inv * 205).round())
            ..strokeWidth = 2.6 * inv + 0.7;
          canvas.drawPath(branch, _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFEF9C3).withAlpha(alpha)
            ..strokeWidth = 2.4 * inv + 0.8;
          canvas.drawPath(arc, _strokePaint);
          _fillPaint.color = const Color(0xFF38BDF8).withAlpha((inv * 145).round());
          canvas.drawCircle(Offset(dst.dx, dst.dy - 4), 8.2 * inv + 2.5, _fillPaint);
          _fillPaint.color = const Color(0xFFFEF9C3).withAlpha((inv * 225).round());
          canvas.drawCircle(Offset(dst.dx, dst.dy - 4), 5.2 * inv + 1.8, _fillPaint);
          break;

        case EffectKind.fireRing:
          if (StorageService.instance.graphicsQuality.richGlow) {
            final gr = r * (0.5 + 0.72 * t);
            _fillPaint.shader = RadialGradient(
              colors: [
                e.color.withAlpha((inv * 125).round()),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: gr));
            canvas.drawCircle(center, gr, _fillPaint);
            _fillPaint.shader = null;
          }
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
            ..color = e.color.withAlpha((inv * 235).round())
            ..strokeWidth = 5.6 * inv + 1.4;
          canvas.drawCircle(center, r * (0.48 + 0.72 * t), _strokePaint);
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha((inv * 210).round())
            ..strokeWidth = 3.0 * inv + 0.8;
          canvas.drawCircle(center, r * (0.28 + 0.92 * t), _strokePaint);
          _fillPaint.color = e.color.withAlpha((inv * 180).round());
          canvas.drawCircle(center, r * (0.44 + 0.52 * t), _fillPaint);
          _fillPaint.color =
              const Color(0xFFFEF9C3).withAlpha((inv * 235).round());
          canvas.drawCircle(center, r * 0.56 * inv, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFFDE047).withAlpha((inv * 215).round())
            ..strokeWidth = 2.8 * inv + 0.8;
          for (var i = 0; i < 12; i++) {
            final a = i * (pi / 6) + t * 0.25;
            final reach = i.isEven ? 1.24 : 0.96;
            canvas.drawLine(
              Offset(center.dx + cos(a) * r * 0.30,
                  center.dy + sin(a) * r * 0.30),
              Offset(center.dx + cos(a) * r * (0.68 + reach * 0.42 * t),
                  center.dy + sin(a) * r * (0.68 + reach * 0.42 * t)),
              _strokePaint,
            );
          }
          break;

        case EffectKind.arrowsRain:
          _fillPaint.color =
              const Color(0xFF0EA5E9).withAlpha((inv * 86).round());
          canvas.drawCircle(center, r, _fillPaint);
          _strokePaint
            ..color = const Color(0xFFE0F2FE).withAlpha((inv * 185).round())
            ..strokeWidth = 2.0;
          canvas.drawCircle(center, r * (0.55 + 0.48 * t), _strokePaint);
          for (var i = 0; i < 26; i++) {
            final a = i * (2 * pi / 26) + 0.15;
            final dist = r * (0.12 + ((i * 37) % 100) / 118.0);
            final ax = center.dx + cos(a) * dist;
            final ay = center.dy + sin(a) * dist - inv * 32.0;
            _strokePaint
              ..color = const Color(0xFFF8FAFC).withAlpha(alpha)
              ..strokeWidth = 2.2;
            canvas.drawLine(
              Offset(ax - 5, ay - 15),
              Offset(ax, ay),
              _strokePaint,
            );
            _fillPaint.color = const Color(0xFF38BDF8).withAlpha((alpha * 0.85).round());
            canvas.drawCircle(Offset(ax - 5, ay - 15), 1.6, _fillPaint);
            if (t > 0.35) {
              _strokePaint
                ..color = Colors.white.withAlpha((inv * 135).round())
                ..strokeWidth = 1.2;
              canvas.drawOval(
                Rect.fromCenter(
                  center: Offset(ax, center.dy + sin(a) * dist),
                  width: 8.0 * t,
                  height: 4.0 * t,
                ),
                _strokePaint,
              );
            }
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
    double opacity = 1.0,
  }) {
    final bgRect = Rect.fromLTWH(cx - width / 2, top, width, height);
    _fillPaint.color = const Color(0xFF0F172A).withAlpha((220 * opacity).round());
    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, Radius.circular(height / 2)),
      _fillPaint,
    );

    final fillWidth = (width - 2.0) * ratio.clamp(0.0, 1.0);
    if (fillWidth > 0) {
      _fillPaint.color =
          (isPlayer ? const Color(0xFF0EA5E9) : const Color(0xFFDC2626))
              .withAlpha((255 * opacity).round());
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
      // Dải sáng mảnh trên đỉnh thanh máu giúp nhận biết phe cực nhanh
      _fillPaint.color = isPlayer
          ? const Color(0xFF7DD3FC).withAlpha(220)
          : const Color(0xFFFCA5A5).withAlpha(210);
      canvas.drawRect(
        Rect.fromLTWH(
          cx - width / 2 + 1.4,
          top + 1.1,
          max(0.0, fillWidth - 0.8),
          max(1.0, (height - 2.0) * 0.42),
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
      oldDelegate.engine != engine ||
      oldDelegate.playerTowerSkin.id != playerTowerSkin.id ||
      oldDelegate.opponentTowerSkin.id != opponentTowerSkin.id;
}
