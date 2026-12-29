import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai/ai_memory.dart';
import '../models/arena_theme.dart';
import '../models/card_catalog.dart';
import '../models/game_state.dart';
import '../models/match_history_model.dart';
import '../models/player_banner.dart';
import '../models/tower_skin.dart';

class CharacterStats {
  final int wins;
  final int losses;
  final int draws;

  const CharacterStats({
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
  });

  int get total => wins + losses + draws;
  double get winRate => total > 0 ? (wins / total) * 100.0 : 0.0;

  Map<String, dynamic> toJson() => {'w': wins, 'l': losses, 'd': draws};

  static CharacterStats fromJson(dynamic raw) {
    if (raw is! Map<String, dynamic>) return const CharacterStats();
    return CharacterStats(
      wins: (raw['w'] as int?) ?? 0,
      losses: (raw['l'] as int?) ?? 0,
      draws: (raw['d'] as int?) ?? 0,
    );
  }
}

class PlayerStats {
  final int wins;
  final int losses;
  final int draws;
  final Map<String, CharacterStats> byCharacter;

  const PlayerStats({
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.byCharacter = const {},
  });

  int get totalMatches => wins + losses + draws;
  double get winRate =>
      totalMatches > 0 ? (wins / totalMatches) * 100.0 : 0.0;
}

/// Lưu trữ offline toàn bộ dữ liệu người chơi:
/// 3 ô bộ bài, kiểu tháp, độ khó AI, âm thanh, chế độ toàn màn hình & thống kê theo nhân vật.
class StorageService {
  StorageService._();

  static final StorageService instance = StorageService._();

  static const int deckSlotCount = 3;
  static const int maxHistoryCount = 10;

  static const List<List<String>> _defaultDecks = [
    [
      'giant',
      'knight',
      'valkyrie',
      'archers',
      'musketeer',
      'skeleton_army',
      'minions',
      'fireball',
    ],
    [
      'hog_rider',
      'ice_golem',
      'dart_goblin',
      'ice_wizard',
      'bats',
      'mini_pekka',
      'zap',
      'fireball',
    ],
    [
      'pekka',
      'prince',
      'dark_prince',
      'wizard',
      'baby_dragon',
      'balloon',
      'freeze',
      'rage',
    ],
  ];

  static const List<String> deckSlotLabels = [
    'Bộ 1 • Giant',
    'Bộ 2 • Hog Cycle',
    'Bộ 3 • P.E.K.K.A',
  ];

  SharedPreferences? _prefs;
  final List<List<String>> _decks =
      _defaultDecks.map((d) => List<String>.from(d)).toList();

  int activeSlot = 0;
  AiDifficulty difficulty = AiDifficulty.medium;
  GameMode gameMode = GameMode.oneVsOne;
  double bgmVolume = 0.30;
  double sfxVolume = 0.90;
  bool bgmEnabled = true;
  bool sfxEnabled = true;
  bool fullScreen = false;
  GraphicsQuality graphicsQuality =
      kBuildForIpadMini6 ? GraphicsQuality.ultra : GraphicsQuality.standard;
  String playerTowerSkinId = TowerSkinCatalog.defaultPlayerId;
  String opponentTowerSkinId = TowerSkinCatalog.defaultOpponentId;
  QueenTowerMode playerQueenMode = QueenTowerMode.classic;
  QueenTowerMode opponentQueenMode = QueenTowerMode.classic;
  String arenaThemeId = ArenaThemeCatalog.randomId;
  PlayerBannerConfig playerBanner = PlayerBannerCatalog.defaultConfig;

  final ValueNotifier<bool> fullScreenNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<GraphicsQuality> graphicsQualityNotifier =
      ValueNotifier<GraphicsQuality>(
    kBuildForIpadMini6 ? GraphicsQuality.ultra : GraphicsQuality.standard,
  );
  final ValueNotifier<String> arenaThemeIdNotifier =
      ValueNotifier<String>(ArenaThemeCatalog.randomId);
  final ValueNotifier<PlayerBannerConfig> playerBannerNotifier =
      ValueNotifier<PlayerBannerConfig>(PlayerBannerCatalog.defaultConfig);
  final ValueNotifier<PlayerStats> stats =
      ValueNotifier<PlayerStats>(const PlayerStats());
  final ValueNotifier<List<MatchHistoryEntry>> history =
      ValueNotifier<List<MatchHistoryEntry>>(const []);

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    final p = _prefs!;

    activeSlot = (p.getInt('active_deck_slot') ?? 0).clamp(0, deckSlotCount - 1);

    for (var i = 0; i < deckSlotCount; i++) {
      final saved = p.getStringList('deck_slot_$i');
      if (saved != null &&
          saved.length == CardCatalog.deckSize &&
          saved.every(_isValidCardId)) {
        _decks[i] = List<String>.from(saved);
      }
    }

    final diffIdx = p.getInt('ai_difficulty') ?? AiDifficulty.medium.index;
    difficulty =
        AiDifficulty.values[diffIdx.clamp(0, AiDifficulty.values.length - 1)];

    final modeIdx = p.getInt('game_mode') ?? GameMode.oneVsOne.index;
    gameMode = GameMode.values[modeIdx.clamp(0, GameMode.values.length - 1)];

    bgmVolume = (p.getDouble('bgm_volume') ?? 0.30).clamp(0.0, 1.0);
    sfxVolume = (p.getDouble('sfx_volume') ?? 0.90).clamp(0.0, 1.0);
    bgmEnabled = p.getBool('bgm_enabled') ?? true;
    sfxEnabled = p.getBool('sfx_enabled') ?? true;
    fullScreen = p.getBool('full_screen') ?? false;
    fullScreenNotifier.value = fullScreen;

    final savedGfx = p.getInt('graphics_quality');
    if (savedGfx != null) {
      graphicsQuality = GraphicsQuality
          .values[savedGfx.clamp(0, GraphicsQuality.values.length - 1)];
    } else {
      final view = WidgetsBinding.instance.platformDispatcher.views.first;
      final shortest =
          view.physicalSize.shortestSide / view.devicePixelRatio;
      graphicsQuality = (kBuildForIpadMini6 || shortest >= 600.0)
          ? GraphicsQuality.ultra
          : GraphicsQuality.standard;
    }
    graphicsQualityNotifier.value = graphicsQuality;

    final pSkin = p.getString('player_tower_skin');
    if (pSkin != null && TowerSkinCatalog.isValidId(pSkin)) {
      playerTowerSkinId = pSkin;
    }
    final oSkin = p.getString('opponent_tower_skin');
    if (oSkin != null && TowerSkinCatalog.isValidId(oSkin)) {
      opponentTowerSkinId = oSkin;
    }
    playerQueenMode = QueenTowerModeX.fromName(p.getString('player_queen_mode'));
    opponentQueenMode =
        QueenTowerModeX.fromName(p.getString('opponent_queen_mode'));

    final savedArena = p.getString('arena_theme_id');
    if (savedArena != null && ArenaThemeCatalog.isValidId(savedArena)) {
      arenaThemeId = savedArena;
      arenaThemeIdNotifier.value = savedArena;
    }

    final bBg = p.getString('banner_bg_id');
    final bFrame = p.getString('banner_frame_id');
    final bCard = p.getString('banner_card_id');
    final bTitle = p.getString('banner_title_id');
    playerBanner = PlayerBannerConfig(
      bgId: (bBg != null && PlayerBannerCatalog.isValidBg(bBg))
          ? bBg
          : PlayerBannerCatalog.defaultBgId,
      frameId: (bFrame != null && PlayerBannerCatalog.isValidFrame(bFrame))
          ? bFrame
          : PlayerBannerCatalog.defaultFrameId,
      cardId: (bCard != null && PlayerBannerCatalog.isValidCard(bCard))
          ? bCard
          : PlayerBannerCatalog.defaultCardId,
      titleId: (bTitle != null && PlayerBannerCatalog.isValidTitle(bTitle))
          ? bTitle
          : PlayerBannerCatalog.defaultTitleId,
    );
    playerBannerNotifier.value = playerBanner;

    final byChar = <String, CharacterStats>{};
    final rawCharStats = p.getString('stats_by_char_v1');
    if (rawCharStats != null && rawCharStats.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCharStats) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          byChar[key] = CharacterStats.fromJson(value);
        });
      } catch (_) {}
    }

    stats.value = PlayerStats(
      wins: p.getInt('stats_wins') ?? 0,
      losses: p.getInt('stats_losses') ?? 0,
      draws: p.getInt('stats_draws') ?? 0,
      byCharacter: Map<String, CharacterStats>.unmodifiable(byChar),
    );

    final rawHist = p.getStringList('match_history_v1') ?? const [];
    final parsed = <MatchHistoryEntry>[];
    for (final s in rawHist) {
      final entry = MatchHistoryEntry.fromJsonString(s);
      if (entry != null &&
          entry.mode != GameMode.aiVsAi &&
          entry.aiDeckIds.every(_isValidCardId) &&
          entry.ai2DeckIds.every(_isValidCardId) &&
          entry.allyDeckIds.every(_isValidCardId) &&
          entry.playerDeckIds.every(_isValidCardId)) {
        parsed.add(entry);
      }
    }
    history.value = parsed.take(maxHistoryCount).toList(growable: false);
    AiMemory.instance.loadFromJson(p.getString('ai_memory_v1'));
  }

  void applySystemUiMode() {
    if (fullScreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  Future<void> saveFullScreen(bool value) async {
    fullScreen = value;
    fullScreenNotifier.value = value;
    applySystemUiMode();
    try {
      await _prefs?.setBool('full_screen', value);
    } catch (_) {}
  }

  Future<void> saveGraphicsQuality(GraphicsQuality value) async {
    graphicsQuality = value;
    graphicsQualityNotifier.value = value;
    try {
      await _prefs?.setInt('graphics_quality', value.index);
    } catch (_) {}
  }

  bool _isValidCardId(String id) {
    for (final c in CardCatalog.allCards) {
      if (c.id == id) return true;
    }
    return false;
  }

  List<String> deckAt(int slot) =>
      List<String>.from(_decks[slot.clamp(0, deckSlotCount - 1)]);

  List<String> get activeDeck => deckAt(activeSlot);

  Future<void> setActiveSlot(int slot) async {
    activeSlot = slot.clamp(0, deckSlotCount - 1);
    try {
      await _prefs?.setInt('active_deck_slot', activeSlot);
    } catch (_) {}
  }

  Future<void> saveDeck(int slot, List<String> cardIds) async {
    if (cardIds.length != CardCatalog.deckSize) return;
    final idx = slot.clamp(0, deckSlotCount - 1);
    _decks[idx] = List<String>.from(cardIds);
    try {
      await _prefs?.setStringList('deck_slot_$idx', _decks[idx]);
    } catch (_) {}
  }

  Future<void> saveDifficulty(AiDifficulty value) async {
    difficulty = value;
    try {
      await _prefs?.setInt('ai_difficulty', value.index);
    } catch (_) {}
  }

  Future<void> saveGameMode(GameMode value) async {
    gameMode = value;
    try {
      await _prefs?.setInt('game_mode', value.index);
    } catch (_) {}
  }

  Future<void> savePlayerTowerSkin(String skinId) async {
    if (!TowerSkinCatalog.isValidId(skinId)) return;
    playerTowerSkinId = skinId;
    try {
      await _prefs?.setString('player_tower_skin', skinId);
    } catch (_) {}
  }

  Future<void> saveOpponentTowerSkin(String skinId) async {
    if (!TowerSkinCatalog.isValidId(skinId)) return;
    opponentTowerSkinId = skinId;
    try {
      await _prefs?.setString('opponent_tower_skin', skinId);
    } catch (_) {}
  }

  Future<void> savePlayerQueenMode(QueenTowerMode mode) async {
    playerQueenMode = mode;
    try {
      await _prefs?.setString('player_queen_mode', mode.name);
    } catch (_) {}
  }

  Future<void> saveOpponentQueenMode(QueenTowerMode mode) async {
    opponentQueenMode = mode;
    try {
      await _prefs?.setString('opponent_queen_mode', mode.name);
    } catch (_) {}
  }

  Future<void> saveArenaThemeId(String id) async {
    if (!ArenaThemeCatalog.isValidId(id)) return;
    arenaThemeId = id;
    arenaThemeIdNotifier.value = id;
    try {
      await _prefs?.setString('arena_theme_id', id);
    } catch (_) {}
  }

  Future<void> savePlayerBanner(PlayerBannerConfig config) async {
    playerBanner = config;
    playerBannerNotifier.value = config;
    try {
      await _prefs?.setString('banner_bg_id', config.bgId);
      await _prefs?.setString('banner_frame_id', config.frameId);
      await _prefs?.setString('banner_card_id', config.cardId);
      await _prefs?.setString('banner_title_id', config.titleId);
    } catch (_) {}
  }

  Future<void> saveAudio({
    required double bgmVol,
    required double sfxVol,
    required bool bgmOn,
    required bool sfxOn,
  }) async {
    bgmVolume = bgmVol;
    sfxVolume = sfxVol;
    bgmEnabled = bgmOn;
    sfxEnabled = sfxOn;
    try {
      await _prefs?.setDouble('bgm_volume', bgmVol);
      await _prefs?.setDouble('sfx_volume', sfxVol);
      await _prefs?.setBool('bgm_enabled', bgmOn);
      await _prefs?.setBool('sfx_enabled', sfxOn);
    } catch (_) {}
  }

  Future<void> recordMatch(
    MatchResult result,
    int unusedCrowns, {
    MatchHistoryEntry? historyEntry,
  }) async {
    if (unusedCrowns < 0) return;
    // Bỏ qua hoàn toàn trận AI vs AI (không cộng thống kê & không lưu lịch sử)
    if (historyEntry?.mode == GameMode.aiVsAi) return;
    final cur = stats.value;
    final nextWins = cur.wins + (result == MatchResult.playerWin ? 1 : 0);
    final nextLosses = cur.losses + (result == MatchResult.aiWin ? 1 : 0);
    final nextDraws = cur.draws + (result == MatchResult.draw ? 1 : 0);

    final nextByChar = Map<String, CharacterStats>.from(cur.byCharacter);
    if (historyEntry != null && historyEntry.opponentId.isNotEmpty) {
      final old = nextByChar[historyEntry.opponentId] ?? const CharacterStats();
      nextByChar[historyEntry.opponentId] = CharacterStats(
        wins: old.wins + (result == MatchResult.playerWin ? 1 : 0),
        losses: old.losses + (result == MatchResult.aiWin ? 1 : 0),
        draws: old.draws + (result == MatchResult.draw ? 1 : 0),
      );
    }

    stats.value = PlayerStats(
      wins: nextWins,
      losses: nextLosses,
      draws: nextDraws,
      byCharacter: Map<String, CharacterStats>.unmodifiable(nextByChar),
    );

    List<MatchHistoryEntry>? updatedHistory;
    if (historyEntry != null) {
      updatedHistory = [
        historyEntry,
        ...history.value,
      ].take(maxHistoryCount).toList(growable: false);
      history.value = updatedHistory;
    }

    try {
      await _prefs?.setInt('stats_wins', nextWins);
      await _prefs?.setInt('stats_losses', nextLosses);
      await _prefs?.setInt('stats_draws', nextDraws);
      await _prefs?.setString(
        'stats_by_char_v1',
        jsonEncode(nextByChar.map((k, v) => MapEntry(k, v.toJson()))),
      );
      if (updatedHistory != null) {
        await _prefs?.setStringList(
          'match_history_v1',
          updatedHistory.map((e) => e.toJsonString()).toList(growable: false),
        );
      }
    } catch (_) {}
  }

  Future<void> resetStats() async {
    stats.value = const PlayerStats();
    try {
      await _prefs?.remove('stats_wins');
      await _prefs?.remove('stats_losses');
      await _prefs?.remove('stats_draws');
      await _prefs?.remove('stats_by_char_v1');
      await _prefs?.remove('stats_crowns');
      await _prefs?.remove('stats_streak');
      await _prefs?.remove('stats_best_streak');
    } catch (_) {}
  }

  Future<void> saveAiMemory(String raw) async {
    try {
      await _prefs?.setString('ai_memory_v1', raw);
    } catch (_) {}
  }

  Future<void> resetAiMemory() async {
    AiMemory.instance.reset();
    try {
      await _prefs?.remove('ai_memory_v1');
    } catch (_) {}
  }
}
