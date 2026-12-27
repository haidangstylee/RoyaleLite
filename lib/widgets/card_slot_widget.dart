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

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        transform: Matrix4.translationValues(0, isSelected ? -6.0 : 0.0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [card.primaryColor, card.primaryColor.withAlpha(205)],
          ),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFFACC15)
                : affordable
                    ? const Color(0xFFF8FAFC).withAlpha(200)
                    : const Color(0xFF475569),
            width: isSelected ? 2.6 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFFFACC15).withAlpha(110),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.5),
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _categoryIcon(card.category),
                        size: 14,
                        color: card.secondaryColor.withAlpha(230),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        card.glyph,
                        style: TextStyle(
                          color: card.secondaryColor,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        card.shortName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!affordable)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withAlpha(135),
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      widthFactor: 1.0,
                      heightFactor: 1.0 - fillRatio,
                      child: Container(color: Colors.black.withAlpha(60)),
                    ),
                  ),
                ),
              Positioned(
                top: 3,
                left: 3,
                child: Container(
                  width: 19,
                  height: 19,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: affordable
                        ? const Color(0xFF9333EA)
                        : const Color(0xFF334155),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.1),
                  ),
                  child: Text(
                    '${card.elixir}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                    ),
                  ),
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
      width: 48,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF475569), width: 1.2),
      ),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'NEXT',
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: card.primaryColor,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: card.secondaryColor, width: 1.2),
            ),
            child: Text(
              card.glyph,
              style: TextStyle(
                color: card.secondaryColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${card.elixir} E',
            style: const TextStyle(
              color: Color(0xFFE879F9),
              fontSize: 9.0,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

IconData _categoryIcon(CardCategory category) {
  switch (category) {
    case CardCategory.tank:
      return Icons.shield_rounded;
    case CardCategory.melee:
      return Icons.sports_martial_arts_rounded;
    case CardCategory.ranged:
      return Icons.my_location_rounded;
    case CardCategory.swarm:
      return Icons.groups_rounded;
    case CardCategory.flying:
      return Icons.air_rounded;
    case CardCategory.spell:
      return Icons.bolt_rounded;
  }
}
