import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../ai/ai_controller.dart';
import '../ai/ai_memory.dart';
import '../models/ai_character.dart';
import '../models/arena_theme.dart';
import '../models/card_catalog.dart';
import '../models/card_model.dart';
import '../models/emote_model.dart';
import '../models/floating_text_model.dart';
import '../models/game_state.dart';
import '../models/match_history_model.dart';
import '../models/projectile_model.dart';
import '../models/spell_effect_model.dart';
import '../models/tower_model.dart';
import '../models/tower_skin.dart';
import '../models/unit_model.dart';
import '../models/vfx_model.dart';
import 'arena_constants.dart';
import 'deck_manager.dart';
import 'sound_manager.dart';
import 'storage_service.dart';

enum HapticKind { dropCard, towerDown, spellHit, phaseAlert }

class _PendingTrade {
  final Team team;
  final String characterId;
  final String cardId;
  final String roleGroup;
  final int elixirCost;
  final String? againstCardId;
  final bool isDefense;
  final bool isLatePhase;
  final bool isLowTowerHp;
  final int spotCol;
  final int spotRow;
  final double focusX;
  final double focusY;
  final double startEnemyBoardValue;
  final double startOwnTowerHp;
  final double startEnemyTowerHp;
  double elapsed = 0.0;

  _PendingTrade({
    required this.team,
    required this.characterId,
    required this.cardId,
    required this.roleGroup,
    required this.elixirCost,
    required this.againstCardId,
    required this.isDefense,
    required this.isLatePhase,
    required this.isLowTowerHp,
    required this.spotCol,
    required this.spotRow,
    required this.focusX,
    required this.focusY,
    required this.startEnemyBoardValue,
    required this.startOwnTowerHp,
    required this.startEnemyTowerHp,
  });
}

class GameEngine extends ChangeNotifier {
  static const Set<String> _unarmedTowerMeleeCodes = {
    'giant',
    'golem',
    'mini_golem',
    'ice_golem',
    'electro_giant',
    'goblin_brawler',
    'mega_knight',
    'giant_skeleton',
    'battle_ram',
  };

  /// Tầm đánh thực tế khi mục tiêu là trụ (Balloon tiến thêm 1 ô; cận chiến tay không áp sát tường trụ)
  static double towerAttackReachFor(UnitModel u, double towerRadius) {
    if (u.unitCode == 'balloon') {
      return towerRadius + 0.15;
    }
    if (u.unitCode == 'bat') {
      return towerRadius * 0.85 + u.radius;
    }
    if (_unarmedTowerMeleeCodes.contains(u.unitCode)) {
      return u.radius + towerRadius * 0.94 + 0.14;
    }
    return u.range + towerRadius;
  }

  GraphicsQuality get _gfx => StorageService.instance.graphicsQuality;
  int get _maxFloatingTexts => _gfx.maxFloatingTexts;
  int get _maxEffects => _gfx.maxEffects;
  int get _maxDecals => _gfx.maxDecals;
  int get _maxParticles => _gfx.maxParticles;
  int get _maxSandParticles => _gfx.sandCap;
  static const double _playerEmoteCooldownSec = 2.5;
  static const double _aiEmoteCooldownSec = 1.5; // Gấp 3 lần tần suất thả emoji đối thủ (4.5s → 1.5s)

  final GameMode mode;
  final AiDifficulty difficulty;
  final List<String> playerDeckIds;
  final String? preferredAllyId;
  final String? preferredOpponentId;
  final String? preferredOpponent2Id;
  final QueenTowerMode playerQueenMode;
  final QueenTowerMode opponentQueenMode;
  final void Function(HapticKind kind)? onHaptic;
  final void Function(SfxKind kind, double volume)? onSfx;
  final void Function(CardModel card, bool isPlayer)? onCardDeploySfx;
  final void Function(UnitModel unit, bool isPlayer, bool isCharged)?
      onUnitAttackSfx;
  final void Function(EmoteKind kind, bool isPlayer)? onEmoteSfx;
  final void Function(MatchHistoryEntry entry)? onMatchFinished;

  final Random _rng = Random();
  late final DeckManager playerDeck;
  late DeckManager aiDeck;
  late AiCharacter aiCharacter;
  late List<String> currentAiDeckIds;
  late final AiController _ai;

  // Ghế Đồng đội AI & Đối thủ AI 2 (dùng trong chế độ 2v2)
  DeckManager? allyDeck;
  AiCharacter? allyCharacter;
  List<String> currentAllyDeckIds = const [];
  AiController? _allyAi;
  double allyElixir = ArenaConstants.startingElixir;

  DeckManager? ai2Deck;
  AiCharacter? ai2Character;
  List<String> currentAi2DeckIds = const [];
  AiController? _ai2;
  double ai2Elixir = ArenaConstants.startingElixir;

  bool playerHasPlayedCard = false;
  bool aiTeamHasPlayedCard = false;
  double _aiTeamDeployCooldown = 0.0;
  double _blueTeamDeployCooldown = 0.0;
  int _aiTurnToggle = 0;
  double _postMatchTimer = 0.0;

  bool get isTwoVsTwo => mode == GameMode.twoVsTwo;
  bool get isAiVsAi => mode == GameMode.aiVsAi;
  bool get _hasBlueAi => isTwoVsTwo || isAiVsAi;
  bool get _showResultOverlay =>
      phase == MatchPhase.ended && _postMatchTimer >= 7.5;

  final List<TowerModel> towers = [];
  final List<UnitModel> units = [];
  final List<ProjectileModel> projectiles = [];
  final List<SpellEffectModel> effects = [];
  final List<ActiveSpellZone> activeZones = [];
  final List<GroundDecal> decals = [];
  final List<VfxParticle> particles = [];
  final List<FloatingTextModel> floatingTexts = [];
  final List<TowerModel> _pendingChainTowers = [];
  final List<_PendingTrade> _pendingTrades = [];
  final List<double> _pendingChainDelays = [];
  final List<(String, String)> _blueDuoPairs = <(String, String)>[];
  final List<(String, String)> _redDuoPairs = <(String, String)>[];
  String? _lastPlayerDroppedCardId;
  double _lastPlayerDroppedTime = -99.0;
  String? _lastAi1DroppedCardId;
  double _lastAi1DroppedTime = -99.0;
  String? _lastAi2DroppedCardId;
  double _lastAi2DroppedTime = -99.0;
  double _fireworkTimer = 0.0;
  double _confettiTimer = 0.0;
  bool _postMatchTauntSwapped = false;
  bool _victoryPulseDone = false;
  int _finalePulseStage = 0;
  static const double sandDissolveDuration = 1.25;
  bool _sandDissolveStarted = false;
  double sandDissolveProgress = 0.0;
  double _sandEmitTimer = 0.0;

  Team? get sandDissolveTeam {
    if (phase != MatchPhase.ended || !_sandDissolveStarted) return null;
    if (result == MatchResult.playerWin) return Team.ai;
    if (result == MatchResult.aiWin) return Team.player;
    return null;
  }

  double playerElixir = ArenaConstants.startingElixir;
  double aiElixir = ArenaConstants.startingElixir;
  double remainingSeconds = ArenaConstants.regularDuration;
  double matchTime = 0.0;
  double screenShakeTimer = 0.0;
  double screenShakeIntensity = 0.0;
  double impactFlashTimer = 0.0;
  Color impactFlashColor = const Color(0xFFFFFFFF);
  double _dustTimer = 0.0;

  MatchPhase phase = MatchPhase.regular;
  MatchResult? result;
  String resultReason = '';
  bool isPaused = false;

  int playerCrowns = 0;
  int aiCrowns = 0;
  int? selectedHandIndex;

  double? previewX;
  double? previewY;

  ActiveEmote? playerEmote;
  ActiveEmote? aiEmote;
  double playerEmoteCooldown = 0.0;
  double _aiEmoteCooldown = 0.0;
  double _aiRandomEmoteTimer = 4.5;
  double _aiReplyTimer = 0.0;
  EmoteKind? _aiPendingReplyEmote;

  // Xem trước ý định chọn thẻ của đồng đội AI (2v2) và cả 2 AI (AI vs AI)
  static const double aiVsAiIntentBase = 1.45;
  static const double aiVsAiCounterDelay = 1.15;
  int? allyIntentHandIndex;
  double _allyIntentTimer = 0.0;
  double _allyIntentDuration = 0.95;
  double _allyIntentX = 0.0;
  double _allyIntentY = 0.0;
  int? aiIntentHandIndex;
  double _aiIntentTimer = 0.0;
  double _aiIntentDuration = aiVsAiIntentBase;
  double _aiIntentX = 0.0;
  double _aiIntentY = 0.0;

  double get allyIntentX => _allyIntentX;
  double get allyIntentY => _allyIntentY;
  double get allyIntentProgress =>
      (1.0 - (_allyIntentTimer / max(0.1, _allyIntentDuration))).clamp(0.0, 1.0);
  double get aiIntentX => _aiIntentX;
  double get aiIntentY => _aiIntentY;
  double get aiIntentProgress =>
      (1.0 - (_aiIntentTimer / max(0.1, _aiIntentDuration))).clamp(0.0, 1.0);

  static String? _lastArenaThemeId;
  late ArenaTheme arenaTheme;

  String? _bannerText;
  double _bannerTimer = 0.0;
  double _introTimer = 0.0;
  bool _pendingGreetingEmote = false;
  double _hudSyncTimer = 0.0;
  int _nextUid = 1;

  late final ValueNotifier<HudSnapshot> hud;

  GameEngine({
    this.mode = GameMode.oneVsOne,
    required this.difficulty,
    required this.playerDeckIds,
    this.preferredAllyId,
    this.preferredOpponentId,
    this.preferredOpponent2Id,
    this.playerQueenMode = QueenTowerMode.classic,
    this.opponentQueenMode = QueenTowerMode.classic,
    this.onHaptic,
    this.onSfx,
    this.onCardDeploySfx,
    this.onUnitAttackSfx,
    this.onEmoteSfx,
    this.onMatchFinished,
  }) {
    aiCharacter = _pickAiCharacter(preferredOpponentId, exclude: const {});
    currentAiDeckIds = _pickAiDeckIds(aiCharacter);
    playerDeck = DeckManager(playerDeckIds, _rng);
    aiDeck = DeckManager(currentAiDeckIds, _rng);
    // AI vs AI: cả 2 AI đều chạy full 58 kỹ năng mức Siêu khó công bằng như nhau
    final effectiveAiDiff = isAiVsAi ? AiDifficulty.superHard : difficulty;
    _ai = AiController(
      difficulty: effectiveAiDiff,
      character: aiCharacter,
      rng: _rng,
      team: Team.ai,
      initialDelay: 0.0,
    );
    if (_hasBlueAi) {
      final ally = _pickAiCharacter(
        preferredAllyId,
        exclude: {aiCharacter.id},
      );
      allyCharacter = ally;
      currentAllyDeckIds = _pickAiDeckIds(ally);
      allyDeck = DeckManager(currentAllyDeckIds, _rng);
      _allyAi = AiController(
        difficulty: effectiveAiDiff,
        character: ally,
        rng: _rng,
        team: Team.player,
        initialDelay: isAiVsAi ? 0.0 : 0.35,
      );
      if (isTwoVsTwo) {
        final opp2 = _pickAiCharacter(
          preferredOpponent2Id,
          exclude: {aiCharacter.id, ally.id},
        );
        ai2Character = opp2;
        currentAi2DeckIds = _pickAiDeckIds(opp2);
        ai2Deck = DeckManager(currentAi2DeckIds, _rng);
        _ai2 = AiController(
          difficulty: effectiveAiDiff,
          character: opp2,
          rng: _rng,
          team: Team.ai,
          initialDelay: 0.70,
        );
      }
    }
    hud = ValueNotifier<HudSnapshot>(_buildSnapshot());
    _initMatchState();
  }

  AiCharacter _pickAiCharacter(
    String? preferredId, {
    required Set<String> exclude,
  }) {
    if (preferredId != null) {
      return AiCharacterCatalog.byId(preferredId);
    }
    final pool =
        AiCharacterCatalog.all.where((c) => !exclude.contains(c.id)).toList();
    if (pool.isEmpty) return AiCharacterCatalog.pickRandom(_rng);
    return pool[_rng.nextInt(pool.length)];
  }

  bool get isDoubleElixir =>
      phase == MatchPhase.doubleElixir || phase == MatchPhase.overtime;

  List<String> _pickAiDeckIds(AiCharacter ch) => ch.buildDeck(_rng);

  ArenaTheme _pickArenaTheme() {
    final chosenId = StorageService.instance.arenaThemeId;
    if (chosenId != ArenaThemeCatalog.randomId) {
      _lastArenaThemeId = chosenId;
      return ArenaThemeCatalog.byId(chosenId);
    }
    final pool = ArenaThemeCatalog.all
        .where((t) => t.id != _lastArenaThemeId)
        .toList(growable: false);
    final picked =
        pool.isEmpty ? ArenaThemeCatalog.all.first : pool[_rng.nextInt(pool.length)];
    _lastArenaThemeId = picked.id;
    return picked;
  }

  void _onKingTowerActivated(TowerModel king) {
    king.kingActivateTimer = 0.45;
    _addEffect(SpellEffectModel(
      kind: EffectKind.ring,
      x: king.x,
      y: king.y,
      radius: king.radius * 2.1,
      color: const Color(0xFFFDE047),
      duration: 0.42,
    ));
    _addEffect(SpellEffectModel(
      kind: EffectKind.spawnPulse,
      x: king.x,
      y: king.y,
      radius: king.radius * 1.45,
      color: const Color(0xFFFFFFFF),
      duration: 0.34,
    ));
    _spawnBurst(
      king.x,
      king.y,
      count: 14,
      color: const Color(0xFFE2E8F0),
      speed: 3.4,
      shape: ParticleShape.circle,
      size: 4.2,
      gravity: -1.5,
    );
    _triggerShake(0.18, 2.8);
  }

  void _initMatchState() {
    towers
      ..clear()
      ..addAll(ArenaConstants.createInitialTowers(
        hpMultiplier:
            isTwoVsTwo ? ArenaConstants.twoVsTwoTowerHpMultiplier : 1.0,
        aiHpMultiplier: isAiVsAi ? 1.0 : difficulty.enemyTowerHpMultiplier,
        aiDamageMultiplier:
            isAiVsAi ? 1.0 : difficulty.enemyTowerDamageMultiplier,
        playerQueenMode: playerQueenMode,
        opponentQueenMode: opponentQueenMode,
      ));
    units.clear();
    projectiles.clear();
    effects.clear();
    activeZones.clear();
    decals.clear();
    particles.clear();
    floatingTexts.clear();
    _pendingChainTowers.clear();
    _pendingTrades.clear();
    _pendingChainDelays.clear();
    _blueDuoPairs.clear();
    _redDuoPairs.clear();
    _lastPlayerDroppedCardId = null;
    _lastPlayerDroppedTime = -99.0;
    _lastAi1DroppedCardId = null;
    _lastAi1DroppedTime = -99.0;
    _lastAi2DroppedCardId = null;
    _lastAi2DroppedTime = -99.0;
    _fireworkTimer = 0.0;
    _confettiTimer = 0.0;
    _postMatchTauntSwapped = false;
    _victoryPulseDone = false;
    _finalePulseStage = 0;
    _sandDissolveStarted = false;
    sandDissolveProgress = 0.0;
    _sandEmitTimer = 0.0;

    aiCharacter = _pickAiCharacter(preferredOpponentId, exclude: const {});
    currentAiDeckIds = _pickAiDeckIds(aiCharacter);
    playerDeck.reset(playerDeckIds, _rng);
    aiDeck.reset(currentAiDeckIds, _rng);
    _ai.reset(aiCharacter);

    if (_hasBlueAi) {
      final ally = _pickAiCharacter(
        preferredAllyId,
        exclude: {aiCharacter.id},
      );
      allyCharacter = ally;
      currentAllyDeckIds = _pickAiDeckIds(ally);
      allyDeck!.reset(currentAllyDeckIds, _rng);
      _allyAi!.reset(ally);
      allyElixir = ArenaConstants.startingElixir;
      if (isTwoVsTwo) {
        final opp2 = _pickAiCharacter(
          preferredOpponent2Id,
          exclude: {aiCharacter.id, ally.id},
        );
        ai2Character = opp2;
        currentAi2DeckIds = _pickAiDeckIds(opp2);
        ai2Deck!.reset(currentAi2DeckIds, _rng);
        _ai2!.reset(opp2);
        ai2Elixir = ArenaConstants.startingElixir;
      }
    }

    playerHasPlayedCard = false;
    aiTeamHasPlayedCard = false;
    _aiTeamDeployCooldown = 0.0;
    _blueTeamDeployCooldown = 0.0;
    _aiTurnToggle = 0;
    _postMatchTimer = 0.0;

    playerElixir = ArenaConstants.startingElixir;
    aiElixir = ArenaConstants.startingElixir;
    remainingSeconds = ArenaConstants.regularDuration;
    matchTime = 0.0;
    screenShakeTimer = 0.0;
    screenShakeIntensity = 0.0;
    impactFlashTimer = 0.0;
    _dustTimer = 0.0;

    phase = MatchPhase.regular;
    result = null;
    resultReason = '';
    isPaused = false;
    playerCrowns = 0;
    aiCrowns = 0;
    selectedHandIndex = null;
    previewX = null;
    previewY = null;
    playerEmote = null;
    aiEmote = null;
    playerEmoteCooldown = 0.0;
    _aiEmoteCooldown = 0.0;
    _aiRandomEmoteTimer = 4.5 + _rng.nextDouble() * 3.0;
    _aiReplyTimer = 0.0;
    _aiPendingReplyEmote = null;
    allyIntentHandIndex = null;
    _allyIntentTimer = 0.0;
    aiIntentHandIndex = null;
    _aiIntentTimer = 0.0;
    _hudSyncTimer = 0.0;

    _bannerText = null;
    _bannerTimer = 0.0;
    _introTimer = 2.40;
    _pendingGreetingEmote = true;
    arenaTheme = _pickArenaTheme();

    _emitHudNow();
    notifyListeners();
  }

  void restartMatch() {
    _initMatchState();
  }

  void togglePause() {
    if (phase == MatchPhase.ended) return;
    isPaused = !isPaused;
    _emitHudNow();
    notifyListeners();
  }

  void setPaused(bool value) {
    if (phase == MatchPhase.ended || isPaused == value) return;
    isPaused = value;
    _emitHudNow();
    notifyListeners();
  }

  bool triggerPlayerEmote(EmoteKind kind) {
    if (playerEmoteCooldown > 0.0) return false;
    playerEmote = ActiveEmote(kind: kind, remainingSeconds: 2.6);
    playerEmoteCooldown = _playerEmoteCooldownSec;
    onEmoteSfx?.call(kind, true);
    onHaptic?.call(HapticKind.dropCard);
    // Đối thủ phản hồi emoji thường xuyên hơn (75% cơ hội)
    if (!isAiVsAi && _rng.nextDouble() < 0.75) {
      _aiReplyTimer = 0.55 + _rng.nextDouble() * 0.45;
      _aiPendingReplyEmote = _pickContextualAiEmote(kind);
    }
    _emitHudNow();
    return true;
  }

  void _triggerAiEmote(
    EmoteKind kind, {
    bool force = false,
    double duration = 2.6,
  }) {
    if (!force && _aiEmoteCooldown > 0.0) return;
    aiEmote = ActiveEmote(
      kind: kind,
      remainingSeconds: duration,
      totalDuration: duration,
    );
    _aiEmoteCooldown = _aiEmoteCooldownSec;
    onEmoteSfx?.call(kind, false);
    _emitHudNow();
  }

  void _triggerBlueAiEmote(EmoteKind kind, {double duration = 3.2}) {
    playerEmote = ActiveEmote(
      kind: kind,
      remainingSeconds: duration,
      totalDuration: duration,
    );
    onEmoteSfx?.call(kind, true);
    _emitHudNow();
  }

  void selectHandIndex(int? index) {
    if (phase == MatchPhase.ended || phase == MatchPhase.tiebreaker) return;
    if (index == null) {
      selectedHandIndex = null;
      previewX = null;
      previewY = null;
    } else if (selectedHandIndex != index) {
      // Chỉ chọn thẻ bài lên, không bấm lại để hủy chọn
      selectedHandIndex = index;
      previewX = null;
      previewY = null;
    }
    _emitHudNow();
    notifyListeners();
  }

  void updatePreview(double? x, double? y) {
    previewX = x;
    previewY = y;
    notifyListeners();
  }

  bool isValidPlacement(Team team, CardModel card, double x, double y) {
    if (x < 0.1 ||
        x > ArenaConstants.width - 0.1 ||
        y < 0.1 ||
        y > ArenaConstants.height - 0.1) {
      return false;
    }

    if (card.isSpell && card.spellKind != SpellKind.log) return true;

    if (team == Team.player) {
      final aiLeft = findTowerById('ai_left');
      final aiRight = findTowerById('ai_right');
      var minY = ArenaConstants.riverBottom + 0.15;
      if (card.spellKind != SpellKind.log) {
        if (x <= ArenaConstants.width / 2 &&
            aiLeft != null &&
            aiLeft.isDestroyed) {
          minY = ArenaConstants.playerExtendedMinY;
        } else if (x > ArenaConstants.width / 2 &&
            aiRight != null &&
            aiRight.isDestroyed) {
          minY = ArenaConstants.playerExtendedMinY;
        }
      }
      return y >= minY && !_isInsideRiver(x, y);
    } else {
      final pLeft = findTowerById('p_left');
      final pRight = findTowerById('p_right');
      var maxY = ArenaConstants.riverTop - 0.15;
      if (card.spellKind != SpellKind.log) {
        if (x <= ArenaConstants.width / 2 &&
            pLeft != null &&
            pLeft.isDestroyed) {
          maxY = ArenaConstants.aiExtendedMaxY;
        } else if (x > ArenaConstants.width / 2 &&
            pRight != null &&
            pRight.isDestroyed) {
          maxY = ArenaConstants.aiExtendedMaxY;
        }
      }
      return y <= maxY && !_isInsideRiver(x, y);
    }
  }

  bool _isInsideRiver(double x, double y) {
    if (y > ArenaConstants.riverTop && y < ArenaConstants.riverBottom) {
      return !ArenaConstants.isOnBridgeX(x);
    }
    return false;
  }

  bool tryPlayPlayerCard(int handIndex, double x, double y) {
    if (isAiVsAi ||
        isPaused ||
        phase == MatchPhase.ended ||
        phase == MatchPhase.tiebreaker) {
      return false;
    }
    if (handIndex < 0 || handIndex >= 4) return false;
    final card = playerDeck.cardAt(handIndex);
    if (playerElixir < card.elixir) return false;
    if (!isValidPlacement(Team.player, card, x, y)) return false;

    playerElixir -= card.elixir;
    playerDeck.playCardAt(handIndex);
    selectedHandIndex = null;
    previewX = null;
    previewY = null;

    playerHasPlayedCard = true;
    _ai.observeEnemyCard(
      card,
      x: x,
      y: y,
      matchTime: matchTime,
      isTwoVsTwo: isTwoVsTwo,
    );
    _ai2?.observeEnemyCard(
      card,
      x: x,
      y: y,
      matchTime: matchTime,
      isTwoVsTwo: isTwoVsTwo,
    );
    if (!isAiVsAi) {
      AiMemory.instance.recordEnemyCard(card.id, ArenaConstants.laneOfX(x));
    }
    if (isTwoVsTwo) {
      _lastPlayerDroppedCardId = card.id;
      _lastPlayerDroppedTime = matchTime;
      _allyAi?.observePartnerCard(
        card,
        x: x,
        y: y,
        matchTime: matchTime,
      );
    }
    // Độ trễ phản ứng theo độ khó: Trung bình 1.10s, Khó 0.80s, Siêu khó 0.55s
    final cDelay = difficulty.counterDeployDelay;
    _aiTeamDeployCooldown = max(_aiTeamDeployCooldown, cDelay);
    _blueTeamDeployCooldown = max(_blueTeamDeployCooldown, cDelay);
    _executeCard(Team.player, card, x, y);
    onHaptic?.call(HapticKind.dropCard);
    _emitHudNow();
    notifyListeners();
    return true;
  }

  bool playAiCard(int handIndex, double x, double y) => _playSeatCard(
        team: Team.ai,
        deck: aiDeck,
        handIndex: handIndex,
        x: x,
        y: y,
        isAlly: false,
        seatIndex: 1,
      );

  bool _playSeatCard({
    required Team team,
    required DeckManager deck,
    required int handIndex,
    required double x,
    required double y,
    required bool isAlly,
    required int seatIndex,
  }) {
    if (isPaused ||
        phase == MatchPhase.ended ||
        phase == MatchPhase.tiebreaker) {
      return false;
    }
    // Mỗi phe AI chỉ được thả 1 thẻ bài trong 1 thời điểm (không thả đồng thời)
    if (isAlly) {
      if (_blueTeamDeployCooldown > 0.0) return false;
    } else {
      if (_aiTeamDeployCooldown > 0.0) return false;
    }
    if (handIndex < 0 || handIndex >= 4) return false;
    final card = deck.cardAt(handIndex);
    final curElixir = isAlly
        ? allyElixir
        : (seatIndex == 2 ? ai2Elixir : aiElixir);
    if (curElixir < card.elixir) return false;

    final clampedX = x.clamp(1.0, ArenaConstants.width - 1.0);
    final clampedY = (card.isSpell && card.spellKind != SpellKind.log)
        ? y.clamp(1.0, ArenaConstants.height - 1.0)
        : team == Team.player
            ? y.clamp(ArenaConstants.riverBottom + 0.25, ArenaConstants.height - 1.2)
            : y.clamp(1.2, ArenaConstants.riverTop - 0.25);

    if (!isValidPlacement(team, card, clampedX, clampedY)) {
      return false;
    }

    final deployGap = max(
      isAiVsAi ? 1.65 : 1.10,
      card.isSpell ? card.effectiveSpellTravelTime : min(1.50, card.effectiveDeployTime),
    );
    if (isAlly) {
      allyElixir -= card.elixir;
      playerHasPlayedCard = true;
      _blueTeamDeployCooldown = deployGap;
      _aiTeamDeployCooldown = max(
        _aiTeamDeployCooldown,
        isAiVsAi ? aiVsAiCounterDelay : difficulty.counterDeployDelay,
      );
    } else if (seatIndex == 2) {
      ai2Elixir -= card.elixir;
      aiTeamHasPlayedCard = true;
      _aiTeamDeployCooldown = deployGap;
    } else {
      aiElixir -= card.elixir;
      aiTeamHasPlayedCard = true;
      _aiTeamDeployCooldown = deployGap;
      if (isAiVsAi) {
        _blueTeamDeployCooldown =
            max(_blueTeamDeployCooldown, aiVsAiCounterDelay);
      }
    }
    deck.playCardAt(handIndex);
    if (isTwoVsTwo) {
      if (isAlly) {
        if (_lastPlayerDroppedCardId != null &&
            (matchTime - _lastPlayerDroppedTime) <= 7.5 &&
            _blueDuoPairs.length < 32) {
          _blueDuoPairs.add((_lastPlayerDroppedCardId!, card.id));
        }
      } else if (seatIndex == 2) {
        if (_lastAi1DroppedCardId != null &&
            (matchTime - _lastAi1DroppedTime) <= 7.5 &&
            _redDuoPairs.length < 32) {
          _redDuoPairs.add((_lastAi1DroppedCardId!, card.id));
        }
        _lastAi2DroppedCardId = card.id;
        _lastAi2DroppedTime = matchTime;
        _ai.observePartnerCard(
          card,
          x: clampedX,
          y: clampedY,
          matchTime: matchTime,
        );
      } else {
        if (_lastAi2DroppedCardId != null &&
            (matchTime - _lastAi2DroppedTime) <= 7.5 &&
            _redDuoPairs.length < 32) {
          _redDuoPairs.add((_lastAi2DroppedCardId!, card.id));
        }
        _lastAi1DroppedCardId = card.id;
        _lastAi1DroppedTime = matchTime;
        _ai2?.observePartnerCard(
          card,
          x: clampedX,
          y: clampedY,
          matchTime: matchTime,
        );
      }
    }
    if (isAlly) {
      _ai.observeEnemyCard(
        card,
        x: clampedX,
        y: clampedY,
        matchTime: matchTime,
        isTwoVsTwo: isTwoVsTwo,
      );
      _ai2?.observeEnemyCard(
        card,
        x: clampedX,
        y: clampedY,
        matchTime: matchTime,
        isTwoVsTwo: isTwoVsTwo,
      );
    } else {
      _allyAi?.observeEnemyCard(
        card,
        x: clampedX,
        y: clampedY,
        matchTime: matchTime,
        isTwoVsTwo: isTwoVsTwo,
      );
    }
    _executeCard(team, card, clampedX, clampedY);

    // Cấp 1 AI Learning: chụp trạng thái để chấm điểm trao đổi Elixir thực tế sau 4.0s
    if (_pendingTrades.length < 24) {
      final enemyTeam = team == Team.player ? Team.ai : Team.player;
      final isPlayerSide = team == Team.player;
      final lane = ArenaConstants.laneOfX(clampedX);
      final enemyVal = _boardValueAround(enemyTeam, clampedX, clampedY, radius: 6.5);
      final isDef = enemyVal >= 0.65 &&
          (isPlayerSide ? clampedY >= 11.5 : clampedY <= 12.5);
      final spot = AiMemory.spotCell(clampedX, clampedY, isPlayerTeam: isPlayerSide);
      final role = card.isSpell
          ? 'spell'
          : card.isBuilding
              ? 'building'
              : card.category == CardCategory.tank
                  ? 'tank'
                  : card.isSwarm
                      ? 'swarm'
                      : 'ranged';
      final isLowHp = towers.any((t) =>
          t.team == team &&
          t.type == TowerType.princess &&
          !t.isDestroyed &&
          t.hpRatio < 0.45);
      String? nearestEnemyCardId;
      var bestDist = double.infinity;
      for (final u in units) {
        if (u.team != enemyTeam || u.isDead) continue;
        if (ArenaConstants.laneOfX(u.x) != lane) continue;
        final d = u.distanceTo(clampedX, clampedY);
        if (d < bestDist) {
          bestDist = d;
          nearestEnemyCardId = u.cardId;
        }
      }
      final charId = isAlly
          ? (allyCharacter?.id ?? aiCharacter.id)
          : (seatIndex == 2 ? (ai2Character?.id ?? aiCharacter.id) : aiCharacter.id);
      _pendingTrades.add(_PendingTrade(
        team: team,
        characterId: charId,
        cardId: card.id,
        roleGroup: role,
        elixirCost: card.elixir,
        againstCardId: nearestEnemyCardId,
        isDefense: isDef,
        isLatePhase: isDoubleElixir ||
            phase == MatchPhase.overtime ||
            matchTime >= 120.0,
        isLowTowerHp: isLowHp,
        spotCol: spot.$1,
        spotRow: spot.$2,
        focusX: clampedX,
        focusY: clampedY,
        startEnemyBoardValue: enemyVal,
        startOwnTowerHp: _totalTowerHp(team),
        startEnemyTowerHp: _totalTowerHp(enemyTeam),
      ));
    }

    if (isAlly && allyCharacter != null && !isAiVsAi) {
      _addFloatingText(FloatingTextModel(
        text: '🤝 ${allyCharacter!.name}',
        x: clampedX,
        y: max(1.2, clampedY - 0.8),
        color: const Color(0xFF7DD3FC),
        fontSize: 9.5,
        duration: 0.75,
      ));
    }
    return true;
  }

  void _executeCard(Team team, CardModel card, double x, double y) {
    if (card.isSpell) {
      _castSpell(team, card, x, y);
      return;
    }

    onCardDeploySfx?.call(card, team == Team.player);

    _addEffect(SpellEffectModel(
      kind: EffectKind.spawnPulse,
      x: x,
      y: y,
      radius: max(1.15, card.radius * 2.15 + (card.elixir >= 5 ? 0.45 : 0.0)),
      color: team == Team.player
          ? const Color(0xFF38BDF8)
          : const Color(0xFFF87171),
      duration: card.elixir >= 5 ? 0.62 : 0.48,
    ));
    // Hiệu ứng hạt xuất trận theo hệ nguyên tố của thẻ bài
    final deployColor = card.id == 'ice_wizard' || card.id == 'ice_golem'
        ? const Color(0xFFBAE6FD)
        : card.id == 'wizard' || card.id == 'baby_dragon'
            ? const Color(0xFFF97316)
            : card.id == 'pekka' || card.id == 'mini_pekka'
                ? const Color(0xFFE879F9)
                : card.elixir >= 5
                    ? const Color(0xFFFDE047)
                    : (team == Team.player
                        ? const Color(0xFF7DD3FC)
                        : const Color(0xFFFCA5A5));
    _spawnBurst(
      x,
      y,
      count: card.elixir >= 5 ? 14 : 8,
      color: deployColor,
      speed: card.elixir >= 5 ? 3.8 : 2.8,
      shape: card.id == 'ice_wizard' || card.id == 'ice_golem'
          ? ParticleShape.shard
          : ParticleShape.spark,
      size: card.elixir >= 5 ? 3.6 : 2.8,
    );
    if (card.elixir >= 6) {
      _triggerShake(0.14, 2.2);
    }

    var spawnedOffsetIndex = 0;
    final total = card.spawnCount;
    for (final spec in card.spawns) {
      for (var i = 0; i < spec.count; i++) {
        final offset = _spawnOffset(spawnedOffsetIndex, total, spec.radius);
        final ux = (x + offset.$1).clamp(0.7, ArenaConstants.width - 0.7);
        final uy = (y + offset.$2).clamp(0.7, ArenaConstants.height - 0.7);
        _spawnSingleUnit(
          card,
          spec,
          team,
          ux,
          uy,
          deployOverride: card.effectiveDeployTime,
          initialAttackCooldown: card.firstAttackDelay,
        );
        spawnedOffsetIndex++;
      }
    }
  }

  void _spawnSingleUnit(
    CardModel card,
    SubUnitSpec spec,
    Team team,
    double ux,
    double uy, {
    required double deployOverride,
    double initialAttackCooldown = 0.25,
  }) {
    final unit = UnitModel(
      uid: _nextUid++,
      cardId: card.id,
      unitCode: spec.unitCode,
      glyph: card.glyph,
      team: team,
      category: card.category,
      targetPreference: spec.targetPreference,
      movementLayer: spec.movementLayer,
      x: ux,
      y: uy,
      maxHp: spec.hp,
      shieldHp: spec.shieldHp,
      damage: spec.damage,
      attackInterval: spec.attackInterval,
      moveSpeed: spec.moveSpeed,
      range: spec.range,
      radius: spec.radius,
      splashRadius: spec.splashRadius,
      isSelfSplash: spec.isSelfSplash,
      canJumpRiver: spec.canJumpRiver,
      projectileSpeed: spec.projectileSpeed,
      deathDamage: spec.deathDamage,
      deathSplashRadius: spec.deathSplashRadius,
      deathKnockback: spec.deathKnockback,
      deathSlowDuration: spec.deathSlowDuration,
      deathBombDelay: spec.deathBombDelay,
      stealthDelay: spec.stealthDelay,
      slowOnHitDuration: spec.slowOnHitDuration,
      chargeDistance: spec.chargeDistance,
      chargeMultiplier: spec.chargeMultiplier,
      deathSpawnCardId: spec.deathSpawnCardId,
      deathSpawnCount: spec.deathSpawnCount,
      primaryColor: card.primaryColor,
      secondaryColor: spec.accentColor,
      isBuilding: spec.isBuilding,
      lifetime: spec.lifetime,
      minRange: spec.minRange,
      hiddenWhenIdle: spec.hiddenWhenIdle,
      rampDamage: spec.rampDamage,
      reflectDamage: spec.reflectDamage,
      reflectRadius: spec.reflectRadius,
      reflectStunDuration: spec.reflectStunDuration,
      suicideSplash: spec.suicideSplash,
      deathRageDuration: spec.deathRageDuration,
      deathElixirBonus: spec.deathElixirBonus,
      periodicSpawnInterval: spec.periodicSpawnInterval,
      periodicSpawnUnitCode: spec.periodicSpawnUnitCode,
      periodicSpawnCount: spec.periodicSpawnCount,
      periodicElixirGain: spec.periodicElixirGain,
      spawnDamage: spec.spawnDamage,
      spawnSplashRadius: spec.spawnSplashRadius,
      freezeOnHitDuration: spec.freezeOnHitDuration,
      jumpMinRange: spec.jumpMinRange,
      jumpMaxRange: spec.jumpMaxRange,
      jumpWindupDuration: spec.jumpWindupDuration,
      jumpAirDuration: spec.jumpAirDuration,
      jumpDamageMultiplier: spec.jumpDamageMultiplier,
      jumpSplashRadius: spec.jumpSplashRadius,
      isDashLeap: spec.isDashLeap,
      deployTimer: deployOverride,
      initialAttackCooldown: initialAttackCooldown,
      facingAngle: team == Team.player ? -pi / 2 : pi / 2,
    );
    _pushOutOfTowers(unit);
    units.add(unit);
  }

  (double, double) _spawnOffset(int index, int total, double radius) {
    if (total <= 1) return (0.0, 0.0);
    if (total == 2) {
      return (index == 0 ? -0.68 : 0.68, 0.0);
    }
    if (total == 3) {
      final angles = [-pi / 2, pi / 6, 5 * pi / 6];
      final a = angles[index % 3];
      return (cos(a) * 0.85, sin(a) * 0.85);
    }
    final ring = index < 5 ? 0 : 1;
    final ringCount = ring == 0 ? min(5, total) : total - 5;
    final localIdx = ring == 0 ? index : index - 5;
    final angle = (2 * pi * localIdx / ringCount) + (ring * 0.4);
    final dist = ring == 0 ? max(0.55, radius * 1.45) : max(1.18, radius * 3.1);
    return (cos(angle) * dist, sin(angle) * dist);
  }

  void _castSpell(Team team, CardModel card, double x, double y) {
    final origin = findTowerById(team == Team.player ? 'p_king' : 'ai_king');
    final sx = origin?.x ?? ArenaConstants.width / 2;
    final sy = origin?.y ??
        (team == Team.player ? ArenaConstants.height - 2.0 : 2.0);

    switch (card.spellKind) {
      case SpellKind.zap:
        projectiles.add(ProjectileModel(
          uid: _nextUid++,
          team: team,
          kind: ProjectileKind.magicOrb,
          color: card.secondaryColor,
          startX: x,
          startY: max(0.0, y - 3.5),
          targetX: x,
          targetY: y,
          speed: 0.0,
          damage: card.damage,
          splashRadius: card.spellRadius,
          stunDuration: card.stunDuration,
          crownTowerDamageRatio: card.crownTowerDamageRatio,
          isSpell: true,
          travelDuration: card.effectiveSpellTravelTime,
        ));
        return;

      case SpellKind.freeze:
        projectiles.add(ProjectileModel(
          uid: _nextUid++,
          team: team,
          kind: ProjectileKind.spellFreeze,
          color: card.secondaryColor,
          startX: sx,
          startY: sy,
          targetX: x,
          targetY: y,
          speed: 0.0,
          damage: card.damage,
          splashRadius: card.spellRadius,
          freezeDuration: card.freezeDuration,
          crownTowerDamageRatio: card.crownTowerDamageRatio,
          isSpell: true,
          travelDuration: card.effectiveSpellTravelTime,
        ));
        return;

      case SpellKind.rage:
        projectiles.add(ProjectileModel(
          uid: _nextUid++,
          team: team,
          kind: ProjectileKind.spellRage,
          color: card.secondaryColor,
          startX: sx,
          startY: sy,
          targetX: x,
          targetY: y,
          speed: 0.0,
          damage: 0.0,
          splashRadius: card.spellRadius,
          zoneDuration: card.spellDuration,
          isSpell: true,
          travelDuration: card.effectiveSpellTravelTime,
        ));
        return;

      case SpellKind.poison:
        projectiles.add(ProjectileModel(
          uid: _nextUid++,
          team: team,
          kind: ProjectileKind.spellPoison,
          color: card.secondaryColor,
          startX: sx,
          startY: sy,
          targetX: x,
          targetY: y,
          speed: 0.0,
          damage: card.damage,
          splashRadius: card.spellRadius,
          zoneDuration: card.spellDuration,
          crownTowerDamageRatio: card.crownTowerDamageRatio,
          isSpell: true,
          travelDuration: card.effectiveSpellTravelTime,
        ));
        return;

      case SpellKind.arrows:
        onSfx?.call(SfxKind.spellArrows, team == Team.player ? 0.84 : 0.56);
        projectiles.add(ProjectileModel(
          uid: _nextUid++,
          team: team,
          kind: ProjectileKind.spellArrows,
          color: card.primaryColor,
          startX: sx,
          startY: sy,
          targetX: x,
          targetY: y,
          speed: 0.0,
          damage: card.damage,
          splashRadius: card.spellRadius,
          crownTowerDamageRatio: card.crownTowerDamageRatio,
          isSpell: true,
          travelDuration: card.effectiveSpellTravelTime,
        ));
        return;

      case SpellKind.log:
        onSfx?.call(SfxKind.hitHeavy, team == Team.player ? 0.65 : 0.42);
        projectiles.add(ProjectileModel(
          uid: _nextUid++,
          team: team,
          kind: ProjectileKind.spellLog,
          color: card.primaryColor,
          startX: x,
          startY: y,
          targetX: x,
          targetY: team == Team.player
              ? max(0.8, y - 8.2)
              : min(ArenaConstants.height - 0.8, y + 8.2),
          speed: 0.0,
          damage: card.damage,
          splashRadius: card.spellRadius,
          knockback: card.knockback,
          crownTowerDamageRatio: card.crownTowerDamageRatio,
          isSpell: true,
          travelDuration: max(1.05, card.effectiveSpellTravelTime),
        ));
        return;

      case SpellKind.tornado:
        projectiles.add(ProjectileModel(
          uid: _nextUid++,
          team: team,
          kind: ProjectileKind.spellTornado,
          color: card.secondaryColor,
          startX: x,
          startY: y,
          targetX: x,
          targetY: y,
          speed: 0.0,
          damage: card.damage,
          splashRadius: card.spellRadius,
          zoneDuration: card.spellDuration,
          crownTowerDamageRatio: card.crownTowerDamageRatio,
          isSpell: true,
          travelDuration: card.effectiveSpellTravelTime,
        ));
        return;

      case SpellKind.fireball:
      case SpellKind.none:
        projectiles.add(ProjectileModel(
          uid: _nextUid++,
          team: team,
          kind: ProjectileKind.spellFireball,
          color: card.primaryColor,
          startX: sx,
          startY: sy,
          targetX: x,
          targetY: y,
          speed: 0.0,
          damage: card.damage,
          splashRadius: card.spellRadius,
          knockback: card.knockback,
          crownTowerDamageRatio: card.crownTowerDamageRatio,
          isSpell: true,
          travelDuration: card.effectiveSpellTravelTime,
        ));
        return;
    }
  }

  void update(double rawDt) {
    final dt = rawDt.clamp(0.0, 0.05);
    _updateEmotes(dt);

    if (phase == MatchPhase.ended) {
      final wasShowing = _showResultOverlay;
      matchTime += dt;
      _postMatchTimer += dt;
      // Giới hạn độ rung tối đa 3 giây sau khi kết thúc trận đấu
      if (_postMatchTimer >= 3.0) {
        screenShakeTimer = 0.0;
        screenShakeIntensity = 0.0;
      } else if (screenShakeTimer > 0.0) {
        screenShakeTimer = max(0.0, screenShakeTimer - dt);
      }
      _updateDecals(dt);
      _updateParticles(dt);
      _updateEffects(dt);

      // Nổ dây chuyền các Tháp Queen còn sống (mỗi tháp cách nhau 0.25s sau khi Tháp Vua sụp)
      for (var i = _pendingChainTowers.length - 1; i >= 0; i--) {
        _pendingChainDelays[i] -= dt;
        if (_pendingChainDelays[i] <= 0.0) {
          final qTower = _pendingChainTowers.removeAt(i);
          _pendingChainDelays.removeAt(i);
          if (!qTower.isDestroyed) {
            _explodeChainQueenTower(qTower);
          }
        }
      }

      // 1B: Sau khi nổ dây chuyền Tháp Queen xong (hoặc ngay lập tức nếu hết giờ/Tiebreaker),
      // toàn bộ tháp, đống gạch và lính phe thua hóa cát bay màu (không âm thanh)
      if ((result == MatchResult.playerWin || result == MatchResult.aiWin) &&
          _pendingChainTowers.isEmpty) {
        if (!_sandDissolveStarted) {
          _sandDissolveStarted = true;
          sandDissolveProgress = 0.0;
          _sandEmitTimer = 0.0;
          projectiles.clear();
          activeZones.clear();
          for (final u in units) {
            u.hasActiveBeam = false;
            u.hitFlashTimer = 0.0;
          }
          for (final t in towers) {
            t.hitFlashTimer = 0.0;
            t.recoilTimer = 0.0;
          }
        } else if (sandDissolveProgress < 1.0) {
          sandDissolveProgress =
              min(1.0, sandDissolveProgress + dt / sandDissolveDuration);
          _sandEmitTimer -= dt;
          if (_sandEmitTimer <= 0.0) {
            _sandEmitTimer = 0.045;
            _spawnSandDissolveParticles(
              result == MatchResult.playerWin ? Team.ai : Team.player,
              sandDissolveProgress,
            );
          }
        }
      }

      // Ăn mừng cho phe chiến thắng (kéo dài hết 7.5s với đại tiệc pháo hoa đôi từ 4.5s)
      if ((result == MatchResult.playerWin || result == MatchResult.aiWin) &&
          _postMatchTimer <= 7.5) {
        final aiWon = result == MatchResult.aiWin;
        final isFinale = _postMatchTimer >= 4.5;
        _fireworkTimer -= dt;
        if (_fireworkTimer <= 0.0) {
          _fireworkTimer = isFinale ? 0.42 : 0.36;
          final fy = aiWon
              ? 2.8 + _rng.nextDouble() * 9.5
              : 8.5 + _rng.nextDouble() * 10.5;
          _spawnFireworksBurst(
            2.6 + _rng.nextDouble() * (ArenaConstants.width - 5.2),
            fy,
            aiTheme: aiWon,
          );
          if (isFinale) {
            final fy2 = aiWon
                ? 2.4 + _rng.nextDouble() * 10.0
                : 7.8 + _rng.nextDouble() * 11.2;
            _spawnFireworksBurst(
              2.6 + _rng.nextDouble() * (ArenaConstants.width - 5.2),
              fy2,
              aiTheme: aiWon,
            );
            if (_gfx == GraphicsQuality.ultra) {
              _spawnFireworksBurst(
                2.6 + _rng.nextDouble() * (ArenaConstants.width - 5.2),
                aiWon
                    ? 3.2 + _rng.nextDouble() * 9.0
                    : 8.6 + _rng.nextDouble() * 10.0,
                aiTheme: aiWon,
              );
            }
          }
        }
        _confettiTimer -= dt;
        if (_confettiTimer <= 0.0) {
          _confettiTimer = isFinale ? 0.13 : 0.18;
          _spawnConfettiBurst(aiTheme: aiWon);
        }
        if (!_victoryPulseDone && _postMatchTimer >= 1.15) {
          _victoryPulseDone = true;
          _spawnWinnerTeamCelebration(aiWon ? Team.ai : Team.player);
        } else if (_finalePulseStage == 0 && _postMatchTimer >= 4.8) {
          _finalePulseStage = 1;
          _spawnWinnerTeamCelebration(aiWon ? Team.ai : Team.player);
        } else if (_finalePulseStage == 1 && _postMatchTimer >= 6.2) {
          _finalePulseStage = 2;
          _spawnWinnerTeamCelebration(aiWon ? Team.ai : Team.player);
        }
      }

      // Đổi sang emoji khịa thứ 2 khi đối thủ thắng (hoặc AI thắng ở AI vs AI)
      if (!_postMatchTauntSwapped && _postMatchTimer >= 1.45) {
        _postMatchTauntSwapped = true;
        if (result == MatchResult.aiWin) {
          final secondTaunt = aiEmote?.kind == EmoteKind.laugh
              ? EmoteKind.cry
              : EmoteKind.laugh;
          _triggerAiEmote(secondTaunt, force: true, duration: 3.6);
        } else if (isAiVsAi &&
            result == MatchResult.playerWin &&
            allyCharacter != null) {
          _triggerBlueAiEmote(EmoteKind.laugh, duration: 3.6);
        }
      }

      if (!wasShowing && _showResultOverlay) {
        _emitHudNow();
      }
      notifyListeners();
      return;
    }

    if (isPaused) return;

    matchTime += dt;

    if (screenShakeTimer > 0.0) {
      screenShakeTimer = max(0.0, screenShakeTimer - dt);
    }
    if (impactFlashTimer > 0.0) {
      impactFlashTimer = max(0.0, impactFlashTimer - dt);
    }
    if (phase != MatchPhase.tiebreaker) {
      _dustTimer += dt;
      if (_dustTimer >= 0.18) {
        _dustTimer = 0.0;
        for (final u in units) {
          if (u.isDead || u.isDeploying || u.isFlying || u.isFrozen) continue;
          if (u.isCharged ||
              u.unitCode == 'giant' ||
              u.unitCode == 'mini_golem' ||
              u.unitCode == 'pekka' ||
              u.unitCode == 'hog_rider') {
            _spawnBurst(
              u.x,
              u.y + u.radius * 0.35,
              count: u.isCharged ? 2 : 1,
              color: u.isCharged
                  ? const Color(0xFFFDE047)
                  : const Color(0xFFE7E5E4),
              speed: u.isCharged ? 2.2 : 1.1,
              shape: ParticleShape.circle,
              size: u.isCharged ? 2.8 : 2.2,
            );
          }
        }
      }
    }

    if (_introTimer > 0.0) {
      _introTimer = max(0.0, _introTimer - dt);
      if (_introTimer <= 0.0 && _pendingGreetingEmote) {
        _pendingGreetingEmote = false;
        _triggerAiEmote(aiCharacter.greetingEmote, force: true);
      } else {
        _emitHudNow();
      }
    }

    if (_bannerTimer > 0.0) {
      _bannerTimer -= dt;
      if (_bannerTimer <= 0.0) {
        _bannerText = null;
      }
    }

    _updateMatchClock(dt);
    if (phase == MatchPhase.ended) {
      _emitHudNow();
      notifyListeners();
      return;
    }

    if (phase != MatchPhase.tiebreaker) {
      _aiTeamDeployCooldown = max(0.0, _aiTeamDeployCooldown - dt);
      _blueTeamDeployCooldown = max(0.0, _blueTeamDeployCooldown - dt);
      _updateElixir(dt);
      if (isTwoVsTwo) {
        // Luân phiên thứ tự AI địch 1 & 2 để không tranh lượt và không thả cùng lúc
        final checkFirst = _aiTurnToggle == 0;
        _aiTurnToggle = 1 - _aiTurnToggle;
        if (checkFirst) {
          _ai.update(
            dt,
            this,
            deck: aiDeck,
            currentElixir: aiElixir,
            opponentHasPlayedCard: playerHasPlayedCard,
            playCard: playAiCard,
          );
          _ai2?.update(
            dt,
            this,
            deck: ai2Deck!,
            currentElixir: ai2Elixir,
            opponentHasPlayedCard: playerHasPlayedCard,
            playCard: (idx, x, y) => _playSeatCard(
              team: Team.ai,
              deck: ai2Deck!,
              handIndex: idx,
              x: x,
              y: y,
              isAlly: false,
              seatIndex: 2,
            ),
          );
        } else {
          _ai2?.update(
            dt,
            this,
            deck: ai2Deck!,
            currentElixir: ai2Elixir,
            opponentHasPlayedCard: playerHasPlayedCard,
            playCard: (idx, x, y) => _playSeatCard(
              team: Team.ai,
              deck: ai2Deck!,
              handIndex: idx,
              x: x,
              y: y,
              isAlly: false,
              seatIndex: 2,
            ),
          );
          _ai.update(
            dt,
            this,
            deck: aiDeck,
            currentElixir: aiElixir,
            opponentHasPlayedCard: playerHasPlayedCard,
            playCard: playAiCard,
          );
        }
      } else if (isAiVsAi) {
        if (aiIntentHandIndex != null) {
          _aiIntentTimer -= dt;
          final intentIdx = aiIntentHandIndex!;
          final intentCard = aiDeck.cardAt(intentIdx);
          if (aiElixir < intentCard.elixir) {
            aiIntentHandIndex = null;
            _emitHudNow();
          } else if (_aiIntentTimer <= 0.0 && _aiTeamDeployCooldown <= 0.0) {
            playAiCard(intentIdx, _aiIntentX, _aiIntentY);
            aiIntentHandIndex = null;
            _emitHudNow();
          }
        } else {
          _ai.update(
            dt,
            this,
            deck: aiDeck,
            currentElixir: aiElixir,
            opponentHasPlayedCard: playerHasPlayedCard,
            playCard: (idx, x, y) {
              final card = aiDeck.cardAt(idx);
              if (aiElixir < card.elixir ||
                  _aiTeamDeployCooldown > 0.0 ||
                  !isValidPlacement(Team.ai, card, x, y)) {
                return false;
              }
              aiIntentHandIndex = idx;
              _aiIntentX = x;
              _aiIntentY = y;
              _aiIntentDuration = 1.25 + _rng.nextDouble() * 0.45;
              _aiIntentTimer = _aiIntentDuration;
              _emitHudNow();
              return true;
            },
          );
        }
      } else {
        _ai.update(
          dt,
          this,
          deck: aiDeck,
          currentElixir: aiElixir,
          opponentHasPlayedCard: playerHasPlayedCard,
          playCard: playAiCard,
        );
      }
      if (_hasBlueAi) {
        if (allyIntentHandIndex != null) {
          _allyIntentTimer -= dt;
          final intentIdx = allyIntentHandIndex!;
          final intentCard = allyDeck!.cardAt(intentIdx);
          if (allyElixir < intentCard.elixir) {
            allyIntentHandIndex = null;
            _emitHudNow();
          } else if (_allyIntentTimer <= 0.0 &&
              _blueTeamDeployCooldown <= 0.0) {
            _playSeatCard(
              team: Team.player,
              deck: allyDeck!,
              handIndex: intentIdx,
              x: _allyIntentX,
              y: _allyIntentY,
              isAlly: true,
              seatIndex: 0,
            );
            allyIntentHandIndex = null;
            _emitHudNow();
          }
        } else {
          _allyAi?.update(
            dt,
            this,
            deck: allyDeck!,
            currentElixir: allyElixir,
            opponentHasPlayedCard: aiTeamHasPlayedCard,
            playCard: (idx, x, y) {
              final card = allyDeck!.cardAt(idx);
              if (allyElixir < card.elixir ||
                  _blueTeamDeployCooldown > 0.0 ||
                  !isValidPlacement(Team.player, card, x, y)) {
                return false;
              }
              // Giữ thẻ bài nhô lên để người xem biết AI định đánh gì (AI vs AI chờ lâu hơn như người thật)
              allyIntentHandIndex = idx;
              _allyIntentX = x;
              _allyIntentY = y;
              _allyIntentDuration =
                  isAiVsAi ? (1.25 + _rng.nextDouble() * 0.45) : 0.95;
              _allyIntentTimer = _allyIntentDuration;
              _emitHudNow();
              return true;
            },
          );
        }
      }
      _updateActiveZones(dt);
      _updatePendingTrades(dt);
      _updateTowers(dt);
      _updateUnits(dt);
      _applyUnitSeparation(dt);
      _processDeaths();
      _updateProjectiles(dt);
      _processDeaths();
    }

    _updateEffects(dt);
    _updateDecals(dt);
    _updateParticles(dt);
    _updateFloatingTexts(dt);

    _hudSyncTimer += dt;
    if (_hudSyncTimer >= 0.08) {
      _hudSyncTimer = 0.0;
      _emitHudNow();
    }

    notifyListeners();
  }

  void _updateEmotes(double dt) {
    var dirty = false;
    if (playerEmoteCooldown > 0.0) {
      playerEmoteCooldown = max(0.0, playerEmoteCooldown - dt);
    }
    if (_aiEmoteCooldown > 0.0) {
      _aiEmoteCooldown = max(0.0, _aiEmoteCooldown - dt);
    }
    if (phase != MatchPhase.ended && !isPaused) {
      if (_aiPendingReplyEmote != null) {
        _aiReplyTimer -= dt;
        if (_aiReplyTimer <= 0.0) {
          final kind = _aiPendingReplyEmote!;
          _aiPendingReplyEmote = null;
          _triggerAiEmote(kind);
        }
      }
      _aiRandomEmoteTimer -= dt;
      if (_aiRandomEmoteTimer <= 0.0) {
        _aiRandomEmoteTimer = 4.5 + _rng.nextDouble() * 4.0;
        if (_aiEmoteCooldown <= 0.0) {
          _triggerAiEmote(_pickContextualAiEmote(null));
        }
      }
    }
    if (playerEmote != null) {
      final left = playerEmote!.remainingSeconds - dt;
      if (left <= 0.0) {
        playerEmote = null;
        dirty = true;
      } else {
        playerEmote = ActiveEmote(
          kind: playerEmote!.kind,
          remainingSeconds: left,
          totalDuration: playerEmote!.totalDuration,
        );
      }
    }
    if (aiEmote != null) {
      final left = aiEmote!.remainingSeconds - dt;
      if (left <= 0.0) {
        aiEmote = null;
        dirty = true;
      } else {
        aiEmote = ActiveEmote(
          kind: aiEmote!.kind,
          remainingSeconds: left,
          totalDuration: aiEmote!.totalDuration,
        );
      }
    }
    if (dirty) _emitHudNow();
  }

  void _updateActiveZones(double dt) {
    for (final z in activeZones) {
      z.elapsed += dt;
      if (z.kind == ZoneKind.rage) {
        for (final u in units) {
          if (u.team == z.team && !u.isDead && u.distanceTo(z.x, z.y) <= z.radius) {
            u.applyRage(0.35);
          }
        }
        for (final t in towers) {
          if (t.team == z.team && !t.isDestroyed && t.distanceTo(z.x, z.y) <= z.radius + t.radius * 0.6) {
            t.applyRage(0.35);
          }
        }
      } else if (z.kind == ZoneKind.tornado) {
        // Xoáy hút mọi lính địch (không phải công trình) về tâm xoáy
        for (final u in units) {
          if (u.team == z.team || u.isDead || u.isBuilding || u.isHidden) continue;
          final d = u.distanceTo(z.x, z.y);
          if (d <= z.radius + u.radius) {
            if (d > 0.25) {
              final pull = 2.6 * dt;
              final nx = (z.x - u.x) / d;
              final ny = (z.y - u.y) / d;
              u.x = (u.x + nx * pull).clamp(0.35, ArenaConstants.width - 0.35);
              u.y = (u.y + ny * pull).clamp(0.35, ArenaConstants.height - 0.35);
            }
          }
        }
        z.tickTimer += dt;
        if (z.tickTimer >= 0.50) {
          z.tickTimer -= 0.50;
          for (final u in units) {
            if (u.team != z.team &&
                !u.isDead &&
                !u.isHidden &&
                u.distanceTo(z.x, z.y) <= z.radius + u.radius * 0.5) {
              _damageUnit(u, z.damagePerTick, showNumber: !u.isSwarmMember);
            }
          }
          for (final t in towers) {
            if (t.team != z.team &&
                !t.isDestroyed &&
                t.distanceTo(z.x, z.y) <= z.radius + t.radius * 0.65) {
              _damageTower(t, z.damagePerTick * z.crownTowerRatio);
            }
          }
        }
      } else if (z.kind == ZoneKind.poison) {
        for (final u in units) {
          if (u.team != z.team && !u.isDead && u.distanceTo(z.x, z.y) <= z.radius + u.radius * 0.5) {
            u.applySlow(0.35);
          }
        }
        z.tickTimer += dt;
        if (z.tickTimer >= 0.50) {
          z.tickTimer -= 0.50;
          for (final u in units) {
            if (u.team != z.team &&
                !u.isDead &&
                u.distanceTo(z.x, z.y) <= z.radius + u.radius * 0.5) {
              _damageUnit(u, z.damagePerTick, showNumber: !u.isSwarmMember);
            }
          }
          for (final t in towers) {
            if (t.team != z.team &&
                !t.isDestroyed &&
                t.distanceTo(z.x, z.y) <= z.radius + t.radius * 0.65) {
              _damageTower(t, z.damagePerTick * z.crownTowerRatio);
            }
          }
        }
      }
      if (z.kind == ZoneKind.deathBomb && z.isDone) {
        _addEffect(SpellEffectModel(
          kind: EffectKind.deathBoom,
          x: z.x,
          y: z.y,
          radius: z.radius,
          color: const Color(0xFFF97316),
          duration: 0.50,
        ));
        _triggerShake(0.22, 4.2);
        onSfx?.call(SfxKind.spellFireball, 0.80);
        for (final other in units) {
          if (other.team == z.team || other.isDead) continue;
          if (other.distanceTo(z.x, z.y) <= z.radius + other.radius) {
            _damageUnit(other, z.damagePerTick, showNumber: true);
            if (z.knockback > 0.0) {
              other.applyKnockback(z.x, z.y, z.knockback);
            }
          }
        }
        for (final t in towers) {
          if (t.team == z.team || t.isDestroyed) continue;
          if (t.distanceTo(z.x, z.y) <= z.radius + t.radius) {
            _damageTower(t, z.damagePerTick * z.crownTowerRatio);
          }
        }
      }
      if (z.kind == ZoneKind.poison) {
        _addDecal(GroundDecal(
          kind: DecalKind.poisonStain,
          x: z.x,
          y: z.y,
          radius: z.radius,
          duration: 3.5,
        ));
      }
    }
    activeZones.removeWhere((z) => z.isDone);
  }

  void _updateMatchClock(double dt) {
    if (phase == MatchPhase.tiebreaker) {
      _updateTiebreaker(dt);
      return;
    }

    remainingSeconds = max(0.0, remainingSeconds - dt);

    if (phase == MatchPhase.regular &&
        remainingSeconds <= ArenaConstants.doubleElixirThreshold) {
      phase = MatchPhase.doubleElixir;
      _showBanner('⚡ x2 ELIXIR!', 0.8);
      onHaptic?.call(HapticKind.phaseAlert);
      onSfx?.call(SfxKind.fanfareAlert, 0.94);
      _emitHudNow();
    }

    if (remainingSeconds <= 0.0) {
      if (playerCrowns != aiCrowns) {
        _finishMatch(
          playerCrowns > aiCrowns ? MatchResult.playerWin : MatchResult.aiWin,
          'Hết giờ ($playerCrowns - $aiCrowns)',
        );
      } else if (phase == MatchPhase.doubleElixir) {
        phase = MatchPhase.overtime;
        remainingSeconds = ArenaConstants.overtimeDuration;
        _showBanner('OVERTIME!', 0.8);
        onHaptic?.call(HapticKind.phaseAlert);
        onSfx?.call(SfxKind.fanfareAlert, 0.95);
        _emitHudNow();
      } else if (phase == MatchPhase.overtime) {
        phase = MatchPhase.tiebreaker;
        selectedHandIndex = null;
        previewX = null;
        previewY = null;
        aiIntentHandIndex = null;
        _aiIntentTimer = 0.0;
        allyIntentHandIndex = null;
        _allyIntentTimer = 0.0;
        projectiles.clear();
        activeZones.clear();
        for (final u in units) {
          u.hitFlashTimer = 0.0;
        }
        for (final t in towers) {
          t.hitFlashTimer = 0.0;
          t.recoilTimer = 0.0;
        }
        _showBanner('TIEBREAKER!', 0.8);
        onHaptic?.call(HapticKind.phaseAlert);
        onSfx?.call(SfxKind.fanfareAlert, 0.96);
        _emitHudNow();
      }
    }
  }

  void _updateTiebreaker(double dt) {
    final drain = ArenaConstants.tiebreakerDrainPerSec * dt;
    var playerLostTower = false;
    var aiLostTower = false;
    var lowestPlayerHp = double.infinity;
    var lowestAiHp = double.infinity;

    for (final t in towers) {
      if (t.isDestroyed) continue;
      if (t.hitFlashTimer > 0.0) {
        t.hitFlashTimer = max(0.0, t.hitFlashTimer - dt);
      }
      if (t.recoilTimer > 0.0) {
        t.recoilTimer = max(0.0, t.recoilTimer - dt);
      }
      if (t.kingActivateTimer > 0.0) {
        t.kingActivateTimer = max(0.0, t.kingActivateTimer - dt);
      }
      t.hp = max(0.0, t.hp - drain);
      if (t.team == Team.player) {
        if (t.hp < lowestPlayerHp) lowestPlayerHp = t.hp;
        if (t.hp <= 0.0) {
          t.isDestroyed = true;
          playerLostTower = true;
          aiCrowns = min(3, aiCrowns + (t.type == TowerType.king ? 3 : 1));
          _addEffect(SpellEffectModel(
            kind: EffectKind.towerCollapse,
            x: t.x,
            y: t.y,
            radius: t.radius * 2.5,
            color: const Color(0xFFF59E0B),
            duration: 0.85,
          ));
          _addDecal(GroundDecal(
            kind: DecalKind.rubble,
            x: t.x,
            y: t.y,
            radius: t.radius * 1.45,
            duration: 180.0,
            team: t.team,
          ));
        }
      } else {
        if (t.hp < lowestAiHp) lowestAiHp = t.hp;
        if (t.hp <= 0.0) {
          t.isDestroyed = true;
          aiLostTower = true;
          playerCrowns =
              min(3, playerCrowns + (t.type == TowerType.king ? 3 : 1));
          _addEffect(SpellEffectModel(
            kind: EffectKind.towerCollapse,
            x: t.x,
            y: t.y,
            radius: t.radius * 2.5,
            color: const Color(0xFFF59E0B),
            duration: 0.85,
          ));
          _addDecal(GroundDecal(
            kind: DecalKind.rubble,
            x: t.x,
            y: t.y,
            radius: t.radius * 1.45,
            duration: 180.0,
            team: t.team,
          ));
        }
      }
    }

    if (playerLostTower || aiLostTower) {
      _triggerShake(0.38, 7.5);
      onHaptic?.call(HapticKind.towerDown);
      onSfx?.call(SfxKind.towerDown, 1.00);
      if (aiLostTower && !playerLostTower) {
        _finishMatch(MatchResult.playerWin, 'Thắng bằng Tiebreaker');
      } else if (playerLostTower && !aiLostTower) {
        _finishMatch(MatchResult.aiWin, 'Thua do Tiebreaker');
      } else if (lowestPlayerHp > lowestAiHp) {
        _finishMatch(MatchResult.playerWin, 'Thắng sát nút Tiebreaker');
      } else if (lowestAiHp > lowestPlayerHp) {
        _finishMatch(MatchResult.aiWin, 'Thua sát nút Tiebreaker');
      } else {
        _finishMatch(MatchResult.draw, 'Hòa tuyệt đối');
      }
    }
  }

  void _updateElixir(double dt) {
    final baseRate = isDoubleElixir
        ? ArenaConstants.doubleElixirPerSec
        : ArenaConstants.regularElixirPerSec;
    final modeScale = isTwoVsTwo ? ArenaConstants.twoVsTwoElixirScale : 1.0;
    if (isAiVsAi) {
      // Xem AI đấu AI: tốc độ hồi dầu công bằng 1.0× cho cả 2 AI
      allyElixir = min(ArenaConstants.maxElixir, allyElixir + baseRate * dt);
      aiElixir = min(ArenaConstants.maxElixir, aiElixir + baseRate * dt);
      return;
    }
    playerElixir = min(
      ArenaConstants.maxElixir,
      playerElixir + baseRate * modeScale * dt,
    );
    aiElixir = min(
      ArenaConstants.maxElixir,
      aiElixir + baseRate * modeScale * difficulty.elixirRateMultiplier * dt,
    );
    if (isTwoVsTwo) {
      allyElixir = min(
        ArenaConstants.maxElixir,
        allyElixir + baseRate * modeScale * dt,
      );
      ai2Elixir = min(
        ArenaConstants.maxElixir,
        ai2Elixir + baseRate * modeScale * difficulty.elixirRateMultiplier * dt,
      );
    }
  }

  void _updateTowers(double dt) {
    for (final tower in towers) {
      if (tower.isDestroyed) continue;
      if (tower.hitFlashTimer > 0.0) {
        tower.hitFlashTimer = max(0.0, tower.hitFlashTimer - dt);
      }
      if (tower.recoilTimer > 0.0) {
        tower.recoilTimer = max(0.0, tower.recoilTimer - dt);
      }
      if (tower.kingActivateTimer > 0.0) {
        tower.kingActivateTimer = max(0.0, tower.kingActivateTimer - dt);
      }
      if (tower.slowTimer > 0.0) {
        tower.slowTimer = max(0.0, tower.slowTimer - dt);
      }
      if (tower.rageTimer > 0.0) {
        tower.rageTimer = max(0.0, tower.rageTimer - dt);
      }
      if (tower.freezeTimer > 0.0) {
        tower.freezeTimer = max(0.0, tower.freezeTimer - dt);
        if (tower.freezeTimer <= 0.0) {
          // Bonus C: tinh thể băng vỡ văng ra khi hết đóng băng trên trụ
          _spawnBurst(
            tower.x,
            tower.y,
            count: 9,
            color: const Color(0xFFBAE6FD),
            speed: 3.6,
            shape: ParticleShape.shard,
            size: 3.4,
          );
        }
        continue;
      }
      if (tower.stunTimer > 0.0) {
        tower.stunTimer = max(0.0, tower.stunTimer - dt);
        continue;
      }
      if (!tower.isActive) continue;

      if (tower.attackCooldown > 0.0) {
        tower.attackCooldown -= dt * tower.effectiveAttackSpeedMultiplier;
      }

      // Chưa bắn phát đầu -> chuyển sang mục tiêu gần hơn rõ rệt; đã bắn -> khóa chặt cho tới khi chết/ra tầm
      UnitModel? target;
      if (tower.targetUid != null) {
        final locked = _findUnitByUid(tower.targetUid!);
        if (locked != null &&
            !locked.isDead &&
            !locked.isUntargetable &&
            _isInTowerReach(tower, locked)) {
          if (tower.hasAttackedCurrentTarget) {
            target = locked;
          } else {
            final closer = _findNearestEnemyUnitForTower(tower);
            if (closer != null &&
                closer.uid != locked.uid &&
                tower.distanceTo(closer.x, closer.y) + 0.35 <
                    tower.distanceTo(locked.x, locked.y)) {
              tower.targetUid = closer.uid;
              tower.hasAttackedCurrentTarget = false;
              target = closer;
            } else {
              target = locked;
            }
          }
        } else {
          tower.targetUid = null;
          tower.hasAttackedCurrentTarget = false;
        }
      }
      if (target == null) {
        target = _findNearestEnemyUnitForTower(tower);
        if (target?.uid != tower.targetUid) {
          tower.hasAttackedCurrentTarget = false;
        }
        tower.targetUid = target?.uid;
      }

      if (target != null) {
        tower.turretAngle = atan2(target.y - tower.y, target.x - tower.x);
        if (tower.attackCooldown <= 0.0) {
          tower.attackCooldown = tower.attackInterval;
          tower.recoilTimer = 0.14;
          tower.hasAttackedCurrentTarget = true;
          // Âm thanh bắn trụ dịu nhỏ hẳn để làm nổi bật âm thanh thẻ bài & chiêu thức
          onSfx?.call(
            SfxKind.shotTower,
            tower.team == Team.player ? 0.09 : 0.06,
          );
          projectiles.add(ProjectileModel(
            uid: _nextUid++,
            team: tower.team,
            kind: tower.queenMode == QueenTowerMode.cannon
                ? ProjectileKind.cannonBall
                : tower.queenMode == QueenTowerMode.rapid
                    ? ProjectileKind.xbowBolt
                    : ProjectileKind.towerShot,
            color: tower.team == Team.player
                ? const Color(0xFF93C5FD)
                : const Color(0xFFFCA5A5),
            startX: tower.x,
            startY: tower.y - 0.35,
            targetX: target.x,
            targetY: target.y,
            speed: tower.queenMode == QueenTowerMode.cannon
                ? 13.0
                : tower.queenMode == QueenTowerMode.rapid
                    ? 17.5
                    : 14.5,
            damage: tower.damage,
            targetUid: target.uid,
            sourceTowerId: tower.id,
          ));
        }
      }
    }
  }

  void _updateUnits(double dt) {
    final buildingsToSpawn = <UnitModel>[];
    for (final u in units) {
      if (u.isDead) continue;

      if (u.hitFlashTimer > 0.0) {
        u.hitFlashTimer = max(0.0, u.hitFlashTimer - dt);
      }
      if (u.attackAnimTimer > 0.0) {
        u.attackAnimTimer = max(0.0, u.attackAnimTimer - dt);
      }
      if (u.riverJumpTimer > 0.0) {
        u.riverJumpTimer = max(0.0, u.riverJumpTimer - dt);
        if (u.riverJumpTimer <= 0.0) {
          // Bọt nước văng khi Hog đáp xuống bờ kia
          _addEffect(SpellEffectModel(
            kind: EffectKind.ring,
            x: u.x,
            y: u.y,
            radius: 0.95,
            color: const Color(0xFFE0F2FE),
            duration: 0.30,
          ));
          _spawnBurst(
            u.x,
            u.y,
            count: 6,
            color: const Color(0xFFFFFFFF),
            speed: 2.8,
            shape: ParticleShape.circle,
            size: 2.4,
          );
        }
      }
      if (u.slowTimer > 0.0) {
        u.slowTimer = max(0.0, u.slowTimer - dt);
      }
      if (u.scorchTimer > 0.0) {
        u.scorchTimer = max(0.0, u.scorchTimer - dt);
        if (_rng.nextDouble() < dt * 4.5) {
          _spawnBurst(
            u.x + (_rng.nextDouble() - 0.5) * u.radius * 0.8,
            u.y - u.radius * 0.4,
            count: 1,
            color: const Color(0xFF1F2937),
            speed: 0.9,
            shape: ParticleShape.circle,
            size: 2.4,
          );
        }
      }
      if (u.burnTimer > 0.0) {
        u.burnTimer = max(0.0, u.burnTimer - dt);
        u.burnTickTimer += dt;
        if (u.burnTickTimer >= 0.60) {
          u.burnTickTimer -= 0.60;
          _damageUnit(u, 12.0, showNumber: true);
          if (u.isDead) continue;
        }
        if (_rng.nextDouble() < dt * 7.0) {
          _spawnBurst(
            u.x + (_rng.nextDouble() - 0.5) * u.radius * 0.9,
            u.y - u.radius * 0.5,
            count: 1,
            color: const Color(0xFFF97316),
            speed: 1.5,
            shape: ParticleShape.spark,
            size: 2.3,
          );
        }
      } else {
        u.burnTickTimer = 0.0;
      }
      if (u.rageTimer > 0.0) {
        u.rageTimer = max(0.0, u.rageTimer - dt);
      }
      // Bonus E: khói mệt nhẹ trên các Tank lớn còn dưới 25% máu
      if (u.maxHp >= 1500 &&
          u.hpRatio < 0.25 &&
          !u.isDeploying &&
          _rng.nextDouble() < dt * 3.2) {
        _spawnBurst(
          u.x + (_rng.nextDouble() - 0.5) * u.radius * 0.8,
          u.y - u.radius * 0.5,
          count: 1,
          color: const Color(0xFF475569),
          speed: 0.8,
          shape: ParticleShape.circle,
          size: 2.6,
        );
      }

      // Đang bay nhảy vòng cung (Mega Knight / Fire Spirit / Ice Spirit) hoặc lướt phóng (Bandit)
      if (u.isLeaping) {
        u.knockbackVx = 0.0;
        u.knockbackVy = 0.0;
        u.leapAirTimer = max(0.0, u.leapAirTimer - dt);
        final lt = u.leapProgress;
        u.x = (u.leapStartX + (u.leapTargetX - u.leapStartX) * lt)
            .clamp(0.35, ArenaConstants.width - 0.35);
        u.y = (u.leapStartY + (u.leapTargetY - u.leapStartY) * lt)
            .clamp(0.35, ArenaConstants.height - 0.35);
        if (_rng.nextDouble() < dt * (u.isDashLeap ? 42.0 : 26.0)) {
          final isIce = u.freezeOnHitDuration > 0.0;
          _spawnBurst(
            u.x,
            u.y,
            count: 1,
            color: u.isDashLeap
                ? const Color(0xFF34D399)
                : u.suicideSplash
                    ? (isIce ? const Color(0xFF7DD3FC) : const Color(0xFFF97316))
                    : const Color(0xFFFDE047),
            speed: u.isDashLeap ? 2.2 : 1.5,
            shape: ParticleShape.spark,
            size: u.isDashLeap ? 3.0 : (u.suicideSplash ? 2.6 : 3.2),
          );
        }
        if (u.leapAirTimer <= 0.0) {
          _resolveLeapLanding(u);
        }
        continue;
      }

      if (u.knockbackVx.abs() > 0.05 || u.knockbackVy.abs() > 0.05) {
        if (u.isJumpWindup) {
          u.knockbackVx = 0.0;
          u.knockbackVy = 0.0;
        } else {
          u.x = (u.x + u.knockbackVx * dt)
              .clamp(0.35, ArenaConstants.width - 0.35);
          u.y = (u.y + u.knockbackVy * dt)
              .clamp(0.35, ArenaConstants.height - 0.35);
          final damp = pow(0.04, dt).toDouble();
          u.knockbackVx *= damp;
          u.knockbackVy *= damp;
        }
      }

      if (u.deployTimer > 0.0) {
        u.deployTimer = max(0.0, u.deployTimer - dt);
        continue;
      }

      // Royal Ghost tự tàng hình sau 1.6s không ra đòn (không đếm khi đang bị đóng băng/choáng)
      if (u.stealthDelay > 0.0 &&
          !u.isStealthed &&
          !u.isFrozen &&
          !u.isStunned) {
        u.stealthTimer -= dt;
        if (u.stealthTimer <= 0.0) {
          u.isStealthed = true;
          _spawnBurst(
            u.x,
            u.y,
            count: 4,
            color: const Color(0xFF67E8F9),
            speed: 1.4,
            shape: ParticleShape.circle,
            size: 2.6,
          );
        }
      }

      // Đòn đáp đất nổ lan khi xuất hiện (Mega Knight)
      if (!u.spawnImpactDone && u.spawnDamage > 0.0) {
        u.spawnImpactDone = true;
        _addEffect(SpellEffectModel(
          kind: EffectKind.fireExplosion,
          x: u.x,
          y: u.y,
          radius: u.spawnSplashRadius,
          color: const Color(0xFFFACC15),
          duration: 0.45,
        ));
        _triggerShake(0.20, 3.8);
        onSfx?.call(SfxKind.abilityMegaClaw, 0.88);
        for (final other in units) {
          if (other.team == u.team || other.isDead || other.isHidden || other.isFlying) continue;
          if (u.distanceTo(other.x, other.y) <= u.spawnSplashRadius + other.radius) {
            _damageUnit(other, u.spawnDamage, showNumber: true, isCrit: true);
            other.applyKnockback(u.x, u.y, 0.85);
          }
        }
        for (final t in towers) {
          if (t.team == u.team || t.isDestroyed) continue;
          if (u.distanceTo(t.x, t.y) <= u.spawnSplashRadius + t.radius) {
            _damageTower(t, u.spawnDamage);
          }
        }
      }

      // Công trình tụt máu theo thời gian tồn tại & tự sinh quân / bơm Elixir
      if (u.isBuilding && u.lifetime > 0.0) {
        u.hp -= (u.maxHp / u.lifetime) * dt;
        if (u.hp <= 0.0) {
          u.hp = 0.0;
          u.isDead = true;
          continue;
        }
        if (u.periodicSpawnInterval > 0.0 && u.freezeTimer <= 0.0 && u.stunTimer <= 0.0) {
          u.periodicTimer -= dt * u.effectiveAttackSpeedMultiplier;
          if (u.periodicTimer <= 0.0) {
            u.periodicTimer = u.periodicSpawnInterval;
            if (u.periodicElixirGain > 0.0) {
              if (u.team == Team.player) {
                playerElixir = min(ArenaConstants.maxElixir, playerElixir + u.periodicElixirGain);
              } else {
                aiElixir = min(ArenaConstants.maxElixir, aiElixir + u.periodicElixirGain);
              }
              _addFloatingText(FloatingTextModel(
                text: '+${u.periodicElixirGain.round()}E',
                x: u.x,
                y: u.y - u.radius - 0.3,
                color: const Color(0xFFE879F9),
                fontSize: 12.0,
                duration: 0.90,
              ));
            } else if (u.periodicSpawnUnitCode != null && u.periodicSpawnCount > 0) {
              buildingsToSpawn.add(u);
            }
          }
        }
      }

      if (u.freezeTimer > 0.0) {
        u.freezeTimer = max(0.0, u.freezeTimer - dt);
        u.hasActiveBeam = false;
        if (u.freezeTimer <= 0.0) {
          // Bonus C: tinh thể băng vỡ văng ra khi lính hết đóng băng
          _spawnBurst(
            u.x,
            u.y,
            count: 7,
            color: const Color(0xFFBAE6FD),
            speed: 3.4,
            shape: ParticleShape.shard,
            size: 3.0,
          );
        }
        continue;
      }

      if (u.stunTimer > 0.0) {
        u.stunTimer = max(0.0, u.stunTimer - dt);
        u.leapWindupTimer = 0.0;
        u.hasActiveBeam = false;
        continue;
      }

      // Gồng lấy đà trước khi bật nhảy (Mega Knight / Fire Spirit / Ice Spirit)
      if (u.isJumpWindup) {
        u.leapWindupTimer =
            max(0.0, u.leapWindupTimer - dt * u.effectiveAttackSpeedMultiplier);
        if (u.leapWindupTimer <= 0.0) {
          double targetX = u.leapTargetX;
          double targetY = u.leapTargetY;
          double stopRadius = 0.0;
          if (u.leapTargetUid != null) {
            final tUnit = _findUnitByUid(u.leapTargetUid!);
            if (tUnit != null && !tUnit.isDead && !tUnit.isHidden) {
              targetX = tUnit.x;
              targetY = tUnit.y;
              stopRadius = u.suicideSplash ? 0.0 : tUnit.radius * 0.25;
            }
          } else if (u.leapTargetTowerId != null) {
            final tTower = findTowerById(u.leapTargetTowerId!);
            if (tTower != null && !tTower.isDestroyed) {
              targetX = tTower.x;
              targetY = tTower.y;
              stopRadius = u.suicideSplash ? 0.0 : tTower.radius + u.radius * 0.25;
            }
          }
          final ldx = targetX - u.x;
          final ldy = targetY - u.y;
          final ld = sqrt(ldx * ldx + ldy * ldy);
          final maxDist = u.jumpMaxRange + 1.6;
          var landDist = max(0.0, ld - stopRadius);
          if (landDist > maxDist) landDist = maxDist;
          if (ld > 0.001) {
            u.leapTargetX =
                (u.x + (ldx / ld) * landDist).clamp(0.45, ArenaConstants.width - 0.45);
            u.leapTargetY =
                (u.y + (ldy / ld) * landDist).clamp(0.45, ArenaConstants.height - 0.45);
            u.facingAngle = atan2(ldy, ldx);
          }
          u.leapStartX = u.x;
          u.leapStartY = u.y;
          u.leapAirTimer = u.jumpAirDuration;
          if (!u.suicideSplash) {
            onSfx?.call(SfxKind.chargeDash, u.team == Team.player ? 0.78 : 0.50);
          }
        }
        continue;
      }

      if (u.attackCooldown > 0.0) {
        u.attackCooldown -= dt * u.effectiveAttackSpeedMultiplier;
      }

      // Công trình thuần sinh quân / bơm dầu không cần tìm mục tiêu bắn
      if (u.isBuilding && u.damage <= 0.0) {
        continue;
      }

      final prevTargetUid = u.targetUid;
      final prevTargetTowerId = u.targetTowerId;
      final targetInfo = _acquireTarget(u);
      if (targetInfo == null) {
        u.hasActiveBeam = false;
        u.beamChargeTime = 0.0;
        if (u.hiddenWhenIdle) u.isHidden = true;
        continue;
      }
      // Đổi mục tiêu -> reset ngay tia đốt tăng dần của Inferno Dragon / Inferno Tower
      if (u.rampDamage &&
          (u.targetUid != prevTargetUid ||
              u.targetTowerId != prevTargetTowerId)) {
        u.hasActiveBeam = false;
        u.beamChargeTime = 0.0;
      }

      final (tx, ty, targetRadius, unitTarget, towerTarget) = targetInfo;
      final dx = tx - u.x;
      final dy = ty - u.y;
      final dist = sqrt(dx * dx + dy * dy);
      u.facingAngle = atan2(dy, dx);

      final attackReach = towerTarget != null
          ? towerAttackReachFor(u, targetRadius)
          : u.range + targetRadius;
      final insideMin = u.minRange <= 0.0 || dist >= u.minRange;
      final inAttackRange = dist <= attackReach && insideMin;

      // Kích hoạt nhảy vòng cung (Mega Knight trong 3.2–5.2 ô / Spirit trong tầm nhảy 2.35 ô)
      if (u.canLeap &&
          u.attackCooldown <= 0.0 &&
          dist <= u.jumpMaxRange + targetRadius &&
          (u.jumpMinRange <= 0.0 || dist >= u.jumpMinRange + targetRadius * 0.25)) {
        u.leapWindupTimer = u.jumpWindupDuration;
        u.leapTargetX = tx;
        u.leapTargetY = ty;
        u.leapTargetUid = unitTarget?.uid;
        u.leapTargetTowerId = towerTarget?.id;
        u.hasAttackedCurrentTarget = true;
        u.hasActiveBeam = false;
        continue;
      }

      if (u.hiddenWhenIdle) {
        u.isHidden = !inAttackRange;
      }

      if (inAttackRange) {
        if (u.rampDamage) {
          final maxCharge = u.unitCode == 'inferno_dragon' ? 4.5 : 3.0;
          u.beamChargeTime = min(maxCharge, u.beamChargeTime + dt);
          u.hasActiveBeam = true;
          u.beamTargetX = tx;
          u.beamTargetY = ty;
        }
        if (u.attackCooldown <= 0.0) {
          u.attackCooldown = u.attackInterval;
          u.attackAnimTimer = u.unitCode == 'valkyrie' ? 0.36 : 0.22;
          _performUnitAttack(u, unitTarget, towerTarget, tx, ty);
        }
      } else {
        u.hasActiveBeam = false;
        u.beamChargeTime = 0.0;
        if (u.isBuilding) continue;
        final (moveX, moveY) = _computeMoveDestination(u, tx, ty);
        final mdx = moveX - u.x;
        final mdy = moveY - u.y;
        final mlen = sqrt(mdx * mdx + mdy * mdy);
        if (mlen > 0.01) {
          final effSpeed = u.effectiveMoveSpeed;
          final step = effSpeed * dt;
          u.x = (u.x + (mdx / mlen) * step)
              .clamp(0.35, ArenaConstants.width - 0.35);
          u.y = (u.y + (mdy / mlen) * step)
              .clamp(0.35, ArenaConstants.height - 0.35);
          u.walkPhase += dt * (effSpeed * 5.2);

          // Bụi bước chân lính nặng, tia lửa đột kích, hào quang cuồng nộ & hạt nguyên tố
          if (u.isCharged && _rng.nextDouble() < dt * 15.0) {
            _spawnBurst(
              u.x - cos(u.facingAngle) * u.radius * 0.65,
              u.y - sin(u.facingAngle) * u.radius * 0.65,
              count: 1,
              color: const Color(0xFFFDE047),
              speed: 1.8,
              shape: ParticleShape.spark,
              size: 2.8,
            );
          } else if (u.isRaged && _rng.nextDouble() < dt * 11.0) {
            _spawnBurst(
              u.x,
              u.y,
              count: 1,
              color: const Color(0xFFE879F9),
              speed: 1.6,
              shape: ParticleShape.circle,
              size: 2.6,
            );
          } else if (!u.isFlying &&
              u.maxHp >= 650 &&
              _rng.nextDouble() < dt * 6.0) {
            _spawnBurst(
              u.x,
              u.y + u.radius * 0.2,
              count: 1,
              color: const Color(0xFFE7E5E4),
              speed: 0.9,
              shape: ParticleShape.circle,
              size: 2.6,
            );
          } else if ((u.unitCode == 'ice_wizard' ||
                  u.unitCode == 'ice_golem') &&
              _rng.nextDouble() < dt * 5.0) {
            _spawnBurst(
              u.x,
              u.y,
              count: 1,
              color: const Color(0xFFBAE6FD),
              speed: 1.1,
              shape: ParticleShape.shard,
              size: 2.2,
            );
          } else if ((u.unitCode == 'wizard' || u.unitCode == 'baby_dragon') &&
              _rng.nextDouble() < dt * 4.5) {
            _spawnBurst(
              u.x,
              u.y,
              count: 1,
              color: const Color(0xFFFB923C),
              speed: 1.2,
              shape: ParticleShape.circle,
              size: 2.2,
            );
          }

          // Tích lũy quãng đường để kích hoạt đột kích x2 (Prince / Dark Prince / Battle Ram)
          if (u.chargeDistance > 0.0 && !u.isCharged) {
            u.walkDistanceCharged += step;
            if (u.walkDistanceCharged >= u.chargeDistance) {
              u.isCharged = true;
              onSfx?.call(
                SfxKind.chargeDash,
                u.team == Team.player ? 0.55 : 0.36,
              );
              _addEffect(SpellEffectModel(
                kind: EffectKind.chargeBurst,
                x: u.x,
                y: u.y,
                radius: u.radius * 2.1,
                color: const Color(0xFFFDE047),
                duration: 0.32,
              ));
              _spawnBurst(
                u.x,
                u.y,
                count: 8,
                color: const Color(0xFFFDE047),
                speed: 3.2,
                shape: ParticleShape.spark,
                size: 3.2,
              );
              _addFloatingText(FloatingTextModel(
                text: 'x2!',
                x: u.x,
                y: u.y - u.radius - 0.5,
                color: const Color(0xFFFDE047),
                fontSize: 11.5,
                duration: 0.55,
              ));
            }
          }

          if (u.canJumpRiver &&
              u.y >= ArenaConstants.riverTop - 0.15 &&
              u.y <= ArenaConstants.riverBottom + 0.15 &&
              !ArenaConstants.isOnBridgeX(u.x) &&
              u.riverJumpTimer <= 0.0) {
            u.riverJumpTimer = 0.62;
            _addEffect(SpellEffectModel(
              kind: EffectKind.ring,
              x: u.x,
              y: u.y,
              radius: 0.90,
              color: const Color(0xFFE0F2FE),
              duration: 0.28,
            ));
            _spawnBurst(
              u.x,
              u.y,
              count: 6,
              color: const Color(0xFFFFFFFF),
              speed: 2.8,
              shape: ParticleShape.circle,
              size: 2.3,
            );
          }
        }
      }
    }
    for (final b in buildingsToSpawn) {
      if (!b.isDead) {
        _spawnPeriodicBuildingUnits(b);
      }
    }
  }

  (double, double) _computeMoveDestination(UnitModel u, double tx, double ty) {
    if (u.isFlying || u.canJumpRiver) {
      return (tx, ty);
    }

    final uBelowRiver = u.y > ArenaConstants.riverBottom;
    final uAboveRiver = u.y < ArenaConstants.riverTop;
    final tBelowRiver = ty > ArenaConstants.riverBottom;
    final tAboveRiver = ty < ArenaConstants.riverTop;

    final needCrossDown = uAboveRiver && !tAboveRiver;
    final needCrossUp = uBelowRiver && !tBelowRiver;

    if (needCrossDown || needCrossUp) {
      final bx = ArenaConstants.nearestBridgeX(u.x);
      if ((u.x - bx).abs() > ArenaConstants.bridgeHalfWidth - 0.25) {
        final entryY = needCrossUp
            ? ArenaConstants.riverBottom + 0.35
            : ArenaConstants.riverTop - 0.35;
        return (bx, entryY);
      }
      final exitY = needCrossUp
          ? ArenaConstants.riverTop - 0.35
          : ArenaConstants.riverBottom + 0.35;
      return (bx, exitY);
    }

    if (u.y >= ArenaConstants.riverTop && u.y <= ArenaConstants.riverBottom) {
      final bx = ArenaConstants.nearestBridgeX(u.x);
      if ((u.x - bx).abs() > 0.65) {
        return (bx, u.y);
      }
      return (tx, ty);
    }

    return (tx, ty);
  }

  (double, double, double, UnitModel?, TowerModel?)? _acquireTarget(
    UnitModel u,
  ) {
    const double retargetHysteresis = 0.35;

    if (u.isBuildingHunter) {
      UnitModel? lockedBld;
      double lockedBldDist = double.infinity;
      if (u.targetUid != null) {
        final cand = _findUnitByUid(u.targetUid!);
        if (cand != null &&
            !cand.isDead &&
            cand.isBuilding &&
            !cand.isHidden) {
          lockedBld = cand;
          lockedBldDist = u.distanceTo(cand.x, cand.y);
          if (u.hasAttackedCurrentTarget) {
            return (lockedBld.x, lockedBld.y, lockedBld.radius, lockedBld, null);
          }
        } else {
          u.targetUid = null;
          u.hasAttackedCurrentTarget = false;
        }
      }

      UnitModel? bestBld;
      var bestBldDist = 6.2;
      for (final other in units) {
        if (other.team == u.team ||
            other.isDead ||
            !other.isBuilding ||
            other.isHidden) {
          continue;
        }
        final d = u.distanceTo(other.x, other.y);
        if (d <= bestBldDist) {
          bestBldDist = d;
          bestBld = other;
        }
      }
      if (bestBld != null) {
        if (lockedBld != null &&
            bestBld.uid != lockedBld.uid &&
            bestBldDist + retargetHysteresis >= lockedBldDist) {
          return (lockedBld.x, lockedBld.y, lockedBld.radius, lockedBld, null);
        }
        if (u.targetUid != bestBld.uid) {
          u.hasAttackedCurrentTarget = false;
        }
        u.targetUid = bestBld.uid;
        u.targetTowerId = null;
        return (bestBld.x, bestBld.y, bestBld.radius, bestBld, null);
      }
      if (lockedBld != null) {
        return (lockedBld.x, lockedBld.y, lockedBld.radius, lockedBld, null);
      }

      TowerModel? lockedTower;
      double lockedTowerDist = double.infinity;
      if (u.targetTowerId != null) {
        final cand = findTowerById(u.targetTowerId!);
        if (cand != null && !cand.isDestroyed) {
          lockedTower = cand;
          lockedTowerDist = u.distanceTo(cand.x, cand.y);
          if (u.hasAttackedCurrentTarget) {
            return (
              lockedTower.x,
              lockedTower.y,
              lockedTower.radius,
              null,
              lockedTower,
            );
          }
        } else {
          u.targetTowerId = null;
          u.hasAttackedCurrentTarget = false;
        }
      }
      final tower = _findNearestEnemyTower(u);
      if (tower == null) return null;
      if (lockedTower != null &&
          tower.id != lockedTower.id &&
          u.distanceTo(tower.x, tower.y) + retargetHysteresis >= lockedTowerDist) {
        return (
          lockedTower.x,
          lockedTower.y,
          lockedTower.radius,
          null,
          lockedTower,
        );
      }
      if (u.targetTowerId != tower.id) {
        u.hasAttackedCurrentTarget = false;
      }
      u.targetUid = null;
      u.targetTowerId = tower.id;
      return (tower.x, tower.y, tower.radius, null, tower);
    }

    // 1. Nếu ĐÃ ra chiêu vào lính mục tiêu -> giữ chặt cho đến khi chết/ra tầm
    UnitModel? lockedUnit;
    double lockedUnitDist = double.infinity;
    if (u.targetUid != null) {
      final locked = _findUnitByUid(u.targetUid!);
      if (locked != null &&
          !locked.isDead &&
          _canTargetUnit(u, locked) &&
          u.distanceTo(locked.x, locked.y) <= max(u.range + 4.8, 9.5)) {
        if (u.hasAttackedCurrentTarget) {
          return (locked.x, locked.y, locked.radius, locked, null);
        }
        lockedUnit = locked;
        lockedUnitDist = u.distanceTo(locked.x, locked.y);
      } else {
        u.targetUid = null;
        u.hasAttackedCurrentTarget = false;
      }
    }

    // 2. Nếu ĐÃ ra chiêu vào trụ -> giữ chặt trụ cho đến khi sập
    TowerModel? lockedTower;
    double lockedTowerDist = double.infinity;
    if (u.targetTowerId != null) {
      final lt = findTowerById(u.targetTowerId!);
      if (lt != null && !lt.isDestroyed) {
        final d = u.distanceTo(lt.x, lt.y);
        if (u.hasAttackedCurrentTarget && d <= u.range + lt.radius + 0.65) {
          return (lt.x, lt.y, lt.radius, null, lt);
        }
        lockedTower = lt;
        lockedTowerDist = d;
      } else {
        u.targetTowerId = null;
        u.hasAttackedCurrentTarget = false;
      }
    }

    // 3. Chưa ra chiêu vào mục tiêu hiện tại -> ưu tiên đối tượng gần hơn rõ rệt
    final aggroRange = u.isBuilding ? u.range + 1.2 : max(u.range + 1.1, 5.6);
    UnitModel? bestUnit;
    var bestUnitDist = double.infinity;

    for (final other in units) {
      if (other.team == u.team || other.isDead) continue;
      if (!_canTargetUnit(u, other)) continue;
      final d = u.distanceTo(other.x, other.y);
      if (u.minRange > 0.0 && d < u.minRange) continue;
      if (d <= aggroRange && d < bestUnitDist) {
        bestUnitDist = d;
        bestUnit = other;
      }
    }

    if (bestUnit != null) {
      if (lockedUnit != null &&
          bestUnit.uid != lockedUnit.uid &&
          bestUnitDist + retargetHysteresis >= lockedUnitDist) {
        return (lockedUnit.x, lockedUnit.y, lockedUnit.radius, lockedUnit, null);
      }
      if (lockedTower != null &&
          bestUnitDist + retargetHysteresis >= lockedTowerDist) {
        return (
          lockedTower.x,
          lockedTower.y,
          lockedTower.radius,
          null,
          lockedTower,
        );
      }
      if (u.targetUid != bestUnit.uid) {
        u.hasAttackedCurrentTarget = false;
      }
      u.targetUid = bestUnit.uid;
      u.targetTowerId = null;
      return (bestUnit.x, bestUnit.y, bestUnit.radius, bestUnit, null);
    }

    if (lockedUnit != null) {
      return (lockedUnit.x, lockedUnit.y, lockedUnit.radius, lockedUnit, null);
    }

    if (u.isBuilding && u.range < 6.0) return null;

    final tower = _findNearestEnemyTower(u);
    if (tower == null) return null;
    if (u.minRange > 0.0 && u.distanceTo(tower.x, tower.y) < u.minRange) return null;
    if (lockedTower != null &&
        tower.id != lockedTower.id &&
        u.distanceTo(tower.x, tower.y) + retargetHysteresis >= lockedTowerDist) {
      return (
        lockedTower.x,
        lockedTower.y,
        lockedTower.radius,
        null,
        lockedTower,
      );
    }
    if (u.targetTowerId != tower.id) {
      u.hasAttackedCurrentTarget = false;
    }
    u.targetUid = null;
    u.targetTowerId = tower.id;
    return (tower.x, tower.y, tower.radius, null, tower);
  }

  bool _canTargetUnit(UnitModel attacker, UnitModel target) {
    if (target.isUntargetable) return false;
    if (target.isFlying && !attacker.hitsAir) return false;
    return true;
  }

  void _spawnPeriodicBuildingUnits(UnitModel b) {
    final code = b.periodicSpawnUnitCode;
    if (code == null) return;
    final cardId = code == 'skeleton'
        ? 'skeleton_army'
        : code == 'goblin_spear'
            ? 'goblin_gang'
            : code == 'barbarian'
                ? 'barbarians'
                : 'fire_spirit';
    final card = CardCatalog.byId(cardId);
    final spec = card.spawns.firstWhere(
      (s) => s.unitCode == code,
      orElse: () => card.spawns.first,
    );
    final dirY = b.team == Team.player ? -0.95 : 0.95;
    for (var i = 0; i < b.periodicSpawnCount; i++) {
      final ox = b.periodicSpawnCount == 1 ? 0.0 : (i == 0 ? -0.55 : 0.55);
      _spawnSingleUnit(
        card,
        spec,
        b.team,
        (b.x + ox).clamp(0.45, ArenaConstants.width - 0.45),
        (b.y + dirY).clamp(0.45, ArenaConstants.height - 0.45),
        deployOverride: 0.35,
      );
    }
  }

  void _resolveLeapLanding(UnitModel u) {
    if (u.suicideSplash) {
      final isIce = u.freezeOnHitDuration > 0.0;
      _addEffect(SpellEffectModel(
        kind: isIce ? EffectKind.freezeBlast : EffectKind.fireExplosion,
        x: u.x,
        y: u.y,
        radius: u.splashRadius,
        color: isIce ? const Color(0xFF7DD3FC) : const Color(0xFFF97316),
        duration: 0.44,
      ));
      _spawnBurst(
        u.x,
        u.y,
        count: 14,
        color: isIce ? const Color(0xFFE0F2FE) : const Color(0xFFFEF08A),
        speed: 4.0,
        shape: isIce ? ParticleShape.shard : ParticleShape.spark,
        size: 3.0,
      );
      onSfx?.call(isIce ? SfxKind.spellFreeze : SfxKind.spellFireball, 0.78);
      for (final other in units) {
        if (other.team == u.team || other.isDead || other.isHidden) continue;
        if (u.distanceTo(other.x, other.y) <= u.splashRadius + other.radius) {
          _damageUnit(other, u.damage, showNumber: true);
          if (isIce) other.applyFreeze(u.freezeOnHitDuration);
        }
      }
      for (final t in towers) {
        if (t.team == u.team || t.isDestroyed) continue;
        if (u.distanceTo(t.x, t.y) <= u.splashRadius + t.radius) {
          _damageTower(t, u.damage * 0.7);
          if (isIce) t.applyFreeze(u.freezeOnHitDuration);
        }
      }
      u.hp = 0.0;
      u.isDead = true;
      return;
    }

    // Cú lướt chém x2 đơn mục tiêu của Bandit (miễn nhiễm toàn bộ trên đường phóng)
    if (u.isDashLeap) {
      final dashDmg = u.damage * u.jumpDamageMultiplier;
      UnitModel? hitUnit;
      TowerModel? hitTower;
      if (u.leapTargetUid != null) {
        final cand = _findUnitByUid(u.leapTargetUid!);
        if (cand != null &&
            !cand.isDead &&
            !cand.isUntargetable &&
            u.distanceTo(cand.x, cand.y) <= cand.radius + 1.8) {
          hitUnit = cand;
        }
      } else if (u.leapTargetTowerId != null) {
        final cand = findTowerById(u.leapTargetTowerId!);
        if (cand != null &&
            !cand.isDestroyed &&
            u.distanceTo(cand.x, cand.y) <= cand.radius + 1.8) {
          hitTower = cand;
        }
      }
      if (hitUnit == null && hitTower == null) {
        for (final other in units) {
          if (other.team == u.team ||
              other.isDead ||
              other.isFlying ||
              other.isUntargetable) {
            continue;
          }
          if (u.distanceTo(other.x, other.y) <= other.radius + 1.6) {
            hitUnit = other;
            break;
          }
        }
      }
      _addEffect(SpellEffectModel(
        kind: EffectKind.slashArc,
        x: u.x,
        y: u.y,
        radius: 1.45,
        color: const Color(0xFF34D399),
        duration: 0.28,
        angle: u.facingAngle,
      ));
      // Bonus F: vòng gió lướt khi Bandit lao tới
      _addEffect(SpellEffectModel(
        kind: EffectKind.ring,
        x: u.x,
        y: u.y,
        radius: 1.35,
        color: const Color(0xFF6EE7B7),
        duration: 0.28,
      ));
      _spawnBurst(
        u.x,
        u.y,
        count: 14,
        color: const Color(0xFFFDE047),
        speed: 4.4,
        shape: ParticleShape.spark,
        size: 3.2,
      );
      onUnitAttackSfx?.call(u, u.team == Team.player, true);
      if (hitUnit != null) {
        _damageUnit(hitUnit, dashDmg, showNumber: true, isCrit: true);
        _tryTriggerReflectZap(hitUnit, attackerUnit: u);
      } else if (hitTower != null) {
        _damageTower(hitTower, dashDmg);
      }
      u.attackCooldown = u.attackInterval;
      u.attackAnimTimer = 0.22;
      u.hasAttackedCurrentTarget = true;
      u.attackCount++;
      return;
    }

    // Hạ đất giậm nổ lan (Mega Knight)
    final slamRadius =
        u.jumpSplashRadius > 0.0 ? u.jumpSplashRadius : u.splashRadius;
    final slamDamage = u.damage * u.jumpDamageMultiplier;
    _addEffect(SpellEffectModel(
      kind: EffectKind.fireExplosion,
      x: u.x,
      y: u.y,
      radius: slamRadius,
      color: const Color(0xFFFACC15),
      duration: 0.48,
    ));
    _addEffect(SpellEffectModel(
      kind: EffectKind.fireRing,
      x: u.x,
      y: u.y,
      radius: slamRadius * 1.15,
      color: const Color(0xFFF59E0B),
      duration: 0.40,
    ));
    // Bonus D + F: xung chấn gió đáp đất của Mega Knight
    _addEffect(SpellEffectModel(
      kind: EffectKind.ring,
      x: u.x,
      y: u.y,
      radius: slamRadius * 1.42,
      color: const Color(0xFFFDE047),
      duration: 0.36,
    ));
    _spawnBurst(
      u.x,
      u.y,
      count: 18,
      color: const Color(0xFFFDE047),
      speed: 4.6,
      shape: ParticleShape.spark,
      size: 3.4,
    );
    _triggerShake(0.22, 4.2);
    onSfx?.call(SfxKind.abilityMegaClaw, u.team == Team.player ? 0.88 : 0.60);
    for (final other in units) {
      if (other.team == u.team || other.isDead || other.isHidden || other.isFlying) {
        continue;
      }
      if (u.distanceTo(other.x, other.y) <= slamRadius + other.radius) {
        _damageUnit(other, slamDamage, showNumber: true, isCrit: true);
        other.applyKnockback(u.x, u.y, 0.95);
        _tryTriggerReflectZap(other, attackerUnit: u);
      }
    }
    for (final t in towers) {
      if (t.team == u.team || t.isDestroyed) continue;
      if (u.distanceTo(t.x, t.y) <= slamRadius + t.radius) {
        _damageTower(t, slamDamage);
      }
    }
    u.attackCooldown = u.attackInterval;
    u.attackAnimTimer = 0.22;
    u.hasAttackedCurrentTarget = true;
    u.attackCount++;
  }

  void _performUnitAttack(
    UnitModel u,
    UnitModel? unitTarget,
    TowerModel? towerTarget,
    double tx,
    double ty,
  ) {
    u.hasAttackedCurrentTarget = true;
    u.attackCount++;
    // Royal Ghost hiện hình ngay khi tấn công
    if (u.stealthDelay > 0.0) {
      if (u.isStealthed) {
        _spawnBurst(
          u.x,
          u.y,
          count: 5,
          color: const Color(0xFFCFFAFE),
          speed: 2.0,
          shape: ParticleShape.circle,
          size: 2.8,
        );
      }
      u.isStealthed = false;
      u.stealthTimer = u.stealthDelay;
    }
    // Spirit tự nổ lan (Fire Spirit / Ice Spirit)
    if (u.suicideSplash) {
      final isIce = u.freezeOnHitDuration > 0.0;
      _addEffect(SpellEffectModel(
        kind: isIce ? EffectKind.freezeBlast : EffectKind.fireExplosion,
        x: tx,
        y: ty,
        radius: u.splashRadius,
        color: isIce ? const Color(0xFF7DD3FC) : const Color(0xFFF97316),
        duration: 0.42,
      ));
      onSfx?.call(isIce ? SfxKind.spellFreeze : SfxKind.spellFireball, 0.72);
      for (final other in units) {
        if (other.team == u.team || other.isDead || other.isHidden) continue;
        if (u.distanceTo(other.x, other.y) <= u.splashRadius + other.radius) {
          _damageUnit(other, u.damage, showNumber: true);
          if (isIce) other.applyFreeze(u.freezeOnHitDuration);
        }
      }
      for (final t in towers) {
        if (t.team == u.team || t.isDestroyed) continue;
        if (u.distanceTo(t.x, t.y) <= u.splashRadius + t.radius) {
          _damageTower(t, u.damage * 0.7);
          if (isIce) t.applyFreeze(u.freezeOnHitDuration);
        }
      }
      u.hp = 0.0;
      u.isDead = true;
      return;
    }

    // Tia đốt tăng dần theo thời gian (Inferno Dragon mượt 0.8x→5.0x / 4.5s; Inferno Tower giữ 3 nấc)
    if (u.rampDamage) {
      final isDragon = u.unitCode == 'inferno_dragon';
      final double mult;
      if (isDragon) {
        final p = (u.beamChargeTime / 4.5).clamp(0.0, 1.0);
        mult = 0.8 + 4.2 * p * p;
      } else {
        mult = u.beamChargeTime >= 2.4
            ? 5.2
            : u.beamChargeTime >= 1.0
                ? 2.6
                : 1.0;
      }
      final dmg = u.damage * mult;
      if (unitTarget != null) {
        _damageUnit(
          unitTarget,
          dmg,
          showNumber: mult >= (isDragon ? 2.2 : 2.5),
          isCrit: mult >= (isDragon ? 4.4 : 5.0),
        );
      } else if (towerTarget != null) {
        _damageTower(towerTarget, dmg);
      }
      return;
    }

    if (u.isRanged) {
      if (u.unitCode == 'hunter') {
        final baseAng = atan2(ty - u.y, tx - u.x);
        const pelletCount = 6;
        const spreadRad = 44.0 * pi / 180.0;
        const pelletRange = 3.8;
        final volleyReflected = <int>{};
        final dmgPerPellet = u.damage / pelletCount;
        onUnitAttackSfx?.call(u, u.team == Team.player, true);
        _spawnBurst(
          u.x + cos(baseAng) * 0.5,
          u.y + sin(baseAng) * 0.5,
          count: 6,
          color: const Color(0xFFFDE047),
          speed: 3.4,
          shape: ParticleShape.spark,
          size: 2.8,
        );
        for (var i = 0; i < pelletCount; i++) {
          final frac = (i / (pelletCount - 1)) - 0.5;
          final a = baseAng + frac * spreadRad;
          projectiles.add(ProjectileModel(
            uid: _nextUid++,
            team: u.team,
            kind: ProjectileKind.pellet,
            color: u.secondaryColor,
            startX: u.x,
            startY: u.y,
            targetX: u.x + cos(a) * pelletRange,
            targetY: u.y + sin(a) * pelletRange,
            speed: u.projectileSpeed,
            damage: dmgPerPellet,
            sourceUid: u.uid,
            maxRange: pelletRange,
            sharedReflectOnce: volleyReflected,
          ));
        }
        return;
      }

      if (u.unitCode == 'executioner') {
        final ddx = tx - u.x;
        final ddy = ty - u.y;
        final dl = sqrt(ddx * ddx + ddy * ddy);
        final nx = dl > 0.001 ? ddx / dl : 0.0;
        final ny = dl > 0.001 ? ddy / dl : (u.team == Team.player ? -1.0 : 1.0);
        const axeRange = 4.3;
        final ax = (u.x + nx * axeRange).clamp(0.45, ArenaConstants.width - 0.45);
        final ay = (u.y + ny * axeRange).clamp(0.45, ArenaConstants.height - 0.45);
        onUnitAttackSfx?.call(u, u.team == Team.player, false);
        projectiles.add(ProjectileModel(
          uid: _nextUid++,
          team: u.team,
          kind: ProjectileKind.boomerangAxe,
          color: u.secondaryColor,
          startX: u.x,
          startY: u.y,
          targetX: ax,
          targetY: ay,
          speed: u.projectileSpeed,
          damage: u.damage * 0.5,
          splashRadius: 1.05,
          sourceUid: u.uid,
          maxRange: axeRange,
        ));
        return;
      }

      final kind = u.unitCode == 'archer'
          ? ProjectileKind.arrow
          : u.unitCode == 'goblin_spear'
              ? ProjectileKind.spear
              : u.unitCode == 'dart_goblin'
                  ? ProjectileKind.dart
                  : u.unitCode == 'bomber' || u.unitCode == 'bomb_tower'
                      ? ProjectileKind.bomb
                      : u.unitCode == 'ice_wizard'
                          ? ProjectileKind.iceShard
                          : u.unitCode == 'royal_giant' || u.unitCode == 'cannon'
                              ? ProjectileKind.cannonBall
                              : u.unitCode == 'mortar'
                                  ? ProjectileKind.mortarShell
                                  : u.unitCode == 'xbow'
                                      ? ProjectileKind.xbowBolt
                                      : u.unitCode == 'baby_dragon'
                                          ? ProjectileKind.fireBreath
                                          : ProjectileKind.magicOrb;

      onUnitAttackSfx?.call(u, u.team == Team.player, false);

      projectiles.add(ProjectileModel(
        uid: _nextUid++,
        team: u.team,
        kind: kind,
        color: u.secondaryColor,
        startX: u.x,
        startY: u.y,
        targetX: tx,
        targetY: ty,
        speed: u.projectileSpeed,
        damage: u.damage,
        splashRadius: u.splashRadius,
        slowDuration: u.slowOnHitDuration,
        targetUid: unitTarget?.uid,
        targetTowerId: towerTarget?.id,
        sourceUid: u.uid,
      ));
      // Sparky bắn xong giật lùi ~1/2 chiều dài thân + xung chấn & vệt cày đất (Bonus A + D)
      if (u.unitCode == 'sparky') {
        u.applyKnockback(tx, ty, 0.48, forceHeavy: true);
        _triggerShake(0.18, 3.6);
        _addEffect(SpellEffectModel(
          kind: EffectKind.ring,
          x: u.x,
          y: u.y,
          radius: 1.75,
          color: const Color(0xFFFDE047),
          duration: 0.32,
        ));
        _addDecal(GroundDecal(
          kind: DecalKind.scorch,
          x: u.x,
          y: u.y,
          radius: 0.52,
          duration: 2.2,
        ));
        _spawnBurst(
          u.x,
          u.y,
          count: 10,
          color: const Color(0xFF94A3B8),
          speed: 2.6,
          shape: ParticleShape.square,
          size: 3.0,
        );
      }
      return;
    }

    // Đòn đột kích x2 (Prince / Dark Prince / Battle Ram)
    var hitDamage = u.damage;
    final wasCharged = u.isCharged;
    if (wasCharged) {
      hitDamage *= u.chargeMultiplier;
      u.isCharged = false;
      u.walkDistanceCharged = 0.0;
      _triggerShake(0.16, 2.8);
      _addEffect(SpellEffectModel(
        kind: EffectKind.chargeBurst,
        x: tx,
        y: ty,
        radius: 1.85,
        color: const Color(0xFFFDE047),
        duration: 0.36,
      ));
      _spawnBurst(
        tx,
        ty,
        count: 14,
        color: const Color(0xFFFDE047),
        speed: 4.8,
        shape: ParticleShape.spark,
        size: 3.6,
      );
    }

    // Battle Ram tự vỡ sau cú húc vào công trình để bung 2 Barbarian
    if (u.unitCode == 'battle_ram' && towerTarget != null) {
      _damageTower(towerTarget, hitDamage);
      onUnitAttackSfx?.call(u, u.team == Team.player, true);
      _triggerShake(0.24, 4.2);
      _triggerImpactFlash(const Color(0xFFFDE047), 0.16);
      _addEffect(SpellEffectModel(
        kind: EffectKind.fireExplosion,
        x: tx,
        y: ty,
        radius: 2.0,
        color: const Color(0xFFF59E0B),
        duration: 0.46,
      ));
      _spawnBurst(
        tx,
        ty,
        count: 16,
        color: const Color(0xFFD97706),
        speed: 4.6,
        shape: ParticleShape.shard,
        size: 3.8,
      );
      u.hp = 0.0;
      u.isDead = true;
      return;
    }

    if (u.isSelfSplash) {
      onUnitAttackSfx?.call(u, u.team == Team.player, wasCharged);
      if (u.unitCode == 'royal_ghost') {
        _addEffect(SpellEffectModel(
          kind: EffectKind.slashArc,
          x: u.x,
          y: u.y,
          radius: u.splashRadius * 1.38,
          color: const Color(0xFF67E8F9),
          duration: 0.30,
          angle: u.facingAngle,
        ));
      } else {
        _addEffect(SpellEffectModel(
          kind: EffectKind.spinSlash,
          x: u.x,
          y: u.y,
          radius: u.splashRadius * (u.unitCode == 'valkyrie' ? 1.18 : 1.05),
          color: wasCharged
              ? const Color(0xFFFDE047)
              : (u.unitCode == 'dark_prince'
                  ? const Color(0xFFCBD5E1)
                  : const Color(0xFFFB923C)),
          duration: u.unitCode == 'valkyrie' ? 0.42 : 0.32,
        ));
      }
      _spawnBurst(
        u.x,
        u.y,
        count: wasCharged ? 12 : 7,
        color: wasCharged
            ? const Color(0xFFFDE047)
            : const Color(0xFFFDBA74),
        speed: 3.6,
        shape: ParticleShape.spark,
        size: 3.0,
      );
      for (final other in units) {
        if (other.team == u.team || other.isDead || other.isHidden) continue;
        if (other.isFlying && !u.hitsAir) continue;
        if (u.distanceTo(other.x, other.y) <= u.splashRadius + other.radius) {
          _damageUnit(other, hitDamage, showNumber: true, isCrit: wasCharged);
          _tryTriggerReflectZap(other, attackerUnit: u);
        }
      }
      for (final t in towers) {
        if (t.team == u.team || t.isDestroyed) continue;
        if (u.distanceTo(t.x, t.y) <= u.splashRadius + t.radius) {
          _damageTower(t, hitDamage);
        }
      }
      return;
    }

    // Hiệu ứng vung kiếm / giáng búa đặc trưng cho từng lính cận chiến
    final attackAngle = atan2(ty - u.y, tx - u.x);
    if (u.unitCode == 'pekka' || u.unitCode == 'mini_pekka') {
      final isBig = u.unitCode == 'pekka';
      _addEffect(SpellEffectModel(
        kind: EffectKind.slashArc,
        x: (u.x + tx) * 0.5,
        y: (u.y + ty) * 0.5,
        radius: isBig ? 1.75 : 1.25,
        color: isBig ? const Color(0xFFE879F9) : const Color(0xFF22D3EE),
        duration: 0.28,
        angle: attackAngle,
      ));
      _spawnBurst(
        tx,
        ty,
        count: isBig ? 12 : 7,
        color: isBig ? const Color(0xFFF0ABFC) : const Color(0xFF67E8F9),
        speed: 4.0,
        shape: ParticleShape.spark,
        size: isBig ? 3.5 : 2.8,
      );
      if (isBig) {
        _triggerShake(0.12, 2.2);
        _triggerImpactFlash(const Color(0xFFE879F9), 0.12);
        // Bonus D: vòng xung chấn cú chém nặng của P.E.K.K.A
        _addEffect(SpellEffectModel(
          kind: EffectKind.ring,
          x: tx,
          y: ty,
          radius: 1.85,
          color: const Color(0xFFE879F9),
          duration: 0.28,
        ));
      }
    } else if (u.unitCode == 'giant' ||
        u.unitCode == 'mini_golem' ||
        u.unitCode == 'hog_rider') {
      _addEffect(SpellEffectModel(
        kind: EffectKind.impactStar,
        x: tx,
        y: ty,
        radius: u.unitCode == 'hog_rider' ? 1.15 : 1.45,
        color: u.unitCode == 'hog_rider'
            ? const Color(0xFFFDE047)
            : const Color(0xFFFDBA74),
        duration: 0.28,
      ));
      _spawnBurst(
        tx,
        ty,
        count: 8,
        color: const Color(0xFFFED7AA),
        speed: 3.2,
        shape: ParticleShape.square,
        size: 2.8,
      );
    } else if (u.unitCode == 'knight' ||
        u.unitCode == 'prince' ||
        u.unitCode == 'barbarian') {
      _addEffect(SpellEffectModel(
        kind: EffectKind.slashArc,
        x: (u.x + tx) * 0.5,
        y: (u.y + ty) * 0.5,
        radius: 1.15,
        color: wasCharged
            ? const Color(0xFFFDE047)
            : const Color(0xFFF8FAFC),
        duration: 0.24,
        angle: attackAngle,
      ));
      _spawnBurst(
        tx,
        ty,
        count: wasCharged ? 10 : 5,
        color: wasCharged
            ? const Color(0xFFFDE047)
            : const Color(0xFFE0F2FE),
        speed: 3.4,
        shape: ParticleShape.spark,
        size: 2.6,
      );
    } else if (u.unitCode == 'goblin_stab' || u.unitCode == 'skeleton') {
      _spawnBurst(
        tx,
        ty,
        count: 3,
        color: const Color(0xFFFEF08A),
        speed: 2.6,
        shape: ParticleShape.spark,
        size: 2.0,
      );
    }

    if (unitTarget != null) {
      onUnitAttackSfx?.call(u, u.team == Team.player, wasCharged);
      _damageUnit(
        unitTarget,
        hitDamage,
        showNumber: hitDamage >= 95.0 || !unitTarget.isSwarmMember,
        isCrit: wasCharged,
      );
      if (u.slowOnHitDuration > 0.0) {
        unitTarget.applySlow(u.slowOnHitDuration);
      }
      // Electro Giant phản sét khi bị tấn công từ trong vòng điện 2.85 ô
      _tryTriggerReflectZap(unitTarget, attackerUnit: u);
    } else if (towerTarget != null) {
      onUnitAttackSfx?.call(u, u.team == Team.player, wasCharged);
      _damageTower(towerTarget, hitDamage);
    }
  }

  void _applyUnitSeparation(double dt) {
    final len = units.length;
    for (var i = 0; i < len; i++) {
      final a = units[i];
      if (a.isDead || a.isLeaping) continue;

      for (var j = i + 1; j < len; j++) {
        final b = units[j];
        if (b.isDead || b.isLeaping || a.movementLayer != b.movementLayer) {
          continue;
        }

        final dx = b.x - a.x;
        final dy = b.y - a.y;
        final minDist = a.radius + b.radius;
        final distSq = dx * dx + dy * dy;

        if (distSq < minDist * minDist) {
          final dist = sqrt(distSq);
          final nx = dist > 0.001 ? dx / dist : cos(i * 1.7);
          final ny = dist > 0.001 ? dy / dist : sin(i * 1.7);
          final overlap = (minDist - dist) * 0.5;
          final push = overlap * min(1.0, dt * 11.0);
          if (!a.isBuilding) {
            final s = b.isBuilding ? 1.8 : 1.0;
            a.x = (a.x - nx * push * s).clamp(0.35, ArenaConstants.width - 0.35);
            a.y = (a.y - ny * push * s).clamp(0.35, ArenaConstants.height - 0.35);
          }
          if (!b.isBuilding) {
            final s = a.isBuilding ? 1.8 : 1.0;
            b.x = (b.x + nx * push * s).clamp(0.35, ArenaConstants.width - 0.35);
            b.y = (b.y + ny * push * s).clamp(0.35, ArenaConstants.height - 0.35);
          }
        }
      }

      if (!a.isFlying) {
        _pushOutOfTowers(a);
      }
    }
  }

  void _pushOutOfTowers(UnitModel u) {
    for (final t in towers) {
      if (t.isDestroyed) continue;
      final dx = u.x - t.x;
      final dy = u.y - t.y;
      final minDist = u.radius + t.radius * 0.94;
      final distSq = dx * dx + dy * dy;
      if (distSq < minDist * minDist) {
        final dist = sqrt(distSq);
        final nx = dist > 0.001 ? dx / dist : 0.0;
        final ny =
            dist > 0.001 ? dy / dist : (u.team == Team.player ? -1.0 : 1.0);
        u.x = (t.x + nx * minDist).clamp(0.35, ArenaConstants.width - 0.35);
        u.y = (t.y + ny * minDist).clamp(0.35, ArenaConstants.height - 0.35);
      }
    }
  }

  void _updateProjectiles(double dt) {
    for (final p in projectiles) {
      if (p.isDone) continue;

      if (p.isSpell) {
        p.elapsed += dt;
        final t = p.progress;
        p.x = p.startX + (p.targetX - p.startX) * t;
        p.y = p.startY + (p.targetY - p.startY) * t;
        if (p.kind == ProjectileKind.spellLog) {
          // Bonus A: vệt đất tung phía sau thân gỗ lăn
          if (_rng.nextDouble() < dt * 22.0) {
            _spawnBurst(
              p.x + (_rng.nextDouble() - 0.5) * p.splashRadius * 1.4,
              p.y,
              count: 1,
              color: const Color(0xFFA16207),
              speed: 1.4,
              shape: ParticleShape.square,
              size: 2.5,
            );
          }
          final kbRefY = p.startY + (p.team == Team.player ? 0.5 : -0.5);
          for (final u in units) {
            if (u.team == p.team || u.isDead || u.isFlying || u.isHidden) continue;
            if (p.hitUnitIds.contains(u.uid)) continue;
            if ((u.x - p.x).abs() <= p.splashRadius + u.radius &&
                (u.y - p.y).abs() <= 0.62 + u.radius) {
              p.hitUnitIds.add(u.uid);
              _damageUnit(u, p.damage, showNumber: true);
              // Log ngắt cú đột kích (Prince / Dark Prince / Battle Ram) & đẩy lùi rõ rệt mọi lính mặt đất
              u.isCharged = false;
              u.walkDistanceCharged = 0.0;
              if (p.knockback > 0.0) {
                u.applyKnockback(p.x, kbRefY, p.knockback * 1.15, forceHeavy: true);
              }
              _spawnBurst(
                u.x,
                u.y,
                count: 5,
                color: const Color(0xFFFDE68A),
                speed: 2.8,
                shape: ParticleShape.spark,
                size: 2.6,
              );
              onSfx?.call(SfxKind.hitHeavy, p.team == Team.player ? 0.52 : 0.34);
            }
          }
          for (final tower in towers) {
            if (tower.team == p.team || tower.isDestroyed) continue;
            if (p.hitTowerIds.contains(tower.id)) continue;
            if ((tower.x - p.x).abs() <= p.splashRadius + tower.radius * 0.85 &&
                (tower.y - p.y).abs() <= 0.62 + tower.radius) {
              p.hitTowerIds.add(tower.id);
              _damageTower(tower, p.damage * p.crownTowerDamageRatio);
              _triggerShake(0.14, 2.5);
              _spawnBurst(
                tower.x,
                tower.y,
                count: 7,
                color: const Color(0xFFD97706),
                speed: 3.2,
                shape: ParticleShape.spark,
                size: 3.0,
              );
              onSfx?.call(SfxKind.hitHeavy, p.team == Team.player ? 0.76 : 0.50);
            }
          }
          if (_rng.nextDouble() < dt * 28.0) {
            final side = _rng.nextBool() ? -1.0 : 1.0;
            _spawnBurst(
              p.x + side * p.splashRadius * 0.82,
              p.y + (p.team == Team.player ? 0.35 : -0.35),
              count: 1,
              color: _rng.nextDouble() < 0.45
                  ? const Color(0xFFB45309)
                  : const Color(0xFFE7E5E4),
              speed: 1.4,
              shape: ParticleShape.circle,
              size: 2.8,
            );
          }
        }
        if (t >= 1.0) {
          p.isDone = true;
          _resolveSpellImpact(p);
        }
        continue;
      }

      // Rìu boomerang Executioner: bay xuyên đi -> khựng xoay -> bay ngược về cắt lượt 2
      if (p.isBoomerang) {
        p.elapsed += dt;
        final srcUnit = p.sourceUid != null ? _findUnitByUid(p.sourceUid!) : null;
        if (p.boomerangPhase == 2 && srcUnit != null && !srcUnit.isDead) {
          p.targetX = srcUnit.x;
          p.targetY = srcUnit.y;
        }

        // Gây sát thương xuyên mục tiêu (mỗi đơn vị dính tối đa 1 lần lượt đi & 1 lần lượt về; vẫn trúng Ghost tàng hình)
        for (final u in units) {
          if (u.team == p.team || u.isDead || u.isHidden || u.isDashing) continue;
          if (p.hitUnitIds.contains(u.uid)) continue;
          if (u.distanceTo(p.x, p.y) <= p.splashRadius + u.radius) {
            p.hitUnitIds.add(u.uid);
            _damageUnit(u, p.damage, showNumber: true);
            _spawnBurst(
              u.x,
              u.y,
              count: 4,
              color: const Color(0xFFD8B4FE),
              speed: 2.6,
              shape: ParticleShape.spark,
              size: 2.4,
            );
            _tryTriggerReflectZap(u, attackerUnit: srcUnit);
          }
        }
        for (final t in towers) {
          if (t.team == p.team || t.isDestroyed) continue;
          if (p.hitTowerIds.contains(t.id)) continue;
          if (t.distanceTo(p.x, p.y) <= p.splashRadius + t.radius * 0.8) {
            p.hitTowerIds.add(t.id);
            _damageTower(t, p.damage);
            _spawnBurst(
              t.x,
              t.y,
              count: 4,
              color: const Color(0xFFCBD5E1),
              speed: 2.6,
              shape: ParticleShape.spark,
              size: 2.4,
            );
          }
        }

        if (p.boomerangPhase == 1) {
          p.phaseTimer -= dt;
          if (p.phaseTimer <= 0.0) {
            p.boomerangPhase = 2;
            p.hitUnitIds.clear();
            p.hitTowerIds.clear();
            p.targetX = srcUnit != null && !srcUnit.isDead ? srcUnit.x : p.startX;
            p.targetY = srcUnit != null && !srcUnit.isDead ? srcUnit.y : p.startY;
          }
          continue;
        }

        final dx = p.targetX - p.x;
        final dy = p.targetY - p.y;
        final dist = sqrt(dx * dx + dy * dy);
        final spd = p.boomerangPhase == 2 ? p.speed * 1.15 : p.speed;
        final step = spd * dt;
        if (dist <= step || dist <= (p.boomerangPhase == 2 ? 0.45 : 0.15)) {
          p.x = p.targetX;
          p.y = p.targetY;
          if (p.boomerangPhase == 0) {
            p.boomerangPhase = 1;
            p.phaseTimer = 0.18;
            _spawnBurst(
              p.x,
              p.y,
              count: 5,
              color: const Color(0xFFE879F9),
              speed: 2.4,
              shape: ParticleShape.spark,
              size: 2.6,
            );
          } else {
            p.isDone = true;
          }
        } else {
          p.x += (dx / dist) * step;
          p.y += (dy / dist) * step;
        }
        continue;
      }

      // Đạn chì súng săn Hunter: bay thẳng, trúng địch đầu tiên trên đường đạn rồi biến mất
      if (p.kind == ProjectileKind.pellet) {
        final dx = p.targetX - p.x;
        final dy = p.targetY - p.y;
        final dist = sqrt(dx * dx + dy * dy);
        final step = p.speed * dt;
        final nextX = dist <= step ? p.targetX : p.x + (dx / dist) * step;
        final nextY = dist <= step ? p.targetY : p.y + (dy / dist) * step;
        p.x = nextX;
        p.y = nextY;
        final srcUnit = p.sourceUid != null ? _findUnitByUid(p.sourceUid!) : null;
        var hit = false;
        for (final u in units) {
          if (u.team == p.team || u.isDead || u.isHidden || u.isDashing) continue;
          if (u.distanceTo(p.x, p.y) <= u.radius + 0.30) {
            _damageUnit(u, p.damage, showNumber: true);
            _spawnBurst(
              p.x,
              p.y,
              count: 3,
              color: const Color(0xFFFDE68A),
              speed: 2.2,
              shape: ParticleShape.spark,
              size: 2.0,
            );
            _tryTriggerReflectZap(
              u,
              attackerUnit: srcUnit,
              sharedReflectOnce: p.sharedReflectOnce,
            );
            hit = true;
            break;
          }
        }
        if (!hit) {
          for (final t in towers) {
            if (t.team == p.team || t.isDestroyed) continue;
            if (t.distanceTo(p.x, p.y) <= t.radius + 0.25) {
              _damageTower(t, p.damage);
              hit = true;
              break;
            }
          }
        }
        if (hit || dist <= step || dist <= 0.15) {
          p.isDone = true;
        }
        continue;
      }

      if (p.targetUid != null) {
        final target = _findUnitByUid(p.targetUid!);
        if (target != null && !target.isDead) {
          p.targetX = target.x;
          p.targetY = target.y;
        }
      } else if (p.targetTowerId != null) {
        final tower = findTowerById(p.targetTowerId!);
        if (tower != null && !tower.isDestroyed) {
          p.targetX = tower.x;
          p.targetY = tower.y;
        }
      }

      final dx = p.targetX - p.x;
      final dy = p.targetY - p.y;
      final dist = sqrt(dx * dx + dy * dy);
      final step = p.speed * dt;

      if (dist <= step || dist <= 0.15) {
        p.x = p.targetX;
        p.y = p.targetY;
        p.isDone = true;
        _resolveProjectileImpact(p);
      } else {
        p.x += (dx / dist) * step;
        p.y += (dy / dist) * step;
      }
    }
    projectiles.removeWhere((p) => p.isDone);
  }

  void _resolveSpellImpact(ProjectileModel p) {
    // Rage -> tạo vùng tăng tốc đồng minh
    if (p.kind == ProjectileKind.spellRage) {
      onSfx?.call(SfxKind.spellRage, p.team == Team.player ? 0.86 : 0.58);
      _addEffect(SpellEffectModel(
        kind: EffectKind.rageBurst,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius,
        color: const Color(0xFFD946EF),
        duration: 0.55,
      ));
      _spawnBurst(
        p.targetX,
        p.targetY,
        count: 16,
        color: const Color(0xFFF0ABFC),
        speed: 4.5,
        shape: ParticleShape.spark,
        size: 3.6,
      );
      activeZones.add(ActiveSpellZone(
        kind: ZoneKind.rage,
        team: p.team,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius,
        duration: p.zoneDuration,
      ));
      onHaptic?.call(HapticKind.spellHit);
      return;
    }

    // Log -> vỡ vụn gỗ cuối đường lăn (sát thương & đẩy lùi đã xử lý liên tục khi lăn)
    if (p.kind == ProjectileKind.spellLog) {
      _addEffect(SpellEffectModel(
        kind: EffectKind.fireRing,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius * 0.72,
        color: const Color(0xFFD97706),
        duration: 0.28,
      ));
      _spawnBurst(
        p.targetX,
        p.targetY,
        count: 10,
        color: const Color(0xFFB45309),
        speed: 3.4,
        shape: ParticleShape.shard,
        size: 3.0,
      );
      onHaptic?.call(HapticKind.spellHit);
      if (p.team == Team.ai || isAiVsAi) {
        final logHits = p.hitUnitIds.length + p.hitTowerIds.length;
        final charId =
            p.team == Team.ai ? aiCharacter.id : allyCharacter?.id;
        if (logHits >= 3) {
          AiMemory.instance.recordPlayOutcome(
            'log',
            reward: 1.2,
            characterId: charId,
          );
        } else if (logHits == 0) {
          AiMemory.instance.recordPlayOutcome(
            'log',
            reward: -1.8,
            characterId: charId,
          );
        }
      }
      return;
    }

    // Tornado -> tạo vùng xoáy hút kéo & rút máu
    if (p.kind == ProjectileKind.spellTornado) {
      onSfx?.call(SfxKind.abilityValkyrieSpin, p.team == Team.player ? 0.84 : 0.56);
      _addEffect(SpellEffectModel(
        kind: EffectKind.spinSlash,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius,
        color: const Color(0xFF67E8F9),
        duration: 0.55,
      ));
      final ticks = max(1, (p.zoneDuration / 0.50).round());
      activeZones.add(ActiveSpellZone(
        kind: ZoneKind.tornado,
        team: p.team,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius,
        duration: p.zoneDuration,
        damagePerTick: p.damage / ticks,
        crownTowerRatio: p.crownTowerDamageRatio,
      ));
      onHaptic?.call(HapticKind.spellHit);
      return;
    }

    // Poison -> tạo vùng độc rút máu & làm chậm địch 6s
    if (p.kind == ProjectileKind.spellPoison) {
      onSfx?.call(SfxKind.spellPoison, p.team == Team.player ? 0.86 : 0.58);
      _addEffect(SpellEffectModel(
        kind: EffectKind.poisonCloud,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius,
        color: const Color(0xFF10B981),
        duration: 0.60,
      ));
      _spawnBurst(
        p.targetX,
        p.targetY,
        count: 14,
        color: const Color(0xFF6EE7B7),
        speed: 3.6,
        shape: ParticleShape.circle,
        size: 4.0,
      );
      final ticks = max(1, (p.zoneDuration / 0.50).round());
      activeZones.add(ActiveSpellZone(
        kind: ZoneKind.poison,
        team: p.team,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius,
        duration: p.zoneDuration,
        damagePerTick: p.damage / ticks,
        crownTowerRatio: p.crownTowerDamageRatio,
      ));
      onHaptic?.call(HapticKind.spellHit);
      return;
    }

    // Freeze -> đóng băng lính và tháp địch
    if (p.kind == ProjectileKind.spellFreeze) {
      onSfx?.call(SfxKind.spellFreeze, p.team == Team.player ? 0.86 : 0.58);
      _addEffect(SpellEffectModel(
        kind: EffectKind.freezeBlast,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius,
        color: const Color(0xFF7DD3FC),
        duration: 0.55,
      ));
      _addDecal(GroundDecal(
        kind: DecalKind.frost,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius * 0.92,
        duration: 5.5,
      ));
      _spawnBurst(
        p.targetX,
        p.targetY,
        count: 16,
        color: const Color(0xFFBAE6FD),
        speed: 4.4,
        shape: ParticleShape.shard,
        size: 4.2,
      );
      for (final u in units) {
        if (u.team == p.team || u.isDead) continue;
        if (u.distanceTo(p.targetX, p.targetY) <= p.splashRadius + u.radius * 0.6) {
          _damageUnit(u, p.damage, showNumber: true);
          u.applyFreeze(p.freezeDuration);
        }
      }
      for (final t in towers) {
        if (t.team == p.team || t.isDestroyed) continue;
        if (t.distanceTo(p.targetX, p.targetY) <=
            p.splashRadius + t.radius * 0.75) {
          _damageTower(t, p.damage * p.crownTowerDamageRatio);
          t.applyFreeze(p.freezeDuration);
        }
      }
      onHaptic?.call(HapticKind.spellHit);
      return;
    }

    final isZap = p.stunDuration > 0.0;
    final isArrows = p.kind == ProjectileKind.spellArrows;

    _addEffect(SpellEffectModel(
      kind: isZap
          ? EffectKind.zapFlash
          : isArrows
              ? EffectKind.arrowsRain
              : EffectKind.fireExplosion,
      x: p.targetX,
      y: p.targetY,
      radius: p.splashRadius,
      color: isZap
          ? const Color(0xFF38BDF8)
          : isArrows
              ? const Color(0xFFE0F2FE)
              : const Color(0xFFF97316),
      duration: isZap ? 0.36 : 0.58,
    ));

    if (!isArrows) {
      _triggerShake(isZap ? 0.16 : 0.28, isZap ? 3.0 : 5.6);
      if (!isZap) {
        _triggerImpactFlash(const Color(0xFFF97316), 0.18);
      } else {
        _triggerImpactFlash(const Color(0xFF7DD3FC), 0.12);
      }
      onSfx?.call(
        isZap ? SfxKind.spellZap : SfxKind.spellFireball,
        p.team == Team.player ? 0.90 : 0.60,
      );
      if (isZap) {
        _addDecal(GroundDecal(
          kind: DecalKind.scorch,
          x: p.targetX,
          y: p.targetY,
          radius: p.splashRadius * 0.65,
          duration: 4.5,
        ));
        _spawnBurst(
          p.targetX,
          p.targetY,
          count: 18,
          color: const Color(0xFF7DD3FC),
          speed: 5.8,
          shape: ParticleShape.spark,
          size: 3.8,
        );
      } else {
        _addDecal(GroundDecal(
          kind: DecalKind.scorch,
          x: p.targetX,
          y: p.targetY,
          radius: p.splashRadius * 0.92,
          duration: 8.5,
        ));
        _addEffect(SpellEffectModel(
          kind: EffectKind.fireRing,
          x: p.targetX,
          y: p.targetY,
          radius: p.splashRadius * 1.18,
          color: const Color(0xFFFDE047),
          duration: 0.44,
        ));
        _spawnBurst(
          p.targetX,
          p.targetY,
          count: 22,
          color: const Color(0xFFF97316),
          speed: 5.8,
          shape: ParticleShape.circle,
          size: 4.8,
        );
        _spawnBurst(
          p.targetX,
          p.targetY,
          count: 14,
          color: const Color(0xFFFDE047),
          speed: 6.8,
          shape: ParticleShape.spark,
          size: 3.8,
        );
      }
    } else {
      _triggerShake(0.10, 1.8);
      _spawnBurst(
        p.targetX,
        p.targetY,
        count: 18,
        color: const Color(0xFFE0F2FE),
        speed: 4.8,
        shape: ParticleShape.spark,
        size: 3.4,
      );
      _spawnBurst(
        p.targetX,
        p.targetY,
        count: 10,
        color: const Color(0xFFBAE6FD),
        speed: 3.2,
        shape: ParticleShape.circle,
        size: 2.8,
      );
    }
    onHaptic?.call(HapticKind.spellHit);

    var spellHits = 0;
    for (final u in units) {
      if (u.team == p.team || u.isDead) continue;
      if (u.distanceTo(p.targetX, p.targetY) <= p.splashRadius + u.radius * 0.6) {
        spellHits++;
        _damageUnit(u, p.damage, showNumber: true);
        if (p.stunDuration > 0.0) {
          u.applyStun(p.stunDuration);
        }
        if (isZap) {
          u.applyScorch(1.65);
        } else if (!isArrows) {
          u.applyBurn(1.80);
        }
        if (p.knockback > 0.0) {
          u.applyKnockback(p.targetX, p.targetY, p.knockback);
        }
      }
    }

    for (final t in towers) {
      if (t.team == p.team || t.isDestroyed) continue;
      if (t.distanceTo(p.targetX, p.targetY) <=
          p.splashRadius + t.radius * 0.75) {
        spellHits++;
        final towerDmg = p.damage * p.crownTowerDamageRatio;
        _damageTower(t, towerDmg);
        if (p.stunDuration > 0.0) {
          t.applyStun(p.stunDuration);
        }
      }
    }

    if (p.team == Team.ai || isAiVsAi) {
      final spellId = isZap
          ? 'zap'
          : isArrows
              ? 'arrows'
              : 'fireball';
      final charId = p.team == Team.ai ? aiCharacter.id : allyCharacter?.id;
      if (spellHits >= 3) {
        AiMemory.instance.recordPlayOutcome(
          spellId,
          reward: 1.2,
          characterId: charId,
        );
      } else if (spellHits == 0) {
        AiMemory.instance.recordPlayOutcome(
          spellId,
          reward: -1.8,
          characterId: charId,
        );
      }
    }
  }

  void _resolveProjectileImpact(ProjectileModel p) {
    final pAngle = atan2(p.targetY - p.startY, p.targetX - p.startX);
    if (p.splashRadius > 0.0) {
      final isIce = p.kind == ProjectileKind.iceShard;
      final isFire = p.kind == ProjectileKind.fireBreath ||
          p.kind == ProjectileKind.magicOrb ||
          p.kind == ProjectileKind.bomb;
      _addEffect(SpellEffectModel(
        kind: isIce
            ? EffectKind.frostNova
            : isFire
                ? EffectKind.fireRing
                : EffectKind.ring,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius * (isFire ? 1.12 : 1.0),
        color: isIce
            ? const Color(0xFF7DD3FC)
            : isFire
                ? const Color(0xFFF97316)
                : p.color,
        duration: isFire ? 0.34 : 0.30,
      ));
      _spawnBurst(
        p.targetX,
        p.targetY,
        count: isFire ? 10 : 8,
        color: isIce
            ? const Color(0xFFBAE6FD)
            : isFire
                ? const Color(0xFFFDE047)
                : p.color,
        speed: 3.8,
        shape: isIce ? ParticleShape.shard : ParticleShape.spark,
        size: 3.2,
      );
      final srcUnit = p.sourceUid != null ? _findUnitByUid(p.sourceUid!) : null;
      final srcTower =
          p.sourceTowerId != null ? findTowerById(p.sourceTowerId!) : null;
      for (final u in units) {
        if (u.team == p.team || u.isDead) continue;
        if (u.distanceTo(p.targetX, p.targetY) <= p.splashRadius + u.radius) {
          _damageUnit(u, p.damage, showNumber: true);
          if (p.slowDuration > 0.0) u.applySlow(p.slowDuration);
          _tryTriggerReflectZap(u, attackerUnit: srcUnit, attackerTower: srcTower);
        }
      }
      for (final t in towers) {
        if (t.team == p.team || t.isDestroyed) continue;
        if (t.distanceTo(p.targetX, p.targetY) <= p.splashRadius + t.radius) {
          _damageTower(t, p.damage);
          if (p.slowDuration > 0.0) t.applySlow(p.slowDuration);
        }
      }
      return;
    }

    if (p.kind == ProjectileKind.cannonBall) {
      _addEffect(SpellEffectModel(
        kind: EffectKind.impactStar,
        x: p.targetX,
        y: p.targetY,
        radius: 1.35,
        color: const Color(0xFFFDE047),
        duration: 0.28,
      ));
      _spawnBurst(
        p.targetX,
        p.targetY,
        count: 9,
        color: const Color(0xFFCBD5E1),
        speed: 3.8,
        shape: ParticleShape.circle,
        size: 3.2,
      );
      _triggerShake(0.08, 1.6);
    } else if (p.kind != ProjectileKind.towerShot) {
      _addEffect(SpellEffectModel(
        kind: EffectKind.hitSparks,
        x: p.targetX,
        y: p.targetY,
        radius: 0.85,
        color: p.kind == ProjectileKind.dart
            ? const Color(0xFFFDE047)
            : const Color(0xFFE0F2FE),
        duration: 0.20,
        angle: pAngle + pi,
      ));
    }

    if (p.targetUid != null) {
      final target = _findUnitByUid(p.targetUid!);
      if (target != null && !target.isDead) {
        _damageUnit(
          target,
          p.damage,
          showNumber: p.damage >= 90.0 || !target.isSwarmMember,
        );
        if (p.slowDuration > 0.0) target.applySlow(p.slowDuration);
        final srcUnit =
            p.sourceUid != null ? _findUnitByUid(p.sourceUid!) : null;
        final srcTower =
            p.sourceTowerId != null ? findTowerById(p.sourceTowerId!) : null;
        _tryTriggerReflectZap(
          target,
          attackerUnit: srcUnit,
          attackerTower: srcTower,
        );
      }
    } else if (p.targetTowerId != null) {
      final tower = findTowerById(p.targetTowerId!);
      if (tower != null && !tower.isDestroyed) {
        _damageTower(tower, p.damage);
        if (p.slowDuration > 0.0) tower.applySlow(p.slowDuration);
      }
    }
  }

  void _tryTriggerReflectZap(
    UnitModel defender, {
    UnitModel? attackerUnit,
    TowerModel? attackerTower,
    Set<int>? sharedReflectOnce,
  }) {
    if (defender.reflectDamage <= 0.0 ||
        defender.isDead ||
        defender.isDeploying) {
      return;
    }
    if (sharedReflectOnce != null && !sharedReflectOnce.add(defender.uid)) {
      return;
    }
    final aura = defender.reflectRadius > 0.0 ? defender.reflectRadius : 2.85;
    if (attackerUnit != null &&
        !attackerUnit.isDead &&
        !attackerUnit.isUntargetable &&
        attackerUnit.team != defender.team &&
        defender.distanceTo(attackerUnit.x, attackerUnit.y) <=
            aura + attackerUnit.radius) {
      _damageUnit(attackerUnit, defender.reflectDamage, showNumber: true);
      if (defender.reflectStunDuration > 0.0) {
        attackerUnit.applyStun(defender.reflectStunDuration);
      }
      attackerUnit.applyScorch(1.35);
      _addEffect(SpellEffectModel(
        kind: EffectKind.zapArc,
        x: defender.x,
        y: defender.y,
        endX: attackerUnit.x,
        endY: attackerUnit.y,
        radius: 0.75,
        color: const Color(0xFF38BDF8),
        duration: 0.22,
      ));
      onSfx?.call(SfxKind.spellZap, 0.46);
    } else if (attackerTower != null &&
        !attackerTower.isDestroyed &&
        attackerTower.team != defender.team &&
        defender.distanceTo(attackerTower.x, attackerTower.y) <=
            aura + attackerTower.radius) {
      _damageTower(attackerTower, defender.reflectDamage * 0.65);
      if (defender.reflectStunDuration > 0.0) {
        attackerTower.applyStun(defender.reflectStunDuration);
      }
      _addEffect(SpellEffectModel(
        kind: EffectKind.zapArc,
        x: defender.x,
        y: defender.y,
        endX: attackerTower.x,
        endY: attackerTower.y,
        radius: 0.85,
        color: const Color(0xFF38BDF8),
        duration: 0.22,
      ));
      onSfx?.call(SfxKind.spellZap, 0.42);
    }
  }

  void _damageUnit(
    UnitModel u,
    double amount, {
    bool showNumber = false,
    bool isCrit = false,
  }) {
    if (u.isDead || u.isDashing) return;
    final shieldBroke = u.applyDamage(amount);
    if (shieldBroke) {
      onSfx?.call(SfxKind.shieldBreak, u.team == Team.player ? 0.84 : 0.56);
      _addEffect(SpellEffectModel(
        kind: EffectKind.shieldBreak,
        x: u.x,
        y: u.y,
        radius: u.radius * 2.0,
        color: const Color(0xFFE2E8F0),
        duration: 0.35,
      ));
      // Bonus B: mảnh khiên vàng + thép vỡ tung khi vỡ khiên
      _spawnBurst(
        u.x,
        u.y,
        count: 14,
        color: const Color(0xFFFDE047),
        speed: 4.5,
        shape: ParticleShape.shard,
        size: 3.9,
      );
      _spawnBurst(
        u.x,
        u.y,
        count: 6,
        color: const Color(0xFFE2E8F0),
        speed: 3.6,
        shape: ParticleShape.shard,
        size: 3.4,
      );
      _addFloatingText(FloatingTextModel(
        text: 'VỠ KHIÊN!',
        x: u.x,
        y: u.y - u.radius - 0.55,
        color: const Color(0xFFE2E8F0),
        fontSize: 10.5,
        duration: 0.65,
      ));
    }
    if (showNumber) {
      _addFloatingText(FloatingTextModel(
        text: isCrit ? '⚡-${amount.round()}' : '-${amount.round()}',
        x: u.x + (_rng.nextDouble() - 0.5) * 0.45,
        y: u.y - u.radius - 0.25,
        color: isCrit
            ? const Color(0xFFFDE047)
            : (u.team == Team.ai
                ? const Color(0xFFFEF08A)
                : const Color(0xFFFCA5A5)),
        fontSize: isCrit || amount >= 250 ? 13.5 : 10.5,
      ));
    }
  }

  void _damageTower(TowerModel t, double amount) {
    if (t.isDestroyed) return;
    final wasDestroyed = t.isDestroyed;
    final wasKingActive = t.isActive;
    t.applyDamage(amount);
    if (!wasKingActive && t.isActive && t.type == TowerType.king && !t.isDestroyed) {
      _onKingTowerActivated(t);
    }

    _addFloatingText(FloatingTextModel(
      text: '-${amount.round()}',
      x: t.x + (_rng.nextDouble() - 0.5) * 0.65,
      y: t.y - t.radius - 0.35,
      color: t.team == Team.ai
          ? const Color(0xFFFDE047)
          : const Color(0xFFF87171),
      fontSize: amount >= 130 ? 13.0 : 11.0,
    ));

    if (!wasDestroyed && t.isDestroyed) {
      _onTowerDestroyed(t);
    }
  }

  void _onTowerDestroyed(TowerModel t) {
    _addEffect(SpellEffectModel(
      kind: EffectKind.towerCollapse,
      x: t.x,
      y: t.y,
      radius: t.radius * 2.5,
      color: const Color(0xFFF59E0B),
      duration: 0.85,
    ));
    _addDecal(GroundDecal(
      kind: DecalKind.rubble,
      x: t.x,
      y: t.y,
      radius: t.radius * 1.45,
      duration: 180.0,
      team: t.team,
    ));
    _spawnBurst(
      t.x,
      t.y,
      count: 22,
      color: const Color(0xFFCBD5E1),
      speed: 5.8,
      shape: ParticleShape.square,
      size: 4.8,
      gravity: 4.0,
    );
    _spawnFireworksBurst(t.x, t.y);
    _triggerShake(0.38, 7.5);
    onHaptic?.call(HapticKind.towerDown);
    onSfx?.call(SfxKind.towerDown, 1.00);

    _addFloatingText(FloatingTextModel(
      text: t.type == TowerType.king ? 'K.O.!' : 'THÁP SẬP!',
      x: t.x,
      y: t.y - 0.6,
      color: const Color(0xFFFFFFFF),
      fontSize: 15.0,
      duration: 1.25,
    ));

    final willEndOvertime = phase == MatchPhase.overtime &&
        t.type == TowerType.princess &&
        (t.team == Team.ai ? playerCrowns + 1 : aiCrowns + 1) !=
            (t.team == Team.ai ? aiCrowns : playerCrowns);
    final allyKing = findTowerById(t.team == Team.player ? 'p_king' : 'ai_king');
    if (!willEndOvertime &&
        allyKing != null &&
        !allyKing.isDestroyed &&
        !allyKing.isActive) {
      allyKing.isActive = true;
      _onKingTowerActivated(allyKing);
    }

    if (t.team == Team.ai) {
      if (t.type == TowerType.king) {
        playerCrowns = 3;
        _enqueueRemainingQueenTowers(Team.ai);
        _finishMatch(MatchResult.playerWin, 'Phá hủy Tháp Vua đối phương!');
        return;
      } else {
        playerCrowns = min(3, playerCrowns + 1);
        _triggerAiEmote(aiCharacter.angryEmote);
      }
    } else {
      if (t.type == TowerType.king) {
        aiCrowns = 3;
        _enqueueRemainingQueenTowers(Team.player);
        _finishMatch(MatchResult.aiWin, 'Tháp Vua đã bị phá hủy!');
        return;
      } else {
        aiCrowns = min(3, aiCrowns + 1);
        _triggerAiEmote(aiCharacter.victoryEmote);
      }
    }

    if (phase == MatchPhase.overtime && playerCrowns != aiCrowns) {
      _finishMatch(
        playerCrowns > aiCrowns ? MatchResult.playerWin : MatchResult.aiWin,
        'Thắng vàng trong Hiệp phụ!',
      );
      return;
    }

    _emitHudNow();
  }

  String? _findNearestEnemyCardId(UnitModel u) {
    UnitModel? best;
    var bestDist = double.infinity;
    for (final other in units) {
      if (other.team == u.team || other.isDead) continue;
      final d = u.distanceTo(other.x, other.y);
      if (d <= 6.5 && d < bestDist) {
        bestDist = d;
        best = other;
      }
    }
    return best?.cardId;
  }

  void _processDeaths() {
    final specialDeaths = <UnitModel>[];
    for (final u in units) {
      if (!u.isDead) continue;
      if (u.team == Team.ai || isAiVsAi) {
        final charId = u.team == Team.ai ? aiCharacter.id : allyCharacter?.id;
        final againstId = _findNearestEnemyCardId(u);
        if (u.isBuilding && u.damage > 0.0) {
          if (u.attackCount == 0) {
            AiMemory.instance.recordBuildingZeroShotMistake(
              u.cardId,
              againstCardId: againstId,
              characterId: charId,
            );
          } else if (u.attackCount >= 3) {
            AiMemory.instance.recordBuildingEffective(
              u.cardId,
              againstCardId: againstId,
              characterId: charId,
            );
          }
        } else if (!u.isBuilding && !u.isBuildingHunter) {
          if (u.attackCount == 0) {
            AiMemory.instance.recordPlayOutcome(
              u.cardId,
              reward: -0.7,
              againstCardId: againstId,
              characterId: charId,
            );
          } else if (u.attackCount >= 3) {
            AiMemory.instance.recordPlayOutcome(
              u.cardId,
              reward: 0.45,
              againstCardId: againstId,
              characterId: charId,
            );
          }
        }
      }
      if (u.deathDamage > 0.0 ||
          u.deathRageDuration > 0.0 ||
          u.deathElixirBonus > 0.0 ||
          (u.deathSpawnCardId != null && u.deathSpawnCount > 0)) {
        specialDeaths.add(u);
      }
    }

    units.removeWhere((u) => u.isDead);

    for (final g in specialDeaths) {
      if (g.deathDamage > 0.0) {
        if (g.deathBombDelay > 0.0) {
          // Thả quả bom nằm trên đất, chờ 1.5s mới nổ (Giant Skeleton, Balloon, Bomb Tower)
          activeZones.add(ActiveSpellZone(
            kind: ZoneKind.deathBomb,
            team: g.team,
            x: g.x,
            y: g.y,
            radius: g.deathSplashRadius,
            duration: g.deathBombDelay,
            damagePerTick: g.deathDamage,
            crownTowerRatio: 0.65,
            knockback: g.deathKnockback,
          ));
          _spawnBurst(
            g.x,
            g.y,
            count: 6,
            color: const Color(0xFFFDE68A),
            speed: 2.0,
            shape: ParticleShape.spark,
            size: 2.4,
          );
        } else {
          final isIce = g.deathSlowDuration > 0.0;
          _addEffect(SpellEffectModel(
            kind: isIce ? EffectKind.freezeBlast : EffectKind.deathBoom,
            x: g.x,
            y: g.y,
            radius: g.deathSplashRadius,
            color: isIce ? const Color(0xFF7DD3FC) : const Color(0xFFF97316),
            duration: 0.48,
          ));
          _triggerShake(isIce ? 0.12 : 0.22, isIce ? 2.2 : 4.2);
          onSfx?.call(
            isIce ? SfxKind.spellFreeze : SfxKind.spellFireball,
            0.72,
          );
          for (final other in units) {
            if (other.team == g.team || other.isDead) continue;
            if (g.distanceTo(other.x, other.y) <=
                g.deathSplashRadius + other.radius) {
              _damageUnit(other, g.deathDamage, showNumber: true);
              if (g.deathKnockback > 0.0) {
                other.applyKnockback(g.x, g.y, g.deathKnockback);
              }
              if (g.deathSlowDuration > 0.0) {
                other.applySlow(g.deathSlowDuration);
              }
            }
          }
          for (final t in towers) {
            if (t.team == g.team || t.isDestroyed) continue;
            if (g.distanceTo(t.x, t.y) <= g.deathSplashRadius + t.radius) {
              _damageTower(t, g.deathDamage * 0.65);
              if (g.deathSlowDuration > 0.0) {
                t.applySlow(g.deathSlowDuration);
              }
            }
          }
        }
      }

      // Lumberjack rơi vùng Rage khi hy sinh
      if (g.deathRageDuration > 0.0) {
        onSfx?.call(SfxKind.spellRage, 0.80);
        activeZones.add(ActiveSpellZone(
          kind: ZoneKind.rage,
          team: g.team,
          x: g.x,
          y: g.y,
          radius: 2.95,
          duration: g.deathRageDuration,
        ));
      }

      // Elixir Collector hoàn trả +1E khi bị phá hoặc hết giờ
      if (g.deathElixirBonus > 0.0) {
        if (g.team == Team.player) {
          playerElixir = min(ArenaConstants.maxElixir, playerElixir + g.deathElixirBonus);
        } else {
          aiElixir = min(ArenaConstants.maxElixir, aiElixir + g.deathElixirBonus);
        }
        _addFloatingText(FloatingTextModel(
          text: '+${g.deathElixirBonus.round()}E',
          x: g.x,
          y: g.y - 0.5,
          color: const Color(0xFFE879F9),
          fontSize: 12.5,
          duration: 0.90,
        ));
      }

      // Bung quân con (Battle Ram, Golem, Tombstone, Goblin Hut, Barb Hut, Furnace, Cage, Lava Hound)
      if (g.deathSpawnCardId != null && g.deathSpawnCount > 0) {
        final spawnCard = CardCatalog.byId(g.deathSpawnCardId!);
        final spec = spawnCard.spawns.first;
        onSfx?.call(SfxKind.deployMelee, 0.65);
        _addEffect(SpellEffectModel(
          kind: EffectKind.spawnPulse,
          x: g.x,
          y: g.y,
          radius: 1.5,
          color: const Color(0xFFFACC15),
          duration: 0.40,
        ));
        for (var i = 0; i < g.deathSpawnCount; i++) {
          final a = g.deathSpawnCount == 1
              ? 0.0
              : (i * 2 * pi / g.deathSpawnCount);
          final dist = g.deathSpawnCount == 1 ? 0.0 : 0.62;
          _spawnSingleUnit(
            spawnCard,
            spec,
            g.team,
            (g.x + cos(a) * dist).clamp(0.45, ArenaConstants.width - 0.45),
            (g.y + sin(a) * dist).clamp(0.45, ArenaConstants.height - 0.45),
            deployOverride: 0.42,
          );
        }
      }
    }
  }

  void _updateEffects(double dt) {
    for (final e in effects) {
      e.elapsed += dt;
    }
    effects.removeWhere((e) => e.isDone);
  }

  void _updateDecals(double dt) {
    for (final d in decals) {
      d.elapsed += dt;
    }
    decals.removeWhere((d) => d.isDone);
  }

  void _updateParticles(double dt) {
    for (final p in particles) {
      p.elapsed += dt;
      p.vy += p.gravity * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      final damp = pow(p.drag, dt * 60.0).toDouble();
      p.vx *= damp;
      p.vy *= damp;
    }
    particles.removeWhere((p) => p.isDone);
  }

  void _addDecal(GroundDecal decal) {
    if (decals.length >= _maxDecals) {
      decals.removeAt(0);
    }
    decals.add(decal);
  }

  void _spawnBurst(
    double x,
    double y, {
    required int count,
    required Color color,
    required double speed,
    required ParticleShape shape,
    required double size,
    double gravity = 0.0,
  }) {
    for (var i = 0; i < count; i++) {
      if (particles.length >= _maxParticles) particles.removeAt(0);
      final angle = _rng.nextDouble() * 2 * pi;
      final spd = speed * (0.45 + _rng.nextDouble() * 0.75);
      particles.add(VfxParticle(
        shape: shape,
        x: x,
        y: y,
        vx: cos(angle) * spd,
        vy: sin(angle) * spd,
        size: size * (0.75 + _rng.nextDouble() * 0.5),
        color: color,
        duration: 0.45 + _rng.nextDouble() * 0.35,
        gravity: gravity,
        drag: 0.90,
      ));
    }
  }

  void _enqueueRemainingQueenTowers(Team lostTeam) {
    var delay = 0.25;
    for (final tw in towers) {
      if (tw.team == lostTeam &&
          tw.type == TowerType.princess &&
          !tw.isDestroyed) {
        _pendingChainTowers.add(tw);
        _pendingChainDelays.add(delay);
        delay += 0.25;
      }
    }
  }

  void _explodeChainQueenTower(TowerModel qt) {
    qt.hp = 0.0;
    qt.isDestroyed = true;
    _addEffect(SpellEffectModel(
      kind: EffectKind.towerCollapse,
      x: qt.x,
      y: qt.y,
      radius: qt.radius * 2.35,
      color: const Color(0xFFF97316),
      duration: 0.72,
    ));
    _addEffect(SpellEffectModel(
      kind: EffectKind.ring,
      x: qt.x,
      y: qt.y,
      radius: qt.radius * 2.6,
      color: const Color(0xFFFDE047),
      duration: 0.45,
    ));
    _addDecal(GroundDecal(
      kind: DecalKind.rubble,
      x: qt.x,
      y: qt.y,
      radius: qt.radius * 1.35,
      duration: 180.0,
      team: qt.team,
    ));
    _spawnBurst(
      qt.x,
      qt.y,
      count: 16,
      color: const Color(0xFFCBD5E1),
      speed: 5.2,
      shape: ParticleShape.square,
      size: 4.2,
      gravity: 4.2,
    );
    _spawnFireworksBurst(qt.x, qt.y, aiTheme: qt.team == Team.player);
    _triggerShake(0.24, 5.2);
    onSfx?.call(SfxKind.towerDown, 0.68);
  }

  void _spawnSandDissolveParticles(Team lostTeam, double progress) {
    if (particles.length >= _maxSandParticles) return;
    const sandColors = [
      Color(0xFFFDE68A),
      Color(0xFFE6C280),
      Color(0xFFD4A359),
      Color(0xFFA67C42),
    ];

    for (final tw in towers) {
      if (tw.team != lostTeam) continue;
      if (particles.length >= _maxSandParticles) return;
      final topY = tw.isDestroyed ? tw.y - tw.radius * 0.65 : tw.y - tw.radius * 1.15;
      final spanY = tw.isDestroyed ? tw.radius * 1.30 : tw.radius * 2.25;
      final edgeY = topY + progress * spanY;
      final count = tw.isDestroyed ? 3 : 5;
      for (var i = 0; i < count; i++) {
        final px = tw.x + (_rng.nextDouble() - 0.5) * tw.radius * 1.85;
        final py = edgeY + (_rng.nextDouble() - 0.5) * 0.25;
        particles.add(VfxParticle(
          shape: _rng.nextBool() ? ParticleShape.circle : ParticleShape.square,
          x: px,
          y: py,
          vx: 1.5 + _rng.nextDouble() * 2.5,
          vy: -0.7 - _rng.nextDouble() * 2.1,
          size: 2.0 + _rng.nextDouble() * 2.4,
          color: sandColors[_rng.nextInt(sandColors.length)],
          duration: 0.65 + _rng.nextDouble() * 0.55,
          gravity: -0.35,
          drag: 0.96,
        ));
      }
    }

    var lostUnitCount = 0;
    for (final u in units) {
      if (u.team == lostTeam && !u.isDead) lostUnitCount++;
    }
    for (final u in units) {
      if (u.team != lostTeam || u.isDead) continue;
      if (particles.length >= _maxSandParticles) return;
      if (lostUnitCount > 14 && _rng.nextDouble() > 0.55) continue;
      final hoverLift = u.isFlying ? u.radius * 1.15 : 0.0;
      final topY = u.y - hoverLift - u.radius * 1.55;
      final spanY = u.radius * 2.2 + (u.isFlying ? u.radius * 0.5 : 0.0);
      final edgeY = topY + progress * spanY;
      final count = u.isSwarmMember ? 1 : 2;
      for (var i = 0; i < count; i++) {
        particles.add(VfxParticle(
          shape: _rng.nextBool() ? ParticleShape.circle : ParticleShape.square,
          x: u.x + (_rng.nextDouble() - 0.5) * u.radius * 1.5,
          y: edgeY + (_rng.nextDouble() - 0.5) * 0.18,
          vx: 1.3 + _rng.nextDouble() * 2.2,
          vy: -0.6 - _rng.nextDouble() * 1.8,
          size: 1.5 + _rng.nextDouble() * 1.9,
          color: sandColors[_rng.nextInt(sandColors.length)],
          duration: 0.52 + _rng.nextDouble() * 0.45,
          gravity: -0.25,
          drag: 0.96,
        ));
      }
    }
  }

  void _spawnWinnerTeamCelebration(Team winner) {
    final accent = winner == Team.ai
        ? const Color(0xFFFB7185)
        : const Color(0xFF38BDF8);
    for (final tw in towers) {
      if (tw.team == winner && !tw.isDestroyed) {
        _addEffect(SpellEffectModel(
          kind: EffectKind.ring,
          x: tw.x,
          y: tw.y,
          radius: tw.radius * 2.2,
          color: const Color(0xFFFDE047),
          duration: 0.65,
        ));
        _spawnBurst(
          tw.x,
          tw.y,
          count: 10,
          color: accent,
          speed: 3.6,
          shape: ParticleShape.circle,
          size: 3.4,
          gravity: 2.0,
        );
      }
    }
    var count = 0;
    for (final u in units) {
      if (u.team == winner && !u.isDead && count < 6) {
        count++;
        _spawnBurst(
          u.x,
          u.y,
          count: 5,
          color: const Color(0xFFFDE047),
          speed: 2.6,
          shape: ParticleShape.circle,
          size: 2.8,
          gravity: -1.8,
        );
      }
    }
  }

  void _spawnConfettiBurst({bool aiTheme = false}) {
    final palette = aiTheme
        ? const [
            Color(0xFFEF4444),
            Color(0xFFFB7185),
            Color(0xFFFDE047),
            Color(0xFFC084FC),
            Color(0xFFF97316),
          ]
        : const [
            Color(0xFF38BDF8),
            Color(0xFFFDE047),
            Color(0xFF4ADE80),
            Color(0xFFFFFFFF),
            Color(0xFFF472B6),
          ];
    for (var i = 0; i < 6; i++) {
      if (particles.length >= _maxParticles) particles.removeAt(0);
      particles.add(VfxParticle(
        shape: ParticleShape.square,
        x: 1.0 + _rng.nextDouble() * (ArenaConstants.width - 2.0),
        y: 0.5 + _rng.nextDouble() * 4.5,
        vx: (_rng.nextDouble() - 0.5) * 2.2,
        vy: 1.6 + _rng.nextDouble() * 2.4,
        size: 3.4 + _rng.nextDouble() * 2.4,
        color: palette[_rng.nextInt(palette.length)],
        duration: 1.65 + _rng.nextDouble() * 0.65,
        gravity: 2.2,
        drag: 0.97,
      ));
    }
  }

  void _spawnFireworksBurst(double x, double y, {bool aiTheme = false}) {
    final palette = aiTheme
        ? const [
            Color(0xFFEF4444),
            Color(0xFFFDE047),
            Color(0xFFFB7185),
            Color(0xFFE879F9),
            Color(0xFFF97316),
          ]
        : const [
            Color(0xFFFDE047),
            Color(0xFF38BDF8),
            Color(0xFFFB7185),
            Color(0xFF4ADE80),
            Color(0xFFE879F9),
          ];
    _addEffect(SpellEffectModel(
      kind: EffectKind.ring,
      x: x,
      y: y,
      radius: 1.85,
      color: aiTheme ? const Color(0xFFFB7185) : const Color(0xFFFDE047),
      duration: 0.42,
    ));
    for (var i = 0; i < 18; i++) {
      if (particles.length >= _maxParticles) particles.removeAt(0);
      final angle = (2 * pi * i / 18) + _rng.nextDouble() * 0.25;
      final spd = 2.8 + _rng.nextDouble() * 4.2;
      particles.add(VfxParticle(
        shape: i.isEven ? ParticleShape.square : ParticleShape.circle,
        x: x,
        y: y,
        vx: cos(angle) * spd,
        vy: sin(angle) * spd - 1.2,
        size: 3.6 + _rng.nextDouble() * 2.2,
        color: palette[i % palette.length],
        duration: 0.85 + _rng.nextDouble() * 0.45,
        gravity: 5.5,
        drag: 0.94,
      ));
    }
  }

  double _totalTowerHp(Team team) {
    var total = 0.0;
    for (final t in towers) {
      if (t.team == team && !t.isDestroyed) total += t.hp;
    }
    return total;
  }

  double _boardValueAround(
    Team targetTeam,
    double x,
    double y, {
    double radius = 6.5,
  }) {
    var total = 0.0;
    for (final u in units) {
      if (u.team != targetTeam || u.isDead) continue;
      if (u.distanceTo(x, y) > radius + u.radius) continue;
      final effHp = max(0.0, u.hp + u.shieldHp);
      total += (effHp / 360.0).clamp(0.0, 5.5);
    }
    return total;
  }

  void _updatePendingTrades(double dt) {
    for (var i = _pendingTrades.length - 1; i >= 0; i--) {
      final tr = _pendingTrades[i];
      tr.elapsed += dt;
      if (tr.elapsed < 4.0) continue;
      _pendingTrades.removeAt(i);
      final enemyTeam = tr.team == Team.player ? Team.ai : Team.player;
      final endEnemyVal =
          _boardValueAround(enemyTeam, tr.focusX, tr.focusY, radius: 6.5);
      final enemyHpDelta = max(0.0, tr.startEnemyBoardValue - endEnemyVal);
      final enemyTowerDmg =
          max(0.0, tr.startEnemyTowerHp - _totalTowerHp(enemyTeam));
      final ownTowerDmg = max(0.0, tr.startOwnTowerHp - _totalTowerHp(tr.team));
      // Bỏ qua các nước đặt tank/bài chậm cuối nhà chưa kịp giao tranh để không phạt oan
      if (!tr.isDefense &&
          tr.startEnemyBoardValue <= 0.1 &&
          enemyTowerDmg < 30.0 &&
          ownTowerDmg < 30.0) {
        continue;
      }
      final rawTrade = (enemyHpDelta * 0.85) +
          (enemyTowerDmg / 180.0) -
          (tr.elixirCost * 0.60) -
          (ownTowerDmg / 150.0);
      final reward = (rawTrade * 0.48).clamp(-2.8, 3.2);
      if (reward.abs() >= 0.08) {
        AiMemory.instance.recordContextualTrade(
          cardId: tr.cardId,
          roleGroup: tr.roleGroup,
          isDefense: tr.isDefense,
          isLatePhase: tr.isLatePhase,
          isLowTowerHp: tr.isLowTowerHp,
          spotCol: tr.spotCol,
          spotRow: tr.spotRow,
          reward: reward,
          againstCardId: tr.againstCardId,
          characterId: tr.characterId,
        );
      }
    }
  }

  void _updateFloatingTexts(double dt) {
    for (final f in floatingTexts) {
      f.elapsed += dt;
      f.y -= dt * 1.35;
    }
    floatingTexts.removeWhere((f) => f.isDone);
  }

  void _finishMatch(MatchResult matchResult, String reason) {
    phase = MatchPhase.ended;
    result = matchResult;
    resultReason = reason;
    // Tự học chiến thuật ở cả trận người chơi lẫn AI vs AI (riêng AI vs AI không ghi đè thói quen chọn bài/làn của người chơi)
    if (isTwoVsTwo && matchResult != MatchResult.draw) {
      final blueReward = matchResult == MatchResult.playerWin ? 1.2 : -0.45;
      final redReward = matchResult == MatchResult.aiWin ? 1.2 : -0.45;
      for (final pair in _blueDuoPairs) {
        AiMemory.instance.recordDuoSynergy(
          pair.$1,
          pair.$2,
          reward: blueReward,
        );
      }
      for (final pair in _redDuoPairs) {
        AiMemory.instance.recordDuoSynergy(
          pair.$1,
          pair.$2,
          reward: redReward,
        );
      }
    }
    AiMemory.instance.finishMatch(aiWon: matchResult == MatchResult.aiWin);
    StorageService.instance.saveAiMemory(AiMemory.instance.toJsonString());
    _pendingTrades.clear();
    selectedHandIndex = null;
    previewX = null;
    previewY = null;
    allyIntentHandIndex = null;
    _allyIntentTimer = 0.0;
    aiIntentHandIndex = null;
    _aiIntentTimer = 0.0;
    _pendingGreetingEmote = false;
    _postMatchTimer = 0.0;
    _fireworkTimer = 0.55;
    _confettiTimer = 0.45;
    if (screenShakeTimer > 3.0) {
      screenShakeTimer = 3.0;
    }
    _bannerText = isAiVsAi
        ? (matchResult == MatchResult.playerWin
            ? '${allyCharacter!.name} THẮNG!'
            : matchResult == MatchResult.aiWin
                ? '${aiCharacter.name} THẮNG!'
                : 'HÒA!')
        : (matchResult == MatchResult.playerWin
            ? 'CHIẾN THẮNG!'
            : matchResult == MatchResult.aiWin
                ? 'THẤT BẠI!'
                : 'HÒA!');
    onSfx?.call(
      matchResult == MatchResult.playerWin
          ? SfxKind.matchWin
          : matchResult == MatchResult.aiWin
              ? SfxKind.matchLose
              : SfxKind.fanfareAlert,
      1.00,
    );
    // Giữ emoji đối thủ nổi suốt 3 giây cùng hiệu ứng trụ nổ (đối thủ thắng -> combo 2 emoji khịa)
    if (matchResult == MatchResult.aiWin) {
      _spawnWinnerTeamCelebration(Team.ai);
      final firstTaunt = (aiCharacter.victoryEmote == EmoteKind.laugh ||
              aiCharacter.victoryEmote == EmoteKind.cry ||
              aiCharacter.victoryEmote == EmoteKind.crown)
          ? aiCharacter.victoryEmote
          : EmoteKind.crown;
      _triggerAiEmote(firstTaunt, force: true, duration: 1.65);
    } else if (matchResult == MatchResult.playerWin) {
      _spawnWinnerTeamCelebration(Team.player);
      _triggerAiEmote(EmoteKind.gg, force: true, duration: 3.3);
    } else {
      _triggerAiEmote(aiCharacter.victoryEmote, force: true, duration: 3.3);
    }
    if (isAiVsAi && allyCharacter != null) {
      _triggerBlueAiEmote(
        matchResult == MatchResult.playerWin
            ? EmoteKind.crown
            : EmoteKind.gg,
        duration: matchResult == MatchResult.playerWin ? 1.65 : 3.3,
      );
    }
    onMatchFinished?.call(MatchHistoryEntry(
      timestampMs: DateTime.now().millisecondsSinceEpoch,
      mode: mode,
      result: matchResult,
      playerCrowns: playerCrowns,
      aiCrowns: aiCrowns,
      opponentId: aiCharacter.id,
      opponentName: aiCharacter.name,
      opponentBadge: aiCharacter.badge,
      opponentStyle: aiCharacter.styleLabel,
      opponent2Name: isTwoVsTwo ? ai2Character!.name : '',
      opponent2Badge: isTwoVsTwo ? ai2Character!.badge : '',
      opponent2Style: isTwoVsTwo ? ai2Character!.styleLabel : '',
      allyName: _hasBlueAi ? allyCharacter!.name : '',
      allyBadge: _hasBlueAi ? allyCharacter!.badge : '',
      allyStyle: _hasBlueAi ? allyCharacter!.styleLabel : '',
      difficulty: difficulty,
      playerDeckIds: isAiVsAi
          ? List<String>.from(currentAllyDeckIds)
          : List<String>.from(playerDeckIds),
      allyDeckIds:
          _hasBlueAi ? List<String>.from(currentAllyDeckIds) : const [],
      aiDeckIds: List<String>.from(currentAiDeckIds),
      ai2DeckIds: isTwoVsTwo ? List<String>.from(currentAi2DeckIds) : const [],
      reason: reason,
    ));
    _emitHudNow();
  }

  void _triggerShake(double duration, double intensity) {
    if (duration > screenShakeTimer) screenShakeTimer = duration;
    if (intensity > screenShakeIntensity) screenShakeIntensity = intensity;
  }

  void _triggerImpactFlash(Color color, double duration) {
    impactFlashColor = color;
    if (duration > impactFlashTimer) impactFlashTimer = duration;
  }

  void _showBanner(String text, double duration) {
    _bannerText = text;
    _bannerTimer = duration;
  }

  void _addEffect(SpellEffectModel effect) {
    if (effects.length >= _maxEffects) {
      effects.removeAt(0);
    }
    effects.add(effect);
  }

  void _addFloatingText(FloatingTextModel text) {
    if (floatingTexts.length >= _maxFloatingTexts) {
      floatingTexts.removeAt(0);
    }
    floatingTexts.add(text);
  }

  UnitModel? _findUnitByUid(int uid) {
    for (final u in units) {
      if (u.uid == uid) return u;
    }
    return null;
  }

  TowerModel? findTowerById(String id) {
    for (final t in towers) {
      if (t.id == id) return t;
    }
    return null;
  }

  bool _isInTowerReach(TowerModel tower, UnitModel u) {
    if (tower.distanceTo(u.x, u.y) > tower.range + u.radius) {
      return false;
    }
    // Khóa biên cứng: trụ queen lùi 0.5 ô từ mép cầu vào sân nhà để địch vào sân mới bắn
    if (tower.type == TowerType.princess) {
      if (tower.team == Team.ai &&
          u.y > ArenaConstants.riverTop - ArenaConstants.princessBridgeInset) {
        return false;
      }
      if (tower.team == Team.player &&
          u.y <
              ArenaConstants.riverBottom + ArenaConstants.princessBridgeInset) {
        return false;
      }
    }
    return true;
  }

  UnitModel? _findNearestEnemyUnitForTower(TowerModel tower) {
    UnitModel? best;
    var bestDist = double.infinity;
    for (final u in units) {
      if (u.team == tower.team || u.isDead || u.isUntargetable) continue;
      if (!_isInTowerReach(tower, u)) continue;
      final d = tower.distanceTo(u.x, u.y);
      if (d < bestDist) {
        bestDist = d;
        best = u;
      }
    }
    return best;
  }

  TowerModel? _findNearestEnemyTower(UnitModel u) {
    TowerModel? best;
    var bestDist = double.infinity;
    for (final t in towers) {
      if (t.team == u.team || t.isDestroyed) continue;
      final d = u.distanceTo(t.x, t.y);
      if (d < bestDist) {
        bestDist = d;
        best = t;
      }
    }
    return best;
  }

  EmoteKind _pickContextualAiEmote(EmoteKind? playerSent) {
    if (playerSent == EmoteKind.angry || playerSent == EmoteKind.cry) {
      return _rng.nextBool() ? EmoteKind.laugh : aiCharacter.victoryEmote;
    }
    if (playerSent == EmoteKind.gg || playerSent == EmoteKind.thumbsUp) {
      return _rng.nextBool() ? playerSent! : aiCharacter.greetingEmote;
    }
    if (playerSent == EmoteKind.crown || playerSent == EmoteKind.fire) {
      return _rng.nextBool() ? EmoteKind.wow : EmoteKind.fire;
    }
    if (aiCrowns > playerCrowns) {
      const leading = [
        EmoteKind.laugh,
        EmoteKind.crown,
        EmoteKind.fire,
        EmoteKind.wow,
      ];
      return _rng.nextDouble() < 0.45
          ? aiCharacter.victoryEmote
          : leading[_rng.nextInt(leading.length)];
    }
    if (playerCrowns > aiCrowns) {
      const trailing = [EmoteKind.angry, EmoteKind.cry, EmoteKind.wow];
      return _rng.nextDouble() < 0.45
          ? aiCharacter.angryEmote
          : trailing[_rng.nextInt(trailing.length)];
    }
    const neutral = [
      EmoteKind.fire,
      EmoteKind.laugh,
      EmoteKind.thumbsUp,
      EmoteKind.wow,
      EmoteKind.gg,
    ];
    return neutral[_rng.nextInt(neutral.length)];
  }

  HudSnapshot _buildSnapshot() {
    return HudSnapshot(
      playerElixir: playerElixir,
      remainingSeconds: remainingSeconds,
      phase: phase,
      isDoubleElixir: isDoubleElixir,
      isPaused: isPaused,
      showResultOverlay: _showResultOverlay,
      playerCrowns: playerCrowns,
      aiCrowns: aiCrowns,
      handCardIds: playerDeck.handIds,
      nextCardId: playerDeck.nextCardId,
      allyHandCardIds: _hasBlueAi ? allyDeck!.handIds : const [],
      allyNextCardId: _hasBlueAi ? allyDeck!.nextCardId : '',
      allyIntentHandIndex: (isTwoVsTwo || isAiVsAi) ? allyIntentHandIndex : null,
      aiIntentHandIndex: isAiVsAi ? aiIntentHandIndex : null,
      aiElixir: isAiVsAi ? aiElixir : 0.0,
      aiHandCardIds: isAiVsAi ? aiDeck.handIds : const [],
      aiNextCardId: isAiVsAi ? aiDeck.nextCardId : '',
      selectedHandIndex: selectedHandIndex,
      bannerText: _bannerText,
      introTimer: _introTimer,
      result: result,
      resultReason: resultReason,
      playerEmote: playerEmote,
      aiEmote: aiEmote,
      emoteCooldown: playerEmoteCooldown,
      opponentName: aiCharacter.name,
      opponentBadge: aiCharacter.badge,
      opponentStyle: aiCharacter.styleLabel,
      aiDeckIds: List<String>.unmodifiable(currentAiDeckIds),
      mode: mode,
      allyElixir: _hasBlueAi ? allyElixir : 0.0,
      allyName: _hasBlueAi ? allyCharacter!.name : '',
      allyBadge: _hasBlueAi ? allyCharacter!.badge : '',
      allyStyle: _hasBlueAi ? allyCharacter!.styleLabel : '',
      allyDeckIds:
          _hasBlueAi ? List<String>.unmodifiable(currentAllyDeckIds) : const [],
      opponent2Name: isTwoVsTwo ? ai2Character!.name : '',
      opponent2Badge: isTwoVsTwo ? ai2Character!.badge : '',
      opponent2Style: isTwoVsTwo ? ai2Character!.styleLabel : '',
      ai2DeckIds:
          isTwoVsTwo ? List<String>.unmodifiable(currentAi2DeckIds) : const [],
    );
  }

  void _emitHudNow() {
    hud.value = _buildSnapshot();
  }

  @override
  void dispose() {
    hud.dispose();
    super.dispose();
  }
}
