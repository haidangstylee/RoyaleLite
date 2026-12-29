import 'emote_model.dart';

enum AiDifficulty { medium, hard, superHard }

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
        return 'Solo 1v1 đối đầu 1 trong 20 nhân vật AI';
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
      case AiDifficulty.medium:
        return 'Trung bình';
      case AiDifficulty.hard:
        return 'Khó';
      case AiDifficulty.superHard:
        return 'Siêu khó';
    }
  }

  String get description {
    switch (this) {
      case AiDifficulty.medium:
        return 'Dầu 1.00x • HP trụ 1.10x • ST trụ 1.00x • Trễ 1.10s';
      case AiDifficulty.hard:
        return 'Dầu +10% (1.10x) • HP trụ 1.25x • ST trụ +10% • Trễ 0.80s';
      case AiDifficulty.superHard:
        return 'Dầu +15% (1.15x) • HP trụ 1.55x • ST trụ +15% • Trễ 0.55s';
    }
  }

  /// Trung bình ngang bạn (1.00×), Khó +10% (1.10×), Siêu khó +15% (1.15×)
  double get elixirRateMultiplier {
    switch (this) {
      case AiDifficulty.medium:
        return 1.00;
      case AiDifficulty.hard:
        return 1.10;
      case AiDifficulty.superHard:
        return 1.15;
    }
  }

  /// Độ trễ tối thiểu sau khi đối thủ vừa thả bài (giây)
  double get counterDeployDelay {
    switch (this) {
      case AiDifficulty.medium:
        return 1.10;
      case AiDifficulty.hard:
        return 0.80;
      case AiDifficulty.superHard:
        return 0.55;
    }
  }

  /// Máu trụ AI địch tăng theo độ khó để tăng thử thách công bằng
  double get enemyTowerHpMultiplier {
    switch (this) {
      case AiDifficulty.medium:
        return 1.10;
      case AiDifficulty.hard:
        return 1.25;
      case AiDifficulty.superHard:
        return 1.55;
    }
  }

  /// Hệ số sát thương trụ của AI địch (Trung bình 1.0×, Khó +10%, Siêu khó +15%)
  double get enemyTowerDamageMultiplier {
    switch (this) {
      case AiDifficulty.medium:
        return 1.00;
      case AiDifficulty.hard:
        return 1.10;
      case AiDifficulty.superHard:
        return 1.15;
    }
  }

  /// Tốc độ phản ứng AI (giây — thêm độ trễ tự nhiên giống người chơi)
  double get reactionInterval {
    switch (this) {
      case AiDifficulty.medium:
        return 0.72;
      case AiDifficulty.hard:
        return 0.45;
      case AiDifficulty.superHard:
        return 0.30;
    }
  }
}

const bool kBuildForIpadMini6 = bool.fromEnvironment('IPAD_MINI_6');

enum GraphicsQuality { standard, high, ultra }

extension GraphicsQualityX on GraphicsQuality {
  String get label {
    switch (this) {
      case GraphicsQuality.standard:
        return 'Tiêu chuẩn';
      case GraphicsQuality.high:
        return 'Cao';
      case GraphicsQuality.ultra:
        return 'Ultra';
    }
  }

  String get hint {
    switch (this) {
      case GraphicsQuality.standard:
        return 'Tối ưu nhẹ nhất cho iPhone 6s (60fps ổn định)';
      case GraphicsQuality.high:
        return 'Thêm hạt thời tiết, cá sông và ánh sáng dịu';
      case GraphicsQuality.ultra:
        return 'Tối đa hiệu ứng, quầng sáng & mật độ cho iPad mini 6';
    }
  }

  int get maxParticles {
    switch (this) {
      case GraphicsQuality.standard:
        return 340;
      case GraphicsQuality.high:
        return 540;
      case GraphicsQuality.ultra:
        return 760;
    }
  }

  int get maxEffects {
    switch (this) {
      case GraphicsQuality.standard:
        return 130;
      case GraphicsQuality.high:
        return 185;
      case GraphicsQuality.ultra:
        return 240;
    }
  }

  int get maxDecals {
    switch (this) {
      case GraphicsQuality.standard:
        return 34;
      case GraphicsQuality.high:
        return 48;
      case GraphicsQuality.ultra:
        return 64;
    }
  }

  int get maxFloatingTexts {
    switch (this) {
      case GraphicsQuality.standard:
        return 44;
      case GraphicsQuality.high:
        return 54;
      case GraphicsQuality.ultra:
        return 64;
    }
  }

  int get sandCap {
    switch (this) {
      case GraphicsQuality.standard:
        return 280;
      case GraphicsQuality.high:
        return 420;
      case GraphicsQuality.ultra:
        return 560;
    }
  }

  double get weatherFactor {
    switch (this) {
      case GraphicsQuality.standard:
        return 1.0;
      case GraphicsQuality.high:
        return 1.75;
      case GraphicsQuality.ultra:
        return 2.6;
    }
  }

  int get riverFishCount {
    switch (this) {
      case GraphicsQuality.standard:
        return 5;
      case GraphicsQuality.high:
        return 7;
      case GraphicsQuality.ultra:
        return 9;
    }
  }

  int get jumpingFishCount {
    switch (this) {
      case GraphicsQuality.standard:
        return 2;
      case GraphicsQuality.high:
        return 3;
      case GraphicsQuality.ultra:
        return 4;
    }
  }

  bool get richGlow => this != GraphicsQuality.standard;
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
  final int? allyIntentHandIndex;
  final int? aiIntentHandIndex;
  final List<String> aiHandCardIds;
  final String aiNextCardId;
  final int? selectedHandIndex;
  final String? bannerText;
  final double introTimer;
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
    this.allyIntentHandIndex,
    this.aiIntentHandIndex,
    this.aiHandCardIds = const [],
    this.aiNextCardId = '',
    required this.selectedHandIndex,
    required this.bannerText,
    this.introTimer = 0.0,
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
