import 'package:flutter/material.dart';

import '../engine/storage_service.dart';
import '../models/ai_character.dart';
import '../models/card_catalog.dart';
import '../models/game_state.dart';
import '../models/match_history_model.dart';
import 'card_art_view.dart';

class StatsDialog extends StatefulWidget {
  final VoidCallback onClose;
  final int initialTab;

  const StatsDialog({
    super.key,
    required this.onClose,
    this.initialTab = 0,
  });

  @override
  State<StatsDialog> createState() => _StatsDialogState();
}

class _StatsDialogState extends State<StatsDialog> {
  late int _tabIndex;
  int? _expandedMatchIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withAlpha(170),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 344, maxHeight: 540),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF283C6E), Color(0xFF15203B)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFACC15), width: 2.2),
            boxShadow: const [
              BoxShadow(color: Color(0xFF090D16), offset: Offset(0, 6)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _TabPill(
                      icon: Icons.emoji_events_rounded,
                      label: 'Thống kê',
                      selected: _tabIndex == 0,
                      onTap: () => setState(() => _tabIndex = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ValueListenableBuilder<List<MatchHistoryEntry>>(
                      valueListenable: StorageService.instance.history,
                      builder: (context, items, _) {
                        final count = items
                            .where((e) => e.mode != GameMode.aiVsAi)
                            .length;
                        return _TabPill(
                          icon: Icons.history_rounded,
                          label: 'Lịch sử ($count/10)',
                          selected: _tabIndex == 1,
                          onTap: () => setState(() => _tabIndex = 1),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_tabIndex == 0) _buildStatsBody() else _buildHistoryBody(),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (_tabIndex == 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: StorageService.instance.resetStats,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFCA5A5),
                          side: const BorderSide(color: Color(0xFFEF4444)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Text(
                          'Đặt lại',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: widget.onClose,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: const Color(0xFF0F172A),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      child: const Text(
                        'Đóng',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsBody() {
    return Flexible(
      child: ValueListenableBuilder<PlayerStats>(
        valueListenable: StorageService.instance.stats,
        builder: (context, s, _) {
          final rows = s.byCharacter.entries.toList()
            ..sort((a, b) => b.value.total.compareTo(a.value.total));
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Chiến thắng',
                      value: '${s.wins}',
                      color: const Color(0xFF4ADE80),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _StatCard(
                      label: 'Thất bại',
                      value: '${s.losses}',
                      color: const Color(0xFFF87171),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _StatCard(
                      label: 'Tỉ lệ thắng',
                      value: '${s.winRate.toStringAsFixed(0)}%',
                      color: const Color(0xFF38BDF8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'ĐỐI ĐẦU THEO NHÂN VẬT (${rows.length}/${AiCharacterCatalog.all.length})',
                  style: const TextStyle(
                    color: Color(0xFFFDE68A),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              if (rows.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withAlpha(155),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: const Text(
                    'Chưa có dữ liệu đối đầu.\nHãy đấu vài trận để xem tỉ lệ thắng thua với từng nhân vật AI!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, idx) {
                      final entry = rows[idx];
                      final ch = AiCharacterCatalog.byId(entry.key);
                      final st = entry.value;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withAlpha(185),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: ch.color.withAlpha(140)),
                        ),
                        child: Row(
                          children: [
                            Text(ch.badge, style: const TextStyle(fontSize: 18)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          ch.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12.0,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${st.wins}W - ${st.losses}L${st.draws > 0 ? ' - ${st.draws}D' : ''}',
                                        style: const TextStyle(
                                          color: Color(0xFFCBD5E1),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${st.winRate.toStringAsFixed(0)}%',
                                        style: TextStyle(
                                          color: st.winRate >= 50
                                              ? const Color(0xFF4ADE80)
                                              : const Color(0xFFF87171),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: Container(
                                      height: 4.5,
                                      color: const Color(0xFF334155),
                                      child: FractionallySizedBox(
                                        alignment: Alignment.centerLeft,
                                        widthFactor:
                                            (st.winRate / 100.0).clamp(0.0, 1.0),
                                        child: Container(
                                          color: st.winRate >= 50
                                              ? const Color(0xFF4ADE80)
                                              : const Color(0xFFF87171),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHistoryBody() {
    return Flexible(
      child: ValueListenableBuilder<List<MatchHistoryEntry>>(
        valueListenable: StorageService.instance.history,
        builder: (context, entries, _) {
          final filtered = entries
              .where((e) => e.mode != GameMode.aiVsAi)
              .toList(growable: false);
          if (filtered.isEmpty) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withAlpha(155),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.history_toggle_off_rounded,
                    color: Color(0xFF64748B),
                    size: 34,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Chưa có trận đấu nào.\nĐấu xong hệ thống sẽ lưu 10 trận gần nhất!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            shrinkWrap: true,
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final e = filtered[idx];
              final expanded = _expandedMatchIndex == idx;
              return _HistoryCard(
                entry: e,
                expanded: expanded,
                onTap: () => setState(() {
                  _expandedMatchIndex = expanded ? null : idx;
                }),
              );
            },
          );
        },
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFDE047), Color(0xFFF59E0B)],
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                ),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color:
                selected ? const Color(0xFFFEF9C3) : const Color(0xFF475569),
            width: selected ? 1.8 : 1.2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected
                  ? const Color(0xFF451A03)
                  : const Color(0xFFCBD5E1),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected
                      ? const Color(0xFF451A03)
                      : const Color(0xFFE2E8F0),
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final MatchHistoryEntry entry;
  final bool expanded;
  final VoidCallback onTap;

  const _HistoryCard({
    required this.entry,
    required this.expanded,
    required this.onTap,
  });

  String _formatTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$hh:$mm $dd/$mo';
  }

  @override
  Widget build(BuildContext context) {
    final (badgeText, badgeColor) = switch (entry.result) {
      MatchResult.playerWin => ('THẮNG', const Color(0xFF22C55E)),
      MatchResult.aiWin => ('THUA', const Color(0xFFEF4444)),
      MatchResult.draw => ('HÒA', const Color(0xFF38BDF8)),
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withAlpha(200),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: badgeColor.withAlpha(155),
            width: 1.3,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badgeText,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (entry.isTwoVsTwo || entry.mode == GameMode.aiVsAi) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: entry.mode == GameMode.aiVsAi
                          ? const Color(0xFFC084FC)
                          : const Color(0xFFFACC15),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      entry.mode == GameMode.aiVsAi ? 'AI vs AI' : '2v2',
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 8.8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                Text(
                  '${entry.playerCrowns} - ${entry.aiCrowns} 👑',
                  style: const TextStyle(
                    color: Color(0xFFFDE047),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: const Color(0xFF475569)),
                  ),
                  child: Text(
                    entry.difficulty.label,
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  _formatTime(entry.timestampMs),
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Text(
                  entry.opponentBadge,
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    entry.isTwoVsTwo
                        ? '${entry.allyBadge}${entry.allyName} + Bạn  VS  ${entry.opponentBadge}${entry.opponentName} + ${entry.opponent2Badge}${entry.opponent2Name}'
                        : entry.mode == GameMode.aiVsAi
                            ? '${entry.allyBadge}${entry.allyName}  VS  ${entry.opponentBadge}${entry.opponentName}'
                            : entry.opponentStyle.isEmpty
                                ? entry.opponentName
                                : '${entry.opponentName} • ${entry.opponentStyle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.0,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(
                  expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: const Color(0xFF94A3B8),
                  size: 16,
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              entry.isTwoVsTwo
                  ? 'Bài địch 1 (${entry.opponentName}):'
                  : entry.mode == GameMode.aiVsAi
                      ? 'Bài AI Đỏ (${entry.opponentName}):'
                      : 'Bài đối thủ:',
              style: const TextStyle(
                color: Color(0xFFFCA5A5),
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            _MiniDeckRow(cardIds: entry.aiDeckIds),
            if (expanded) ...[
              if (entry.isTwoVsTwo && entry.ai2DeckIds.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Bài địch 2 (${entry.opponent2Name}):',
                  style: const TextStyle(
                    color: Color(0xFFFDBA74),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                _MiniDeckRow(cardIds: entry.ai2DeckIds),
              ],
              if (entry.isTwoVsTwo && entry.allyDeckIds.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Bài đồng đội (${entry.allyName}):',
                  style: const TextStyle(
                    color: Color(0xFF7DD3FC),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                _MiniDeckRow(cardIds: entry.allyDeckIds),
              ],
              const SizedBox(height: 6),
              Text(
                entry.mode == GameMode.aiVsAi
                    ? 'Bài AI Xanh (${entry.allyName}):'
                    : 'Bài của bạn:',
                style: const TextStyle(
                  color: Color(0xFF93C5FD),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              _MiniDeckRow(cardIds: entry.playerDeckIds),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniDeckRow extends StatelessWidget {
  final List<String> cardIds;

  const _MiniDeckRow({required this.cardIds});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: cardIds.map((id) {
        final card = CardCatalog.byId(id);
        return Expanded(
          child: AspectRatio(
            aspectRatio: 0.78,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: card.frameColor, width: 1.1),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3.8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CardArtView(card: card),
                    Positioned(
                      top: 1,
                      left: 1,
                      child: Container(
                        width: 11,
                        height: 11,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFF9333EA),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 0.6),
                        ),
                        child: Text(
                          '${card.elixir}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 6.5,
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
          ),
        );
      }).toList(),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withAlpha(185),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withAlpha(155), width: 1.3),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
