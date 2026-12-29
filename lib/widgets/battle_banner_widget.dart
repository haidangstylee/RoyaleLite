import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sound_manager.dart';
import '../engine/storage_service.dart';
import '../models/card_catalog.dart';
import '../models/game_state.dart';
import '../models/player_banner.dart';
import 'card_art_view.dart';

/// Họa tiết nền bảng hiệu nhẹ 60fps (không saveLayer / MaskFilter / BackdropFilter).
class BannerPatternPainter extends CustomPainter {
  final BannerPattern pattern;
  final Color color;

  const BannerPatternPainter({
    required this.pattern,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withAlpha(42)
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = color.withAlpha(48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    switch (pattern) {
      case BannerPattern.rays:
        final cx = size.width * 0.22;
        final cy = size.height * 0.5;
        final maxR = max(size.width, size.height) * 1.1;
        for (var i = 0; i < 8; i++) {
          final a0 = (i * pi / 4) - 0.16;
          final a1 = a0 + 0.22;
          final path = Path()
            ..moveTo(cx, cy)
            ..lineTo(cx + cos(a0) * maxR, cy + sin(a0) * maxR)
            ..lineTo(cx + cos(a1) * maxR, cy + sin(a1) * maxR)
            ..close();
          canvas.drawPath(path, p);
        }
        break;
      case BannerPattern.stripes:
        for (var x = -size.height; x < size.width + size.height; x += 22.0) {
          final path = Path()
            ..moveTo(x, 0)
            ..lineTo(x + 10, 0)
            ..lineTo(x - size.height * 0.5 + 10, size.height)
            ..lineTo(x - size.height * 0.5, size.height)
            ..close();
          canvas.drawPath(path, p);
        }
        break;
      case BannerPattern.diamonds:
        for (var y = 6.0; y < size.height + 12; y += 18.0) {
          for (var x = 8.0; x < size.width + 12; x += 24.0) {
            final off = ((y ~/ 18).isOdd) ? 12.0 : 0.0;
            final cx = x + off;
            final path = Path()
              ..moveTo(cx, y - 6)
              ..lineTo(cx + 6, y)
              ..lineTo(cx, y + 6)
              ..lineTo(cx - 6, y)
              ..close();
            canvas.drawPath(path, p);
          }
        }
        break;
      case BannerPattern.stars:
        for (var i = 0; i < 12; i++) {
          final sx = ((i * 53.0 + 18) % size.width);
          final sy = ((i * 29.0 + 9) % size.height);
          final r = (i % 3 == 0) ? 4.2 : 2.6;
          canvas.drawCircle(Offset(sx, sy), r, p);
        }
        break;
      case BannerPattern.waves:
        for (var row = 0; row < 3; row++) {
          final y0 = size.height * (0.28 + row * 0.24);
          final path = Path()..moveTo(0, y0);
          for (var x = 0.0; x <= size.width + 24; x += 24.0) {
            path.quadraticBezierTo(x + 6, y0 - 6, x + 12, y0);
            path.quadraticBezierTo(x + 18, y0 + 6, x + 24, y0);
          }
          canvas.drawPath(path, stroke);
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant BannerPatternPainter oldDelegate) =>
      oldDelegate.pattern != pattern || oldDelegate.color != color;
}

/// Tấm bảng banner ngang kiểu Clash Royale dùng chung cho màn đầu trận & xem trước.
class BattleBannerPlate extends StatelessWidget {
  final BannerBgStyle bg;
  final BannerFrameStyle frame;
  final String cardId;
  final String name;
  final String? badge;
  final String? subtitle;
  final bool compact;
  final bool isRightAligned;

  const BattleBannerPlate({
    super.key,
    required this.bg,
    required this.frame,
    required this.cardId,
    required this.name,
    this.badge,
    this.subtitle,
    this.compact = false,
    this.isRightAligned = false,
  });

  @override
  Widget build(BuildContext context) {
    final height = compact ? 54.0 : 66.0;
    final artSize = compact ? 42.0 : 52.0;
    final card = CardCatalog.byId(cardId);

    final avatar = Container(
      width: artSize,
      height: artSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF0F172A),
        border: Border.all(color: frame.innerColor, width: compact ? 2.0 : 2.5),
        boxShadow: const [
          BoxShadow(color: Colors.black54, offset: Offset(0, 2), blurRadius: 4),
        ],
      ),
      child: ClipOval(
        child: CardArtView(card: card, fit: BoxFit.cover),
      ),
    );

    final textBlock = Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment:
            isRightAligned ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (badge != null && badge!.isNotEmpty && !isRightAligned) ...[
                Text(badge!, style: TextStyle(fontSize: compact ? 11.5 : 14)),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 12.2 : 16.0,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                    shadows: const [
                      Shadow(color: Colors.black87, offset: Offset(0, 1.5)),
                    ],
                  ),
                ),
              ),
              if (badge != null && badge!.isNotEmpty && isRightAligned) ...[
                const SizedBox(width: 4),
                Text(badge!, style: TextStyle(fontSize: compact ? 11.5 : 14)),
              ],
            ],
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 5 : 7,
                vertical: 1.5,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(115),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: frame.outerColor.withAlpha(170),
                  width: 0.8,
                ),
              ),
              child: Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: frame.innerColor,
                  fontSize: compact ? 8.2 : 10.0,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(compact ? 12 : 15),
        border: Border.all(color: frame.outerColor, width: compact ? 2.0 : 2.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(155),
            offset: const Offset(0, 4),
            blurRadius: 8,
          ),
          BoxShadow(
            color: frame.glowColor.withAlpha(85),
            blurRadius: 10,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(compact ? 10 : 12.4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: isRightAligned
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  end: isRightAligned
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  colors: [bg.topColor, bg.bottomColor],
                ),
              ),
            ),
            CustomPaint(
              painter: BannerPatternPainter(
                pattern: bg.pattern,
                color: bg.patternColor,
              ),
            ),
            // Viền sáng mảnh phía trên tạo khối kim loại 2.5D
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 2,
                color: Colors.white.withAlpha(65),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 10),
              child: Row(
                children: isRightAligned
                    ? [textBlock, SizedBox(width: compact ? 6 : 10), avatar]
                    : [avatar, SizedBox(width: compact ? 6 : 10), textBlock],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lớp intro đầu trận phong cách Clash Royale (~2.4s).
class MatchIntroOverlay extends StatelessWidget {
  final HudSnapshot snapshot;
  final PlayerBannerConfig playerBanner;
  final BannerBgStyle aiBg;
  final BannerFrameStyle aiFrame;
  final String aiCardId;
  final BannerBgStyle? ai2Bg;
  final BannerFrameStyle? ai2Frame;
  final String? ai2CardId;
  final BannerBgStyle? allyBg;
  final BannerFrameStyle? allyFrame;
  final String? allyCardId;

  const MatchIntroOverlay({
    super.key,
    required this.snapshot,
    required this.playerBanner,
    required this.aiBg,
    required this.aiFrame,
    required this.aiCardId,
    this.ai2Bg,
    this.ai2Frame,
    this.ai2CardId,
    this.allyBg,
    this.allyFrame,
    this.allyCardId,
  });

  @override
  Widget build(BuildContext context) {
    final t = snapshot.introTimer;
    // t chạy từ 2.40 → 0.0
    final enterP = ((2.40 - t) / 0.28).clamp(0.0, 1.0);
    final exitP = t < 0.36 ? (1.0 - (t / 0.36)).clamp(0.0, 1.0) : 0.0;
    final slideFactor =
        t > 2.12 ? -(1.0 - Curves.easeOutCubic.transform(enterP)) : exitP;
    final opacity = (t > 2.12
            ? enterP
            : t < 0.32
                ? (t / 0.32)
                : 1.0)
        .clamp(0.0, 1.0);

    final isTwoVsTwo = snapshot.mode == GameMode.twoVsTwo;
    final isAiVsAi = snapshot.mode == GameMode.aiVsAi;

    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: Container(
          color: Colors.black.withAlpha((108 * opacity).round()),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Phía trên: Địch (Đỏ)
              Transform.translate(
                offset: Offset(slideFactor * 260, 0),
                child: isTwoVsTwo && ai2Bg != null && ai2Frame != null
                    ? Row(
                        children: [
                          Expanded(
                            child: BattleBannerPlate(
                              bg: aiBg,
                              frame: aiFrame,
                              cardId: aiCardId,
                              badge: snapshot.opponentBadge,
                              name: snapshot.opponentName,
                              compact: true,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: BattleBannerPlate(
                              bg: ai2Bg!,
                              frame: ai2Frame!,
                              cardId: ai2CardId ?? aiCardId,
                              badge: snapshot.opponent2Badge,
                              name: snapshot.opponent2Name,
                              compact: true,
                              isRightAligned: true,
                            ),
                          ),
                        ],
                      )
                    : BattleBannerPlate(
                        bg: aiBg,
                        frame: aiFrame,
                        cardId: aiCardId,
                        badge: snapshot.opponentBadge,
                        name: snapshot.opponentName,
                      ),
              ),
              const SizedBox(height: 12),
              // Huy hiệu VS ở chính giữa
              Transform.scale(
                scale: 0.75 + 0.25 * Curves.easeOutBack.transform(enterP),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFDE047), Color(0xFFF59E0B)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFFFFBEB),
                      width: 2.2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF78350F),
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Text(
                    'VS',
                    style: TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Phía dưới: Harry Dan (hoặc AI Xanh khi AI vs AI)
              Transform.translate(
                offset: Offset(-slideFactor * 260, 0),
                child: isAiVsAi && allyBg != null && allyFrame != null
                    ? BattleBannerPlate(
                        bg: allyBg!,
                        frame: allyFrame!,
                        cardId: allyCardId ?? PlayerBannerCatalog.defaultCardId,
                        badge: snapshot.allyBadge,
                        name: snapshot.allyName,
                        isRightAligned: true,
                      )
                    : isTwoVsTwo && allyBg != null && allyFrame != null
                        ? Row(
                            children: [
                              Expanded(
                                child: BattleBannerPlate(
                                  bg: playerBanner.bg,
                                  frame: playerBanner.frame,
                                  cardId: playerBanner.cardId,
                                  name: PlayerBannerCatalog.playerName,
                                  subtitle: playerBanner.title.label,
                                  compact: true,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: BattleBannerPlate(
                                  bg: allyBg!,
                                  frame: allyFrame!,
                                  cardId: allyCardId ??
                                      PlayerBannerCatalog.defaultCardId,
                                  badge: snapshot.allyBadge,
                                  name: snapshot.allyName,
                                  compact: true,
                                  isRightAligned: true,
                                ),
                              ),
                            ],
                          )
                        : BattleBannerPlate(
                            bg: playerBanner.bg,
                            frame: playerBanner.frame,
                            cardId: playerBanner.cardId,
                            name: PlayerBannerCatalog.playerName,
                            subtitle: playerBanner.title.label,
                            isRightAligned: true,
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bảng tùy chỉnh Banner trang trí cá nhân của Harry Dan ngay trên HomeScreen.
class PlayerBannerDialog extends StatefulWidget {
  final VoidCallback onClose;

  const PlayerBannerDialog({super.key, required this.onClose});

  @override
  State<PlayerBannerDialog> createState() => _PlayerBannerDialogState();
}

class _PlayerBannerDialogState extends State<PlayerBannerDialog> {
  late PlayerBannerConfig _draft;
  int _tab = 0; // 0=Nền, 1=Khung, 2=Thẻ ảnh, 3=Danh hiệu

  @override
  void initState() {
    super.initState();
    _draft = StorageService.instance.playerBanner;
  }

  void _update(PlayerBannerConfig next) {
    HapticFeedback.selectionClick();
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.55);
    setState(() => _draft = next);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withAlpha(175),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 344, maxHeight: 540),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF283C6E), Color(0xFF15203B)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFACC15), width: 2.2),
            boxShadow: const [
              BoxShadow(color: Color(0xFF090D16), offset: Offset(0, 6)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shield_rounded, color: Color(0xFFFDE047), size: 20),
                  SizedBox(width: 6),
                  Text(
                    'BẢNG TRANG TRÍ CÁ NHÂN',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Xem trước trực tiếp banner Harry Dan
              BattleBannerPlate(
                bg: _draft.bg,
                frame: _draft.frame,
                cardId: _draft.cardId,
                name: PlayerBannerCatalog.playerName,
                subtitle: _draft.title.label,
              ),
              const SizedBox(height: 10),
              // 4 tab gọn
              Row(
                children: [
                  _tabChip(0, 'Nền'),
                  const SizedBox(width: 4),
                  _tabChip(1, 'Khung'),
                  const SizedBox(width: 4),
                  _tabChip(2, 'Ảnh'),
                  const SizedBox(width: 4),
                  _tabChip(3, 'Danh hiệu'),
                ],
              ),
              const SizedBox(height: 10),
              Flexible(
                child: _buildTabBody(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: widget.onClose,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Color(0xFF64748B)),
                      ),
                      child: const Text(
                        'Hủy',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        StorageService.instance.savePlayerBanner(_draft);
                        HapticFeedback.mediumImpact();
                        SoundManager.instance.play(SfxKind.uiSelect, volume: 0.72);
                        widget.onClose();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: const Color(0xFF0F172A),
                      ),
                      child: const Text(
                        'Lưu bảng',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabChip(int idx, String label) {
    final active = _tab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _tab = idx);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6.5),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFFACC15) : const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? const Color(0xFFFEF08A) : const Color(0xFF334155),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: active ? const Color(0xFF0F172A) : Colors.white70,
              fontSize: 10.8,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBody() {
    switch (_tab) {
      case 0:
        return GridView.builder(
          shrinkWrap: true,
          itemCount: PlayerBannerCatalog.backgrounds.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.35,
          ),
          itemBuilder: (_, i) {
            final bg = PlayerBannerCatalog.backgrounds[i];
            final selected = _draft.bgId == bg.id;
            return GestureDetector(
              onTap: () => _update(_draft.copyWith(bgId: bg.id)),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFFFACC15)
                        : const Color(0xFF475569),
                    width: selected ? 2.4 : 1.1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.5),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [bg.topColor, bg.bottomColor],
                          ),
                        ),
                      ),
                      CustomPaint(
                        painter: BannerPatternPainter(
                          pattern: bg.pattern,
                          color: bg.patternColor,
                        ),
                      ),
                      Center(
                        child: Text(
                          bg.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.2,
                            fontWeight: FontWeight.w900,
                            shadows: [
                              Shadow(color: Colors.black, offset: Offset(0, 1)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      case 1:
        return GridView.builder(
          shrinkWrap: true,
          itemCount: PlayerBannerCatalog.frames.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.6,
          ),
          itemBuilder: (_, i) {
            final fr = PlayerBannerCatalog.frames[i];
            final selected = _draft.frameId == fr.id;
            return GestureDetector(
              onTap: () => _update(_draft.copyWith(frameId: fr.id)),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: fr.outerColor, width: selected ? 3.2 : 2.0),
                  boxShadow: selected
                      ? [BoxShadow(color: fr.glowColor.withAlpha(150), blurRadius: 8)]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  fr.name,
                  style: TextStyle(
                    color: fr.innerColor,
                    fontSize: 11.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            );
          },
        );
      case 2:
        return GridView.builder(
          itemCount: CardCatalog.allCards.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (_, i) {
            final card = CardCatalog.allCards[i];
            final selected = _draft.cardId == card.id;
            return GestureDetector(
              onTap: () => _update(_draft.copyWith(cardId: card.id)),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFFFACC15)
                        : const Color(0xFF334155),
                    width: selected ? 2.4 : 1.0,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.5),
                  child: CardArtView(card: card, fit: BoxFit.cover),
                ),
              ),
            );
          },
        );
      default:
        return ListView.separated(
          shrinkWrap: true,
          itemCount: PlayerBannerCatalog.titles.length,
          separatorBuilder: (_, __) => const SizedBox(height: 6),
          itemBuilder: (_, i) {
            final t = PlayerBannerCatalog.titles[i];
            final selected = _draft.titleId == t.id;
            return GestureDetector(
              onTap: () => _update(_draft.copyWith(titleId: t.id)),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFFFACC15).withAlpha(42)
                      : const Color(0xFF0F172A).withAlpha(185),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFFFACC15)
                        : const Color(0xFF334155),
                    width: selected ? 1.8 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.workspace_premium_rounded,
                      color: selected
                          ? const Color(0xFFFACC15)
                          : const Color(0xFF64748B),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      t.label,
                      style: TextStyle(
                        color: selected ? const Color(0xFFFEF08A) : Colors.white,
                        fontSize: 12.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
    }
  }
}
