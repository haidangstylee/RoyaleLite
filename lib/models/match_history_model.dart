import 'dart:convert';

import 'game_state.dart';

class MatchHistoryEntry {
  final int timestampMs;
  final GameMode mode;
  final MatchResult result;
  final int playerCrowns;
  final int aiCrowns;
  final String opponentId;
  final String opponentName;
  final String opponentBadge;
  final String opponentStyle;
  final String opponent2Name;
  final String opponent2Badge;
  final String opponent2Style;
  final String allyName;
  final String allyBadge;
  final String allyStyle;
  final AiDifficulty difficulty;
  final List<String> playerDeckIds;
  final List<String> allyDeckIds;
  final List<String> aiDeckIds;
  final List<String> ai2DeckIds;
  final String reason;

  const MatchHistoryEntry({
    required this.timestampMs,
    this.mode = GameMode.oneVsOne,
    required this.result,
    required this.playerCrowns,
    required this.aiCrowns,
    required this.opponentId,
    required this.opponentName,
    required this.opponentBadge,
    required this.opponentStyle,
    this.opponent2Name = '',
    this.opponent2Badge = '',
    this.opponent2Style = '',
    this.allyName = '',
    this.allyBadge = '',
    this.allyStyle = '',
    required this.difficulty,
    required this.playerDeckIds,
    this.allyDeckIds = const [],
    required this.aiDeckIds,
    this.ai2DeckIds = const [],
    required this.reason,
  });

  bool get isTwoVsTwo => mode == GameMode.twoVsTwo;

  Map<String, dynamic> toJson() => {
        't': timestampMs,
        'm': mode.index,
        'r': result.index,
        'pc': playerCrowns,
        'ac': aiCrowns,
        'oid': opponentId,
        'on': opponentName,
        'ob': opponentBadge,
        'os': opponentStyle,
        'o2n': opponent2Name,
        'o2b': opponent2Badge,
        'o2s': opponent2Style,
        'an': allyName,
        'ab': allyBadge,
        'as': allyStyle,
        'd': difficulty.index,
        'pd': playerDeckIds,
        'ald': allyDeckIds,
        'ad': aiDeckIds,
        'a2d': ai2DeckIds,
        'rs': reason,
      };

  static MatchHistoryEntry? fromJsonString(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final mIdx = ((m['m'] as int?) ?? 0).clamp(0, GameMode.values.length - 1);
      final rIdx = (m['r'] as int).clamp(0, MatchResult.values.length - 1);
      final dIdx = (m['d'] as int).clamp(0, AiDifficulty.values.length - 1);
      return MatchHistoryEntry(
        timestampMs: m['t'] as int,
        mode: GameMode.values[mIdx],
        result: MatchResult.values[rIdx],
        playerCrowns: m['pc'] as int,
        aiCrowns: m['ac'] as int,
        opponentId: (m['oid'] as String?) ?? 'tran_kien',
        opponentName: (m['on'] as String?) ?? 'AI',
        opponentBadge: (m['ob'] as String?) ?? '⚔',
        opponentStyle: (m['os'] as String?) ?? '',
        opponent2Name: (m['o2n'] as String?) ?? '',
        opponent2Badge: (m['o2b'] as String?) ?? '',
        opponent2Style: (m['o2s'] as String?) ?? '',
        allyName: (m['an'] as String?) ?? '',
        allyBadge: (m['ab'] as String?) ?? '',
        allyStyle: (m['as'] as String?) ?? '',
        difficulty: AiDifficulty.values[dIdx],
        playerDeckIds: List<String>.from(m['pd'] as List),
        allyDeckIds: m['ald'] is List
            ? List<String>.from(m['ald'] as List)
            : const [],
        aiDeckIds: List<String>.from(m['ad'] as List),
        ai2DeckIds: m['a2d'] is List
            ? List<String>.from(m['a2d'] as List)
            : const [],
        reason: (m['rs'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  String toJsonString() => jsonEncode(toJson());
}
