import 'emote_model.dart';

enum AiDifficulty { easy, medium, hard }

extension AiDifficultyX on AiDifficulty {
  String get label {
    switch (this) {
      case AiDifficulty.easy:
        return 'Dễ';
      case AiDifficulty.medium:
        return 'Trung bình';
      case AiDifficulty.hard:
        return 'Khó';
    }
  }

  String get description {
    switch (this) {
      case AiDifficulty.easy:
        return 'Phản ứng vừa phải (0.9x Elixir), phòng thủ cơ bản';
      case AiDifficulty.medium:
        return 'Tăng tốc mạnh (1.15x Elixir), khắc chế & phản công nhanh';
      case AiDifficulty.hard:
        return 'Siêu khó x3–x4 (1.32x Elixir), phản ứng 0.24s & combo chuẩn';
    }
  }

  /// Độ khó tăng mạnh gấp ~3–4 lần so với bản đầu
  double get elixirRateMultiplier {
    switch (this) {
      case AiDifficulty.easy:
        return 0.90;
      case AiDifficulty.medium:
        return 1.15;
      case AiDifficulty.hard:
        return 1.32;
    }
  }

  /// Tốc độ phản ứng AI (giây)
  double get reactionInterval {
    switch (this) {
      case AiDifficulty.easy:
        return 1.45;
      case AiDifficulty.medium:
        return 0.60;
      case AiDifficulty.hard:
        return 0.24;
    }
  }
}

enum MatchPhase { regular, doubleElixir, overtime, tiebreaker, ended }

enum MatchResult { playerWin, aiWin, draw }

class HudSnapshot {
  final double playerElixir;
  final double remainingSeconds;
  final MatchPhase phase;
  final bool isDoubleElixir;
  final bool isPaused;
  final int playerCrowns;
  final int aiCrowns;
  final List<String> handCardIds;
  final String nextCardId;
  final int? selectedHandIndex;
  final String? bannerText;
  final MatchResult? result;
  final String resultReason;
  final ActiveEmote? playerEmote;
  final ActiveEmote? aiEmote;
  final double emoteCooldown;
  final String opponentName;
  final String opponentBadge;
  final String opponentStyle;
  final List<String> aiDeckIds;

  const HudSnapshot({
    required this.playerElixir,
    required this.remainingSeconds,
    required this.phase,
    required this.isDoubleElixir,
    required this.isPaused,
    required this.playerCrowns,
    required this.aiCrowns,
    required this.handCardIds,
    required this.nextCardId,
    required this.selectedHandIndex,
    required this.bannerText,
    required this.result,
    required this.resultReason,
    this.playerEmote,
    this.aiEmote,
    this.emoteCooldown = 0.0,
    this.opponentName = 'AI',
    this.opponentBadge = '⚔',
    this.opponentStyle = '',
    this.aiDeckIds = const [],
  });
}
