import 'dart:math';

import 'package:flutter/material.dart';

import '../models/card_model.dart';
import '../models/unit_model.dart';

/// Vẽ toàn bộ 27 loại nhân vật 2.5D toàn thân bằng CustomPainter (không vòng tròn bao quanh).
/// Dùng lại Paint truyền vào từ ArenaPainter để đảm bảo không cấp phát rác ở 60fps.
class Unit25dPainter {
  final Paint _fill;
  final Paint _stroke;

  static const Color _ink = Color(0xFF0F172A);
  static const Color _skin = Color(0xFFF5CBA7);
  static const Color _skinDark = Color(0xFFD99E76);
  static const Color _steel = Color(0xFFCBD5E1);
  static const Color _steelDark = Color(0xFF475569);
  static const Color _gold = Color(0xFFFACC15);
  static const Color _goldDark = Color(0xFFB45309);
  static const Color _leather = Color(0xFF92400E);
  static const Color _leatherLight = Color(0xFFB45309);
  static const Color _wood = Color(0xFF78350F);
  static const Color _woodLight = Color(0xFFB45309);
  static const Color _bone = Color(0xFFF8FAFC);
  static const Color _boneDark = Color(0xFFCBD5E1);
  static const Color _goblinGreen = Color(0xFF4ADE80);
  static const Color _goblinDark = Color(0xFF15803D);

  Unit25dPainter(this._fill, this._stroke);

  Color _c(Color base, bool hitFlash) =>
      hitFlash ? Color.lerp(base, Colors.white, 0.72)! : base;

  /// Vẽ dấu triệu hồi nằm bẹp trên mặt đất (không bọc tròn quanh thân nhân vật).
  void drawGroundDeploySeal(
    Canvas canvas,
    UnitModel u,
    double cx,
    double groundCy,
    double r,
    double matchTime,
  ) {
    final isPlayer = u.team == Team.player;
    final accent = isPlayer ? const Color(0xFF38BDF8) : const Color(0xFFF87171);
    final prog = u.deployProgress;
    final rx = r * 1.48;
    final ry = r * 0.76;
    final oval = Rect.fromCenter(
      center: Offset(cx, groundCy + r * 0.14),
      width: rx * 2,
      height: ry * 2,
    );

    _fill.color = accent.withAlpha(((1.0 - prog * 0.5) * 58).round());
    canvas.drawOval(oval, _fill);

    _stroke
      ..color = Colors.black.withAlpha(115)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(oval, _stroke);

    _stroke
      ..color = accent
      ..strokeWidth = 2.2;
    canvas.drawArc(oval, -pi / 2, 2 * pi * prog, false, _stroke);

    // Tia sáng dọc mọc lên từ vòng triệu hồi
    final beamAlpha = ((1.0 - prog * 0.45) * 145).round();
    _stroke
      ..color = const Color(0xFFFEF08A).withAlpha(beamAlpha)
      ..strokeWidth = 1.6;
    for (var i = 0; i < 4; i++) {
      final a = matchTime * 3.0 + i * (pi / 2);
      final bx = cx + cos(a) * rx * 0.75;
      final by = groundCy + r * 0.14 + sin(a) * ry * 0.75;
      canvas.drawLine(
        Offset(bx, by),
        Offset(bx, by - r * (0.9 + prog * 1.1)),
        _stroke,
      );
    }
  }

  /// Vẽ 1 nhân vật 2.5D toàn thân và trả về chiều cao đỉnh đầu (để đặt thanh máu & sao choáng).
  double drawUnit(
    Canvas canvas,
    UnitModel u,
    double cx,
    double groundCy,
    double r,
    double unitScale,
    double matchTime,
  ) {
    final hit = u.hitFlashTimer > 0.0;
    final moving = !u.isDeploying && !u.isFrozen && !u.isStunned;
    final stride = moving ? sin(u.walkPhase) : 0.0;
    final bob = u.isDeploying
        ? 0.0
        : (u.isFlying
            ? sin(matchTime * 6.5 + u.uid) * 3.0
            : stride.abs() * 2.0);
    final riverLift = u.riverJumpTimer > 0.0
        ? sin((u.riverJumpTimer / 0.62) * pi) * unitScale * 1.28
        : 0.0;
    final leapLift = (u.isLeaping && !u.isDashLeap)
        ? sin(u.leapProgress * pi) * unitScale * (u.isSwarmMember ? 1.55 : 2.35)
        : 0.0;
    final jumpLift = max(riverLift, leapLift);
    final deployDrop =
        u.isDeploying ? (1.0 - u.deployProgress) * (1.0 - u.deployProgress) * r * 1.8 : 0.0;

    final swing = u.attackAnimTimer > 0.0
        ? sin((1.0 - u.attackAnimTimer / 0.22).clamp(0.0, 1.0) * pi)
        : 0.0;

    // Tỉ lệ hiển thị cân đối (swarm nhỏ phóng nhẹ để rõ tay chân khi không có vòng tròn)
    final sizeBoost = u.isSwarmMember ? 1.34 : (u.maxHp >= 1400 ? 1.18 : 1.24);
    final s = r * sizeBoost;

    // Bóng elip mềm bám sát mặt cỏ (tách rõ độ cao cho lính bay và nhảy sông)
    final shadowFactor = u.isFlying ? 0.80 : (1.0 - (jumpLift / (unitScale * 2.5)).clamp(0.0, 0.35));
    _fill.color = Colors.black.withAlpha(u.isFlying ? 48 : 74);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, groundCy + s * 0.14),
        width: s * (u.isFlying ? 1.38 : 1.56) * shadowFactor,
        height: s * (u.isFlying ? 0.50 : 0.58) * shadowFactor,
      ),
      _fill,
    );

    if (u.isJumpWindup) {
      final isIce = u.freezeOnHitDuration > 0.0;
      final wp = u.windupProgress;
      final ringColor = u.isDashLeap
          ? const Color(0xFF34D399)
          : u.suicideSplash
              ? (isIce ? const Color(0xFF7DD3FC) : const Color(0xFFF97316))
              : const Color(0xFFFACC15);
      _stroke
        ..color = ringColor.withAlpha((130 + wp * 110).round().clamp(0, 255))
        ..strokeWidth = 2.0 + wp * 1.4;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, groundCy + s * 0.14),
          width: s * (1.85 - wp * 0.35),
          height: s * (0.78 - wp * 0.14),
        ),
        _stroke,
      );
    }

    if (u.maxHp >= 1500 && u.hpRatio < 0.25 && !hit && !u.isDeploying) {
      // Bonus E: viền cảnh báo đỏ nhấp nháy nhẹ dưới chân Tank sắp gục
      final warn = 0.45 + 0.55 * sin(matchTime * 10.0 + u.uid);
      _stroke
        ..color = const Color(0xFFEF4444).withAlpha((warn * 145).round())
        ..strokeWidth = 2.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, groundCy + s * 0.14),
          width: s * 1.72,
          height: s * 0.68,
        ),
        _stroke,
      );
    }

    if (u.isSlowed && !u.isFrozen) {
      _drawSlowedMist(canvas, cx, groundCy + s * 0.12, s, matchTime, u.uid);
    }

    if (u.isCharged) {
      _drawChargedWind(canvas, u, cx, groundCy - s * 0.6, s, matchTime);
    }

    final footY = groundCy -
        (u.isFlying ? unitScale * 0.92 : 0.0) -
        bob -
        jumpLift -
        deployDrop;

    final deployScale = u.isDeploying ? (0.64 + 0.36 * u.deployProgress) : 1.0;
    final facingLeft = cos(u.facingAngle) < -0.10;
    final dir = facingLeft ? -1.0 : 1.0;

    // Squash & stretch nhẹ khi vung đòn, gồng nhảy hoặc đang bay nhảy
    final windupSquash = u.isJumpWindup ? u.windupProgress : 0.0;
    final sx = deployScale *
        dir *
        (1.0 + swing * 0.08 + windupSquash * 0.15 - (u.isLeaping ? 0.06 : 0.0));
    final sy = deployScale *
        (1.0 -
            swing * 0.05 -
            windupSquash * 0.20 +
            (u.riverJumpTimer > 0.0 || u.isLeaping ? 0.09 : 0.0));
    final isGunner = u.unitCode == 'musketeer' ||
        u.unitCode == 'hunter' ||
        u.unitCode == 'firecracker' ||
        u.unitCode == 'royal_giant';
    final riverPitch = u.riverJumpTimer > 0.0
        ? -cos((1.0 - (u.riverJumpTimer / 0.62).clamp(0.0, 1.0)) * pi) * 0.42
        : 0.0;
    final lean = u.riverJumpTimer > 0.0
        ? riverPitch
        : u.isCharged
            ? 0.14
            : isGunner && swing > 0.0
                ? -swing * 0.16
                : (swing > 0.0 ? swing * 0.12 : (moving ? sin(u.walkPhase) * 0.045 : 0.0));

    // Hào quang lửa cuồng nộ phía sau vai
    if (u.isRaged) {
      _drawRagedAura(canvas, cx, footY - s * 0.72, s, matchTime, u.uid);
    }

    // Dư ảnh mờ xanh ngọc trên đường phóng lướt bất tử của Bandit
    if (u.isDashing) {
      final ddx = u.leapTargetX - u.leapStartX;
      final ddy = u.leapTargetY - u.leapStartY;
      final dl = sqrt(ddx * ddx + ddy * ddy);
      final nx = dl > 0.001 ? ddx / dl : dir;
      final ny = dl > 0.001 ? ddy / dl : 0.0;
      for (var k = 1; k <= 3; k++) {
        final ghostOff = Offset(
          cx - nx * s * 0.55 * k,
          footY - ny * s * 0.35 * k,
        );
        _fill.color = const Color(0xFF34D399).withAlpha(115 - k * 30);
        canvas.drawOval(
          Rect.fromCenter(
            center: ghostOff.translate(0, -s * 0.78),
            width: s * (0.95 - k * 0.12),
            height: s * (1.45 - k * 0.18),
          ),
          _fill,
        );
      }
    }

    canvas.save();
    canvas.translate(cx, footY);
    canvas.scale(sx, sy);
    if (lean.abs() > 0.001) {
      canvas.rotate(lean);
    }

    final headHeight = _drawCharacterBodyByCode(
      canvas,
      u.unitCode,
      s,
      stride,
      swing,
      hit,
      matchTime,
      isCharged: u.isCharged,
      hasShield: u.hasShield,
      isHidden: u.isHidden,
      isStealthed: u.isStealthed,
      uid: u.uid,
    );

    canvas.restore();

    final topOffset = (footY - groundCy).abs() + headHeight * deployScale;

    // Đóng băng bằng khối tinh thể đá 2.5D bao trùm nhân vật (không dùng vòng tròn phẳng)
    if (u.isFrozen) {
      _drawFrozenCrystal(canvas, cx, footY - headHeight * deployScale * 0.45, s, headHeight * deployScale);
    }

    // Sao vàng xoay trên đầu khi bị choáng (Zap)
    if (u.isStunned) {
      _drawStunStars(canvas, cx, footY - headHeight * deployScale - 5.5, s, matchTime);
    }

    // Cháy đen khét & tia sét li ti mờ dần sau khi trúng bình Sét (Zap) / Electro Giant
    if (u.isScorched) {
      _drawScorchedOverlay(
        canvas,
        cx,
        footY - headHeight * deployScale * 0.48,
        s,
        headHeight * deployScale,
        (u.scorchTimer / 1.65).clamp(0.0, 1.0),
        matchTime,
        u.uid,
      );
    }

    // Ngọn lửa cháy bập bùng trên địch sau khi trúng Fireball
    if (u.isBurning) {
      _drawBurningFlames(
        canvas,
        cx,
        footY - headHeight * deployScale * 0.46,
        s,
        headHeight * deployScale,
        (u.burnTimer / 1.80).clamp(0.0, 1.0),
        matchTime,
        u.uid,
      );
    }

    return topOffset;
  }

  /// Vẽ nhân vật mẫu trực tiếp trên thẻ bài (giống hệt lúc thả trên sân đấu).
  void drawPreview(
    Canvas canvas, {
    required String unitCode,
    required double cx,
    required double footY,
    required double scale,
    bool hasShield = true,
    bool isCharged = false,
    bool facingLeft = false,
    double matchTime = 0.0,
    int uid = 0,
  }) {
    canvas.save();
    canvas.translate(cx, footY);
    if (facingLeft) {
      canvas.scale(-1.0, 1.0);
    }
    _drawCharacterBodyByCode(
      canvas,
      unitCode,
      scale,
      0.22,
      0.0,
      false,
      matchTime,
      isCharged: isCharged,
      hasShield: hasShield,
      isHidden: false,
      uid: uid,
    );
    canvas.restore();
  }

  double _drawCharacterBodyByCode(
    Canvas canvas,
    String unitCode,
    double s,
    double stride,
    double swing,
    bool hit,
    double matchTime, {
    required bool isCharged,
    required bool hasShield,
    required bool isHidden,
    bool isStealthed = false,
    required int uid,
  }) {
    switch (unitCode) {
      case 'cannon':
        return _drawCannonBld(canvas, s, swing, hit);
      case 'tesla':
        return _drawTeslaBld(canvas, s, isHidden, hit, matchTime);
      case 'inferno_tower':
        return _drawInfernoTowerBld(canvas, s, hit, matchTime);
      case 'bomb_tower':
        return _drawBombTowerBld(canvas, s, swing, hit, matchTime);
      case 'mortar':
        return _drawMortarBld(canvas, s, swing, hit);
      case 'xbow':
        return _drawXbowBld(canvas, s, swing, hit);
      case 'tombstone':
        return _drawTombstoneBld(canvas, s, hit);
      case 'goblin_hut':
        return _drawGoblinHutBld(canvas, s, hit);
      case 'barbarian_hut':
        return _drawBarbarianHutBld(canvas, s, hit);
      case 'furnace':
        return _drawFurnaceBld(canvas, s, hit, matchTime);
      case 'elixir_collector':
        return _drawElixirCollectorBld(canvas, s, hit, matchTime);
      case 'goblin_cage':
        return _drawGoblinCageBld(canvas, s, hit);
      case 'giant_skeleton':
        return _drawGiantSkeleton(canvas, s, stride, swing, hit);
      case 'electro_giant':
        return _drawElectroGiant(canvas, s, stride, swing, hit, matchTime);
      case 'golem':
        return _drawGolem(canvas, s, stride, swing, hit, matchTime);
      case 'ram_rider':
        return _drawRamRider(canvas, s, stride, swing, hit);
      case 'bandit':
        return _drawBandit(canvas, s, stride, swing, hit);
      case 'lumberjack':
        return _drawLumberjack(canvas, s, stride, swing, hit);
      case 'royal_ghost':
        return _drawRoyalGhost(canvas, s, stride, swing, hit, isStealthed);
      case 'mega_knight':
        return _drawMegaKnight(canvas, s, stride, swing, hit);
      case 'goblin_brawler':
        return _drawGoblinBrawler(canvas, s, stride, swing, hit);
      case 'firecracker':
        return _drawFirecracker(canvas, s, stride, swing, hit);
      case 'hunter':
        return _drawHunter(canvas, s, stride, swing, hit);
      case 'executioner':
        return _drawExecutioner(canvas, s, stride, swing, hit);
      case 'sparky':
        return _drawSparky(canvas, s, swing, hit, matchTime);
      case 'fire_spirit':
        return _drawFireSpirit(canvas, s, stride, hit, matchTime);
      case 'ice_spirit':
        return _drawIceSpirit(canvas, s, stride, hit, matchTime);
      case 'guard':
        return _drawGuard(canvas, s, stride, swing, hit, hasShield);
      case 'lava_hound':
        return _drawLavaHound(canvas, s, hit, matchTime, uid);
      case 'inferno_dragon':
        return _drawInfernoDragon(canvas, s, hit, matchTime, uid);
      case 'giant':
        return _drawGiant(canvas, s, stride, swing, hit);
      case 'hog_rider':
        return _drawHogRider(canvas, s, stride, swing, hit);
      case 'mini_golem':
        return _drawMiniGolem(canvas, s, stride, swing, hit, matchTime);
      case 'battle_ram':
        return _drawBattleRam(canvas, s, stride, swing, hit, isCharged);
      case 'royal_giant':
        return _drawRoyalGiant(canvas, s, stride, swing, hit);
      case 'ice_golem':
        return _drawIceGolem(canvas, s, stride, swing, hit);
      case 'knight':
        return _drawKnight(canvas, s, stride, swing, hit);
      case 'valkyrie':
        return _drawValkyrie(canvas, s, stride, swing, hit);
      case 'mini_pekka':
        return _drawMiniPekka(canvas, s, stride, swing, hit, matchTime);
      case 'prince':
        return _drawPrince(canvas, s, stride, swing, hit, isCharged);
      case 'dark_prince':
        return _drawDarkPrince(canvas, s, stride, swing, hit, hasShield, isCharged);
      case 'pekka':
        return _drawPekka(canvas, s, stride, swing, hit, matchTime);
      case 'archer':
        return _drawArcher(canvas, s, stride, swing, hit);
      case 'musketeer':
        return _drawMusketeer(canvas, s, stride, swing, hit);
      case 'wizard':
        return _drawWizard(canvas, s, stride, swing, hit, matchTime);
      case 'ice_wizard':
        return _drawIceWizard(canvas, s, stride, swing, hit, matchTime);
      case 'bomber':
        return _drawBomber(canvas, s, stride, swing, hit, matchTime);
      case 'dart_goblin':
        return _drawDartGoblin(canvas, s, stride, swing, hit);
      case 'skeleton':
        return _drawSkeleton(canvas, s, stride, swing, hit);
      case 'goblin_stab':
        return _drawGoblinStab(canvas, s, stride, swing, hit);
      case 'goblin_spear':
        return _drawGoblinSpear(canvas, s, stride, swing, hit);
      case 'barbarian':
        return _drawBarbarian(canvas, s, stride, swing, hit);
      case 'bat':
        return _drawBat(canvas, s, hit, matchTime, uid);
      case 'minion':
        return _drawMinion(canvas, s, swing, hit, matchTime, uid);
      case 'baby_dragon':
        return _drawBabyDragon(canvas, s, swing, hit, matchTime, uid);
      case 'mega_minion':
        return _drawMegaMinion(canvas, s, swing, hit, matchTime, uid);
      case 'balloon':
        return _drawBalloon(canvas, s, hit, matchTime, uid);
      default:
        return _drawKnight(canvas, s, stride, swing, hit);
    }
  }

  // ===================== HELPERS =====================

  void _outlinedOval(
    Canvas canvas,
    Rect rect,
    Color fill, {
    double strokeW = 1.25,
    Color strokeColor = _ink,
  }) {
    _fill.color = fill;
    canvas.drawOval(rect, _fill);
    _stroke
      ..color = strokeColor
      ..strokeWidth = strokeW;
    canvas.drawOval(rect, _stroke);
  }

  void _outlinedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Color fill, {
    double strokeW = 1.25,
    Color strokeColor = _ink,
  }) {
    _fill.color = fill;
    canvas.drawCircle(center, radius, _fill);
    _stroke
      ..color = strokeColor
      ..strokeWidth = strokeW;
    canvas.drawCircle(center, radius, _stroke);
  }

  void _outlinedRRect(
    Canvas canvas,
    RRect rrect,
    Color fill, {
    double strokeW = 1.25,
    Color strokeColor = _ink,
  }) {
    _fill.color = fill;
    canvas.drawRRect(rrect, _fill);
    _stroke
      ..color = strokeColor
      ..strokeWidth = strokeW;
    canvas.drawRRect(rrect, _stroke);
  }

  void _outlinedPath(
    Canvas canvas,
    Path path,
    Color fill, {
    double strokeW = 1.25,
    Color strokeColor = _ink,
  }) {
    _fill.color = fill;
    canvas.drawPath(path, _fill);
    _stroke
      ..color = strokeColor
      ..strokeWidth = strokeW
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, _stroke);
  }

  void _drawLegs(
    Canvas canvas,
    double s,
    double stride,
    Color color, {
    double spread = 0.24,
    double legW = 0.24,
    double legH = 0.36,
    bool hit = false,
  }) {
    final c = _c(color, hit);
    final sw = stride * s * 0.22;
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(-s * spread - sw * 0.45, -s * (legH * 0.42)),
          width: s * legW,
          height: s * legH,
        ),
        Radius.circular(s * 0.10),
      ),
      c,
      strokeW: max(1.0, s * 0.07),
    );
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(s * spread + sw * 0.45, -s * (legH * 0.42)),
          width: s * legW,
          height: s * legH,
        ),
        Radius.circular(s * 0.10),
      ),
      c,
      strokeW: max(1.0, s * 0.07),
    );
  }

  void _drawEyes(
    Canvas canvas,
    double cx,
    double cy,
    double s, {
    Color color = _ink,
    double sep = 0.15,
    double r = 0.07,
  }) {
    _fill.color = color;
    canvas.drawCircle(Offset(cx + s * (0.04 - sep), cy), s * r, _fill);
    canvas.drawCircle(Offset(cx + s * (0.04 + sep), cy), s * r, _fill);
  }

  void _drawSword(
    Canvas canvas,
    Offset hand,
    double angle,
    double length,
    double width,
    Color bladeColor,
    Color hiltColor, {
    bool hit = false,
    Color? glowColor,
  }) {
    canvas.save();
    canvas.translate(hand.dx, hand.dy);
    canvas.rotate(angle);
    if (glowColor != null) {
      _stroke
        ..color = glowColor.withAlpha(115)
        ..strokeWidth = width * 2.1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(0, -length * 0.18), Offset(0, -length * 0.96), _stroke);
    }
    final blade = Path()
      ..moveTo(-width * 0.5, 0)
      ..lineTo(-width * 0.42, -length * 0.78)
      ..lineTo(0, -length)
      ..lineTo(width * 0.42, -length * 0.78)
      ..lineTo(width * 0.5, 0)
      ..close();
    _outlinedPath(canvas, blade, _c(bladeColor, hit), strokeW: max(1.0, width * 0.24));
    // Cán kiếm
    _stroke
      ..color = _c(hiltColor, hit)
      ..strokeWidth = max(1.5, width * 0.42)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-width * 1.1, 0), Offset(width * 1.1, 0), _stroke);
    canvas.restore();
  }

  // ===================== TANKS (6) =====================

  double _drawGiant(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride, const Color(0xFF5D4037), spread: 0.26, legW: 0.30, legH: 0.42, hit: hit);
    // Thân to áo ghi-lê da nâu
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.80), width: s * 1.18, height: s * 0.92),
        Radius.circular(s * 0.34),
      ),
      _c(const Color(0xFF8D5524), hit),
    );
    // Mảng ngực hở phía trước áo
    _fill.color = _c(_skin, hit);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.14, -s * 0.86), width: s * 0.44, height: s * 0.52),
        Radius.circular(s * 0.16),
      ),
      _fill,
    );
    // Thắt lưng khóa vàng to
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.48), width: s * 1.16, height: s * 0.22),
        Radius.circular(s * 0.08),
      ),
      _c(_wood, hit),
    );
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.16, -s * 0.48), width: s * 0.30, height: s * 0.24),
        Radius.circular(s * 0.06),
      ),
      _c(_gold, hit),
    );
    // Nắm đấm to đấm về phía trước
    final punch = swing * s * 0.42;
    _outlinedCircle(canvas, Offset(-s * 0.62, -s * 0.78 - stride * s * 0.08), s * 0.26, _c(_skinDark, hit));
    _outlinedCircle(canvas, Offset(s * 0.62 + punch, -s * 0.82 - punch * 0.18), s * 0.28, _c(_skin, hit));
    // Đầu & râu nâu rậm
    _outlinedCircle(canvas, Offset(s * 0.04, -s * 1.46), s * 0.42, _c(_skin, hit));
    final beard = Path()
      ..moveTo(-s * 0.36, -s * 1.42)
      ..quadraticBezierTo(s * 0.06, -s * 0.94, s * 0.46, -s * 1.40)
      ..quadraticBezierTo(s * 0.08, -s * 1.18, -s * 0.36, -s * 1.42);
    _outlinedPath(canvas, beard, _c(const Color(0xFF9A4E1A), hit));
    // Tóc rối nâu & lông mày rậm
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.04, -s * 1.80), width: s * 0.70, height: s * 0.22),
        Radius.circular(s * 0.10),
      ),
      _c(const Color(0xFF9A4E1A), hit),
    );
    _drawEyes(canvas, s * 0.08, -s * 1.52, s);
    return s * 1.98;
  }

  double _drawHogRider(Canvas canvas, double s, double stride, double swing, bool hit) {
    // Chân lợn rừng chạy so le
    _drawLegs(canvas, s, stride * 1.25, const Color(0xFF5D2F10), spread: 0.34, legW: 0.20, legH: 0.34, hit: hit);
    // Thân lợn rừng mập nâu sẫm
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(0, -s * 0.56), width: s * 1.38, height: s * 0.76),
      _c(const Color(0xFF6D3918), hit),
    );
    // Mõm lợn hồng + cặp ngà trắng nhọn
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(s * 0.64, -s * 0.54), width: s * 0.36, height: s * 0.28),
      _c(const Color(0xFFE5989B), hit),
    );
    final tusk = Path()
      ..moveTo(s * 0.58, -s * 0.44)
      ..lineTo(s * 0.88, -s * 0.76)
      ..lineTo(s * 0.72, -s * 0.40)
      ..close();
    _outlinedPath(canvas, tusk, _c(_bone, hit), strokeW: 1.0);
    _drawEyes(canvas, s * 0.46, -s * 0.66, s, sep: 0.0, r: 0.065);
    // Người cưỡi da ngăm + đai ngực vàng
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.04, -s * 1.06), width: s * 0.66, height: s * 0.58),
        Radius.circular(s * 0.20),
      ),
      _c(const Color(0xFF8D5524), hit),
    );
    _outlinedCircle(canvas, Offset(0, -s * 1.48), s * 0.32, _c(const Color(0xFF8D5524), hit));
    // Tóc mohawk đen dựng đứng
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.02, -s * 1.80), width: s * 0.20, height: s * 0.34),
        Radius.circular(s * 0.08),
      ),
      _c(const Color(0xFF1E293B), hit),
    );
    // Râu nâu & mắt sáng
    _fill.color = _c(const Color(0xFF1E293B), hit);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(s * 0.04, -s * 1.42), radius: s * 0.26),
      0.2,
      pi - 0.4,
      true,
      _fill,
    );
    _drawEyes(canvas, s * 0.08, -s * 1.54, s, sep: 0.11, r: 0.055, color: Colors.white);
    // Búa gỗ-sắt khổng lồ giơ lên giáng xuống
    canvas.save();
    canvas.translate(s * 0.38, -s * 1.12);
    canvas.rotate(0.45 + swing * 1.35);
    _stroke
      ..color = _c(_woodLight, hit)
      ..strokeWidth = max(2.2, s * 0.14)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, Offset(0, -s * 0.85), _stroke);
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.85), width: s * 0.62, height: s * 0.32),
        Radius.circular(s * 0.08),
      ),
      _c(const Color(0xFF94A3B8), hit),
    );
    canvas.restore();
    return s * 2.02;
  }

  double _drawMiniGolem(
    Canvas canvas,
    double s,
    double stride,
    double swing,
    bool hit,
    double matchTime,
  ) {
    final pulse = 0.72 + 0.28 * sin(matchTime * 5.0);
    _drawLegs(canvas, s, stride * 0.8, const Color(0xFF334155), spread: 0.30, legW: 0.36, legH: 0.38, hit: hit);
    // Thân tảng đá gồ ghề đa giác
    final body = Path()
      ..moveTo(-s * 0.76, -s * 0.56)
      ..lineTo(-s * 0.82, -s * 1.16)
      ..lineTo(-s * 0.42, -s * 1.54)
      ..lineTo(s * 0.44, -s * 1.50)
      ..lineTo(s * 0.84, -s * 1.12)
      ..lineTo(s * 0.74, -s * 0.54)
      ..lineTo(s * 0.38, -s * 0.28)
      ..lineTo(-s * 0.38, -s * 0.28)
      ..close();
    _outlinedPath(canvas, body, _c(const Color(0xFF475569), hit), strokeW: 1.5);
    // Mảng sáng đá trên vai
    _fill.color = _c(const Color(0xFF94A3B8), hit);
    canvas.drawCircle(Offset(-s * 0.34, -s * 1.24), s * 0.24, _fill);
    canvas.drawCircle(Offset(s * 0.34, -s * 1.20), s * 0.22, _fill);
    // Tinh thể tím-cyan phát sáng trên lưng và ngực
    final crystal = Color.lerp(const Color(0xFF38BDF8), const Color(0xFFE879F9), pulse * 0.65)!;
    final core = Path()
      ..moveTo(0, -s * 1.12)
      ..lineTo(s * 0.22, -s * 0.86)
      ..lineTo(0, -s * 0.60)
      ..lineTo(-s * 0.22, -s * 0.86)
      ..close();
    _outlinedPath(canvas, core, _c(crystal, hit), strokeW: 1.0);
    // Mắt đá phát sáng
    _fill.color = _c(const Color(0xFF7DD3FC), hit);
    canvas.drawCircle(Offset(-s * 0.16, -s * 1.22), s * 0.11, _fill);
    canvas.drawCircle(Offset(s * 0.22, -s * 1.22), s * 0.11, _fill);
    // Nắm đấm đá lớn
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.72 + swing * s * 0.32, -s * 0.68), width: s * 0.44, height: s * 0.44),
        Radius.circular(s * 0.12),
      ),
      _c(const Color(0xFF64748B), hit),
    );
    return s * 1.66;
  }

  double _drawBattleRam(
    Canvas canvas,
    double s,
    double stride,
    double swing,
    bool hit,
    bool charged,
  ) {
    // 2 chiến binh Barbarian phía sau & trước
    _drawLegs(canvas, s * 0.88, stride, const Color(0xFF78350F), spread: 0.42, legW: 0.20, legH: 0.32, hit: hit);
    _outlinedCircle(canvas, Offset(-s * 0.46, -s * 0.78), s * 0.26, _c(_skin, hit));
    _outlinedCircle(canvas, Offset(s * 0.38, -s * 0.78), s * 0.26, _c(_skin, hit));
    // Tóc vàng 2 chiến binh
    _fill.color = _c(_gold, hit);
    canvas.drawArc(Rect.fromCircle(center: Offset(-s * 0.46, -s * 0.82), radius: s * 0.28), pi, pi, true, _fill);
    canvas.drawArc(Rect.fromCircle(center: Offset(s * 0.38, -s * 0.82), radius: s * 0.28), pi, pi, true, _fill);
    // Khúc gỗ phá thành bọc sắt ở giữa
    final ramShift = swing * s * 0.34;
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(ramShift, -s * 0.62), width: s * 1.48, height: s * 0.46),
        Radius.circular(s * 0.16),
      ),
      _c(const Color(0xFF8C5319), hit),
    );
    // Đầu sắt phá thành & đai vàng
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.68 + ramShift, -s * 0.62), width: s * 0.34, height: s * 0.50),
        Radius.circular(s * 0.10),
      ),
      _c(charged ? _gold : _steelDark, hit),
    );
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.34 + ramShift, -s * 0.62), width: s * 0.16, height: s * 0.50),
        Radius.circular(s * 0.04),
      ),
      _c(_gold, hit),
    );
    return s * 1.24;
  }

  double _drawRoyalGiant(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride * 0.9, const Color(0xFF1E3A8A), spread: 0.27, legW: 0.30, legH: 0.42, hit: hit);
    // Áo khoác hải quân viền vàng hoàng gia
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.84), width: s * 1.20, height: s * 0.94),
        Radius.circular(s * 0.32),
      ),
      _c(const Color(0xFF1E3A8A), hit),
    );
    // Thắt lưng vàng
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.52), width: s * 1.18, height: s * 0.22),
        Radius.circular(s * 0.06),
      ),
      _c(_gold, hit),
    );
    // Vai giáp vàng
    _outlinedCircle(canvas, Offset(-s * 0.52, -s * 1.12), s * 0.24, _c(_goldDark, hit));
    // Đầu + râu vàng rậm hoàng gia
    _outlinedCircle(canvas, Offset(0, -s * 1.50), s * 0.40, _c(_skin, hit));
    final beard = Path()
      ..moveTo(-s * 0.38, -s * 1.44)
      ..quadraticBezierTo(s * 0.05, -s * 0.92, s * 0.42, -s * 1.42)
      ..quadraticBezierTo(s * 0.04, -s * 1.20, -s * 0.38, -s * 1.44);
    _outlinedPath(canvas, beard, _c(const Color(0xFFEAB308), hit));
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.04, -s * 1.82), width: s * 0.68, height: s * 0.22),
        Radius.circular(s * 0.10),
      ),
      _c(const Color(0xFFEAB308), hit),
    );
    _drawEyes(canvas, s * 0.08, -s * 1.56, s);
    // Đại bác công thành khổng lồ vác tay (tay sau & nòng giật lùi rõ khi bắn)
    final recoil = swing * s * 0.36;
    _outlinedCircle(canvas, Offset(s * 0.10 - recoil * 0.85, -s * 0.84), s * 0.22, _c(_skin, hit), strokeW: 1.0);
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.62 - recoil, -s * 0.88), width: s * 0.98, height: s * 0.38),
        Radius.circular(s * 0.14),
      ),
      _c(const Color(0xFF1E293B), hit),
    );
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 1.04 - recoil, -s * 0.88), width: s * 0.18, height: s * 0.44),
        Radius.circular(s * 0.06),
      ),
      _c(_gold, hit),
    );
    if (swing > 0.10) {
      _fill.color = const Color(0xFFE2E8F0).withAlpha(165);
      canvas.drawCircle(Offset(s * 1.18 - recoil * 0.5, -s * 0.88), s * 0.26, _fill);
      _fill.color = const Color(0xFFFDE047);
      canvas.drawCircle(Offset(s * 1.16 - recoil * 0.3, -s * 0.88), s * 0.18, _fill);
    }
    return s * 2.02;
  }

  double _drawIceGolem(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride * 0.85, const Color(0xFF7DD3FC), spread: 0.26, legW: 0.30, legH: 0.38, hit: hit);
    final torso = Path()
      ..moveTo(-s * 0.66, -s * 0.56)
      ..lineTo(-s * 0.72, -s * 1.18)
      ..lineTo(-s * 0.34, -s * 1.54)
      ..lineTo(s * 0.36, -s * 1.52)
      ..lineTo(s * 0.72, -s * 1.14)
      ..lineTo(s * 0.64, -s * 0.56)
      ..lineTo(0, -s * 0.32)
      ..close();
    _outlinedPath(canvas, torso, _c(const Color(0xFFBAE6FD), hit), strokeColor: const Color(0xFF0284C7));
    // Gai băng sắc trên lưng
    final spikes = Path()
      ..moveTo(-s * 0.40, -s * 1.46)
      ..lineTo(-s * 0.58, -s * 1.84)
      ..lineTo(-s * 0.16, -s * 1.54)
      ..lineTo(0, -s * 1.92)
      ..lineTo(s * 0.20, -s * 1.52)
      ..close();
    _outlinedPath(canvas, spikes, _c(const Color(0xFFE0F2FE), hit), strokeColor: const Color(0xFF0284C7));
    _outlinedCircle(canvas, Offset(s * 0.66 + swing * s * 0.28, -s * 0.74), s * 0.26, _c(const Color(0xFF7DD3FC), hit), strokeColor: const Color(0xFF0369A1));
    _drawEyes(canvas, s * 0.08, -s * 1.18, s, color: const Color(0xFF0284C7), sep: 0.16, r: 0.095);
    return s * 1.96;
  }

  // ===================== MELEE (6) =====================

  double _drawKnight(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride, const Color(0xFF475569), spread: 0.24, legW: 0.23, legH: 0.38, hit: hit);
    // Thân giáp xích + áo khoác xanh lam hoàng gia cổ điển
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.76), width: s * 0.88, height: s * 0.72),
        Radius.circular(s * 0.24),
      ),
      _c(const Color(0xFF64748B), hit),
    );
    _fill.color = _c(const Color(0xFF0284C7), hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(s * 0.08, -s * 0.76), width: s * 0.42, height: s * 0.56), _fill);
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.52), width: s * 0.88, height: s * 0.16),
        Radius.circular(s * 0.04),
      ),
      _c(_leather, hit),
    );
    // Kiếm bạc vung chéo phía trước
    _drawSword(
      canvas,
      Offset(s * 0.48, -s * 0.78),
      0.32 + swing * 1.45,
      s * 1.05,
      s * 0.20,
      const Color(0xFFF1F5F9),
      _goldDark,
      hit: hit,
    );
    // Đầu + mũ sắt tròn + ria vàng đặc trưng
    _outlinedCircle(canvas, Offset(0, -s * 1.38), s * 0.38, _c(_skin, hit));
    final helm = Path()
      ..addArc(Rect.fromCircle(center: Offset(0, -s * 1.44), radius: s * 0.43), pi * 0.92, pi * 1.16)
      ..close();
    _outlinedPath(canvas, helm, _c(_steel, hit));
    // Ria vàng uốn cong
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.12, -s * 1.24), width: s * 0.52, height: s * 0.15),
        Radius.circular(s * 0.07),
      ),
      _c(const Color(0xFFD97706), hit),
      strokeW: 1.0,
    );
    _drawEyes(canvas, s * 0.08, -s * 1.40, s, sep: 0.13, r: 0.06);
    return s * 1.94;
  }

  double _drawValkyrie(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride, const Color(0xFF7C2D12), spread: 0.24, legW: 0.21, legH: 0.38, hit: hit);
    // Rìu đôi khổng lồ quay tròn tít khi đánh (>2 vòng xoáy)
    canvas.save();
    canvas.translate(0, -s * 0.80);
    if (swing > 0.05) {
      _stroke
        ..color = const Color(0xFFFB923C).withAlpha((swing * 165).round().clamp(0, 200))
        ..strokeWidth = max(2.8, s * 0.24);
      canvas.drawCircle(Offset.zero, s * 0.94, _stroke);
      _stroke
        ..color = const Color(0xFFFEF08A).withAlpha((swing * 190).round().clamp(0, 220))
        ..strokeWidth = max(1.4, s * 0.09);
      canvas.drawCircle(Offset.zero, s * 1.04, _stroke);
    }
    canvas.rotate(swing * pi * 4.5 + 0.35);
    _stroke
      ..color = _c(_wood, hit)
      ..strokeWidth = max(2.0, s * 0.12);
    canvas.drawLine(Offset(-s * 0.94, 0), Offset(s * 0.94, 0), _stroke);
    for (final side in const [-1.0, 1.0]) {
      final axe = Path()
        ..moveTo(side * s * 0.76, -s * 0.32)
        ..quadraticBezierTo(side * s * 1.24, 0, side * s * 0.76, s * 0.32)
        ..lineTo(side * s * 0.64, 0)
        ..close();
      _outlinedPath(canvas, axe, _c(const Color(0xFFFB923C), hit));
    }
    canvas.restore();
    // Thân áo da nâu viền lông
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.76), width: s * 0.78, height: s * 0.68),
        Radius.circular(s * 0.22),
      ),
      _c(const Color(0xFF9A3412), hit),
    );
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.56), width: s * 0.78, height: s * 0.15),
        Radius.circular(s * 0.04),
      ),
      _c(_gold, hit),
    );
    // Đầu + mái tóc đỏ rực
    _outlinedCircle(canvas, Offset(0, -s * 1.38), s * 0.36, _c(_skin, hit));
    final hair = Path()
      ..moveTo(-s * 0.42, -s * 1.32)
      ..quadraticBezierTo(-s * 0.46, -s * 1.84, 0, -s * 1.82)
      ..quadraticBezierTo(s * 0.42, -s * 1.82, s * 0.36, -s * 1.42)
      ..lineTo(-s * 0.18, -s * 1.40)
      ..lineTo(-s * 0.48, -s * 1.00)
      ..close();
    _outlinedPath(canvas, hair, _c(const Color(0xFFEA580C), hit));
    _drawEyes(canvas, s * 0.08, -s * 1.36, s, sep: 0.13, r: 0.06);
    return s * 1.90;
  }

  double _drawMiniPekka(
    Canvas canvas,
    double s,
    double stride,
    double swing,
    bool hit,
    double matchTime,
  ) {
    _drawLegs(canvas, s, stride * 1.15, const Color(0xFF1E293B), spread: 0.24, legW: 0.23, legH: 0.36, hit: hit);
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.74), width: s * 0.80, height: s * 0.64),
        Radius.circular(s * 0.20),
      ),
      _c(const Color(0xFF334155), hit),
    );
    // Kiếm năng lượng cyan sáng rực
    _drawSword(
      canvas,
      Offset(s * 0.46, -s * 0.78),
      0.30 + swing * 1.50,
      s * 1.12,
      s * 0.22,
      const Color(0xFFE0F2FE),
      const Color(0xFF0E7490),
      hit: hit,
      glowColor: const Color(0xFF22D3EE),
    );
    // Cặp sừng sắt hai bên mũ
    for (final side in const [-1.0, 1.0]) {
      final horn = Path()
        ..moveTo(side * s * 0.30, -s * 1.54)
        ..lineTo(side * s * 0.60, -s * 1.94)
        ..lineTo(side * s * 0.14, -s * 1.66)
        ..close();
      _outlinedPath(canvas, horn, _c(const Color(0xFF94A3B8), hit));
    }
    // Mũ sắt vuông + khe kính mắt cyan phát sáng
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 1.38), width: s * 0.86, height: s * 0.72),
        Radius.circular(s * 0.24),
      ),
      _c(const Color(0xFF0F172A), hit),
    );
    final visor = Color.lerp(
      const Color(0xFF22D3EE),
      Colors.white,
      (0.25 + 0.25 * sin(matchTime * 8.0) + swing * 0.5).clamp(0.0, 1.0),
    )!;
    if (swing > 0.08) {
      _fill.color = const Color(0xFF22D3EE).withAlpha(115);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(s * 0.08, -s * 1.38), width: s * 0.88, height: s * 0.32),
        _fill,
      );
    }
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.08, -s * 1.38), width: s * 0.56, height: s * 0.16),
        Radius.circular(s * 0.06),
      ),
      _c(visor, hit),
      strokeW: 0.8,
      strokeColor: const Color(0xFF0891B2),
    );
    return s * 1.98;
  }

  double _drawPrince(
    Canvas canvas,
    double s,
    double stride,
    double swing,
    bool hit,
    bool charged,
  ) {
    // Ngựa chiến nâu phi nước đại
    _drawLegs(canvas, s, stride * 1.3, const Color(0xFF451A03), spread: 0.38, legW: 0.18, legH: 0.40, hit: hit);
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(0, -s * 0.56), width: s * 1.54, height: s * 0.68),
      _c(const Color(0xFF78350F), hit),
    );
    // Đuôi ngựa + đầu ngựa vươn cao
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(-s * 0.80, -s * 0.62), width: s * 0.34, height: s * 0.20),
      _c(const Color(0xFF451A03), hit),
    );
    final neck = Path()
      ..moveTo(s * 0.42, -s * 0.66)
      ..lineTo(s * 0.72, -s * 1.24)
      ..lineTo(s * 0.98, -s * 1.08)
      ..lineTo(s * 0.66, -s * 0.54)
      ..close();
    _outlinedPath(canvas, neck, _c(const Color(0xFF78350F), hit));
    // Hiệp sĩ áo giáp vàng trên lưng ngựa
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.04, -s * 1.12), width: s * 0.64, height: s * 0.62),
        Radius.circular(s * 0.20),
      ),
      _c(const Color(0xFFEAB308), hit),
    );
    _outlinedCircle(canvas, Offset(-s * 0.02, -s * 1.60), s * 0.32, _c(_gold, hit));
    // Chùm lông mũ đỏ rực trên đỉnh
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(-s * 0.16, -s * 1.98), width: s * 0.42, height: s * 0.24),
      _c(const Color(0xFFDC2626), hit),
    );
    // Giáo kị binh sọc vàng-kem vươn dài về trước (rực sáng khi tích tốc x2)
    final thrust = swing * s * 0.42;
    if (charged) {
      _stroke
        ..color = const Color(0xFFFDE047).withAlpha(195)
        ..strokeWidth = s * 0.34
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(s * 0.2, -s * 1.0), Offset(s * 1.72 + thrust, -s * 1.02), _stroke);
      _fill.color = const Color(0xFFFEF9C3).withAlpha(235);
      canvas.drawCircle(Offset(s * 1.66 + thrust, -s * 1.02), s * 0.22, _fill);
    }
    final lance = Path()
      ..moveTo(-s * 0.26 + thrust, -s * 1.14)
      ..lineTo(s * 1.64 + thrust, -s * 1.02)
      ..lineTo(-s * 0.26 + thrust, -s * 0.90)
      ..close();
    _outlinedPath(canvas, lance, _c(const Color(0xFFFEF08A), hit));
    return s * 2.12;
  }

  double _drawDarkPrince(
    Canvas canvas,
    double s,
    double stride,
    double swing,
    bool hit,
    bool hasShield,
    bool charged,
  ) {
    // Ngựa sắt đen
    _drawLegs(canvas, s, stride * 1.3, const Color(0xFF0F172A), spread: 0.38, legW: 0.18, legH: 0.40, hit: hit);
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(0, -s * 0.56), width: s * 1.54, height: s * 0.68),
      _c(const Color(0xFF1E293B), hit),
    );
    final neck = Path()
      ..moveTo(s * 0.42, -s * 0.66)
      ..lineTo(s * 0.72, -s * 1.24)
      ..lineTo(s * 0.98, -s * 1.08)
      ..lineTo(s * 0.66, -s * 0.54)
      ..close();
    _outlinedPath(canvas, neck, _c(const Color(0xFF334155), hit));
    // Giáp đen xám
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.04, -s * 1.12), width: s * 0.68, height: s * 0.62),
        Radius.circular(s * 0.20),
      ),
      _c(const Color(0xFF334155), hit),
    );
    // Mũ thùng sắt đen + khe mắt cam
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.02, -s * 1.60), width: s * 0.66, height: s * 0.56),
        Radius.circular(s * 0.18),
      ),
      _c(const Color(0xFF0F172A), hit),
    );
    _fill.color = _c(const Color(0xFFF59E0B), hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(s * 0.08, -s * 1.60), width: s * 0.36, height: s * 0.10), _fill);
    // Chùy sắt gai xoay khi tấn công
    canvas.save();
    canvas.translate(s * 0.28, -s * 1.08);
    canvas.rotate(0.4 + swing * 1.9);
    _stroke
      ..color = _c(_steelDark, hit)
      ..strokeWidth = max(2.0, s * 0.12);
    canvas.drawLine(Offset.zero, Offset(0, -s * 0.86), _stroke);
    _outlinedCircle(canvas, Offset(0, -s * 0.90), s * 0.26, _c(charged ? _gold : _steel, hit));
    canvas.restore();
    // Khiên sắt vật lý chỉ hiển thị khi còn máu khiên!
    if (hasShield) {
      _outlinedCircle(canvas, Offset(-s * 0.36, -s * 1.04), s * 0.34, _c(_steel, hit), strokeW: 1.8);
      _outlinedCircle(canvas, Offset(-s * 0.36, -s * 1.04), s * 0.14, _c(_gold, hit), strokeW: 1.0);
    }
    return s * 2.02;
  }

  double _drawPekka(
    Canvas canvas,
    double s,
    double stride,
    double swing,
    bool hit,
    double matchTime,
  ) {
    final eyeGlow = Color.lerp(const Color(0xFFE879F9), Colors.white, 0.25 + 0.25 * sin(matchTime * 6.5))!;
    _drawLegs(canvas, s, stride * 0.82, const Color(0xFF1E1B4B), spread: 0.28, legW: 0.32, legH: 0.42, hit: hit);
    // Thân giáp samurai tím đen đồ sộ + cầu vai nhọn
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.88), width: s * 1.24, height: s * 0.98),
        Radius.circular(s * 0.28),
      ),
      _c(const Color(0xFF312E81), hit),
      strokeW: 1.5,
    );
    _outlinedCircle(canvas, Offset(-s * 0.62, -s * 1.18), s * 0.28, _c(const Color(0xFF4338CA), hit));
    _outlinedCircle(canvas, Offset(s * 0.62, -s * 1.18), s * 0.28, _c(const Color(0xFF4338CA), hit));
    // Đại kiếm ma lực tím khổng lồ
    _drawSword(
      canvas,
      Offset(s * 0.66, -s * 0.88),
      0.32 + swing * 1.52,
      s * 1.48,
      s * 0.28,
      const Color(0xFFF5D0FE),
      const Color(0xFF1E1B4B),
      hit: hit,
      glowColor: const Color(0xFFE879F9),
    );
    // Cặp sừng bò cong khổng lồ
    for (final side in const [-1.0, 1.0]) {
      final horn = Path()
        ..moveTo(side * s * 0.34, -s * 1.58)
        ..quadraticBezierTo(side * s * 0.86, -s * 1.88, side * s * 0.52, -s * 2.16)
        ..quadraticBezierTo(side * s * 0.48, -s * 1.82, side * s * 0.16, -s * 1.66)
        ..close();
      _outlinedPath(canvas, horn, _c(const Color(0xFFE879F9), hit));
    }
    // Mũ giáp sắt đen-tím + mắt hồng tím rực
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 1.54), width: s * 0.92, height: s * 0.66),
        Radius.circular(s * 0.24),
      ),
      _c(const Color(0xFF0F172A), hit),
    );
    if (swing > 0.08) {
      _fill.color = const Color(0xFFE879F9).withAlpha(135);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(s * 0.04, -s * 1.56), width: s * 0.96, height: s * 0.34),
        _fill,
      );
    }
    _fill.color = _c(eyeGlow, hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(-s * 0.14, -s * 1.56), width: s * 0.22, height: s * 0.12), _fill);
    canvas.drawRect(Rect.fromCenter(center: Offset(s * 0.22, -s * 1.56), width: s * 0.22, height: s * 0.12), _fill);
    return s * 2.22;
  }

  // ===================== RANGED (6) =====================

  double _drawArcher(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride, const Color(0xFF065F46), spread: 0.22, legW: 0.20, legH: 0.36, hit: hit);
    // Áo choàng xanh lá + tóc hồng buộc cao
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.72), width: s * 0.72, height: s * 0.62),
        Radius.circular(s * 0.22),
      ),
      _c(const Color(0xFF10B981), hit),
    );
    // Giương cung lên bắn: thân cung uốn cong, dây kéo hình chữ V, tay sau kéo & mũi tên giương chéo
    final pull = swing * s * 0.34;
    final bowTilt = -0.14 - swing * 0.22;
    canvas.save();
    canvas.translate(s * 0.36, -s * 0.84);
    canvas.rotate(bowTilt);
    // Dây cung chữ V bị kéo căng ngược về sau
    _stroke
      ..color = Colors.white.withAlpha(235)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(s * 0.06, -s * 0.44), Offset(-s * 0.04 - pull, 0), _stroke);
    canvas.drawLine(Offset(s * 0.06, s * 0.44), Offset(-s * 0.04 - pull, 0), _stroke);
    // Thân cung gỗ uốn cong theo lực kéo
    _stroke
      ..color = _c(_woodLight, hit)
      ..strokeWidth = max(2.0, s * 0.13)
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(0, 0), width: s * (0.44 + swing * 0.16), height: s * 0.90),
      -pi * 0.46,
      pi * 0.92,
      false,
      _stroke,
    );
    // Mũi tên thép đầu lông hồng khi đang giương cung
    _stroke
      ..color = _c(_wood, hit)
      ..strokeWidth = max(1.4, s * 0.07);
    canvas.drawLine(Offset(-s * 0.04 - pull, 0), Offset(s * 0.62 - pull * 0.35, 0), _stroke);
    _fill.color = _c(const Color(0xFFEC4899), hit);
    canvas.drawCircle(Offset(-s * 0.04 - pull, 0), s * 0.07, _fill);
    _fill.color = _c(_steel, hit);
    canvas.drawCircle(Offset(s * 0.66 - pull * 0.35, 0), s * 0.07, _fill);
    // Bàn tay sau kéo dây cung
    _outlinedCircle(canvas, Offset(-s * 0.08 - pull, 0), s * 0.12, _c(_skin, hit), strokeW: 0.9);
    canvas.restore();
    // Đầu + tóc hồng rực nổi bật
    _outlinedCircle(canvas, Offset(0, -s * 1.32), s * 0.36, _c(_skin, hit));
    final hair = Path()
      ..moveTo(-s * 0.40, -s * 1.24)
      ..quadraticBezierTo(-s * 0.44, -s * 1.82, 0, -s * 1.78)
      ..quadraticBezierTo(s * 0.42, -s * 1.76, s * 0.36, -s * 1.36)
      ..lineTo(-s * 0.08, -s * 1.38)
      ..lineTo(-s * 0.48, -s * 0.96)
      ..close();
    _outlinedPath(canvas, hair, _c(const Color(0xFFEC4899), hit));
    _drawEyes(canvas, s * 0.08, -s * 1.32, s, sep: 0.12, r: 0.055);
    return s * 1.86;
  }

  double _drawMusketeer(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride, const Color(0xFF3B0764), spread: 0.22, legW: 0.20, legH: 0.38, hit: hit);
    // Áo khoác tím hoàng gia
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.74), width: s * 0.74, height: s * 0.66),
        Radius.circular(s * 0.22),
      ),
      _c(const Color(0xFF7E22CE), hit),
    );
    // Súng hỏa mai đồng & tay sau giật lùi rõ khi bắn
    final recoil = swing * s * 0.36;
    _outlinedCircle(canvas, Offset(-s * 0.02 - recoil * 0.9, -s * 0.74), s * 0.16, _c(_skin, hit), strokeW: 0.9);
    _stroke
      ..color = _c(_wood, hit)
      ..strokeWidth = max(2.4, s * 0.15)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-recoil, -s * 0.76), Offset(s * 0.92 - recoil, -s * 0.78), _stroke);
    _fill.color = _c(_gold, hit);
    canvas.drawCircle(Offset(s * 0.94 - recoil, -s * 0.78), s * 0.12, _fill);
    if (swing > 0.12) {
      _fill.color = const Color(0xFFE2E8F0).withAlpha(165);
      canvas.drawCircle(Offset(s * 1.06 - recoil * 0.5, -s * 0.78), s * 0.20, _fill);
      _fill.color = const Color(0xFFFDE047);
      canvas.drawCircle(Offset(s * 1.04 - recoil * 0.3, -s * 0.78), s * 0.14, _fill);
    }
    // Đầu + mũ ba góc tím có lông vũ trắng
    _outlinedCircle(canvas, Offset(0, -s * 1.34), s * 0.34, _c(_skin, hit));
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(0, -s * 1.62), width: s * 1.06, height: s * 0.32),
      _c(const Color(0xFF581C87), hit),
    );
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 1.78), width: s * 0.56, height: s * 0.30),
        Radius.circular(s * 0.12),
      ),
      _c(const Color(0xFF581C87), hit),
    );
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(-s * 0.28, -s * 1.92), width: s * 0.42, height: s * 0.18),
      _c(Colors.white, hit),
    );
    _drawEyes(canvas, s * 0.08, -s * 1.34, s, sep: 0.12, r: 0.055);
    return s * 2.02;
  }

  double _drawWizard(
    Canvas canvas,
    double s,
    double stride,
    double swing,
    bool hit,
    double matchTime,
  ) {
    _drawLegs(canvas, s, stride * 0.85, const Color(0xFF1E3A8A), spread: 0.20, legW: 0.22, legH: 0.30, hit: hit);
    // Áo choàng xanh lam dài viền vàng
    final robe = Path()
      ..moveTo(-s * 0.42, -s * 1.12)
      ..lineTo(-s * 0.52, -s * 0.22)
      ..lineTo(s * 0.52, -s * 0.22)
      ..lineTo(s * 0.42, -s * 1.12)
      ..close();
    _outlinedPath(canvas, robe, _c(const Color(0xFF1D4ED8), hit));
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.62), width: s * 0.92, height: s * 0.14),
        Radius.circular(s * 0.04),
      ),
      _c(_gold, hit),
    );
    // Đầu + mũ trùm xanh lam
    _outlinedCircle(canvas, Offset(0, -s * 1.34), s * 0.35, _c(_skin, hit));
    final hood = Path()
      ..addArc(Rect.fromCircle(center: Offset(-s * 0.02, -s * 1.40), radius: s * 0.44), pi * 0.72, pi * 1.36)
      ..close();
    _outlinedPath(canvas, hood, _c(const Color(0xFF1E40AF), hit));
    _drawEyes(canvas, s * 0.08, -s * 1.34, s, sep: 0.12, r: 0.06);
    // Quả cầu lửa rực cháy + hào quang & 3 tàn lửa xoay quanh bàn tay
    final orbPos = Offset(s * 0.56 + swing * s * 0.26, -s * 0.92);
    final fPulse = s * (0.28 + 0.06 * sin(matchTime * 11.0) + swing * 0.16);
    _fill.color = const Color(0xFFDC2626).withAlpha(88);
    canvas.drawCircle(orbPos, fPulse * 1.55, _fill);
    _outlinedCircle(canvas, orbPos, fPulse, _c(const Color(0xFFF97316), hit), strokeColor: const Color(0xFFDC2626));
    _fill.color = const Color(0xFFFEF08A);
    canvas.drawCircle(orbPos, fPulse * 0.58, _fill);
    for (var i = 0; i < 3; i++) {
      final a = matchTime * 7.5 + i * (2 * pi / 3);
      _fill.color = i.isEven ? const Color(0xFFFDE047) : const Color(0xFFFB923C);
      canvas.drawCircle(
        Offset(orbPos.dx + cos(a) * fPulse * 1.25, orbPos.dy + sin(a) * fPulse * 1.25),
        max(1.3, s * 0.08),
        _fill,
      );
    }
    return s * 1.88;
  }

  double _drawIceWizard(
    Canvas canvas,
    double s,
    double stride,
    double swing,
    bool hit,
    double matchTime,
  ) {
    _drawLegs(canvas, s, stride * 0.85, const Color(0xFF0369A1), spread: 0.20, legW: 0.22, legH: 0.30, hit: hit);
    final robe = Path()
      ..moveTo(-s * 0.40, -s * 1.12)
      ..lineTo(-s * 0.50, -s * 0.22)
      ..lineTo(s * 0.50, -s * 0.22)
      ..lineTo(s * 0.40, -s * 1.12)
      ..close();
    _outlinedPath(canvas, robe, _c(const Color(0xFF0284C7), hit));
    // Cổ áo lông trắng băng giá
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 1.06), width: s * 0.84, height: s * 0.18),
        Radius.circular(s * 0.09),
      ),
      _c(const Color(0xFFE0F2FE), hit),
    );
    _outlinedCircle(canvas, Offset(0, -s * 1.36), s * 0.34, _c(const Color(0xFFE0F2FE), hit));
    // Tóc băng vuốt dựng sắc cạnh
    final hair = Path()
      ..moveTo(-s * 0.34, -s * 1.46)
      ..lineTo(-s * 0.42, -s * 1.92)
      ..lineTo(-s * 0.10, -s * 1.72)
      ..lineTo(s * 0.04, -s * 1.98)
      ..lineTo(s * 0.24, -s * 1.66)
      ..lineTo(s * 0.38, -s * 1.82)
      ..lineTo(s * 0.34, -s * 1.44)
      ..close();
    _outlinedPath(canvas, hair, _c(const Color(0xFF7DD3FC), hit));
    _drawEyes(canvas, s * 0.08, -s * 1.36, s, color: const Color(0xFF0369A1), sep: 0.12, r: 0.065);
    // Tinh thể băng 6 cạnh xoay lấp lánh + hào quang xanh lam
    final iPos = Offset(s * 0.56 + swing * s * 0.24, -s * 0.92);
    final iPulse = s * (0.25 + 0.05 * sin(matchTime * 10.0) + swing * 0.14);
    _fill.color = const Color(0xFF7DD3FC).withAlpha(95);
    canvas.drawCircle(iPos, iPulse * 1.55, _fill);
    _outlinedCircle(canvas, iPos, iPulse, _c(const Color(0xFF38BDF8), hit), strokeColor: Colors.white);
    _stroke
      ..color = Colors.white.withAlpha(235)
      ..strokeWidth = max(1.1, s * 0.07)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final a = matchTime * 4.5 + i * (pi / 3);
      final cr = iPulse * 1.25;
      canvas.drawLine(
        Offset(iPos.dx - cos(a) * cr, iPos.dy - sin(a) * cr),
        Offset(iPos.dx + cos(a) * cr, iPos.dy + sin(a) * cr),
        _stroke,
      );
    }
    return s * 2.00;
  }

  double _drawBomber(
    Canvas canvas,
    double s,
    double stride,
    double swing,
    bool hit,
    double matchTime,
  ) {
    _drawLegs(canvas, s, stride * 1.15, _boneDark, spread: 0.18, legW: 0.14, legH: 0.34, hit: hit);
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.68), width: s * 0.52, height: s * 0.48),
        Radius.circular(s * 0.16),
      ),
      _c(_bone, hit),
    );
    // Hộp sọ + mũ phi công da nâu
    _outlinedCircle(canvas, Offset(0, -s * 1.24), s * 0.40, _c(_bone, hit));
    final cap = Path()
      ..addArc(Rect.fromCircle(center: Offset(0, -s * 1.30), radius: s * 0.42), pi * 0.9, pi * 1.2)
      ..close();
    _outlinedPath(canvas, cap, _c(_leatherLight, hit));
    // Kính phi công
    _outlinedCircle(canvas, Offset(-s * 0.08, -s * 1.44), s * 0.13, _c(const Color(0xFF38BDF8), hit));
    _outlinedCircle(canvas, Offset(s * 0.18, -s * 1.44), s * 0.13, _c(const Color(0xFF38BDF8), hit));
    _drawEyes(canvas, s * 0.06, -s * 1.18, s, sep: 0.14, r: 0.09);
    // Quả bom đen đang giơ cao kèm tia lửa châm ngòi
    final bombOff = Offset(s * 0.46 + swing * s * 0.25, -s * 1.06 + swing * s * 0.20);
    _outlinedCircle(canvas, bombOff, s * 0.32, _c(const Color(0xFF1E293B), hit));
    final sparkR = s * (0.12 + 0.06 * sin(matchTime * 22.0).abs());
    _fill.color = const Color(0xFFF97316);
    canvas.drawCircle(bombOff.translate(s * 0.10, -s * 0.38), sparkR * 1.3, _fill);
    _fill.color = const Color(0xFFFEF08A);
    canvas.drawCircle(bombOff.translate(s * 0.10, -s * 0.38), sparkR * 0.72, _fill);
    return s * 1.78;
  }

  double _drawDartGoblin(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride * 1.35, _goblinDark, spread: 0.22, legW: 0.18, legH: 0.36, hit: hit);
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.68), width: s * 0.56, height: s * 0.52),
        Radius.circular(s * 0.18),
      ),
      _c(_goblinGreen, hit),
    );
    // Mặt nạ gỗ bộ lạc đỏ-vàng
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.04, -s * 1.24), width: s * 0.66, height: s * 0.72),
        Radius.circular(s * 0.18),
      ),
      _c(const Color(0xFFDC2626), hit),
    );
    _fill.color = _c(_gold, hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(s * 0.04, -s * 1.08), width: s * 0.52, height: s * 0.12), _fill);
    _drawEyes(canvas, s * 0.08, -s * 1.34, s, color: const Color(0xFFFEF08A), sep: 0.14, r: 0.08);
    // Chùm lông vũ đỏ-xanh trên đầu
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(-s * 0.08, -s * 1.76), width: s * 0.22, height: s * 0.44), _c(const Color(0xFFF59E0B), hit));
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(s * 0.10, -s * 1.72), width: s * 0.18, height: s * 0.36), _c(const Color(0xFF38BDF8), hit));
    // Ống thổi tiêu tre dài
    _stroke
      ..color = _c(const Color(0xFFD97706), hit)
      ..strokeWidth = max(2.2, s * 0.14)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(s * 0.16 - swing * s * 0.12, -s * 1.12),
      Offset(s * 1.20 - swing * s * 0.12, -s * 1.12),
      _stroke,
    );
    return s * 1.98;
  }

  // ===================== SWARM (4) =====================

  double _drawSkeleton(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride * 1.35, _boneDark, spread: 0.18, legW: 0.13, legH: 0.38, hit: hit);
    // Lồng ngực xương nhỏ
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.68), width: s * 0.46, height: s * 0.44),
        Radius.circular(s * 0.14),
      ),
      _c(_bone, hit),
      strokeW: 1.0,
    );
    _drawSword(canvas, Offset(s * 0.34, -s * 0.72), 0.35 + swing * 1.45, s * 0.88, s * 0.16, _steel, _wood, hit: hit);
    // Hộp sọ trắng to rõ mắt đen
    _outlinedCircle(canvas, Offset(0, -s * 1.22), s * 0.44, _c(_bone, hit), strokeW: 1.1);
    _drawEyes(canvas, s * 0.08, -s * 1.24, s, sep: 0.16, r: 0.11);
    return s * 1.72;
  }

  double _drawGoblinStab(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride * 1.3, _goblinDark, spread: 0.22, legW: 0.18, legH: 0.36, hit: hit);
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.68), width: s * 0.62, height: s * 0.50),
        Radius.circular(s * 0.18),
      ),
      _c(_leatherLight, hit),
    );
    _drawSword(canvas, Offset(s * 0.42 + swing * s * 0.26, -s * 0.74), 0.75 + swing * 1.1, s * 0.82, s * 0.16, _steel, _wood, hit: hit);
    // Tai nhọn vểnh ngang
    for (final side in const [-1.0, 1.0]) {
      final ear = Path()
        ..moveTo(side * s * 0.26, -s * 1.26)
        ..lineTo(side * s * 0.78, -s * 1.44)
        ..lineTo(side * s * 0.30, -s * 1.08)
        ..close();
      _outlinedPath(canvas, ear, _c(_goblinGreen, hit), strokeW: 1.0);
    }
    _outlinedCircle(canvas, Offset(0, -s * 1.22), s * 0.38, _c(_goblinGreen, hit), strokeW: 1.1);
    _drawEyes(canvas, s * 0.08, -s * 1.26, s, color: const Color(0xFFFEF08A), sep: 0.14, r: 0.09);
    return s * 1.66;
  }

  double _drawGoblinSpear(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride * 1.25, _goblinDark, spread: 0.22, legW: 0.18, legH: 0.36, hit: hit);
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.68), width: s * 0.58, height: s * 0.48),
        Radius.circular(s * 0.18),
      ),
      _c(_goblinGreen, hit),
    );
    for (final side in const [-1.0, 1.0]) {
      final ear = Path()
        ..moveTo(side * s * 0.26, -s * 1.26)
        ..lineTo(side * s * 0.76, -s * 1.40)
        ..lineTo(side * s * 0.28, -s * 1.08)
        ..close();
      _outlinedPath(canvas, ear, _c(_goblinGreen, hit), strokeW: 1.0);
    }
    _outlinedCircle(canvas, Offset(0, -s * 1.22), s * 0.36, _c(_goblinGreen, hit), strokeW: 1.1);
    // Băng đô đỏ buộc trán
    _fill.color = _c(const Color(0xFFDC2626), hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -s * 1.42), width: s * 0.68, height: s * 0.14), _fill);
    _drawEyes(canvas, s * 0.08, -s * 1.22, s, color: const Color(0xFFFEF08A), sep: 0.13, r: 0.085);
    // Giáo dài cầm ném
    _stroke
      ..color = _c(_woodLight, hit)
      ..strokeWidth = max(1.8, s * 0.11);
    canvas.drawLine(Offset(-s * 0.22, -s * 0.88), Offset(s * 1.05 + swing * s * 0.28, -s * 1.06), _stroke);
    return s * 1.66;
  }

  double _drawBarbarian(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride * 1.15, const Color(0xFF78350F), spread: 0.24, legW: 0.24, legH: 0.38, hit: hit);
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.74), width: s * 0.86, height: s * 0.68),
        Radius.circular(s * 0.24),
      ),
      _c(_skin, hit),
    );
    // Dây đeo chéo da nâu + thắt lưng
    _stroke
      ..color = _c(_leather, hit)
      ..strokeWidth = max(2.2, s * 0.18);
    canvas.drawLine(Offset(-s * 0.36, -s * 1.02), Offset(s * 0.36, -s * 0.48), _stroke);
    _drawSword(canvas, Offset(s * 0.48, -s * 0.76), 0.30 + swing * 1.50, s * 1.06, s * 0.22, _steel, _leather, hit: hit);
    // Đầu + tóc & ria vàng dựng
    _outlinedCircle(canvas, Offset(0, -s * 1.34), s * 0.38, _c(_skin, hit));
    final hair = Path()
      ..moveTo(-s * 0.38, -s * 1.44)
      ..lineTo(-s * 0.32, -s * 1.82)
      ..lineTo(-s * 0.04, -s * 1.68)
      ..lineTo(s * 0.14, -s * 1.88)
      ..lineTo(s * 0.36, -s * 1.52)
      ..close();
    _outlinedPath(canvas, hair, _c(_gold, hit));
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.10, -s * 1.22), width: s * 0.50, height: s * 0.16),
        Radius.circular(s * 0.07),
      ),
      _c(const Color(0xFFEAB308), hit),
      strokeW: 0.9,
    );
    _drawEyes(canvas, s * 0.08, -s * 1.38, s, sep: 0.13, r: 0.06);
    return s * 1.92;
  }

  // ===================== FLYING (5) =====================

  double _drawBat(
    Canvas canvas,
    double s,
    bool hit,
    double matchTime,
    int uid,
  ) {
    final flap = sin(matchTime * 19.0 + uid) * s * 0.48;
    // Cánh dơi tím đậm vỗ nhanh
    for (final side in const [-1.0, 1.0]) {
      final wing = Path()
        ..moveTo(0, -s * 0.52)
        ..lineTo(side * s * 1.24, -s * 0.88 + flap)
        ..lineTo(side * s * 0.92, -s * 0.24 + flap * 0.65)
        ..lineTo(side * s * 0.48, -s * 0.36)
        ..close();
      _outlinedPath(canvas, wing, _c(const Color(0xFF581C87), hit), strokeW: 1.0);
    }
    _outlinedCircle(canvas, Offset(0, -s * 0.56), s * 0.44, _c(const Color(0xFF7E22CE), hit));
    // Tai nhọn
    for (final side in const [-1.0, 1.0]) {
      final ear = Path()
        ..moveTo(side * s * 0.16, -s * 0.92)
        ..lineTo(side * s * 0.38, -s * 1.28)
        ..lineTo(side * s * 0.38, -s * 0.78)
        ..close();
      _outlinedPath(canvas, ear, _c(const Color(0xFF6B21A8), hit), strokeW: 1.0);
    }
    _drawEyes(canvas, s * 0.06, -s * 0.60, s, color: const Color(0xFFFDE047), sep: 0.16, r: 0.10);
    return s * 1.32;
  }

  double _drawMinion(
    Canvas canvas,
    double s,
    double swing,
    bool hit,
    double matchTime,
    int uid,
  ) {
    final flap = sin(matchTime * 14.5 + uid) * s * 0.36;
    for (final side in const [-1.0, 1.0]) {
      final wing = Path()
        ..moveTo(side * s * 0.20, -s * 0.72)
        ..lineTo(side * s * 1.18, -s * 1.10 + flap)
        ..lineTo(side * s * 0.86, -s * 0.46 + flap * 0.55)
        ..close();
      _outlinedPath(canvas, wing, _c(const Color(0xFF312E81), hit), strokeW: 1.0);
    }
    // Thân quỷ xanh tím nhỏ
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.54), width: s * 0.64, height: s * 0.54),
        Radius.circular(s * 0.22),
      ),
      _c(const Color(0xFF4F46E5), hit),
    );
    _outlinedCircle(canvas, Offset(0, -s * 0.98), s * 0.40, _c(const Color(0xFF6366F1), hit));
    // Sừng nhỏ
    for (final side in const [-1.0, 1.0]) {
      final horn = Path()
        ..moveTo(side * s * 0.18, -s * 1.30)
        ..lineTo(side * s * 0.42, -s * 1.56)
        ..lineTo(side * s * 0.34, -s * 1.18)
        ..close();
      _outlinedPath(canvas, horn, _c(const Color(0xFF312E81), hit), strokeW: 0.9);
    }
    _drawEyes(canvas, s * 0.08, -s * 1.00, s, color: const Color(0xFFFDE047), sep: 0.15, r: 0.095);
    if (swing > 0.05) {
      _fill.color = const Color(0xFFE879F9);
      canvas.drawCircle(Offset(s * 0.52, -s * 0.70), s * 0.20, _fill);
    }
    return s * 1.58;
  }

  double _drawBabyDragon(
    Canvas canvas,
    double s,
    double swing,
    bool hit,
    double matchTime,
    int uid,
  ) {
    final flap = sin(matchTime * 11.0 + uid) * s * 0.38;
    // Cánh rồng lớn màu xanh-vàng
    for (final side in const [-1.0, 1.0]) {
      final wing = Path()
        ..moveTo(side * s * 0.24, -s * 0.84)
        ..quadraticBezierTo(side * s * 1.24, -s * 1.48 + flap, side * s * 1.22, -s * 0.62 + flap * 0.7)
        ..lineTo(side * s * 0.62, -s * 0.52)
        ..close();
      _outlinedPath(canvas, wing, _c(const Color(0xFF10B981), hit));
    }
    // Đuôi rồng
    final tail = Path()
      ..moveTo(-s * 0.36, -s * 0.48)
      ..quadraticBezierTo(-s * 0.98, -s * 0.24, -s * 0.78, -s * 0.64)
      ..close();
    _outlinedPath(canvas, tail, _c(const Color(0xFF059669), hit));
    // Thân mũm mĩm xanh ngọc + bụng kem
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(0, -s * 0.64), width: s * 1.02, height: s * 0.86),
      _c(const Color(0xFF059669), hit),
    );
    _fill.color = _c(const Color(0xFFFEF3C7), hit);
    canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.14, -s * 0.56), width: s * 0.54, height: s * 0.56), _fill);
    // Đầu tròn to + sừng vàng nhỏ + mắt hổ phách
    _outlinedCircle(canvas, Offset(s * 0.06, -s * 1.22), s * 0.46, _c(const Color(0xFF10B981), hit));
    for (final side in const [-1.0, 1.0]) {
      final horn = Path()
        ..moveTo(s * 0.04 + side * s * 0.20, -s * 1.56)
        ..lineTo(s * 0.04 + side * s * 0.42, -s * 1.88)
        ..lineTo(s * 0.04 + side * s * 0.36, -s * 1.48)
        ..close();
      _outlinedPath(canvas, horn, _c(const Color(0xFFFDE68A), hit));
    }
    _drawEyes(canvas, s * 0.14, -s * 1.26, s, color: const Color(0xFFFEF08A), sep: 0.16, r: 0.11);
    _drawEyes(canvas, s * 0.17, -s * 1.26, s, color: _ink, sep: 0.16, r: 0.055);
    // Luồng lửa 3 lớp hình nón khi Baby Dragon khạc lửa
    if (swing > 0.05) {
      final m = Offset(s * 0.58, -s * 1.06);
      final reach = s * (0.62 + swing * 0.55);
      final coneOuter = Path()
        ..moveTo(m.dx, m.dy)
        ..lineTo(m.dx + reach, m.dy - s * 0.34)
        ..lineTo(m.dx + reach * 1.08, m.dy)
        ..lineTo(m.dx + reach, m.dy + s * 0.34)
        ..close();
      _fill.color = const Color(0xFFDC2626).withAlpha(200);
      canvas.drawPath(coneOuter, _fill);
      _fill.color = const Color(0xFFF97316);
      canvas.drawCircle(Offset(m.dx + reach * 0.42, m.dy), s * (0.30 + swing * 0.14), _fill);
      _fill.color = const Color(0xFFFEF08A);
      canvas.drawCircle(Offset(m.dx + reach * 0.28, m.dy), s * (0.18 + swing * 0.08), _fill);
      _fill.color = Colors.white.withAlpha(220);
      canvas.drawCircle(m, s * 0.10, _fill);
    }
    return s * 1.86;
  }

  double _drawMegaMinion(
    Canvas canvas,
    double s,
    double swing,
    bool hit,
    double matchTime,
    int uid,
  ) {
    final flap = sin(matchTime * 10.5 + uid) * s * 0.28;
    for (final side in const [-1.0, 1.0]) {
      final wing = Path()
        ..moveTo(side * s * 0.28, -s * 0.88)
        ..lineTo(side * s * 1.26, -s * 1.32 + flap)
        ..lineTo(side * s * 0.96, -s * 0.56 + flap * 0.6)
        ..close();
      _outlinedPath(canvas, wing, _c(const Color(0xFF1E293B), hit));
    }
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.72), width: s * 0.96, height: s * 0.78),
        Radius.circular(s * 0.26),
      ),
      _c(const Color(0xFF334155), hit),
    );
    _outlinedCircle(canvas, Offset(0, -s * 1.30), s * 0.42, _c(const Color(0xFF475569), hit));
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.08, -s * 1.28), width: s * 0.56, height: s * 0.16),
        Radius.circular(s * 0.06),
      ),
      _c(const Color(0xFFF97316), hit),
      strokeW: 0.9,
    );
    _outlinedCircle(canvas, Offset(s * 0.58 + swing * s * 0.30, -s * 0.72), s * 0.28, _c(const Color(0xFF94A3B8), hit));
    return s * 1.76;
  }

  double _drawBalloon(
    Canvas canvas,
    double s,
    bool hit,
    double matchTime,
    int uid,
  ) {
    final sway = sin(matchTime * 2.5 + uid) * s * 0.04;
    // Dây thừng nối khinh khí cầu xuống giỏ
    _stroke
      ..color = _c(_wood, hit)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(-s * 0.34, -s * 0.88), Offset(-s * 0.24, -s * 0.34), _stroke);
    canvas.drawLine(Offset(s * 0.34, -s * 0.88), Offset(s * 0.24, -s * 0.34), _stroke);
    // Giỏ gỗ + đầu bộ xương phi công cầm bom
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 0.24), width: s * 0.62, height: s * 0.38),
        Radius.circular(s * 0.08),
      ),
      _c(const Color(0xFF92400E), hit),
    );
    _outlinedCircle(canvas, Offset(0, -s * 0.52), s * 0.20, _c(_bone, hit), strokeW: 1.0);
    // Khinh khí cầu sọc đỏ-kem khổng lồ
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(sway, -s * 1.38), width: s * 1.62, height: s * 1.48),
      _c(const Color(0xFFDC2626), hit),
      strokeW: 1.6,
    );
    // Sọc kem chính giữa & mảng sáng 2.5D
    _fill.color = _c(const Color(0xFFFEF3C7), hit);
    canvas.drawOval(Rect.fromCenter(center: Offset(sway, -s * 1.38), width: s * 0.78, height: s * 1.44), _fill);
    _fill.color = _c(const Color(0xFFEF4444), hit);
    canvas.drawOval(Rect.fromCenter(center: Offset(sway, -s * 1.38), width: s * 0.26, height: s * 1.42), _fill);
    _fill.color = Colors.white.withAlpha(88);
    canvas.drawOval(Rect.fromCenter(center: Offset(sway - s * 0.28, -s * 1.66), width: s * 0.34, height: s * 0.22), _fill);
    return s * 2.18;
  }

  // ===================== 12 BUILDINGS / DEFENSIVE TOWERS =====================

  double _drawCannonBld(Canvas canvas, double s, double swing, bool hit) {
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(0, -s * 0.26), width: s * 1.44, height: s * 0.72), _c(_wood, hit));
    final recoil = swing * s * 0.20;
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.20 - recoil, -s * 0.68), width: s * 1.18, height: s * 0.56), Radius.circular(s * 0.22)), _c(_steelDark, hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.72 - recoil, -s * 0.68), width: s * 0.20, height: s * 0.60), Radius.circular(s * 0.08)), _c(_gold, hit));
    _outlinedCircle(canvas, Offset(-s * 0.26, -s * 0.44), s * 0.28, _c(_woodLight, hit));
    _outlinedCircle(canvas, Offset(s * 0.22, -s * 0.44), s * 0.28, _c(_woodLight, hit));
    return s * 1.06;
  }

  double _drawTeslaBld(Canvas canvas, double s, bool isHidden, bool hit, double matchTime) {
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(0, -s * 0.16), width: s * 1.38, height: s * 0.68), _c(_steelDark, hit));
    if (isHidden) {
      // Nắp thép đóng kín dưới đất khi không có địch trong tầm
      _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.22), width: s * 0.96, height: s * 0.40), Radius.circular(s * 0.10)), _c(_steel, hit));
      return s * 0.62;
    }
    // Vòng năng lượng xanh dưới chân bệ khi Tesla trồi lên
    _stroke
      ..color = const Color(0xFF38BDF8).withAlpha(140)
      ..strokeWidth = max(1.4, s * 0.08);
    canvas.drawOval(Rect.fromCenter(center: Offset(0, -s * 0.16), width: s * 1.62, height: s * 0.84), _stroke);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.80), width: s * 0.58, height: s * 1.06), Radius.circular(s * 0.14)), _c(_steel, hit));
    // Các vòng cuộn đồng/thép quấn quanh thân trụ
    _stroke
      ..color = const Color(0xFFFDE68A).withAlpha(200)
      ..strokeWidth = max(1.2, s * 0.08);
    for (var i = 0; i < 3; i++) {
      final cyCoil = -s * (0.48 + i * 0.26);
      canvas.drawLine(Offset(-s * 0.30, cyCoil), Offset(s * 0.30, cyCoil), _stroke);
    }
    final glow = Color.lerp(const Color(0xFF38BDF8), Colors.white, 0.35 + 0.35 * sin(matchTime * 12.0))!;
    _fill.color = const Color(0xFF38BDF8).withAlpha(88);
    canvas.drawCircle(Offset(0, -s * 1.38), s * 0.54, _fill);
    _outlinedCircle(canvas, Offset(0, -s * 1.38), s * 0.34, _c(glow, hit), strokeColor: const Color(0xFF0284C7));
    // Tia sét nhỏ tí tách quanh quả cầu đỉnh
    _stroke
      ..color = const Color(0xFFFEF9C3).withAlpha(220)
      ..strokeWidth = max(1.1, s * 0.06)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final a = matchTime * 9.0 + i * (2 * pi / 3);
      final sx0 = cos(a) * s * 0.30;
      final sy0 = -s * 1.38 + sin(a) * s * 0.30;
      final sx1 = cos(a + 0.25) * s * 0.54;
      final sy1 = -s * 1.38 + sin(a + 0.25) * s * 0.54;
      canvas.drawLine(Offset(sx0, sy0), Offset(sx1, sy1), _stroke);
    }
    return s * 1.76;
  }

  double _drawInfernoTowerBld(Canvas canvas, double s, bool hit, double matchTime) {
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.72), width: s * 0.96, height: s * 1.24), Radius.circular(s * 0.20)), _c(const Color(0xFF451A03), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.34), width: s * 1.22, height: s * 0.42), Radius.circular(s * 0.12)), _c(const Color(0xFF9A3412), hit));
    final eyeR = s * (0.30 + 0.05 * sin(matchTime * 10.0));
    // Vòng lửa xoay quanh mắt đỉnh Inferno Tower
    _stroke
      ..color = const Color(0xFFFDE047).withAlpha(200)
      ..strokeWidth = max(1.6, s * 0.10)
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(0, -s * 1.44), radius: eyeR * 1.65),
      matchTime * 5.2,
      pi * 1.15,
      false,
      _stroke,
    );
    _outlinedCircle(canvas, Offset(0, -s * 1.44), eyeR * 1.25, _c(const Color(0xFFEA580C), hit));
    _fill.color = const Color(0xFFFEF08A);
    canvas.drawCircle(Offset(0, -s * 1.44), eyeR * 0.65, _fill);
    return s * 1.88;
  }

  double _drawBombTowerBld(Canvas canvas, double s, double swing, bool hit, double matchTime) {
    // Thân đá xây tầng + dây đai sắt + ụ đầu lâu + bom ngòi cháy
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.54), width: s * 1.26, height: s * 1.00), Radius.circular(s * 0.22)), _c(const Color(0xFF475569), hit));
    _fill.color = _c(const Color(0xFF334155), hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -s * 0.56), width: s * 1.18, height: s * 0.12), _fill);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.98), width: s * 1.38, height: s * 0.28), Radius.circular(s * 0.08)), _c(_steel, hit));
    // Lỗ châu mai 3 răng trên ban công
    for (var i = -1; i <= 1; i++) {
      _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(i * s * 0.44, -s * 1.14), width: s * 0.24, height: s * 0.18), Radius.circular(s * 0.04)), _c(_steelDark, hit));
    }
    _outlinedCircle(canvas, Offset(-s * 0.08, -s * 1.34), s * 0.30, _c(_bone, hit), strokeW: 1.0);
    _drawEyes(canvas, -s * 0.02, -s * 1.36, s, sep: 0.11, r: 0.055);
    final bombOff = Offset(s * 0.42, -s * 1.32 - swing * s * 0.20);
    _outlinedCircle(canvas, bombOff, s * 0.26, _c(const Color(0xFF0F172A), hit));
    _fill.color = Colors.white.withAlpha(110);
    canvas.drawCircle(bombOff.translate(-s * 0.08, -s * 0.08), s * 0.07, _fill);
    _stroke..color = _c(_woodLight, hit)..strokeWidth = 1.6;
    canvas.drawLine(bombOff.translate(0, -s * 0.24), bombOff.translate(s * 0.10, -s * 0.36), _stroke);
    _fill.color = sin(matchTime * 18.0) > 0 ? const Color(0xFFFDE047) : const Color(0xFFF97316);
    canvas.drawCircle(bombOff.translate(s * 0.12, -s * 0.38), s * 0.11, _fill);
    return s * 1.72;
  }

  double _drawMortarBld(Canvas canvas, double s, double swing, bool hit) {
    // Bệ gỗ nẹp đinh + nòng pháo cối tròn dày viền đồng
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(0, -s * 0.22), width: s * 1.56, height: s * 0.76), _c(_wood, hit));
    _fill.color = _c(_woodLight, hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -s * 0.22), width: s * 1.15, height: s * 0.14), _fill);
    _outlinedCircle(canvas, Offset(-s * 0.48, -s * 0.22), s * 0.12, _c(_steel, hit), strokeW: 1.0);
    _outlinedCircle(canvas, Offset(s * 0.48, -s * 0.22), s * 0.12, _c(_steel, hit), strokeW: 1.0);
    final barrelY = -s * 0.72 - swing * s * 0.14;
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.06, barrelY), width: s * 0.96, height: s * 0.90), Radius.circular(s * 0.28)), _c(const Color(0xFF1E293B), hit));
    // Đai đồng quanh nòng cối
    _stroke..color = _c(_gold, hit)..strokeWidth = max(2.0, s * 0.11);
    canvas.drawLine(Offset(-s * 0.40, barrelY + s * 0.12), Offset(s * 0.52, barrelY + s * 0.12), _stroke);
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(s * 0.06, barrelY - s * 0.40), width: s * 0.88, height: s * 0.36), _c(_steelDark, hit));
    _fill.color = const Color(0xFF020617);
    canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.06, barrelY - s * 0.40), width: s * 0.62, height: s * 0.22), _fill);
    return s * 1.44;
  }

  double _drawXbowBld(Canvas canvas, double s, double swing, bool hit) {
    // Đế gỗ bọc sắt + bánh răng + cánh cung tím kéo dây + tên vàng
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.34), width: s * 1.38, height: s * 0.58), Radius.circular(s * 0.16)), _c(_wood, hit));
    _outlinedCircle(canvas, Offset(-s * 0.46, -s * 0.34), s * 0.18, _c(_steelDark, hit), strokeW: 1.0);
    _outlinedCircle(canvas, Offset(s * 0.46, -s * 0.34), s * 0.18, _c(_steelDark, hit), strokeW: 1.0);
    _stroke..color = _c(const Color(0xFF7E22CE), hit)..strokeWidth = max(2.8, s * 0.20)..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCenter(center: Offset(s * 0.18, -s * 0.88), width: s * 0.72, height: s * 1.30), -pi * 0.46, pi * 0.92, false, _stroke);
    // Dây cung trắng kéo căng
    _stroke..color = const Color(0xFFE2E8F0)..strokeWidth = 1.4;
    canvas.drawLine(Offset(s * 0.26, -s * 1.50), Offset(-s * 0.24 - swing * s * 0.12, -s * 0.88), _stroke);
    canvas.drawLine(Offset(s * 0.26, -s * 0.26), Offset(-s * 0.24 - swing * s * 0.12, -s * 0.88), _stroke);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.14 - swing * s * 0.12, -s * 0.88), width: s * 1.24, height: s * 0.26), Radius.circular(s * 0.10)), _c(_gold, hit));
    // Mũi tên thép
    final tip = Path()..moveTo(s * 0.94 - swing * s * 0.12, -s * 0.88)..lineTo(s * 0.68 - swing * s * 0.12, -s * 1.04)..lineTo(s * 0.68 - swing * s * 0.12, -s * 0.72)..close();
    _outlinedPath(canvas, tip, _c(_steel, hit), strokeW: 1.0);
    return s * 1.60;
  }

  double _drawTombstoneBld(Canvas canvas, double s, bool hit) {
    // Đáy đất xám + rêu xanh + bia đá nứt + chữ thập + bàn tay xương
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(0, -s * 0.14), width: s * 1.42, height: s * 0.64), _c(const Color(0xFF334155), hit));
    final stone = Path()..moveTo(-s * 0.52, -s * 0.18)..lineTo(-s * 0.52, -s * 0.96)..quadraticBezierTo(0, -s * 1.54, s * 0.52, -s * 0.96)..lineTo(s * 0.52, -s * 0.18)..close();
    _outlinedPath(canvas, stone, _c(const Color(0xFF94A3B8), hit));
    // Rêu xanh góc bia
    _fill.color = _c(const Color(0xFF4D7C0F), hit);
    canvas.drawCircle(Offset(-s * 0.36, -s * 0.34), s * 0.16, _fill);
    canvas.drawCircle(Offset(s * 0.34, -s * 0.26), s * 0.14, _fill);
    // Vết nứt đá
    _stroke..color = _c(const Color(0xFF334155), hit)..strokeWidth = 1.4;
    canvas.drawLine(Offset(s * 0.22, -s * 1.20), Offset(s * 0.08, -s * 0.98), _stroke);
    canvas.drawLine(Offset(s * 0.08, -s * 0.98), Offset(s * 0.26, -s * 0.84), _stroke);
    _fill.color = _c(_ink, hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -s * 0.68), width: s * 0.16, height: s * 0.50), _fill);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -s * 0.78), width: s * 0.44, height: s * 0.14), _fill);
    // Bàn tay xương nhỏ trồi bên cạnh
    _outlinedCircle(canvas, Offset(s * 0.56, -s * 0.24), s * 0.12, _c(_bone, hit), strokeW: 1.0);
    return s * 1.48;
  }

  double _drawGoblinHutBld(Canvas canvas, double s, bool hit) {
    // Nhà tre lá cọ + mái rơm xanh lá + cọc tre xiên & lá cờ vàng nhỏ
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.50), width: s * 1.28, height: s * 0.86), Radius.circular(s * 0.18)), _c(const Color(0xFFD9B875), hit));
    _stroke..color = _c(const Color(0xFF92662C), hit)..strokeWidth = 1.5;
    for (var i = -2; i <= 2; i++) {
      canvas.drawLine(Offset(i * s * 0.24, -s * 0.90), Offset(i * s * 0.24, -s * 0.10), _stroke);
    }
    final roof = Path()..moveTo(-s * 0.88, -s * 0.80)..quadraticBezierTo(0, -s * 1.62, s * 0.88, -s * 0.80)..close();
    _outlinedPath(canvas, roof, _c(const Color(0xFF15803D), hit));
    final tuft = Path()..moveTo(-s * 0.62, -s * 0.82)..lineTo(0, -s * 1.38)..lineTo(s * 0.62, -s * 0.82)..close();
    _fill.color = _c(const Color(0xFF22C55E), hit);
    canvas.drawPath(tuft, _fill);
    // Giáo tre cắm chéo cạnh mái
    _stroke..color = _c(_wood, hit)..strokeWidth = 2.0;
    canvas.drawLine(Offset(s * 0.52, -s * 0.18), Offset(s * 0.78, -s * 1.36), _stroke);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.28), width: s * 0.44, height: s * 0.42), Radius.circular(s * 0.18)), _c(_ink, hit));
    return s * 1.58;
  }

  double _drawBarbarianHutBld(Canvas canvas, double s, bool hit) {
    // Pháo đài gỗ dày + mái ngói đỏ cam + 2 sừng Viking khổng lồ
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.58), width: s * 1.52, height: s * 1.04), Radius.circular(s * 0.18)), _c(const Color(0xFF6B3A1E), hit));
    final roof = Path()..moveTo(-s * 0.94, -s * 0.94)..lineTo(-s * 0.34, -s * 1.58)..lineTo(s * 0.34, -s * 1.58)..lineTo(s * 0.94, -s * 0.94)..close();
    _outlinedPath(canvas, roof, _c(const Color(0xFFB45309), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 1.24), width: s * 1.40, height: s * 0.14), Radius.circular(s * 0.05)), _c(const Color(0xFFF59E0B), hit), strokeW: 1.0);
    // 2 sừng Viking 2 bên cửa
    final lHorn = Path()..moveTo(-s * 0.46, -s * 0.68)..quadraticBezierTo(-s * 0.88, -s * 0.86, -s * 0.74, -s * 1.26)..quadraticBezierTo(-s * 0.56, -s * 0.96, -s * 0.36, -s * 0.84)..close();
    final rHorn = Path()..moveTo(s * 0.46, -s * 0.68)..quadraticBezierTo(s * 0.88, -s * 0.86, s * 0.74, -s * 1.26)..quadraticBezierTo(s * 0.56, -s * 0.96, s * 0.36, -s * 0.84)..close();
    _outlinedPath(canvas, lHorn, _c(_bone, hit), strokeW: 1.0);
    _outlinedPath(canvas, rHorn, _c(_bone, hit), strokeW: 1.0);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.32), width: s * 0.54, height: s * 0.52), Radius.circular(s * 0.14)), _c(_ink, hit));
    return s * 1.66;
  }

  double _drawFurnaceBld(Canvas canvas, double s, bool hit, double matchTime) {
    // Lò nung gạch gang + ống khói + lưới sắt trước cửa lửa
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(0, -s * 0.64), width: s * 1.44, height: s * 1.20), _c(const Color(0xFF44403C), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 1.28), width: s * 0.54, height: s * 0.48), Radius.circular(s * 0.10)), _c(const Color(0xFF1C1917), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 1.48), width: s * 0.66, height: s * 0.16), Radius.circular(s * 0.05)), _c(_steelDark, hit), strokeW: 1.0);
    final smokeY = -s * 1.62 - ((matchTime * 0.9) % 0.45) * s;
    _fill.color = const Color(0xFF78716C).withAlpha(130);
    canvas.drawCircle(Offset(sin(matchTime * 4.0) * s * 0.12, smokeY), s * 0.22, _fill);
    final fl = s * (0.36 + 0.06 * sin(matchTime * 11.0));
    _outlinedCircle(canvas, Offset(0, -s * 0.46), fl, _c(const Color(0xFFF97316), hit));
    _fill.color = const Color(0xFFFEF08A);
    canvas.drawCircle(Offset(0, -s * 0.42), fl * 0.54, _fill);
    // Song sắt lò nung
    _stroke..color = _c(const Color(0xFF1C1917), hit)..strokeWidth = 1.6;
    canvas.drawLine(Offset(-s * 0.14, -s * 0.78), Offset(-s * 0.14, -s * 0.14), _stroke);
    canvas.drawLine(Offset(s * 0.14, -s * 0.78), Offset(s * 0.14, -s * 0.14), _stroke);
    return s * 1.66;
  }

  double _drawElixirCollectorBld(Canvas canvas, double s, bool hit, double matchTime) {
    final fillH = s * (0.46 + 0.28 * (0.5 + 0.5 * sin(matchTime * 3.0)));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.28), width: s * 1.38, height: s * 0.52), Radius.circular(s * 0.14)), _c(_wood, hit));
    // Ống dẫn đồng 2 bên
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-s * 0.52, -s * 0.86), width: s * 0.18, height: s * 0.82), Radius.circular(s * 0.06)), _c(_goldDark, hit), strokeW: 1.0);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.52, -s * 0.86), width: s * 0.18, height: s * 0.82), Radius.circular(s * 0.06)), _c(_goldDark, hit), strokeW: 1.0);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.90), width: s * 0.80, height: s * 1.04), Radius.circular(s * 0.28)), _c(const Color(0xFFE0F2FE), hit));
    _fill.color = _c(const Color(0xFFD946EF), hit);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-s * 0.32, -s * 0.46 - fillH, s * 0.64, fillH), Radius.circular(s * 0.16)), _fill);
    // Bọt Elixir sủi lên
    _fill.color = const Color(0xFFF5D0FE).withAlpha(220);
    final b1 = (matchTime * 1.5) % 1.0;
    canvas.drawCircle(Offset(-s * 0.10, -s * 0.48 - b1 * fillH * 0.85), s * 0.08, _fill);
    canvas.drawCircle(Offset(s * 0.14, -s * 0.48 - ((b1 + 0.45) % 1.0) * fillH * 0.85), s * 0.06, _fill);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 1.46), width: s * 0.94, height: s * 0.26), Radius.circular(s * 0.08)), _c(_gold, hit));
    return s * 1.66;
  }

  double _drawGoblinCageBld(Canvas canvas, double s, bool hit) {
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.64), width: s * 1.30, height: s * 1.08), Radius.circular(s * 0.18)), _c(const Color(0xFF14532D), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 1.16), width: s * 1.38, height: s * 0.18), Radius.circular(s * 0.06)), _c(_wood, hit), strokeW: 1.0);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.14), width: s * 1.38, height: s * 0.18), Radius.circular(s * 0.06)), _c(_wood, hit), strokeW: 1.0);
    _stroke..color = _c(_steel, hit)..strokeWidth = max(2.2, s * 0.12);
    for (var i = -2; i <= 2; i++) {
      canvas.drawLine(Offset(i * s * 0.24, -s * 1.10), Offset(i * s * 0.24, -s * 0.20), _stroke);
    }
    // Ổ khóa vàng giữa lồng
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.14, -s * 0.42), width: s * 0.26, height: s * 0.22), Radius.circular(s * 0.06)), _c(_gold, hit), strokeW: 1.0);
    _drawEyes(canvas, -s * 0.06, -s * 0.72, s, color: const Color(0xFFFEF08A), sep: 0.20, r: 0.095);
    return s * 1.30;
  }

  // ===================== 18 NEW TROOPS =====================

  double _drawGiantSkeleton(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride * 0.9, _boneDark, spread: 0.26, legW: 0.26, legH: 0.42, hit: hit);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.80), width: s * 1.06, height: s * 0.86), Radius.circular(s * 0.28)), _c(const Color(0xFF44403C), hit));
    // Khung xương sườn trắng nổi trên áo đen
    _stroke..color = _c(_bone, hit)..strokeWidth = max(2.0, s * 0.10)..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final ry = -s * (0.98 - i * 0.18);
      canvas.drawLine(Offset(-s * 0.30, ry), Offset(s * 0.30, ry), _stroke);
    }
    // Mũ cướp biển/cơ trưởng đen trên đầu lâu
    _outlinedCircle(canvas, Offset(0, -s * 1.48), s * 0.45, _c(_bone, hit));
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(0, -s * 1.84), width: s * 0.96, height: s * 0.30), _c(const Color(0xFF0F172A), hit));
    _outlinedCircle(canvas, Offset(s * 0.06, -s * 1.84), s * 0.09, _c(_gold, hit), strokeW: 0.8);
    _drawEyes(canvas, s * 0.08, -s * 1.46, s, sep: 0.16, r: 0.11);
    // Quả bom khổng lồ có ngòi cháy tí tách
    final bombOff = Offset(s * 0.62, -s * 0.92 + swing * s * 0.20);
    _outlinedCircle(canvas, bombOff, s * 0.36, _c(const Color(0xFF0F172A), hit));
    _fill.color = Colors.white.withAlpha(110);
    canvas.drawCircle(bombOff.translate(-s * 0.10, -s * 0.10), s * 0.10, _fill);
    _stroke..color = _c(_woodLight, hit)..strokeWidth = 1.6;
    canvas.drawLine(bombOff.translate(0, -s * 0.34), bombOff.translate(s * 0.14, -s * 0.48), _stroke);
    _fill.color = const Color(0xFFFDE047);
    canvas.drawCircle(bombOff.translate(s * 0.16, -s * 0.50), s * 0.11, _fill);
    return s * 2.08;
  }

  double _drawElectroGiant(Canvas canvas, double s, double stride, double swing, bool hit, double matchTime) {
    final zap = Color.lerp(const Color(0xFF38BDF8), const Color(0xFFFDE047), 0.5 + 0.5 * sin(matchTime * 12.0))!;
    // Balô 2 cuộn Tesla sau vai phát điện xanh
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-s * 0.48, -s * 1.38), width: s * 0.26, height: s * 0.72), Radius.circular(s * 0.08)), _c(_steelDark, hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.48, -s * 1.38), width: s * 0.26, height: s * 0.72), Radius.circular(s * 0.08)), _c(_steelDark, hit));
    _fill.color = zap;
    canvas.drawCircle(Offset(-s * 0.48, -s * 1.78), s * 0.16, _fill);
    canvas.drawCircle(Offset(s * 0.48, -s * 1.78), s * 0.16, _fill);
    _stroke..color = zap.withAlpha(205)..strokeWidth = 1.8;
    canvas.drawLine(Offset(-s * 0.48, -s * 1.78), Offset(0, -s * 1.92), _stroke);
    canvas.drawLine(Offset(s * 0.48, -s * 1.78), Offset(0, -s * 1.92), _stroke);

    _drawLegs(canvas, s, stride * 0.85, const Color(0xFF0369A1), spread: 0.28, legW: 0.32, legH: 0.42, hit: hit);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.86), width: s * 1.26, height: s * 0.96), Radius.circular(s * 0.32)), _c(const Color(0xFF0284C7), hit));
    // Nắm đấm đồng tích điện
    _outlinedCircle(canvas, Offset(s * 0.68 + swing * s * 0.28, -s * 0.80), s * 0.30, _c(_gold, hit));
    _outlinedCircle(canvas, Offset(0, -s * 1.52), s * 0.42, _c(_skin, hit));
    // Kính bảo hộ phát sáng xanh vàng
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.08, -s * 1.54), width: s * 0.62, height: s * 0.22), Radius.circular(s * 0.09)), _c(zap, hit));
    _fill.color = Colors.white.withAlpha(185);
    canvas.drawCircle(Offset(-s * 0.04, -s * 1.56), s * 0.06, _fill);
    canvas.drawCircle(Offset(s * 0.20, -s * 1.56), s * 0.06, _fill);
    return s * 2.08;
  }

  double _drawGolem(Canvas canvas, double s, double stride, double swing, bool hit, double matchTime) {
    // Tách biệt hoàn toàn với Mini Golem: khối đá góc cạnh lớn, khe nứt tím phát sáng, cụm tinh thể 2 vai
    final glow = Color.lerp(const Color(0xFFA855F7), const Color(0xFFF0ABFC), 0.5 + 0.5 * sin(matchTime * 5.0))!;
    _drawLegs(canvas, s, stride * 0.72, const Color(0xFF334155), spread: 0.32, legW: 0.38, legH: 0.44, hit: hit);
    final body = Path()
      ..moveTo(-s * 0.76, -s * 0.44)
      ..lineTo(-s * 0.84, -s * 1.18)
      ..lineTo(-s * 0.36, -s * 1.56)
      ..lineTo(s * 0.36, -s * 1.56)
      ..lineTo(s * 0.84, -s * 1.18)
      ..lineTo(s * 0.76, -s * 0.44)
      ..close();
    _outlinedPath(canvas, body, _c(const Color(0xFF475569), hit));
    // Khe nứt năng lượng tím trên ngực
    _stroke..color = glow..strokeWidth = 2.0..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-s * 0.24, -s * 0.62), Offset(0, -s * 0.96), _stroke);
    canvas.drawLine(Offset(0, -s * 0.96), Offset(s * 0.28, -s * 0.72), _stroke);
    // Cụm pha lê tím nhọn mọc trên 2 vai
    final lCry = Path()..moveTo(-s * 0.76, -s * 1.18)..lineTo(-s * 0.96, -s * 1.72)..lineTo(-s * 0.50, -s * 1.44)..close();
    final rCry = Path()..moveTo(s * 0.76, -s * 1.18)..lineTo(s * 0.98, -s * 1.74)..lineTo(s * 0.50, -s * 1.44)..close();
    _outlinedPath(canvas, lCry, _c(glow, hit), strokeW: 1.0);
    _outlinedPath(canvas, rCry, _c(glow, hit), strokeW: 1.0);
    // Tay đá nặng
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.84 + swing * s * 0.24, -s * 0.72), width: s * 0.46, height: s * 0.64), Radius.circular(s * 0.14)), _c(const Color(0xFF64748B), hit));
    // Đầu đá & đôi mắt tím sáng
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 1.48), width: s * 0.76, height: s * 0.52), Radius.circular(s * 0.16)), _c(const Color(0xFF64748B), hit));
    _drawEyes(canvas, s * 0.06, -s * 1.46, s, color: glow, sep: 0.18, r: 0.085);
    return s * 2.02;
  }

  double _drawRamRider(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride * 1.25, const Color(0xFF451A03), spread: 0.36, legW: 0.18, legH: 0.38, hit: hit);
    // Thân dê phủ lông nâu sáng + cặp sừng cong đặc trưng
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(0, -s * 0.58), width: s * 1.50, height: s * 0.76), _c(const Color(0xFF78350F), hit));
    _outlinedCircle(canvas, Offset(s * 0.64, -s * 0.68), s * 0.28, _c(const Color(0xFFFDE68A), hit));
    _stroke..color = _c(const Color(0xFFB45309), hit)..strokeWidth = max(2.2, s * 0.14)..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCenter(center: Offset(s * 0.54, -s * 0.90), width: s * 0.44, height: s * 0.34), -pi * 0.95, pi * 1.15, false, _stroke);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-s * 0.06, -s * 1.10), width: s * 0.66, height: s * 0.58), Radius.circular(s * 0.20)), _c(const Color(0xFF0284C7), hit));
    _outlinedCircle(canvas, Offset(-s * 0.04, -s * 1.52), s * 0.33, _c(const Color(0xFF8D5524), hit));
    _fill.color = _c(const Color(0xFFFACC15), hit);
    canvas.drawCircle(Offset(-s * 0.04, -s * 1.72), s * 0.18, _fill);
    // Dây Bola xanh băng lấp lánh quay trên đầu
    _stroke..color = _c(const Color(0xFF38BDF8), hit)..strokeWidth = 2.2;
    canvas.drawCircle(Offset(s * 0.56 + swing * s * 0.24, -s * 1.38), s * 0.24, _stroke);
    _fill.color = const Color(0xFFE0F2FE);
    canvas.drawCircle(Offset(s * 0.78 + swing * s * 0.24, -s * 1.38), s * 0.08, _fill);
    return s * 1.96;
  }

  double _drawBandit(Canvas canvas, double s, double stride, double swing, bool hit) {
    // Áo choàng mũ trùm xanh ngọc + khăn bịt mặt + gậy bóng chày gỗ
    _drawLegs(canvas, s, stride * 1.35, const Color(0xFF064E3B), spread: 0.22, legW: 0.20, legH: 0.36, hit: hit);
    final cloak = Path()..moveTo(-s * 0.42, -s * 0.42)..lineTo(-s * 0.58, -s * 0.96)..lineTo(s * 0.34, -s * 1.04)..lineTo(s * 0.36, -s * 0.42)..close();
    _outlinedPath(canvas, cloak, _c(const Color(0xFF059669), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.74), width: s * 0.70, height: s * 0.62), Radius.circular(s * 0.20)), _c(const Color(0xFF047857), hit));
    // Mũ trùm tam giác + mặt nạ đen
    final hood = Path()..moveTo(-s * 0.44, -s * 1.28)..quadraticBezierTo(-s * 0.06, -s * 1.92, s * 0.42, -s * 1.28)..close();
    _outlinedPath(canvas, hood, _c(const Color(0xFF047857), hit));
    _outlinedCircle(canvas, Offset(s * 0.04, -s * 1.32), s * 0.30, _c(_skin, hit));
    _fill.color = _c(_ink, hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(s * 0.08, -s * 1.32), width: s * 0.52, height: s * 0.16), _fill);
    _drawEyes(canvas, s * 0.14, -s * 1.32, s, color: const Color(0xFF6EE7B7), sep: 0.11, r: 0.045);
    // Gậy gỗ bóng chày (thay cho kiếm thường)
    canvas.save();
    canvas.translate(s * 0.38 + swing * s * 0.24, -s * 0.78);
    canvas.rotate(0.45 + swing * 1.35);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.42), width: s * 0.22, height: s * 0.88), Radius.circular(s * 0.10)), _c(_woodLight, hit));
    canvas.restore();
    return s * 1.86;
  }

  double _drawLumberjack(Canvas canvas, double s, double stride, double swing, bool hit) {
    // Râu nâu rậm + áo caro đỏ đen + mũ lông + bình Rage tím + rìu thép
    _drawLegs(canvas, s, stride * 1.30, const Color(0xFF1E293B), spread: 0.22, legW: 0.22, legH: 0.36, hit: hit);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.74), width: s * 0.82, height: s * 0.66), Radius.circular(s * 0.22)), _c(const Color(0xFFDC2626), hit));
    // Sọc caro đen trên áo
    _stroke..color = const Color(0xFF1E293B)..strokeWidth = 1.6;
    canvas.drawLine(Offset(-s * 0.36, -s * 0.74), Offset(s * 0.36, -s * 0.74), _stroke);
    canvas.drawLine(Offset(0, -s * 1.04), Offset(0, -s * 0.44), _stroke);
    // Bình Rage tím có nút gỗ sau lưng
    _outlinedCircle(canvas, Offset(-s * 0.44, -s * 0.78), s * 0.22, _c(const Color(0xFFD946EF), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-s * 0.44, -s * 1.04), width: s * 0.16, height: s * 0.12), Radius.circular(s * 0.04)), _c(_woodLight, hit), strokeW: 0.8);
    // Đầu + râu nâu + mũ lông
    _outlinedCircle(canvas, Offset(0, -s * 1.34), s * 0.36, _c(_skin, hit));
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(s * 0.04, -s * 1.18), width: s * 0.56, height: s * 0.30), _c(const Color(0xFF78350F), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 1.64), width: s * 0.74, height: s * 0.26), Radius.circular(s * 0.10)), _c(const Color(0xFF1E293B), hit));
    // Rìu tiều phu (cán gỗ + lưỡi thép cong)
    canvas.save();
    canvas.translate(s * 0.44, -s * 0.76);
    canvas.rotate(0.28 + swing * 1.55);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.42), width: s * 0.14, height: s * 0.92), Radius.circular(s * 0.05)), _c(_wood, hit), strokeW: 1.0);
    final axe = Path()..moveTo(0, -s * 0.86)..quadraticBezierTo(s * 0.44, -s * 0.78, s * 0.38, -s * 0.42)..lineTo(0, -s * 0.56)..close();
    _outlinedPath(canvas, axe, _c(_steel, hit), strokeW: 1.1);
    canvas.restore();
    return s * 1.90;
  }

  double _drawRoyalGhost(
    Canvas canvas,
    double s,
    double stride,
    double swing,
    bool hit,
    bool isStealthed,
  ) {
    final a = isStealthed ? 102 : 225;
    final strokeA = isStealthed ? 95 : 255;
    if (isStealthed) {
      _fill.color = const Color(0xFF67E8F9).withAlpha(36);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, -s * 0.70), width: s * 1.28, height: s * 1.48),
        _fill,
      );
    }
    _outlinedOval(
      canvas,
      Rect.fromCenter(center: Offset(0, -s * 0.66), width: s * 0.94, height: s * 1.04),
      _c(const Color(0xFF67E8F9).withAlpha(a), hit),
      strokeColor: const Color(0xFF0E7490).withAlpha(strokeA),
    );
    _outlinedCircle(
      canvas,
      Offset(0, -s * 1.32 - stride.abs() * s * 0.06),
      s * 0.36,
      _c(const Color(0xFFCFFAFE).withAlpha(a), hit),
      strokeColor: const Color(0xFF0E7490).withAlpha(strokeA),
    );
    _outlinedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -s * 1.66), width: s * 0.56, height: s * 0.22),
        Radius.circular(s * 0.06),
      ),
      _c(_gold.withAlpha(isStealthed ? 110 : 255), hit),
      strokeColor: _ink.withAlpha(strokeA),
    );
    _drawSword(
      canvas,
      Offset(s * 0.48, -s * 0.78),
      0.32 + swing * 1.65,
      s * 1.48,
      s * 0.30,
      const Color(0xFF22D3EE).withAlpha(isStealthed ? 118 : 255),
      _gold.withAlpha(isStealthed ? 118 : 255),
      hit: hit,
      glowColor: const Color(0xFF67E8F9).withAlpha(isStealthed ? 80 : 210),
    );
    return s * 1.84;
  }

  double _drawMegaKnight(Canvas canvas, double s, double stride, double swing, bool hit) {
    // Giáp đen vai nhọn viền đỏ + 2 chùy gai tròn khổng lồ
    _drawLegs(canvas, s, stride * 0.95, const Color(0xFF0F172A), spread: 0.28, legW: 0.32, legH: 0.42, hit: hit);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.86), width: s * 1.28, height: s * 0.98), Radius.circular(s * 0.30)), _c(const Color(0xFF1E293B), hit));
    // Đai ngực đỏ đậm
    _fill.color = _c(const Color(0xFF991B1B), hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -s * 0.68), width: s * 1.18, height: s * 0.20), _fill);
    // 2 vai giáp nhọn
    final lPauldron = Path()..moveTo(-s * 0.46, -s * 1.26)..lineTo(-s * 0.90, -s * 1.44)..lineTo(-s * 0.74, -s * 0.96)..close();
    final rPauldron = Path()..moveTo(s * 0.46, -s * 1.26)..lineTo(s * 0.90, -s * 1.44)..lineTo(s * 0.74, -s * 0.96)..close();
    _outlinedPath(canvas, lPauldron, _c(_steelDark, hit), strokeW: 1.0);
    _outlinedPath(canvas, rPauldron, _c(_steelDark, hit), strokeW: 1.0);
    // 2 chùy gai tròn khổng lồ
    final lMace = Offset(-s * 0.74, -s * 0.80 - swing * s * 0.22);
    final rMace = Offset(s * 0.74 + swing * s * 0.30, -s * 0.80);
    _outlinedCircle(canvas, lMace, s * 0.38, _c(_steelDark, hit));
    _outlinedCircle(canvas, rMace, s * 0.40, _c(_steel, hit));
    _fill.color = _c(_steel, hit);
    canvas.drawCircle(lMace.translate(-s * 0.26, -s * 0.14), s * 0.09, _fill);
    canvas.drawCircle(rMace.translate(s * 0.28, -s * 0.16), s * 0.10, _fill);
    canvas.drawCircle(rMace.translate(s * 0.24, s * 0.20), s * 0.09, _fill);
    _outlinedCircle(canvas, Offset(0, -s * 1.54), s * 0.42, _c(const Color(0xFF0F172A), hit));
    _fill.color = _c(const Color(0xFFFACC15), hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(s * 0.08, -s * 1.54), width: s * 0.56, height: s * 0.15), _fill);
    return s * 2.04;
  }

  double _drawGoblinBrawler(Canvas canvas, double s, double stride, double swing, bool hit) {
    // Cơ bắp xanh lá + tai nhọn + băng quấn tay trắng + tóc dựng vàng
    _drawLegs(canvas, s, stride * 1.2, _goblinDark, spread: 0.26, legW: 0.26, legH: 0.38, hit: hit);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.74), width: s * 0.96, height: s * 0.72), Radius.circular(s * 0.24)), _c(_goblinGreen, hit));
    // Đai lưng nâu
    _fill.color = _c(const Color(0xFF451A03), hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -s * 0.50), width: s * 0.92, height: s * 0.16), _fill);
    // Nắm đấm quấn băng trắng
    _outlinedCircle(canvas, Offset(-s * 0.54, -s * 0.76), s * 0.24, _c(const Color(0xFFF8FAFC), hit));
    _outlinedCircle(canvas, Offset(s * 0.58 + swing * s * 0.34, -s * 0.78), s * 0.28, _c(const Color(0xFFF8FAFC), hit));
    // Tai nhọn Goblin
    final lEar = Path()..moveTo(-s * 0.34, -s * 1.38)..lineTo(-s * 0.66, -s * 1.56)..lineTo(-s * 0.32, -s * 1.22)..close();
    final rEar = Path()..moveTo(s * 0.34, -s * 1.38)..lineTo(s * 0.66, -s * 1.56)..lineTo(s * 0.32, -s * 1.22)..close();
    _outlinedPath(canvas, lEar, _c(_goblinGreen, hit), strokeW: 1.0);
    _outlinedPath(canvas, rEar, _c(_goblinGreen, hit), strokeW: 1.0);
    _outlinedCircle(canvas, Offset(0, -s * 1.34), s * 0.39, _c(_goblinGreen, hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 1.68), width: s * 0.50, height: s * 0.26), Radius.circular(s * 0.06)), _c(_gold, hit));
    _drawEyes(canvas, s * 0.08, -s * 1.34, s, color: const Color(0xFFFEF08A), sep: 0.15, r: 0.085);
    return s * 1.88;
  }

  double _drawFirecracker(Canvas canvas, double s, double stride, double swing, bool hit) {
    _drawLegs(canvas, s, stride * 1.2, const Color(0xFF881337), spread: 0.20, legW: 0.20, legH: 0.36, hit: hit);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.72), width: s * 0.70, height: s * 0.62), Radius.circular(s * 0.20)), _c(const Color(0xFFE11D48), hit));
    final recoil = swing * s * 0.40;
    _outlinedCircle(canvas, Offset(s * 0.04 - recoil * 0.85, -s * 0.74), s * 0.16, _c(_skin, hit), strokeW: 0.9);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.52 - recoil, -s * 0.76), width: s * 0.84, height: s * 0.28), Radius.circular(s * 0.10)), _c(_gold, hit));
    if (swing > 0.08) {
      // Khói giật lùi & tia pháo hoa đa sắc khi Firecracker bắn
      _fill.color = const Color(0xFFE2E8F0).withAlpha(165);
      canvas.drawCircle(Offset(s * 0.08 - swing * s * 0.30, -s * 0.76), s * 0.24, _fill);
      _fill.color = const Color(0xFFFDE047);
      canvas.drawCircle(Offset(s * 0.96, -s * 0.76), s * 0.22, _fill);
      _fill.color = const Color(0xFFF43F5E);
      canvas.drawCircle(Offset(s * 1.08, -s * 0.90), s * 0.11, _fill);
      _fill.color = const Color(0xFF38BDF8);
      canvas.drawCircle(Offset(s * 1.08, -s * 0.62), s * 0.11, _fill);
    }
    _outlinedCircle(canvas, Offset(0, -s * 1.32), s * 0.36, _c(_skin, hit));
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(0, -s * 1.60), width: s * 0.76, height: s * 0.30), _c(const Color(0xFFF43F5E), hit));
    _drawEyes(canvas, s * 0.08, -s * 1.32, s, sep: 0.12, r: 0.06);
    return s * 1.82;
  }

  double _drawHunter(Canvas canvas, double s, double stride, double swing, bool hit) {
    // Áo khoác da + râu nâu dày + mũ lông thợ săn + súng shotgun 2 nòng ngắn
    _drawLegs(canvas, s, stride, const Color(0xFF451A03), spread: 0.22, legW: 0.22, legH: 0.38, hit: hit);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.74), width: s * 0.84, height: s * 0.68), Radius.circular(s * 0.22)), _c(_leather, hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.98), width: s * 0.88, height: s * 0.18), Radius.circular(s * 0.08)), _c(const Color(0xFFFEF3C7), hit), strokeW: 1.0);
    // Súng shotgun 2 nòng & tay sau giật lùi rõ khi bắn
    final recoil = swing * s * 0.38;
    _outlinedCircle(canvas, Offset(-s * 0.02 - recoil * 0.85, -s * 0.74), s * 0.17, _c(_skin, hit), strokeW: 0.9);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.50 - recoil, -s * 0.76), width: s * 0.92, height: s * 0.28), Radius.circular(s * 0.08)), _c(_steelDark, hit));
    _fill.color = _c(_wood, hit);
    canvas.drawRect(Rect.fromCenter(center: Offset(s * 0.24 - recoil, -s * 0.72), width: s * 0.36, height: s * 0.16), _fill);
    if (swing > 0.10) {
      _fill.color = const Color(0xFFE2E8F0).withAlpha(155);
      canvas.drawCircle(Offset(s * 1.02 - recoil * 0.5, -s * 0.76), s * 0.22, _fill);
      _fill.color = const Color(0xFFFDE047);
      canvas.drawCircle(Offset(s * 1.00 - recoil * 0.3, -s * 0.76), s * 0.18, _fill);
    }
    _outlinedCircle(canvas, Offset(0, -s * 1.36), s * 0.36, _c(_skin, hit));
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(s * 0.06, -s * 1.20), width: s * 0.58, height: s * 0.26), _c(const Color(0xFF451A03), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 1.66), width: s * 0.84, height: s * 0.28), Radius.circular(s * 0.10)), _c(const Color(0xFF92400E), hit));
    _drawEyes(canvas, s * 0.08, -s * 1.38, s, sep: 0.13, r: 0.06);
    return s * 1.90;
  }

  double _drawExecutioner(Canvas canvas, double s, double stride, double swing, bool hit) {
    // Mũ trùm tím xám + giáp vai thép + rìu Boomerang 2 lưỡi cầm ngang
    _drawLegs(canvas, s, stride, const Color(0xFF1E1B4B), spread: 0.24, legW: 0.24, legH: 0.38, hit: hit);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.76), width: s * 0.94, height: s * 0.74), Radius.circular(s * 0.24)), _c(const Color(0xFF3B0764), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.52), width: s * 0.96, height: s * 0.16), Radius.circular(s * 0.06)), _c(_goldDark, hit), strokeW: 1.0);
    _outlinedCircle(canvas, Offset(-s * 0.44, -s * 0.94), s * 0.20, _c(_steelDark, hit), strokeW: 1.0);
    _outlinedCircle(canvas, Offset(0, -s * 1.38), s * 0.39, _c(const Color(0xFF1E1B4B), hit));
    _drawEyes(canvas, s * 0.08, -s * 1.38, s, color: Colors.white, sep: 0.13, r: 0.065);
    // Rìu Boomerang 2 lưỡi
    final axPos = Offset(s * 0.58 + swing * s * 0.38, -s * 0.80);
    _outlinedOval(canvas, Rect.fromCenter(center: axPos, width: s * 0.30, height: s * 0.68), _c(_steel, hit));
    _outlinedOval(canvas, Rect.fromCenter(center: axPos, width: s * 0.66, height: s * 0.24), _c(_steel, hit));
    _outlinedCircle(canvas, axPos, s * 0.14, _c(_wood, hit), strokeW: 1.0);
    return s * 1.88;
  }

  double _drawSparky(Canvas canvas, double s, double swing, bool hit, double matchTime) {
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.36), width: s * 1.48, height: s * 0.56), Radius.circular(s * 0.16)), _c(_wood, hit));
    _outlinedCircle(canvas, Offset(-s * 0.42, -s * 0.26), s * 0.24, _c(_steelDark, hit));
    _outlinedCircle(canvas, Offset(s * 0.42, -s * 0.26), s * 0.24, _c(_steelDark, hit));
    final charge = Color.lerp(const Color(0xFF0891B2), const Color(0xFFFEF08A), 0.5 + 0.5 * sin(matchTime * 11.0))!;
    final coilCenter = Offset(s * 0.12 - swing * s * 0.16, -s * 0.84);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: coilCenter, width: s * 1.18, height: s * 0.62), Radius.circular(s * 0.18)), _c(_goldDark, hit));
    // 3 vòng tụ điện sáng dần quanh thân Sparky
    for (var i = 0; i < 3; i++) {
      final pRing = ((matchTime * 2.2 + i * 0.33) % 1.0);
      _stroke
        ..color = Color.lerp(const Color(0xFF38BDF8), const Color(0xFFFEF08A), pRing)!
            .withAlpha((120 + 115 * pRing).round())
        ..strokeWidth = max(1.4, s * 0.08);
      final rx = coilCenter.dx - s * 0.28 + i * s * 0.28;
      canvas.drawLine(Offset(rx, coilCenter.dy - s * 0.34), Offset(rx, coilCenter.dy + s * 0.34), _stroke);
    }
    _fill.color = const Color(0xFF38BDF8).withAlpha(90);
    canvas.drawCircle(Offset(s * 0.72 - swing * s * 0.16, -s * 0.84), s * 0.44, _fill);
    _outlinedCircle(canvas, Offset(s * 0.72 - swing * s * 0.16, -s * 0.84), s * 0.28, _c(charge, hit));
    return s * 1.24;
  }

  double _drawFireSpirit(Canvas canvas, double s, double stride, bool hit, double matchTime) {
    final flicker = sin(matchTime * 16.0) * s * 0.08;
    _outlinedCircle(canvas, Offset(0, -s * 0.56 - stride.abs() * s * 0.12), s * 0.54, _c(const Color(0xFFF97316), hit), strokeColor: const Color(0xFFDC2626));
    _fill.color = const Color(0xFFFEF08A);
    canvas.drawCircle(Offset(0, -s * 0.48 + flicker), s * 0.34, _fill);
    _drawEyes(canvas, s * 0.06, -s * 0.58, s, sep: 0.16, r: 0.09);
    return s * 1.22;
  }

  double _drawIceSpirit(Canvas canvas, double s, double stride, bool hit, double matchTime) {
    final glint = Color.lerp(const Color(0xFF7DD3FC), Colors.white, 0.4 + 0.4 * sin(matchTime * 12.0))!;
    _outlinedCircle(canvas, Offset(0, -s * 0.56 - stride.abs() * s * 0.12), s * 0.54, _c(glint, hit), strokeColor: const Color(0xFF0284C7));
    _drawEyes(canvas, s * 0.06, -s * 0.58, s, color: const Color(0xFF0369A1), sep: 0.16, r: 0.09);
    return s * 1.22;
  }

  double _drawGuard(Canvas canvas, double s, double stride, double swing, bool hit, bool hasShield) {
    _drawLegs(canvas, s, stride * 1.2, _boneDark, spread: 0.18, legW: 0.14, legH: 0.38, hit: hit);
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.70), width: s * 0.56, height: s * 0.48), Radius.circular(s * 0.14)), _c(_bone, hit));
    _outlinedCircle(canvas, Offset(0, -s * 1.26), s * 0.40, _c(_bone, hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 1.56), width: s * 0.62, height: s * 0.24), Radius.circular(s * 0.08)), _c(_gold, hit));
    _drawEyes(canvas, s * 0.08, -s * 1.24, s, sep: 0.15, r: 0.09);
    _stroke..color = _c(_woodLight, hit)..strokeWidth = max(1.8, s * 0.12);
    canvas.drawLine(Offset(s * 0.22, -s * 0.72), Offset(s * 1.26 + swing * s * 0.26, -s * 0.76), _stroke);
    if (hasShield) {
      _outlinedCircle(canvas, Offset(-s * 0.32, -s * 0.74), s * 0.30, _c(_steel, hit), strokeW: 1.6);
    }
    return s * 1.72;
  }

  double _drawLavaHound(Canvas canvas, double s, bool hit, double matchTime, int uid) {
    final flap = sin(matchTime * 9.0 + uid) * s * 0.34;
    for (final side in const [-1.0, 1.0]) {
      final w = Path()..moveTo(side * s * 0.3, -s * 0.90)..lineTo(side * s * 1.38, -s * 1.38 + flap)..lineTo(side * s * 0.92, -s * 0.60 + flap * 0.6)..close();
      _outlinedPath(canvas, w, _c(const Color(0xFF451A03), hit));
    }
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(0, -s * 0.78), width: s * 1.28, height: s * 1.04), _c(const Color(0xFF7C2D12), hit));
    _fill.color = const Color(0xFFF97316);
    canvas.drawCircle(Offset(s * 0.18, -s * 0.86), s * 0.22, _fill);
    _drawEyes(canvas, s * 0.22, -s * 1.02, s, color: const Color(0xFFFEF08A), sep: 0.18, r: 0.10);
    return s * 1.48;
  }

  double _drawInfernoDragon(Canvas canvas, double s, bool hit, double matchTime, int uid) {
    final flap = sin(matchTime * 11.5 + uid) * s * 0.34;
    for (final side in const [-1.0, 1.0]) {
      final w = Path()..moveTo(side * s * 0.2, -s * 0.84)..lineTo(side * s * 1.18, -s * 1.32 + flap)..lineTo(side * s * 0.65, -s * 0.56)..close();
      _outlinedPath(canvas, w, _c(const Color(0xFF451A03), hit));
    }
    _outlinedOval(canvas, Rect.fromCenter(center: Offset(0, -s * 0.64), width: s * 0.96, height: s * 0.80), _c(const Color(0xFF9A3412), hit));
    _outlinedCircle(canvas, Offset(s * 0.08, -s * 1.20), s * 0.42, _c(const Color(0xFFEA580C), hit));
    _outlinedRRect(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * 0.12, -s * 1.20), width: s * 0.54, height: s * 0.20), Radius.circular(s * 0.08)), _c(const Color(0xFFFEF08A), hit));
    return s * 1.66;
  }

  // ===================== NON-CIRCULAR STATUS EFFECTS =====================

  void _drawSlowedMist(
    Canvas canvas,
    double cx,
    double footY,
    double s,
    double matchTime,
    int uid,
  ) {
    _fill.color = const Color(0xFF7DD3FC).withAlpha(125);
    for (var i = 0; i < 3; i++) {
      final a = matchTime * 2.6 + uid + i * (2 * pi / 3);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + cos(a) * s * 0.54, footY + sin(a) * s * 0.14),
          width: s * 0.44,
          height: s * 0.20,
        ),
        _fill,
      );
    }
    // 2 tinh thể băng xanh xoay ngang thân để nhận rõ đang bị chậm chạy & đánh
    for (var i = 0; i < 2; i++) {
      final a = matchTime * 3.2 + uid + i * pi;
      final ox = cx + cos(a) * s * 0.62;
      final oy = footY - s * 0.85 + sin(a) * s * 0.18;
      canvas.save();
      canvas.translate(ox, oy);
      canvas.rotate(pi / 4);
      _fill.color = const Color(0xFFBAE6FD).withAlpha(220);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: s * 0.20, height: s * 0.20),
        _fill,
      );
      canvas.restore();
    }
  }

  void _drawScorchedOverlay(
    Canvas canvas,
    double cx,
    double midY,
    double s,
    double h,
    double fade,
    double matchTime,
    int uid,
  ) {
    // Ám đen cháy xém mờ dần sau khi trúng bình Sét (Zap) / Electro Giant
    _fill.color = const Color(0xFF09090B).withAlpha((fade * 155).round());
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, midY), width: s * 1.18, height: h * 0.92),
      _fill,
    );
    _fill.color = const Color(0xFF1F2937).withAlpha((fade * 120).round());
    canvas.drawCircle(
      Offset(cx - s * 0.22, midY - h * 0.16),
      s * 0.30,
      _fill,
    );
    if (fade > 0.25 && sin(matchTime * 28.0 + uid) > 0.2) {
      _stroke
        ..color = const Color(0xFFFDE047).withAlpha((fade * 225).round())
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      final sx = cx + sin(matchTime * 19.0 + uid) * s * 0.35;
      final sy = midY - h * 0.22;
      canvas.drawLine(Offset(sx - 3, sy - 4), Offset(sx + 2, sy), _stroke);
      canvas.drawLine(Offset(sx + 2, sy), Offset(sx - 2, sy + 5), _stroke);
    }
  }

  void _drawBurningFlames(
    Canvas canvas,
    double cx,
    double midY,
    double s,
    double h,
    double fade,
    double matchTime,
    int uid,
  ) {
    // 3 lưỡi lửa cam-vàng bập bùng quanh thân khi dính Fireball
    for (var i = -1; i <= 1; i++) {
      final flick = sin(matchTime * 18.0 + uid + i * 2.1);
      final fx = cx + i * s * 0.34 + flick * 1.5;
      final fy = midY + (i == 0 ? -h * 0.14 : h * 0.08);
      final fh = s * (0.48 + 0.18 * flick.abs()) * (0.55 + 0.45 * fade);
      final flame = Path()
        ..moveTo(fx - s * 0.18, fy + fh * 0.35)
        ..quadraticBezierTo(fx - s * 0.22, fy - fh * 0.15, fx, fy - fh * 0.72)
        ..quadraticBezierTo(fx + s * 0.22, fy - fh * 0.15, fx + s * 0.18, fy + fh * 0.35)
        ..close();
      _fill.color = const Color(0xFFF97316).withAlpha((fade * 215).round());
      canvas.drawPath(flame, _fill);
      _fill.color = const Color(0xFFFEF08A).withAlpha((fade * 225).round());
      canvas.drawCircle(Offset(fx, fy + fh * 0.08), s * 0.11 * (0.55 + 0.45 * fade), _fill);
    }
  }

  void _drawChargedWind(
    Canvas canvas,
    UnitModel u,
    double cx,
    double midY,
    double s,
    double matchTime,
  ) {
    final bx = -cos(u.facingAngle);
    final by = -sin(u.facingAngle);
    final px = -by;
    final py = bx;
    _stroke
      ..color = const Color(0xFFFDE047).withAlpha(215)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (var i = -1; i <= 1; i++) {
      final pulse = ((matchTime * 8.0 + i * 0.35) % 1.0) * s * 0.5;
      final sx = cx + px * i * s * 0.36 + bx * (s * 0.35 + pulse);
      final sy = midY + py * i * s * 0.26 + by * (s * 0.35 + pulse);
      canvas.drawLine(
        Offset(sx, sy),
        Offset(sx + bx * s * 0.65, sy + by * s * 0.65),
        _stroke,
      );
    }
  }

  void _drawRagedAura(
    Canvas canvas,
    double cx,
    double midY,
    double s,
    double matchTime,
    int uid,
  ) {
    for (var i = 0; i < 3; i++) {
      final phase = (matchTime * 4.2 + uid * 0.7 + i * 0.33) % 1.0;
      final ox = cx + (i - 1) * s * 0.48;
      final oy = midY + s * 0.36 - phase * s * 0.95;
      final sz = s * (0.28 * (1.0 - phase * 0.45));
      final flame = Path()
        ..moveTo(ox - sz, oy)
        ..lineTo(ox, oy - sz * 1.9)
        ..lineTo(ox + sz, oy)
        ..close();
      _fill.color = (i == 1 ? const Color(0xFFFDE047) : const Color(0xFFE879F9))
          .withAlpha(((1.0 - phase) * 185).round());
      canvas.drawPath(flame, _fill);
    }
  }

  void _drawFrozenCrystal(
    Canvas canvas,
    double cx,
    double midY,
    double s,
    double h,
  ) {
    final crystal = Path()
      ..moveTo(cx, midY - h * 0.62)
      ..lineTo(cx + s * 0.76, midY - h * 0.16)
      ..lineTo(cx + s * 0.62, midY + h * 0.52)
      ..lineTo(cx, midY + h * 0.60)
      ..lineTo(cx - s * 0.62, midY + h * 0.52)
      ..lineTo(cx - s * 0.76, midY - h * 0.16)
      ..close();
    _fill.color = const Color(0xFF7DD3FC).withAlpha(112);
    canvas.drawPath(crystal, _fill);
    _stroke
      ..color = const Color(0xFFE0F2FE).withAlpha(235)
      ..strokeWidth = 1.6;
    canvas.drawPath(crystal, _stroke);
    // Phản sáng mặt cắt chéo bên trái
    _fill.color = Colors.white.withAlpha(88);
    final glint = Path()
      ..moveTo(cx, midY - h * 0.58)
      ..lineTo(cx - s * 0.64, midY - h * 0.12)
      ..lineTo(cx - s * 0.24, midY - h * 0.04)
      ..close();
    canvas.drawPath(glint, _fill);
  }

  void _drawStunStars(
    Canvas canvas,
    double cx,
    double headTopY,
    double s,
    double matchTime,
  ) {
    final orbitRx = max(9.0, s * 0.68);
    final orbitRy = max(3.5, s * 0.22);
    for (var i = 0; i < 3; i++) {
      final a = matchTime * 6.0 + i * (2 * pi / 3);
      final sx = cx + cos(a) * orbitRx;
      final sy = headTopY + sin(a) * orbitRy;
      final sr = max(2.8, s * 0.16);
      final star = Path()
        ..moveTo(sx, sy - sr)
        ..lineTo(sx + sr * 0.36, sy - sr * 0.36)
        ..lineTo(sx + sr, sy)
        ..lineTo(sx + sr * 0.36, sy + sr * 0.36)
        ..lineTo(sx, sy + sr)
        ..lineTo(sx - sr * 0.36, sy + sr * 0.36)
        ..lineTo(sx - sr, sy)
        ..lineTo(sx - sr * 0.36, sy - sr * 0.36)
        ..close();
      _outlinedPath(canvas, star, const Color(0xFFFDE047), strokeW: 0.8);
    }
  }
}
