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

    return Container(
      height: 22,
      decoration: BoxDecoration(
        color: const Color(0xFF1E1B2E),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: isDoubleElixir
              ? const Color(0xFFFACC15)
              : const Color(0xFF6D28D9),
          width: 1.5,
        ),
      ),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9.5),
            child: FractionallySizedBox(
              widthFactor: ratio,
              heightFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDoubleElixir
                        ? const [Color(0xFFC026D3), Color(0xFFF43F5E)]
                        : const [Color(0xFF9333EA), Color(0xFFE879F9)],
                  ),
                ),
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
