import 'package:flutter/material.dart';

import '../models/game_state.dart';

class HudOverlay extends StatelessWidget {
  final HudSnapshot snapshot;
  final AiDifficulty difficulty;
  final bool soundEnabled;
  final VoidCallback onToggleSound;
  final VoidCallback onPauseTap;

  const HudOverlay({
    super.key,
    required this.snapshot,
    required this.difficulty,
    required this.soundEnabled,
    required this.onToggleSound,
    required this.onPauseTap,
  });

  String _formatClock(double seconds) {
    if (snapshot.phase == MatchPhase.tiebreaker) return 'TIE';
    final total = seconds.ceil().clamp(0, 999);
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isTwoVsTwo = snapshot.mode == GameMode.twoVsTwo;
    final isAiVsAi = snapshot.mode == GameMode.aiVsAi;
    final isUrgent = snapshot.phase == MatchPhase.overtime ||
        snapshot.phase == MatchPhase.tiebreaker ||
        snapshot.isDoubleElixir;

    final phaseLabel = snapshot.phase == MatchPhase.tiebreaker
        ? 'TIEBREAK'
        : snapshot.phase == MatchPhase.overtime
            ? 'OVERTIME'
            : snapshot.isDoubleElixir
                ? 'x2 ELIXIR'
                : isAiVsAi
                    ? 'AI vs AI'
                    : isTwoVsTwo
                        ? '2v2 • ${difficulty.label}'
                        : 'AI • ${difficulty.label}';

    return Container(
      height: isTwoVsTwo ? 40 : 38,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF283C6E), Color(0xFF121C36)],
        ),
        border: Border(
          bottom: BorderSide(color: Color(0xFFFACC15), width: 1.8),
        ),
      ),
      child: Row(
        children: [
          _CrownBadge(count: snapshot.aiCrowns, isPlayer: false),
          const SizedBox(width: 4),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2.5),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withAlpha(170),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFFEF4444).withAlpha(160),
                  width: 1.0,
                ),
              ),
              child: isTwoVsTwo
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${snapshot.opponentBadge} ${snapshot.opponentName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.2,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          '${snapshot.opponent2Badge} ${snapshot.opponent2Name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFFCA5A5),
                            fontSize: 9.0,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${snapshot.opponentBadge} ${snapshot.opponentName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.2,
                            fontWeight: FontWeight.w900,
                            height: 1.08,
                          ),
                        ),
                        Text(
                          snapshot.opponentStyle.isEmpty
                              ? difficulty.label
                              : snapshot.opponentStyle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFFCA5A5),
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            height: 1.05,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
            decoration: BoxDecoration(
              color: isUrgent
                  ? const Color(0xFF7C2D12)
                  : const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isUrgent
                    ? const Color(0xFFFACC15)
                    : const Color(0xFF475569),
                width: 1.2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  phaseLabel,
                  style: TextStyle(
                    color: isUrgent
                        ? const Color(0xFFFDE047)
                        : const Color(0xFF94A3B8),
                    fontSize: 7.8,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
                Text(
                  _formatClock(snapshot.remainingSeconds),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w900,
                    height: 1.12,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (isTwoVsTwo || isAiVsAi) ...[
            const SizedBox(width: 4),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withAlpha(170),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF38BDF8).withAlpha(165),
                    width: 1.0,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${snapshot.allyBadge} ${snapshot.allyName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFBAE6FD),
                        fontSize: 9.0,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                      ),
                    ),
                    if (isAiVsAi)
                      Text(
                        snapshot.allyStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF7DD3FC),
                          fontSize: 7.8,
                          fontWeight: FontWeight.w700,
                          height: 1.05,
                        ),
                      )
                    else ...[
                      const SizedBox(height: 2.5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: Container(
                          height: 5.5,
                          color: const Color(0xFF1E293B),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor:
                                (snapshot.allyElixir / 10.0).clamp(0.0, 1.0),
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFC084FC),
                                    Color(0xFF9333EA),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(width: 4),
          _CrownBadge(count: snapshot.playerCrowns, isPlayer: true),
          const SizedBox(width: 4),
          SizedBox(
            width: 28,
            height: 28,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: onToggleSound,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                  side: const BorderSide(color: Color(0xFF475569)),
                ),
              ),
              icon: Icon(
                soundEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                color: soundEnabled
                    ? const Color(0xFFFACC15)
                    : const Color(0xFF64748B),
                size: 15,
              ),
            ),
          ),
          const SizedBox(width: 3),
          SizedBox(
            width: 28,
            height: 28,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: onPauseTap,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                  side: const BorderSide(color: Color(0xFF475569)),
                ),
              ),
              icon: Icon(
                snapshot.isPaused
                    ? Icons.play_arrow_rounded
                    : Icons.pause_rounded,
                color: Colors.white,
                size: 16.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CrownBadge extends StatelessWidget {
  final int count;
  final bool isPlayer;

  const _CrownBadge({required this.count, required this.isPlayer});

  @override
  Widget build(BuildContext context) {
    final top = isPlayer ? const Color(0xFF3B82F6) : const Color(0xFFEF4444);
    final bot = isPlayer ? const Color(0xFF1D4ED8) : const Color(0xFFB91C1C);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 3.5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bot],
        ),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFFDE047), width: 1.2),
        boxShadow: const [
          BoxShadow(color: Colors.black54, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            size: 12,
            color: Color(0xFFFACC15),
          ),
          const SizedBox(width: 1.5),
          Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}
