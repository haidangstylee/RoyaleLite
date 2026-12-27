import 'package:flutter/material.dart';

import '../models/game_state.dart';

class ResultOverlay extends StatelessWidget {
  final MatchResult result;
  final String reason;
  final int playerCrowns;
  final int aiCrowns;
  final AiDifficulty difficulty;
  final VoidCallback onRematch;
  final VoidCallback onExitHome;

  const ResultOverlay({
    super.key,
    required this.result,
    required this.reason,
    required this.playerCrowns,
    required this.aiCrowns,
    required this.difficulty,
    required this.onRematch,
    required this.onExitHome,
  });

  @override
  Widget build(BuildContext context) {
    final (title, accent) = switch (result) {
      MatchResult.playerWin => ('CHIẾN THẮNG!', const Color(0xFFFACC15)),
      MatchResult.aiWin => ('THẤT BẠI!', const Color(0xFFF87171)),
      MatchResult.draw => ('HÒA NHAU!', const Color(0xFF93C5FD)),
    };

    return Container(
      color: Colors.black.withAlpha(175),
      alignment: Alignment.center,
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent, width: 2.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                color: accent,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              reason,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ResultCrownBox(
                  label: 'BẠN',
                  crowns: playerCrowns,
                  color: const Color(0xFF2563EB),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    'VS',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                _ResultCrownBox(
                  label: 'AI (${difficulty.label})',
                  crowns: aiCrowns,
                  color: const Color(0xFFDC2626),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onRematch,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Đấu lại (bộ bài AI mới)'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: const Color(0xFF0F172A),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onExitHome,
                icon: const Icon(Icons.home_rounded),
                label: const Text('Về màn hình chính'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF64748B)),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultCrownBox extends StatelessWidget {
  final String label;
  final int crowns;
  final Color color;

  const _ResultCrownBox({
    required this.label,
    required this.crowns,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) {
              return Icon(
                Icons.emoji_events_rounded,
                size: 18,
                color: i < crowns
                    ? const Color(0xFFFACC15)
                    : const Color(0xFF475569),
              );
            }),
          ),
        ],
      ),
    );
  }
}
