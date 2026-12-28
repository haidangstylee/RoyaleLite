import 'dart:convert';

import 'game_state.dart';

class MatchHistoryEntry {
  final int timestampMs;
  final MatchResult result;
  final int playerCrowns;
  final int aiCrowns;
  final String opponentId;
  final String opponentName;
  final String opponentBadge;
  final String opponentStyle;
  final AiDifficulty difficulty;
  final List<String> playerDeckIds;
  final List<String> aiDeckIds;
  final String reason;

  const MatchHistoryEntry({
    required this.timestampMs,
    required this.result,
    required this.playerCrowns,
    required this.aiCrowns,
    required this.opponentId,
    required this.opponentName,
    required this.opponentBadge,
    required this.opponentStyle,
    required this.difficulty,
    required this.playerDeckIds,
    required this.aiDeckIds,
    required this.reason,
  });

  Map<String, dynamic> toJson() => {
        't': timestampMs,
        'r': result.index,
        'pc': playerCrowns,
        'ac': aiCrowns,
        'oid': opponentId,
        'on': opponentName,
        'ob': opponentBadge,
        'os': opponentStyle,
        'd': difficulty.index,
        'pd': playerDeckIds,
        'ad': aiDeckIds,
        'rs': reason,
      };

  static MatchHistoryEntry? fromJsonString(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final rIdx = (m['r'] as int).clamp(0, MatchResult.values.length - 1);
      final dIdx = (m['d'] as int).clamp(0, AiDifficulty.values.length - 1);
      return MatchHistoryEntry(
        timestampMs: m['t'] as int,
        result: MatchResult.values[rIdx],
        playerCrowns: m['pc'] as int,
        aiCrowns: m['ac'] as int,
        opponentId: (m['oid'] as String?) ?? 'tran_kien',
        opponentName: (m['on'] as String?) ?? 'AI',
        opponentBadge: (m['ob'] as String?) ?? '⚔',
        opponentStyle: (m['os'] as String?) ?? '',
        difficulty: AiDifficulty.values[dIdx],
        playerDeckIds: List<String>.from(m['pd'] as List),
        aiDeckIds: List<String>.from(m['ad'] as List),
        reason: (m['rs'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  String toJsonString() => jsonEncode(toJson());
}
