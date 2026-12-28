import 'dart:math';

import 'package:flutter/material.dart';

import '../models/tower_skin.dart';

/// Vẽ thân tháp 2.5D dùng chung cho cả ArenaPainter trong trận lẫn ô xem trước ở màn chọn tháp.
class TowerSkinPainter {
  TowerSkinPainter._();

  static void drawTowerBody({
    required Canvas canvas,
    required Paint fill,
    required Paint stroke,
    required TowerSkin skin,
    required double cx,
    required double cy,
    required double r,
    required bool isPlayer,
    required bool isKing,
    required bool hitFlash,
    double turretAngle = -pi / 2,
    double recoil = 0.0,
  }) {
    // Bóng đổ 2.5D dưới chân tháp
    fill.color = Colors.black.withAlpha(75);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + r * 0.44),
        width: r * 2.15,
        height: r * 1.45,
      ),
      fill,
    );

    final teamColor = hitFlash
        ? Colors.white
        : isPlayer
            ? const Color(0xFF2563EB)
            : const Color(0xFFDC2626);
    final roofColor =
        isPlayer ? const Color(0xFF1D4ED8) : const Color(0xFF991B1B);

    // Thân tường mặt trước 2.5D theo skin
    final wallDepth = r * 0.44;
    final wallRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy + wallDepth * 0.56),
        width: r * 1.92,
        height: r * 1.82,
      ),
      Radius.circular(r * 0.28),
    );
    fill.color = skin.stoneWall;
    canvas.drawRRect(wallRect, fill);

    // Cổng vòm nhỏ mặt trước & cờ hiệu đội trên tường
    fill.color = skin.archColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy + r * 0.96),
          width: r * 0.44,
          height: r * 0.34,
        ),
        Radius.circular(r * 0.14),
      ),
      fill,
    );
    fill.color = roofColor;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx - r * 0.54, cy + r * 0.94),
        width: r * 0.26,
        height: r * 0.28,
      ),
      fill,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx + r * 0.54, cy + r * 0.94),
        width: r * 0.26,
        height: r * 0.28,
      ),
      fill,
    );

    // Mặt trên tháp
    final baseRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: r * 1.92,
        height: r * 1.82,
      ),
      Radius.circular(r * 0.28),
    );
    fill.color = hitFlash ? Colors.white : skin.stoneTop;
    canvas.drawRRect(baseRect, fill);
    stroke
      ..color = skin.trimColor
      ..strokeWidth = max(1.4, r * 0.08);
    canvas.drawRRect(baseRect, stroke);

    // Họa tiết riêng từng kiểu tháp ở 4 góc / viền
    final merlon = r * 0.34;
    fill.color = skin.merlonColor;
    if (skin.motif == TowerMotif.frost || skin.motif == TowerMotif.inferno) {
      // Gai nhọn pha lê băng / sừng dung nham 4 góc
      for (final ox in const [-1.0, 1.0]) {
        for (final oy in const [-1.0, 1.0]) {
          final sx = cx + ox * r * 0.78;
          final sy = cy + oy * r * 0.74;
          final spike = Path()
            ..moveTo(sx - r * 0.18, sy + r * 0.16)
            ..lineTo(sx, sy - r * 0.22)
            ..lineTo(sx + r * 0.18, sy + r * 0.16)
            ..close();
          canvas.drawPath(spike, fill);
        }
      }
    } else if (skin.motif == TowerMotif.cyber || skin.motif == TowerMotif.obsidian) {
      // Dải đèn neon 4 góc
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - r * 0.92, cy - r * 0.88, merlon, merlon),
          Radius.circular(r * 0.08),
        ),
        fill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + r * 0.92 - merlon, cy - r * 0.88, merlon, merlon),
          Radius.circular(r * 0.08),
        ),
        fill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - r * 0.92, cy + r * 0.88 - merlon, merlon, merlon),
          Radius.circular(r * 0.08),
        ),
        fill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            cx + r * 0.92 - merlon,
            cy + r * 0.88 - merlon,
            merlon,
            merlon,
          ),
          Radius.circular(r * 0.08),
        ),
        fill,
      );
    } else if (skin.motif == TowerMotif.steampunk || skin.motif == TowerMotif.golden) {
      // Trụ tròn / đinh đồng 4 góc
      for (final ox in const [-0.76, 0.76]) {
        for (final oy in const [-0.72, 0.72]) {
          canvas.drawCircle(Offset(cx + ox * r, cy + oy * r), r * 0.21, fill);
        }
      }
    } else {
      // Lỗ châu mai đá 4 góc
      canvas.drawRect(
        Rect.fromLTWH(cx - r * 0.92, cy - r * 0.88, merlon, merlon),
        fill,
      );
      canvas.drawRect(
        Rect.fromLTWH(cx + r * 0.92 - merlon, cy - r * 0.88, merlon, merlon),
        fill,
      );
      canvas.drawRect(
        Rect.fromLTWH(cx - r * 0.92, cy + r * 0.88 - merlon, merlon, merlon),
        fill,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          cx + r * 0.92 - merlon,
          cy + r * 0.88 - merlon,
          merlon,
          merlon,
        ),
        fill,
      );
    }

    // Ô màu đội bên trong giúp nhận biết phe ngay lập tức kể cả khi 2 bên chọn cùng kiểu tháp
    final innerRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy - r * 0.06),
        width: r * 1.38,
        height: r * 1.28,
      ),
      Radius.circular(r * 0.22),
    );
    fill.color = teamColor;
    canvas.drawRRect(innerRect, fill);

    // Đường vân phụ đặc trưng cho 1 số motif
    if (skin.motif == TowerMotif.inferno || skin.motif == TowerMotif.cyber) {
      stroke
        ..color = skin.merlonColor.withAlpha(190)
        ..strokeWidth = max(1.0, r * 0.06);
      canvas.drawRRect(innerRect.deflate(r * 0.08), stroke);
    } else if (skin.motif == TowerMotif.pirate) {
      stroke
        ..color = const Color(0xFF451A03)
        ..strokeWidth = max(1.0, r * 0.06);
      canvas.drawLine(
        Offset(cx - r * 0.88, cy - r * 0.22),
        Offset(cx + r * 0.88, cy - r * 0.22),
        stroke,
      );
      canvas.drawLine(
        Offset(cx - r * 0.88, cy + r * 0.22),
        Offset(cx + r * 0.88, cy + r * 0.22),
        stroke,
      );
    }

    if (isKing) {
      fill.color = roofColor;
      canvas.drawCircle(Offset(cx, cy - r * 0.06), r * 0.58, fill);

      // Biểu trưng đỉnh Tháp Vua riêng theo từng skin
      fill.color = skin.emblemColor;
      final crownPath = Path()
        ..moveTo(cx - r * 0.38, cy + r * 0.08)
        ..lineTo(cx - r * 0.44, cy - r * 0.28)
        ..lineTo(cx - r * 0.17, cy - r * 0.10)
        ..lineTo(cx, cy - r * 0.38)
        ..lineTo(cx + r * 0.17, cy - r * 0.10)
        ..lineTo(cx + r * 0.44, cy - r * 0.28)
        ..lineTo(cx + r * 0.38, cy + r * 0.08)
        ..close();
      canvas.drawPath(crownPath, fill);
      stroke
        ..color = skin.trimColor
        ..strokeWidth = max(0.9, r * 0.05);
      canvas.drawPath(crownPath, stroke);
      fill.color = skin.motif == TowerMotif.sakura
          ? const Color(0xFFF472B6)
          : skin.motif == TowerMotif.emerald
              ? const Color(0xFF10B981)
              : skin.motif == TowerMotif.obsidian
                  ? const Color(0xFFE879F9)
                  : isPlayer
                      ? const Color(0xFF38BDF8)
                      : const Color(0xFFFB7185);
      canvas.drawCircle(Offset(cx, cy - r * 0.05), r * 0.11, fill);
    } else {
      final dx = cos(turretAngle);
      final dy = sin(turretAngle);
      stroke
        ..color = skin.barrelColor
        ..strokeWidth = r * 0.30
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(cx - dx * recoil, cy - dy * recoil),
        Offset(cx + dx * (r * 0.68 - recoil), cy + dy * (r * 0.68 - recoil)),
        stroke,
      );
      stroke
        ..color = skin.barrelTrim
        ..strokeWidth = r * 0.14;
      canvas.drawLine(
        Offset(cx - dx * recoil, cy - dy * recoil),
        Offset(cx + dx * (r * 0.60 - recoil), cy + dy * (r * 0.60 - recoil)),
        stroke,
      );
      fill.color = skin.emblemColor;
      canvas.drawCircle(Offset(cx, cy - r * 0.04), r * 0.28, fill);
      stroke
        ..color = skin.trimColor
        ..strokeWidth = max(0.9, r * 0.05);
      canvas.drawCircle(Offset(cx, cy - r * 0.04), r * 0.28, stroke);
    }
  }
}

/// Widget xem trước trực tiếp cặp Tháp Vua + Công Chúa 2.5D cho từng kiểu tháp.
class TowerSkinPreviewPainter extends CustomPainter {
  final TowerSkin skin;
  final bool isPlayer;

  final Paint _fill = Paint()..style = PaintingStyle.fill;
  final Paint _stroke = Paint()..style = PaintingStyle.stroke;

  TowerSkinPreviewPainter({
    required this.skin,
    required this.isPlayer,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Rect.fromLTWH(0, 0, size.width, size.height);
    _fill.color = const Color(0xFF4CA844);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bg, const Radius.circular(10)),
      _fill,
    );
    _fill.color = const Color(0xFF569E3D);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.52, size.width, size.height * 0.48),
      _fill,
    );
    // Tháp Vua lớn bên trái & Tháp Công Chúa nhỏ bên phải
    TowerSkinPainter.drawTowerBody(
      canvas: canvas,
      fill: _fill,
      stroke: _stroke,
      skin: skin,
      cx: size.width * 0.36,
      cy: size.height * 0.48,
      r: min(size.width * 0.19, size.height * 0.28),
      isPlayer: isPlayer,
      isKing: true,
      hitFlash: false,
    );
    TowerSkinPainter.drawTowerBody(
      canvas: canvas,
      fill: _fill,
      stroke: _stroke,
      skin: skin,
      cx: size.width * 0.74,
      cy: size.height * 0.50,
      r: min(size.width * 0.15, size.height * 0.22),
      isPlayer: isPlayer,
      isKing: false,
      hitFlash: false,
      turretAngle: -pi / 2,
    );
  }

  @override
  bool shouldRepaint(covariant TowerSkinPreviewPainter oldDelegate) =>
      oldDelegate.skin.id != skin.id || oldDelegate.isPlayer != isPlayer;
}
