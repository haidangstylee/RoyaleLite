import 'package:flutter/material.dart';

import '../models/card_model.dart';

Color _darkenColor(Color c, [double factor = 0.56]) {
  return Color.lerp(c, Colors.black, (1.0 - factor).clamp(0.0, 1.0)) ?? c;
}

class CardSlotWidget extends StatelessWidget {
  final CardModel card;
  final double currentElixir;
  final bool isSelected;
  final bool isLocked;
  final bool isDragging;
  final VoidCallback? onTap;
  final GestureDragStartCallback? onPanStart;
  final GestureDragUpdateCallback? onPanUpdate;
  final GestureDragEndCallback? onPanEnd;
  final GestureDragCancelCallback? onPanCancel;

  const CardSlotWidget({
    super.key,
    required this.card,
    required this.currentElixir,
    required this.isSelected,
    this.isLocked = false,
    this.isDragging = false,
    this.onTap,
    this.onPanStart,
    this.onPanUpdate,
    this.onPanEnd,
    this.onPanCancel,
  });

  @override
  Widget build(BuildContext context) {
    final affordable = !isLocked && currentElixir >= card.elixir;
    final fillRatio = (currentElixir / card.elixir).clamp(0.0, 1.0);
    final borderColor = isSelected
        ? const Color(0xFFFDE047)
        : affordable
            ? card.frameColor
            : const Color(0xFF475569);
    final lipColor = isSelected
        ? const Color(0xFF92400E)
        : affordable
            ? _darkenColor(card.frameColor, 0.50)
            : const Color(0xFF1E293B);

    final tilt = Matrix4.translationValues(0.0, isSelected ? -9.5 : 0.0, 0.0)
      ..setEntry(3, 2, 0.0018)
      ..rotateX(isSelected ? -0.14 : 0.05);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onPanStart: onPanStart,
      onPanUpdate: onPanUpdate,
      onPanEnd: onPanEnd,
      onPanCancel: onPanCancel,
      child: Opacity(
        opacity: isDragging ? 0.35 : 1.0,
        child: AnimatedContainer(
        duration: const Duration(milliseconds: 115),
        curve: Curves.easeOutBack,
        transformAlignment: Alignment.bottomCenter,
        transform: tilt,
        // Gờ dày 2.5D phía dưới thân thẻ bài
        padding: EdgeInsets.only(bottom: isSelected ? 5.0 : 4.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          color: lipColor,
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? const Color(0xFFFACC15).withAlpha(165)
                  : Colors.black.withAlpha(145),
              blurRadius: isSelected ? 11 : 4,
              offset: Offset(0, isSelected ? 5 : 2.5),
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: const Color(0xFF0F172A),
            border: Border.all(
              color: borderColor,
              width: isSelected ? 2.4 : 1.9,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Ảnh chân dung 3D/2.5D gốc (cacheWidth 256 giữ RAM nhẹ trên iPhone 6s)
                Image.asset(
                  card.imageAsset,
                  fit: BoxFit.cover,
                  cacheWidth: 256,
                  errorBuilder: (_, __, ___) => _FallbackCardArt(card: card),
                ),

                // Dải sáng chéo giả lập kính bóng 2.5D
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        stops: const [0.0, 0.28, 0.44, 1.0],
                        colors: [
                          Colors.white.withAlpha(65),
                          Colors.white.withAlpha(18),
                          Colors.transparent,
                          Colors.black.withAlpha(55),
                        ],
                      ),
                    ),
                  ),
                ),

                // Dải tối dưới chân để tên thẻ luôn rõ nét
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 24,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withAlpha(225),
                        ],
                      ),
                    ),
                  ),
                ),

                // Viền vát kim loại sáng trên đỉnh mặt thẻ
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withAlpha(105),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

                // Tên ngắn của lá bài
                Positioned(
                  left: 2,
                  right: 2,
                  bottom: 2.0,
                  child: Text(
                    card.shortName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.2,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                      shadows: [
                        Shadow(
                          color: Colors.black.withAlpha(245),
                          offset: const Offset(0, 1.2),
                        ),
                      ],
                    ),
                  ),
                ),

                // Lớp mờ tiến trình hồi Elixir khi chưa đủ dầu
                if (!affordable)
                  Positioned.fill(
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        Container(color: Colors.black.withAlpha(112)),
                        FractionallySizedBox(
                          widthFactor: 1.0,
                          heightFactor: 1.0 - fillRatio,
                          child: Container(color: Colors.black.withAlpha(92)),
                        ),
                      ],
                    ),
                  ),

                // Huy hiệu giọt Elixir 3D góc trên trái
                Positioned(
                  top: 2.0,
                  left: 2.0,
                  child: ElixirCostBadge(
                    cost: card.elixir,
                    active: affordable,
                    size: 21,
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class NextCardWidget extends StatelessWidget {
  final CardModel card;

  const NextCardWidget({super.key, required this.card});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 39,
      padding: const EdgeInsets.only(bottom: 3.0),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1120),
        borderRadius: BorderRadius.circular(9),
        boxShadow: const [
          BoxShadow(color: Colors.black54, offset: Offset(0, 2)),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF283A63), Color(0xFF15203B)],
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF64748B), width: 1.2),
        ),
        padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 2.5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'NEXT',
              style: TextStyle(
                color: Color(0xFFE2E8F0),
                fontSize: 7.0,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.3,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 2.5),
            Container(
              width: 30,
              height: 30,
              padding: const EdgeInsets.only(bottom: 2.0),
              decoration: BoxDecoration(
                color: _darkenColor(card.frameColor, 0.50),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: card.frameColor, width: 1.2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4.0),
                  child: Image.asset(
                    card.imageAsset,
                    fit: BoxFit.cover,
                    cacheWidth: 128,
                    errorBuilder: (_, __, ___) => _FallbackCardArt(card: card),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2.5),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.water_drop_rounded,
                  size: 8.5,
                  color: Color(0xFFE879F9),
                ),
                Text(
                  '${card.elixir}',
                  style: const TextStyle(
                    color: Color(0xFFF5D0FE),
                    fontSize: 9.0,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Huy hiệu giọt dầu Elixir 3D nổi khối có chấm sáng phản quang
class ElixirCostBadge extends StatelessWidget {
  final int cost;
  final bool active;
  final double size;

  const ElixirCostBadge({
    super.key,
    required this.cost,
    this.active = true,
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.only(bottom: 1.8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? const Color(0xFF4A044E) : const Color(0xFF0F172A),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(160),
            blurRadius: 2.5,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: active
                ? const [
                    Color(0xFFF5D0FE),
                    Color(0xFFD946EF),
                    Color(0xFF7E22CE),
                  ]
                : const [Color(0xFF94A3B8), Color(0xFF475569)],
          ),
          border: Border.all(color: Colors.white, width: 1.25),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: size * 0.14,
              left: size * 0.22,
              child: Container(
                width: size * 0.24,
                height: size * 0.15,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(185),
                  borderRadius: BorderRadius.circular(size),
                ),
              ),
            ),
            Text(
              '$cost',
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.54,
                fontWeight: FontWeight.w900,
                height: 1.0,
                shadows: const [
                  Shadow(color: Colors.black87, offset: Offset(0, 1)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FallbackCardArt extends StatelessWidget {
  final CardModel card;

  const _FallbackCardArt({required this.card});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [card.primaryColor, card.primaryColor.withAlpha(190)],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        card.glyph,
        style: TextStyle(
          color: card.secondaryColor,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
