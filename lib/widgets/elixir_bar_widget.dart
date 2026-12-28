import 'package:flutter/material.dart';

import '../engine/arena_constants.dart';

class ElixirBarWidget extends StatelessWidget {
  final double elixir;
  final bool isDoubleElixir;

  const ElixirBarWidget({
    super.key,
    required this.elixir,
    required this.isDoubleElixir,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = elixir.clamp(0.0, ArenaConstants.maxElixir);
    final intVal = clamped.floor();
    final ratio = clamped / ArenaConstants.maxElixir;

    final isFull = clamped >= ArenaConstants.maxElixir - 0.05;

    return Container(
      height: 20,
      padding: const EdgeInsets.only(bottom: 2.0),
      decoration: BoxDecoration(
        color: isFull || isDoubleElixir
            ? const Color(0xFF78350F)
            : const Color(0xFF2E1065),
        borderRadius: BorderRadius.circular(13),
        boxShadow: [
          const BoxShadow(color: Colors.black54, offset: Offset(0, 2.5)),
          if (isFull)
            BoxShadow(
              color: const Color(0xFFFDE047).withAlpha(155),
              blurRadius: 9,
            ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1026),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isFull || isDoubleElixir
                ? const Color(0xFFFDE047)
                : const Color(0xFFA855F7),
            width: isFull ? 2.2 : 1.7,
          ),
        ),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: FractionallySizedBox(
                widthFactor: ratio,
                heightFactor: 1.0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDoubleElixir
                          ? const [
                              Color(0xFFF9A8D4),
                              Color(0xFFEC4899),
                              Color(0xFF9F1239),
                            ]
                          : const [
                              Color(0xFFF0ABFC),
                              Color(0xFFC026D3),
                              Color(0xFF6B21A8),
                            ],
                    ),
                  ),
                ),
              ),
            ),
            // Dải bóng kính phản quang 2.5D phía trên chất lỏng Elixir
            Positioned(
              top: 2,
              left: 6,
              right: 6,
              height: 5.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(82),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Row(
              children: List.generate(10, (i) {
                return Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      border: i == 0
                          ? null
                          : Border(
                              left: BorderSide(
                                color: Colors.black.withAlpha(90),
                                width: 1.0,
                              ),
                            ),
                    ),
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 16,
                        height: 16,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFF5D0FE), Color(0xFF7E22CE)],
                          ),
                          border: Border.all(color: Colors.white, width: 1.0),
                        ),
                        child: const Icon(
                          Icons.water_drop_rounded,
                          size: 10,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$intVal / 10',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.2,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          shadows: [
                            Shadow(color: Colors.black87, offset: Offset(0, 1)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (isDoubleElixir)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5.5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFDE047), Color(0xFFF59E0B)],
                        ),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white, width: 0.8),
                      ),
                      child: const Text(
                        'x2',
                        style: TextStyle(
                          color: Color(0xFF451A03),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
