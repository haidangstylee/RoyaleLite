import 'package:flutter/material.dart';

import '../models/card_catalog.dart';
import '../models/game_state.dart';

class ResultOverlay extends StatelessWidget {
  final MatchResult result;
  final String reason;
  final int playerCrowns;
  final int aiCrowns;
  final AiDifficulty difficulty;
  final String opponentName;
  final String opponentBadge;
  final String opponentStyle;
  final List<String> aiDeckIds;
  final VoidCallback onRematch;
  final VoidCallback onExitHome;

  const ResultOverlay({
    super.key,
    required this.result,
    required this.reason,
    required this.playerCrowns,
    required this.aiCrowns,
    required this.difficulty,
    this.opponentName = 'AI',
    this.opponentBadge = '⚔',
    this.opponentStyle = '',
    this.aiDeckIds = const [],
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
      color: Colors.black.withAlpha(180),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 332, maxHeight: 580),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF283C6E), Color(0xFF15203B)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent, width: 2.5),
            boxShadow: const [
              BoxShadow(color: Color(0xFF090D16), offset: Offset(0, 6)),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: accent,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reason,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withAlpha(185),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF475569)),
                  ),
                  child: Text(
                    opponentStyle.isEmpty
                        ? '$opponentBadge $opponentName • ${difficulty.label}'
                        : '$opponentBadge $opponentName • $opponentStyle • ${difficulty.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFFDE68A),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ResultCrownBox(
                      label: 'BẠN',
                      crowns: playerCrowns,
                      color: const Color(0xFF2563EB),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'VS',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    _ResultCrownBox(
                      label: '$opponentBadge $opponentName',
                      crowns: aiCrowns,
                      color: const Color(0xFFDC2626),
                    ),
                  ],
                ),
                if (aiDeckIds.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A).withAlpha(190),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withAlpha(140),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BÀI ĐỐI THỦ (${aiDeckIds.length} LÁ)',
                          style: const TextStyle(
                            color: Color(0xFFFCA5A5),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 6),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: aiDeckIds.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 6,
                            mainAxisSpacing: 6,
                            childAspectRatio: 1.0,
                          ),
                          itemBuilder: (context, idx) {
                            final card = CardCatalog.byId(aiDeckIds[idx]);
                            return Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: card.frameColor,
                                  width: 1.4,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(5.5),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      card.imageAsset,
                                      fit: BoxFit.cover,
                                      cacheWidth: 96,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: card.primaryColor,
                                        alignment: Alignment.center,
                                        child: Text(
                                          card.glyph,
                                          style: TextStyle(
                                            color: card.secondaryColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 1.5,
                                      left: 1.5,
                                      child: Container(
                                        width: 14,
                                        height: 14,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF9333EA),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 0.8,
                                          ),
                                        ),
                                        child: Text(
                                          '${card.elixir}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 8,
                                            fontWeight: FontWeight.w900,
                                            height: 1.0,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: 0,
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        color: Colors.black.withAlpha(175),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                          vertical: 1.5,
                                        ),
                                        child: Text(
                                          card.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 7.4,
                                            fontWeight: FontWeight.w800,
                                            height: 1.0,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onRematch,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text(
                      'Đấu lại (bộ bài AI mới)',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: const Color(0xFF0F172A),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onExitHome,
                    icon: const Icon(Icons.home_rounded),
                    label: const Text('Về màn hình chính'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF64748B)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
      width: 106,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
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
