import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/card_catalog.dart';
import '../models/game_state.dart';
import '../models/match_history_model.dart';
import '../models/tower_skin.dart';

class PlayerStats {
  final int wins;
  final int losses;
  final int draws;
  final int totalCrowns;
  final int currentStreak;
  final int bestStreak;

  const PlayerStats({
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.totalCrowns = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
  });

  int get totalMatches => wins + losses + draws;
  double get winRate =>
      totalMatches > 0 ? (wins / totalMatches) * 100.0 : 0.0;
}

/// Lưu trữ offline toàn bộ tiến trình người chơi:
/// 3 ô bộ bài, độ khó AI, âm lượng BGM/SFX và thống kê trận đấu.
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
  double bgmVolume = 0.42;
  double sfxVolume = 0.90;
  bool bgmEnabled = true;
  bool sfxEnabled = true;
  String playerTowerSkinId = TowerSkinCatalog.defaultPlayerId;
  String opponentTowerSkinId = TowerSkinCatalog.defaultOpponentId;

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

    bgmVolume = (p.getDouble('bgm_volume') ?? 0.42).clamp(0.0, 1.0);
    sfxVolume = (p.getDouble('sfx_volume') ?? 0.90).clamp(0.0, 1.0);
    bgmEnabled = p.getBool('bgm_enabled') ?? true;
    sfxEnabled = p.getBool('sfx_enabled') ?? true;
    final pSkin = p.getString('player_tower_skin');
    if (pSkin != null && TowerSkinCatalog.isValidId(pSkin)) {
      playerTowerSkinId = pSkin;
    }
    final oSkin = p.getString('opponent_tower_skin');
    if (oSkin != null && TowerSkinCatalog.isValidId(oSkin)) {
      opponentTowerSkinId = oSkin;
    }

    stats.value = PlayerStats(
      wins: p.getInt('stats_wins') ?? 0,
      losses: p.getInt('stats_losses') ?? 0,
      draws: p.getInt('stats_draws') ?? 0,
      totalCrowns: p.getInt('stats_crowns') ?? 0,
      currentStreak: p.getInt('stats_streak') ?? 0,
      bestStreak: p.getInt('stats_best_streak') ?? 0,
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
    int playerCrowns, {
    MatchHistoryEntry? historyEntry,
  }) async {
    // Bỏ qua hoàn toàn trận AI vs AI (không cộng thống kê & không lưu vào lịch sử)
    if (historyEntry?.mode == GameMode.aiVsAi) return;
    final cur = stats.value;
    final nextWins = cur.wins + (result == MatchResult.playerWin ? 1 : 0);
    final nextLosses = cur.losses + (result == MatchResult.aiWin ? 1 : 0);
    final nextDraws = cur.draws + (result == MatchResult.draw ? 1 : 0);
    final nextCrowns = cur.totalCrowns + playerCrowns;
    final nextStreak =
        result == MatchResult.playerWin ? cur.currentStreak + 1 : 0;
    final nextBest = nextStreak > cur.bestStreak ? nextStreak : cur.bestStreak;

    stats.value = PlayerStats(
      wins: nextWins,
      losses: nextLosses,
      draws: nextDraws,
      totalCrowns: nextCrowns,
      currentStreak: nextStreak,
      bestStreak: nextBest,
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
      await _prefs?.setInt('stats_crowns', nextCrowns);
      await _prefs?.setInt('stats_streak', nextStreak);
      await _prefs?.setInt('stats_best_streak', nextBest);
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
      await _prefs?.remove('stats_crowns');
      await _prefs?.remove('stats_streak');
      await _prefs?.remove('stats_best_streak');
    } catch (_) {}
  }
}
