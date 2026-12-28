import 'emote_model.dart';

enum AiDifficulty { easy, medium, hard }

enum GameMode { oneVsOne, twoVsTwo, aiVsAi }

extension GameModeX on GameMode {
  String get label {
    switch (this) {
      case GameMode.oneVsOne:
        return '1v1';
      case GameMode.twoVsTwo:
        return '2v2';
      case GameMode.aiVsAi:
        return 'AI vs AI';
    }
  }

  String get description {
    switch (this) {
      case GameMode.oneVsOne:
        return 'Solo 1v1 đối đầu 1 trong 10 nhân vật AI';
      case GameMode.twoVsTwo:
        return 'Bạn + 1 Đồng đội AI đấu 2 AI đối thủ (tháp +45% HP)';
      case GameMode.aiVsAi:
        return 'Xem 2 nhân vật AI tự động đấu với nhau trực tiếp';
    }
  }
}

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
  final GameMode mode;
  final double playerElixir;
  final double allyElixir;
  final double aiElixir;
  final double remainingSeconds;
  final MatchPhase phase;
  final bool isDoubleElixir;
  final bool isPaused;
  final bool showResultOverlay;
  final int playerCrowns;
  final int aiCrowns;
  final List<String> handCardIds;
  final String nextCardId;
  final List<String> allyHandCardIds;
  final String allyNextCardId;
  final List<String> aiHandCardIds;
  final String aiNextCardId;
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
  final String opponent2Name;
  final String opponent2Badge;
  final String opponent2Style;
  final List<String> ai2DeckIds;
  final String allyName;
  final String allyBadge;
  final String allyStyle;
  final List<String> allyDeckIds;

  const HudSnapshot({
    this.mode = GameMode.oneVsOne,
    required this.playerElixir,
    this.allyElixir = 0.0,
    this.aiElixir = 0.0,
    required this.remainingSeconds,
    required this.phase,
    required this.isDoubleElixir,
    required this.isPaused,
    this.showResultOverlay = false,
    required this.playerCrowns,
    required this.aiCrowns,
    required this.handCardIds,
    required this.nextCardId,
    this.allyHandCardIds = const [],
    this.allyNextCardId = '',
    this.aiHandCardIds = const [],
    this.aiNextCardId = '',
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
    this.opponent2Name = '',
    this.opponent2Badge = '',
    this.opponent2Style = '',
    this.ai2DeckIds = const [],
    this.allyName = '',
    this.allyBadge = '',
    this.allyStyle = '',
    this.allyDeckIds = const [],
  });
}
