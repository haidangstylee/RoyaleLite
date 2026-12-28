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
      height: 24,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1026),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFull || isDoubleElixir
              ? const Color(0xFFFDE047)
              : const Color(0xFFA855F7),
          width: isFull ? 2.4 : 1.8,
        ),
        boxShadow: [
          const BoxShadow(color: Colors.black54, offset: Offset(0, 2)),
          if (isFull)
            BoxShadow(
              color: const Color(0xFFFDE047).withAlpha(140),
              blurRadius: 8,
            ),
        ],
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
                        ? const [Color(0xFFF472B6), Color(0xFFBE123C)]
                        : const [Color(0xFFE879F9), Color(0xFF7E22CE)],
                  ),
                ),
              ),
            ),
          ),
          // Dải bóng kính phản quang phía trên thanh Elixir
          Positioned(
            top: 2,
            left: 6,
            right: 6,
            height: 5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(65),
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
                              color: Colors.black.withAlpha(85),
                              width: 1.0,
                            ),
                          ),
                  ),
                ),
              );
            }),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.water_drop_rounded,
                      size: 13,
                      color: Color(0xFFF5D0FE),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '$intVal / 10',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
                if (isDoubleElixir)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFACC15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'x2',
                      style: TextStyle(
                        color: Color(0xFF0F172A),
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
    );
  }
}
