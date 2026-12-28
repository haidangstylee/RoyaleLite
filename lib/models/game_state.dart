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
        return 'Elixir chậm hơn 20%, thả ngẫu nhiên 2 làn';
      case AiDifficulty.medium:
        return 'Elixir ngang bằng, ưu tiên phòng thủ làn bị đánh';
      case AiDifficulty.hard:
        return 'Khắc chế thông minh, biết ghép combo Tank + tầm xa';
    }
  }

  double get elixirRateMultiplier {
    switch (this) {
      case AiDifficulty.easy:
        return 0.80;
      case AiDifficulty.medium:
        return 1.00;
      case AiDifficulty.hard:
        return 1.00;
    }
  }

  double get reactionInterval {
    switch (this) {
      case AiDifficulty.easy:
        return 2.60;
      case AiDifficulty.medium:
        return 1.35;
      case AiDifficulty.hard:
        return 0.68;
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
  });
}
