import 'package:flutter/material.dart';

import '../models/card_model.dart';

class CardSlotWidget extends StatelessWidget {
  final CardModel card;
  final double currentElixir;
  final bool isSelected;
  final bool isLocked;
  final VoidCallback? onTap;

  const CardSlotWidget({
    super.key,
    required this.card,
    required this.currentElixir,
    required this.isSelected,
    this.isLocked = false,
    this.onTap,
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

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        transform: Matrix4.translationValues(0, isSelected ? -7.0 : 0.0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          color: const Color(0xFF0F172A),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 2.8 : 2.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? const Color(0xFFFACC15).withAlpha(140)
                  : Colors.black.withAlpha(110),
              blurRadius: isSelected ? 10 : 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.5),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Ảnh chân dung 3D gốc (cacheWidth 256 giữ RAM nhẹ trên iPhone 6s)
              Image.asset(
                card.imageAsset,
                fit: BoxFit.cover,
                cacheWidth: 256,
                errorBuilder: (_, __, ___) => _FallbackCardArt(card: card),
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
                        Colors.black.withAlpha(215),
                      ],
                    ),
                  ),
                ),
              ),

              // Viền bóng nhẹ phía trên
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withAlpha(75),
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
                bottom: 2.5,
                child: Text(
                  card.shortName,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                    shadows: [
                      Shadow(
                        color: Colors.black.withAlpha(240),
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),

              // Lớp mờ tiến trình hồi Elixir khi chưa đủ tiền
              if (!affordable)
                Positioned.fill(
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Container(color: Colors.black.withAlpha(110)),
                      FractionallySizedBox(
                        widthFactor: 1.0,
                        heightFactor: 1.0 - fillRatio,
                        child: Container(color: Colors.black.withAlpha(90)),
                      ),
                    ],
                  ),
                ),

              // Huy hiệu giọt Elixir bóng loáng góc trên trái
              Positioned(
                top: 2.5,
                left: 2.5,
                child: ElixirCostBadge(
                  cost: card.elixir,
                  active: affordable,
                  size: 20,
                ),
              ),
            ],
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
      width: 50,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFF475569), width: 1.4),
      ),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'NEXT',
            style: TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: card.frameColor, width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5.5),
              child: Image.asset(
                card.imageAsset,
                fit: BoxFit.cover,
                cacheWidth: 128,
                errorBuilder: (_, __, ___) => _FallbackCardArt(card: card),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.water_drop_rounded,
                size: 9,
                color: Color(0xFFE879F9),
              ),
              Text(
                '${card.elixir}',
                style: const TextStyle(
                  color: Color(0xFFF5D0FE),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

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
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: active
              ? const [Color(0xFFE879F9), Color(0xFF7E22CE)]
              : const [Color(0xFF64748B), Color(0xFF334155)],
        ),
        border: Border.all(color: Colors.white, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(140),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        '$cost',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.56,
          fontWeight: FontWeight.w900,
          height: 1.0,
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
