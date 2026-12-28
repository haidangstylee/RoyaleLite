import 'package:flutter/material.dart';

import '../models/card_catalog.dart';
import '../models/game_state.dart';

class ResultOverlay extends StatefulWidget {
  final GameMode mode;
  final MatchResult result;
  final String reason;
  final int playerCrowns;
  final int aiCrowns;
  final AiDifficulty difficulty;
  final String opponentName;
  final String opponentBadge;
  final String opponentStyle;
  final List<String> aiDeckIds;
  final String opponent2Name;
  final String opponent2Badge;
  final String opponent2Style;
  final List<String> ai2DeckIds;
  final String allyName;
  final String allyBadge;
  final String allyStyle;
  final List<String> allyDeckIds;
  final VoidCallback onRematch;
  final VoidCallback onExitHome;

  const ResultOverlay({
    super.key,
    this.mode = GameMode.oneVsOne,
    required this.result,
    required this.reason,
    required this.playerCrowns,
    required this.aiCrowns,
    required this.difficulty,
    this.opponentName = 'AI',
    this.opponentBadge = '⚔',
    this.opponentStyle = '',
    this.aiDeckIds = const [],
    this.opponent2Name = '',
    this.opponent2Badge = '',
    this.opponent2Style = '',
    this.ai2DeckIds = const [],
    this.allyName = '',
    this.allyBadge = '',
    this.allyStyle = '',
    this.allyDeckIds = const [],
    required this.onRematch,
    required this.onExitHome,
  });

  @override
  State<ResultOverlay> createState() => _ResultOverlayState();
}

class _ResultOverlayState extends State<ResultOverlay> {
  int _deckTab = 0; // 0: Địch 1, 1: Địch 2, 2: Đồng đội

  @override
  Widget build(BuildContext context) {
    final isTwoVsTwo = widget.mode == GameMode.twoVsTwo;
    final isAiVsAi = widget.mode == GameMode.aiVsAi;
    final (title, accent) = isAiVsAi
        ? switch (widget.result) {
            MatchResult.playerWin => (
                '${widget.allyName.toUpperCase()} THẮNG!',
                const Color(0xFF38BDF8),
              ),
            MatchResult.aiWin => (
                '${widget.opponentName.toUpperCase()} THẮNG!',
                const Color(0xFFF87171),
              ),
            MatchResult.draw => ('HÒA NHAU!', const Color(0xFF93C5FD)),
          }
        : switch (widget.result) {
            MatchResult.playerWin => ('CHIẾN THẮNG!', const Color(0xFFFACC15)),
            MatchResult.aiWin => ('THẤT BẠI!', const Color(0xFFF87171)),
            MatchResult.draw => ('HÒA NHAU!', const Color(0xFF93C5FD)),
          };

    final deckList = isTwoVsTwo
        ? (_deckTab == 1
            ? widget.ai2DeckIds
            : _deckTab == 2
                ? widget.allyDeckIds
                : widget.aiDeckIds)
        : isAiVsAi
            ? (_deckTab == 2 ? widget.allyDeckIds : widget.aiDeckIds)
            : widget.aiDeckIds;
    final deckTitle = isTwoVsTwo
        ? (_deckTab == 1
            ? 'ĐỊCH 2: ${widget.opponent2Badge} ${widget.opponent2Name}'
            : _deckTab == 2
                ? 'ĐỒNG ĐỘI: ${widget.allyBadge} ${widget.allyName}'
                : 'ĐỊCH 1: ${widget.opponentBadge} ${widget.opponentName}')
        : isAiVsAi
            ? (_deckTab == 2
                ? 'AI XANH: ${widget.allyBadge} ${widget.allyName}'
                : 'AI ĐỎ: ${widget.opponentBadge} ${widget.opponentName}')
            : 'BÀI ĐỐI THỦ (${deckList.length} LÁ)';

    return Container(
      color: Colors.black.withAlpha(180),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 336, maxHeight: 600),
        child: Container(
          padding: const EdgeInsets.all(16),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isTwoVsTwo || isAiVsAi) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: isAiVsAi
                              ? const Color(0xFFC084FC)
                              : const Color(0xFFFACC15),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          isAiVsAi ? 'AI vs AI' : '2v2',
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accent,
                          fontSize: isAiVsAi ? 18 : 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  widget.reason,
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
                    isTwoVsTwo
                        ? 'Bạn + ${widget.allyBadge} ${widget.allyName}  VS  ${widget.opponentBadge} ${widget.opponentName} + ${widget.opponent2Badge} ${widget.opponent2Name}'
                        : isAiVsAi
                            ? '${widget.allyBadge} ${widget.allyName}  VS  ${widget.opponentBadge} ${widget.opponentName}'
                            : widget.opponentStyle.isEmpty
                                ? '${widget.opponentBadge} ${widget.opponentName} • ${widget.difficulty.label}'
                                : '${widget.opponentBadge} ${widget.opponentName} • ${widget.opponentStyle} • ${widget.difficulty.label}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFFDE68A),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ResultCrownBox(
                      label: isTwoVsTwo
                          ? 'ĐỘI XANH'
                          : isAiVsAi
                              ? '${widget.allyBadge} ${widget.allyName}'
                              : 'BẠN',
                      crowns: widget.playerCrowns,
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
                      label: isTwoVsTwo
                          ? 'ĐỘI ĐỎ'
                          : '${widget.opponentBadge} ${widget.opponentName}',
                      crowns: widget.aiCrowns,
                      color: const Color(0xFFDC2626),
                    ),
                  ],
                ),
                if (widget.aiDeckIds.isNotEmpty) ...[
                  const SizedBox(height: 11),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A).withAlpha(190),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (_deckTab == 2 && isTwoVsTwo)
                            ? const Color(0xFF38BDF8).withAlpha(155)
                            : const Color(0xFFEF4444).withAlpha(140),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isTwoVsTwo || isAiVsAi) ...[
                          Row(
                            children: [
                              Expanded(
                                child: _DeckTabButton(
                                  label: isAiVsAi ? 'AI Đỏ' : 'Địch 1',
                                  selected: _deckTab == 0,
                                  color: const Color(0xFFEF4444),
                                  onTap: () => setState(() => _deckTab = 0),
                                ),
                              ),
                              if (isTwoVsTwo) ...[
                                const SizedBox(width: 4),
                                Expanded(
                                  child: _DeckTabButton(
                                    label: 'Địch 2',
                                    selected: _deckTab == 1,
                                    color: const Color(0xFFF97316),
                                    onTap: () => setState(() => _deckTab = 1),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 4),
                              Expanded(
                                child: _DeckTabButton(
                                  label: isAiVsAi ? 'AI Xanh' : 'Đồng đội',
                                  selected: _deckTab == 2,
                                  color: const Color(0xFF38BDF8),
                                  onTap: () => setState(() => _deckTab = 2),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                        Text(
                          deckTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: (_deckTab == 2 && (isTwoVsTwo || isAiVsAi))
                                ? const Color(0xFF7DD3FC)
                                : const Color(0xFFFCA5A5),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: deckList.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 6,
                            mainAxisSpacing: 6,
                            childAspectRatio: 1.0,
                          ),
                          itemBuilder: (context, idx) {
                            final card = CardCatalog.byId(deckList[idx]);
                            return Container(
                              padding: const EdgeInsets.only(bottom: 3.0),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: Color.lerp(
                                      card.frameColor,
                                      Colors.black,
                                      0.52,
                                    ) ??
                                    const Color(0xFF0F172A),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black54,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Container(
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
                                            gradient: const LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                Color(0xFFF5D0FE),
                                                Color(0xFF7E22CE),
                                              ],
                                            ),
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
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: widget.onRematch,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(
                      isTwoVsTwo
                          ? 'Đấu lại 2v2 (bộ bài mới)'
                          : 'Đấu lại (bộ bài AI mới)',
                      style: const TextStyle(fontWeight: FontWeight.w900),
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
                    onPressed: widget.onExitHome,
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

class _DeckTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _DeckTabButton({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 3.5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: selected ? Colors.white : const Color(0xFF475569),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
            fontSize: 9.5,
            fontWeight: FontWeight.w900,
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
