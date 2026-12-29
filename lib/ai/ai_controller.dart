import 'dart:math';

import '../engine/arena_constants.dart';
import '../engine/deck_manager.dart';
import '../engine/game_engine.dart';
import '../models/ai_character.dart';
import '../models/card_model.dart';
import '../models/game_state.dart';
import '../models/spell_effect_model.dart';
import '../models/unit_model.dart';
import 'ai_memory.dart';
import 'pro_tactics.dart';

class _PlayOption {
  final int handIndex;
  final CardModel card;
  final double x;
  final double y;
  final double score;

  const _PlayOption({
    required this.handIndex,
    required this.card,
    required this.x,
    required this.y,
    required this.score,
  });
}

class _TowerDefenseEval {
  final double expectedTowerDamage;
  final bool towerHandlesCleanly;
  final bool criticalDanger;

  const _TowerDefenseEval({
    required this.expectedTowerDamage,
    required this.towerHandlesCleanly,
    required this.criticalDanger,
  });
}

class _ClusterResult {
  final double x;
  final double y;
  final double vx;
  final double vy;
  final int count;
  final double value;

  const _ClusterResult({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.count,
    required this.value,
  });
}

/// Bộ điều khiển AI thông minh đối xứng — dùng chung cho AI địch (`Team.ai`)
/// và Đồng đội AI trong chế độ 2v2 (`Team.player`).
/// Hỗ trợ 20 nhân vật với 20 lối đánh khác nhau, dẫn trước phép thuật, tránh chồng phép
/// và tối ưu trao đổi Elixir.
class AiController {
  final AiDifficulty difficulty;
  final Team team;
  final double initialDelay;
  AiCharacter character;
  final Random _rng;
  double _decisionTimer = 0.6;
  int _lastPushLane = 0;
  double _estimatedEnemyElixir = 0.0;
  final EnemyCycleTracker _tracker = EnemyCycleTracker();
  String? _partnerLastCardId;
  int? _partnerLastLane;
  double _partnerLastTime = -99.0;

  AiController({
    required this.difficulty,
    required this.character,
    required Random rng,
    this.team = Team.ai,
    this.initialDelay = 0.0,
  }) : _rng = rng;

  bool get _isPlayerTeam => team == Team.player;
  Team get _enemyTeam => _isPlayerTeam ? Team.ai : Team.player;

  double _myY(double aiY) =>
      _isPlayerTeam ? (ArenaConstants.height - aiY) : aiY;

  void reset(AiCharacter newCharacter) {
    character = newCharacter;
    _lastPushLane = _rng.nextBool() ? 0 : 2;
    _estimatedEnemyElixir = 0.0;
    _tracker.reset();
    _partnerLastCardId = null;
    _partnerLastLane = null;
    _partnerLastTime = -99.0;
    final base = difficulty == AiDifficulty.superHard
        ? 0.18
        : difficulty == AiDifficulty.hard
            ? 0.30
            : 0.50;
    _decisionTimer = base + initialDelay;
  }

  /// Ghi nhận thẻ đồng đội VỪA THẢ xuống sân (2v2 — không nhìn trộm lá đang chọn)
  void observePartnerCard(
    CardModel card, {
    required double x,
    required double y,
    required double matchTime,
  }) {
    _partnerLastCardId = card.id;
    _partnerLastLane = ArenaConstants.laneOfX(x);
    _partnerLastTime = matchTime;
  }

  /// Ước tính Elixir & theo dõi chu kỳ bài đối thủ công bằng (không nhìn bài tay bí mật)
  void observeEnemyCard(
    CardModel card, {
    double? x,
    double? y,
    double matchTime = 0.0,
    bool isTwoVsTwo = false,
  }) {
    final scale = isTwoVsTwo ? 0.5 : 1.0;
    _estimatedEnemyElixir =
        max(0.0, _estimatedEnemyElixir - card.elixir * scale);
    _tracker.observeEnemyPlay(
      card,
      x: x,
      y: y,
      matchTime: matchTime,
      isPlayerTeam: _isPlayerTeam,
      isTwoVsTwo: isTwoVsTwo,
    );
  }

  void update(
    double dt,
    GameEngine engine, {
    required DeckManager deck,
    required double currentElixir,
    required bool opponentHasPlayedCard,
    required bool Function(int handIndex, double x, double y) playCard,
  }) {
    if (engine.phase == MatchPhase.tiebreaker ||
        engine.phase == MatchPhase.ended) {
      return;
    }

    final estRate = engine.isDoubleElixir
        ? ArenaConstants.doubleElixirPerSec
        : ArenaConstants.regularElixirPerSec;
    final modeScale =
        engine.isTwoVsTwo ? ArenaConstants.twoVsTwoElixirScale : 1.0;
    _estimatedEnemyElixir = min(
      ArenaConstants.maxElixir,
      _estimatedEnemyElixir + estRate * modeScale * dt,
    );

    _decisionTimer -= dt;
    if (_decisionTimer > 0.0) return;

    final played = _tryTakeAction(
      engine,
      deck: deck,
      currentElixir: currentElixir,
      opponentHasPlayedCard: opponentHasPlayedCard,
      playCard: (idx, x, y) {
        final ok = playCard(idx, x, y);
        if (ok) {
          _tracker.observeOwnPlay(deck.cardAt(idx));
        }
        return ok;
      },
    );

    final base = difficulty.reactionInterval;
    if (played) {
      _decisionTimer = engine.isAiVsAi
          ? base * (1.25 + _rng.nextDouble() * 0.55)
          : base * (0.72 + _rng.nextDouble() * 0.40);
    } else {
      _decisionTimer = engine.isAiVsAi
          ? (base * 0.72).clamp(0.24, 0.58)
          : (base * 0.48).clamp(0.12, 0.42);
    }
  }

  bool _tryTakeAction(
    GameEngine engine, {
    required DeckManager deck,
    required double currentElixir,
    required bool opponentHasPlayedCard,
    required bool Function(int handIndex, double x, double y) playCard,
  }) {
    final mustWaitForOpponent = character.waitsForPlayerFirst &&
        !opponentHasPlayedCard &&
        currentElixir < 9.7 &&
        engine.matchTime < 35.0;
    if (mustWaitForOpponent) return false;

    final finish = _findSpellFinisher(engine, deck, currentElixir);
    if (finish != null) {
      return playCard(finish.handIndex, finish.x, finish.y);
    }

    switch (difficulty) {
      case AiDifficulty.medium:
        return _playSmart(
          engine,
          deck,
          currentElixir,
          playCard,
          aggressiveness: 0.80,
          jitter: 6.5,
        );
      case AiDifficulty.hard:
        return _playSmart(
          engine,
          deck,
          currentElixir,
          playCard,
          aggressiveness: 0.96,
          jitter: 2.6,
        );
      case AiDifficulty.superHard:
        return _playSmart(
          engine,
          deck,
          currentElixir,
          playCard,
          aggressiveness: 1.0,
          jitter: 0.9,
        );
    }
  }

  bool _playSmart(
    GameEngine engine,
    DeckManager deck,
    double currentElixir,
    bool Function(int handIndex, double x, double y) playCard, {
    required double aggressiveness,
    required double jitter,
  }) {
    final style = character.playstyle;
    final skill = ProTactics.skillLevelFor(difficulty);
    final hasAlliedSiege = engine.units.any(
      (u) =>
          u.team == team &&
          !u.isDead &&
          (u.cardId == 'mortar' || u.cardId == 'xbow'),
    );
    final hasAlliedSurvivorPush = engine.units.any((u) {
      if (u.team != team || u.isDead || u.isBuilding || u.hpRatio < 0.40) {
        return false;
      }
      return _isPlayerTeam ? u.y <= 17.5 : u.y >= 6.5;
    });
    final hasAnyAlliedTank = _findForwardAlliedTank(engine) != null;
    final deckHasSwarm = List.generate(4, (i) => deck.cardAt(i))
        .any((c) => c.isSwarm);
    final partnerRecentlyPlayed = _partnerLastCardId != null &&
        (engine.matchTime - _partnerLastTime) <= 7.5;
    // Chỉ phối hợp SAU KHI đồng đội đã thả bài xuống sân (không đọc lá người chơi đang chọn)
    final String? allyIntentCardId =
        (engine.isTwoVsTwo && partnerRecentlyPlayed) ? _partnerLastCardId : null;
    final isLatePhase = engine.isDoubleElixir ||
        engine.phase == MatchPhase.overtime ||
        engine.matchTime >= 120.0;
    final isRushStyle = style == AiPlaystyle.rush ||
        style == AiPlaystyle.bridgeSpam ||
        style == AiPlaystyle.swarm ||
        style == AiPlaystyle.hyperCycle ||
        style == AiPlaystyle.dualLane ||
        style == AiPlaystyle.baitTrap ||
        style == AiPlaystyle.rageBlitz ||
        (style == AiPlaystyle.lateOvertime && isLatePhase);
    final isTurtleStyle = style == AiPlaystyle.turtle ||
        style == AiPlaystyle.counterWait ||
        (style == AiPlaystyle.lateOvertime && !isLatePhase);

    final leftEnemies = _enemiesInLane(engine, 0, dangerZoneOnly: true);
    final rightEnemies = _enemiesInLane(engine, 2, dangerZoneOnly: true);
    final leftThreat = _scoreLaneThreat(engine, 0, leftEnemies);
    final rightThreat = _scoreLaneThreat(engine, 2, rightEnemies);
    var primaryLane = leftThreat >= rightThreat ? 0 : 2;
    // #2v2-4: Chia làn phòng thủ thông minh — nếu cả 2 làn cùng bị ép và đồng đội đã lo 1 bên thì chuyển sang làn kia
    if (engine.isTwoVsTwo && leftThreat > 0.7 && rightThreat > 0.7) {
      final hasAllyInLeft = engine.units.any((u) =>
              u.team == team &&
              !u.isDead &&
              ArenaConstants.laneOfX(u.x) == 0 &&
              (_isPlayerTeam ? u.y >= 12.2 : u.y <= 11.8)) ||
          (partnerRecentlyPlayed && _partnerLastLane == 0);
      final hasAllyInRight = engine.units.any((u) =>
              u.team == team &&
              !u.isDead &&
              ArenaConstants.laneOfX(u.x) == 2 &&
              (_isPlayerTeam ? u.y >= 12.2 : u.y <= 11.8)) ||
          (partnerRecentlyPlayed && _partnerLastLane == 2);
      if (primaryLane == 0 && hasAllyInLeft && !hasAllyInRight) {
        primaryLane = 2;
      } else if (primaryLane == 2 && hasAllyInRight && !hasAllyInLeft) {
        primaryLane = 0;
      }
    }
    final primaryEnemies = primaryLane == 0 ? leftEnemies : rightEnemies;
    final primaryThreat = max(leftThreat, rightThreat);

    final options = <_PlayOption>[];

    // 1. Hỗ trợ Rage đúng lúc lên cụm đồng minh đang ép sân địch (tránh chồng bình)
    for (var i = 0; i < 4; i++) {
      final card = deck.cardAt(i);
      if (card.spellKind != SpellKind.rage || card.elixir > currentElixir) {
        continue;
      }
      final allyCluster = _findBestCluster(engine, team, card.spellRadius);
      if (allyCluster == null) continue;
      final leadPos = _predictSpellPoint(allyCluster, card, engine,
          preferTowerOverlap: false);
      final pushedForward =
          _isPlayerTeam ? leadPos.$2 <= 12.6 : leadPos.$2 >= 11.4;
      if (pushedForward &&
          allyCluster.count >= 2 &&
          !_hasIncomingAlliedSpellNear(engine, leadPos.$1, leadPos.$2, 2.2)) {
        final rageBonus = style == AiPlaystyle.rageBlitz
            ? 34.0
            : (style == AiPlaystyle.rush ||
                    style == AiPlaystyle.beatdown ||
                    style == AiPlaystyle.airRaid)
                ? 18.0
                : 4.0;
        options.add(_PlayOption(
          handIndex: i,
          card: card,
          x: leadPos.$1,
          y: leadPos.$2,
          score: 100.0 + allyCluster.value * 6.5 + rageBonus,
        ));
      }
    }

    // 1b. Kỹ năng Pro Spell: King Activation, Tornado Synergy, Zap Reset Inferno, Log Charge Interrupt, Structure Value, Predictive Spell
    for (var i = 0; i < 4; i++) {
      final card = deck.cardAt(i);
      if (!card.isSpell || card.elixir > currentElixir) continue;
      if (card.spellKind == SpellKind.tornado) {
        final kingAct = ProTactics.findKingActivationTornado(
          engine,
          isPlayerTeam: _isPlayerTeam,
          skill: skill,
          style: style,
        );
        if (kingAct != null &&
            !_hasIncomingAlliedSpellNear(engine, kingAct.$1, kingAct.$2, 2.4)) {
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: kingAct.$1,
            y: kingAct.$2,
            score: kingAct.$3,
          ));
          continue;
        }
        final syn = ProTactics.findTornadoSynergy(
          engine,
          isPlayerTeam: _isPlayerTeam,
          skill: skill,
        );
        if (syn != null &&
            !_hasIncomingAlliedSpellNear(engine, syn.$1, syn.$2, 2.4)) {
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: syn.$1,
            y: syn.$2,
            score: syn.$3,
          ));
        }
      } else if (card.spellKind == SpellKind.zap) {
        final rst = ProTactics.findZapResetTarget(
          engine,
          isPlayerTeam: _isPlayerTeam,
          skill: skill,
        );
        if (rst != null &&
            !_hasIncomingAlliedSpellNear(engine, rst.$1, rst.$2, 2.0)) {
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: rst.$1,
            y: rst.$2,
            score: rst.$3,
          ));
        }
      } else if (card.spellKind == SpellKind.log) {
        final inter = ProTactics.findLogChargeInterrupt(
          engine,
          isPlayerTeam: _isPlayerTeam,
          skill: skill,
        );
        if (inter != null &&
            !_hasIncomingAlliedSpellNear(engine, inter.$1, inter.$2, 2.2)) {
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: inter.$1,
            y: inter.$2,
            score: inter.$3,
          ));
        }
      } else if (card.spellKind == SpellKind.fireball ||
          card.spellKind == SpellKind.poison) {
        final stVal = ProTactics.findStructureSpellValue(
          engine,
          card,
          isPlayerTeam: _isPlayerTeam,
          skill: skill,
        );
        if (stVal != null &&
            !_hasIncomingAlliedSpellNear(engine, stVal.$1, stVal.$2, 2.3)) {
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: stVal.$1,
            y: stVal.$2,
            score: stVal.$3,
          ));
          continue;
        }
      }
      final pred = ProTactics.findPredictiveSpell(
        engine,
        card,
        _tracker,
        isPlayerTeam: _isPlayerTeam,
        skill: skill,
        currentElixir: currentElixir,
      );
      if (pred != null &&
          !_hasIncomingAlliedSpellNear(engine, pred.$1, pred.$2, 2.6)) {
        options.add(_PlayOption(
          handIndex: i,
          card: card,
          x: pred.$1,
          y: pred.$2,
          score: pred.$3,
        ));
      }
    }

    // 2. Phòng thủ thông minh & khắc chế Elixir dương
    final hasTankThreat = primaryEnemies.any((u) => u.maxHp >= 840);
    final hasHeavyCommit = primaryEnemies.any((u) => u.maxHp >= 1400);
    final hasChargeThreat =
        primaryEnemies.any((u) => u.isCharged || u.unitCode == 'balloon');
    final hasSwarmThreat = _countSwarmMembers(primaryEnemies) >= 3;
    final hasAirThreat = primaryEnemies.any((u) => u.isFlying);
    final hasHighValueRanged =
        primaryEnemies.any((u) => u.isRanged && u.maxHp >= 320);
    final hasElectroGiantThreat =
        primaryEnemies.any((u) => u.unitCode == 'electro_giant');
    final threatCardIds = primaryEnemies.map((u) => u.cardId).toSet();

    if (primaryThreat > 0.70) {
      for (var i = 0; i < 4; i++) {
        final card = deck.cardAt(i);
        if (card.elixir > currentElixir) continue;

        if (card.isSpell) {
          if (card.spellKind == SpellKind.rage) continue;
          final cluster =
              _findBestCluster(engine, _enemyTeam, card.spellRadius);
          if (cluster == null) continue;
          final aimed = _predictSpellPoint(
            cluster,
            card,
            engine,
            preferTowerOverlap: card.spellKind == SpellKind.fireball ||
                card.spellKind == SpellKind.poison ||
                card.spellKind == SpellKind.arrows,
          );
          if (_hasIncomingAlliedSpellNear(engine, aimed.$1, aimed.$2, 2.0)) {
            continue;
          }

          if (card.spellKind == SpellKind.arrows &&
              (cluster.count >= 3 || (hasAirThreat && cluster.count >= 2))) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: aimed.$1,
              y: aimed.$2,
              score: 114.0 + cluster.count * 5.2,
            ));
          } else if (card.spellKind == SpellKind.log && cluster.count >= 2) {
            final logY = _isPlayerTeam
                ? (aimed.$2 + 2.0)
                    .clamp(ArenaConstants.riverBottom + 0.35, ArenaConstants.height - 1.5)
                : (aimed.$2 - 2.0)
                    .clamp(1.5, ArenaConstants.riverTop - 0.35);
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: aimed.$1,
              y: logY,
              score: 112.0 + cluster.count * 5.0,
            ));
          } else if (card.spellKind == SpellKind.tornado &&
              cluster.count >= 3) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: aimed.$1,
              y: aimed.$2,
              score: 106.0 + cluster.value * 5.0,
            ));
          } else if (card.spellKind == SpellKind.zap &&
              (cluster.count >= 4 || hasChargeThreat)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: aimed.$1,
              y: aimed.$2,
              score: 110.0 + (hasChargeThreat ? 22.0 : cluster.count * 3.8),
            ));
          } else if (card.spellKind == SpellKind.freeze &&
              (primaryThreat >= 3.8 || hasChargeThreat)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: aimed.$1,
              y: aimed.$2,
              score: 108.0 +
                  cluster.value * 5.8 +
                  (style == AiPlaystyle.frost || style == AiPlaystyle.airRaid
                      ? 20.0
                      : 0.0),
            ));
          } else if (card.spellKind == SpellKind.poison &&
              (cluster.count >= 3 || hasHighValueRanged)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: aimed.$1,
              y: aimed.$2,
              score: 108.0 +
                  cluster.value * 8.0 +
                  (style == AiPlaystyle.poisonSiege ||
                          style == AiPlaystyle.spellMaster
                      ? 18.0
                      : 0.0),
            ));
          } else if (card.spellKind == SpellKind.fireball &&
              (hasHighValueRanged || cluster.value >= 2.9)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: aimed.$1,
              y: aimed.$2,
              score: 111.0 +
                  cluster.value * 8.2 +
                  (style == AiPlaystyle.spellMaster ||
                          style == AiPlaystyle.spellCycle
                      ? 16.0
                      : 0.0),
            ));
          }
          continue;
        }

        final ownLowHp = _hasLowTowerHp(engine);
        var score = isTurtleStyle ? 76.0 : 60.0;
        if (character.signatureCards.contains(card.id)) score += 9.0;
        score += AiMemory.instance.scoreBonusFor(
          card.id,
          threatCardIds: threatCardIds,
          characterId: character.id,
          isDefense: true,
          isLatePhase: isLatePhase,
          isLowTowerHp: ownLowHp,
        );
        score += ProTactics.cardScoreDelta(
          engine: engine,
          card: card,
          tracker: _tracker,
          style: style,
          currentElixir: currentElixir,
          skill: skill,
          isPlayerTeam: _isPlayerTeam,
          isDefense: true,
          hasTankOnField: hasAnyAlliedTank,
          hasAlliedSiege: hasAlliedSiege,
          hasAlliedSurvivorPush: hasAlliedSurvivorPush,
          primaryThreat: primaryThreat,
          deckHasSwarm: deckHasSwarm,
          allyIntentCardId: allyIntentCardId,
        );
        score += ProTactics.twoVsTwoScoreDelta(
          engine: engine,
          card: card,
          team: team,
          isDefense: true,
          targetLane: primaryLane,
          primaryThreat: primaryThreat,
          skill: skill,
          partnerLastCardId: _partnerLastCardId,
          partnerLastLane: _partnerLastLane,
          partnerRecentlyPlayed: partnerRecentlyPlayed,
        );

        // Học từ lối chơi đối thủ: giữ & ưu tiên thẻ khắc chế bộ bài bạn hay dùng
        if (AiMemory.instance.enemyLovesSwarm &&
            (card.id == 'valkyrie' ||
                card.id == 'executioner' ||
                card.id == 'bomb_tower' ||
                card.id == 'fire_spirit' ||
                card.id == 'furnace')) {
          score += 12.0;
        }
        if (AiMemory.instance.enemyLovesAir &&
            card.hitsAir &&
            !card.isSpell) {
          score += 10.0;
        }
        if (AiMemory.instance.enemyLovesTank &&
            (card.id == 'inferno_tower' ||
                card.id == 'inferno_dragon' ||
                card.id == 'mini_pekka' ||
                card.id == 'pekka' ||
                card.id == 'hunter')) {
          score += 11.0;
        }

        // Né thả bầy đàn giấy thẳng vào vòng phản sét 2.28 ô của Electro Giant
        if (hasElectroGiantThreat) {
          if (card.isSwarm) {
            score -= 48.0;
          } else if (card.id == 'mini_pekka' ||
              card.id == 'pekka' ||
              card.id == 'inferno_tower' ||
              card.id == 'inferno_dragon' ||
              card.id == 'hunter' ||
              card.id == 'cannon' ||
              card.id == 'tesla') {
            score += 42.0;
          }
        }

        // Kỷ luật trao đổi Elixir: tránh dùng lính đắt 5–7E chống mối đe dọa rất nhỏ
        if (primaryThreat < 1.35 && card.elixir >= 5) {
          score -= 36.0;
        } else if (primaryThreat < 1.8 && card.elixir <= 3) {
          score += 18.0;
        }
        if ((style == AiPlaystyle.spellCycle ||
                style == AiPlaystyle.hyperCycle) &&
            card.elixir <= 3) {
          score += 20.0;
        }

        if (hasSwarmThreat) {
          if (card.id == 'valkyrie' || card.id == 'dark_prince') score += 58.0;
          if (card.id == 'bomber' || card.id == 'ice_wizard') score += 50.0;
          if (card.id == 'wizard' || card.id == 'baby_dragon') score += 44.0;
        }

        if (hasTankThreat && !hasSwarmThreat) {
          if (card.id == 'pekka' || card.id == 'mini_pekka') {
            score += 62.0 +
                (style == AiPlaystyle.pekkaFortress ? 18.0 : 0.0);
          }
          if (card.id == 'skeleton_army' || card.id == 'bats') score += 52.0;
          if (card.id == 'barbarians') score += 46.0;
          if (card.id == 'prince' || card.id == 'goblin_gang') score += 38.0;
          if (card.id == 'minions' || card.id == 'mega_minion') score += 32.0;
        }

        if (hasAirThreat) {
          if (card.hitsAir) {
            score += 52.0 + (style == AiPlaystyle.airRaid ? 14.0 : 0.0);
            if (card.id == 'musketeer' ||
                card.id == 'dart_goblin' ||
                card.id == 'mega_minion' ||
                card.id == 'wizard' ||
                card.id == 'ice_wizard' ||
                card.id == 'baby_dragon') {
              score += 20.0;
            }
          } else {
            score -= 48.0;
          }
        }

        if (card.isBuilding) {
          if (card.id == 'elixir_collector') {
            score = -25.0; // Không đặt máy bơm dầu ra đỡ đòn
          } else if (hasTankThreat &&
              (card.id == 'inferno_tower' ||
                  card.id == 'cannon' ||
                  card.id == 'tesla' ||
                  card.id == 'goblin_cage')) {
            score += 56.0;
          } else if (hasSwarmThreat &&
              (card.id == 'bomb_tower' ||
                  card.id == 'furnace' ||
                  card.id == 'tombstone')) {
            score += 50.0;
          } else if (card.id == 'mortar' || card.id == 'xbow') {
            score += 10.0;
          } else {
            score += 28.0;
          }
          final bldPt = _pickSmartBuildingPoint(
            engine,
            primaryLane,
            primaryEnemies,
            card,
          );
          if (bldPt != null) {
            final bSpot = AiMemory.spotCell(
              bldPt.$1,
              bldPt.$2,
              isPlayerTeam: _isPlayerTeam,
            );
            final bSpotBonus =
                (AiMemory.instance.spotBonus[AiMemory.spotKey(
                          roleGroup: 'building',
                          col: bSpot.$1,
                          row: bSpot.$2,
                        )] ??
                        0.0) *
                    0.55;
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: bldPt.$1,
              y: bldPt.$2,
              score: score + bSpotBonus + _rng.nextDouble() * jitter,
            ));
          }
          continue;
        }

        if (card.isBuildingHunter && card.id != 'ice_golem') {
          score -= isRushStyle ? 20.0 : 52.0;
        }

        // Trừng phạt làn ngược khi địch cạn Elixir hoặc dồn Tank nặng
        final enemyLowElixir = _estimatedEnemyElixir <= 3.0;
        final recentHeavy = _tracker.hasRecentHeavyCommit(engine.matchTime);
        final canPunishOpposite = (style == AiPlaystyle.counterWait ||
                style == AiPlaystyle.baitTrap ||
                style == AiPlaystyle.dualLane ||
                style == AiPlaystyle.hyperCycle ||
                style == AiPlaystyle.grandmaster ||
                enemyLowElixir ||
                hasHeavyCommit ||
                recentHeavy) &&
            currentElixir >= (recentHeavy ? 4.8 : 6.4) &&
            (card.id == 'hog_rider' ||
                card.id == 'ram_rider' ||
                card.id == 'battle_ram' ||
                card.id == 'balloon' ||
                card.id == 'bandit' ||
                card.id == 'royal_ghost' ||
                card.id == 'prince' ||
                card.id == 'dark_prince');
        if (canPunishOpposite) {
          final heavyLane = recentHeavy && _tracker.lastHeavyLane != null
              ? _tracker.lastHeavyLane!
              : primaryLane;
          final oppLane = heavyLane == 0 ? 2 : 0;
          final oppPt = _pickPushPoint(oppLane, card, engine: engine);
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: oppPt.$1,
            y: oppPt.$2,
            score: 89.0 +
                (recentHeavy ? 18.0 * skill : 0.0) +
                (style == AiPlaystyle.counterWait ||
                        style == AiPlaystyle.baitTrap
                    ? 14.0
                    : 0.0) +
                _rng.nextDouble() * jitter,
          ));
        }

        final defPoint = _pickSmartDefensePoint(
          engine,
          primaryLane,
          primaryEnemies,
          card,
          skill: skill,
        );
        final dSpot = AiMemory.spotCell(
          defPoint.$1,
          defPoint.$2,
          isPlayerTeam: _isPlayerTeam,
        );
        final dSpotBonus =
            (AiMemory.instance.spotBonus[AiMemory.spotKey(
                      roleGroup: _roleGroupFor(card),
                      col: dSpot.$1,
                      row: dSpot.$2,
                    )] ??
                    0.0) *
                0.55;
        options.add(_PlayOption(
          handIndex: i,
          card: card,
          x: defPoint.$1,
          y: defPoint.$2,
          score: score + dSpotBonus + _rng.nextDouble() * jitter,
        ));
      }
    }

    // 3. Combo Freeze / Poison / Fireball tấn công lên tháp đang bị ép (tránh chồng phép)
    final attackingTower = _findEnemyTowerUnderAlliedPressure(engine);
    if (attackingTower != null &&
        !_hasIncomingAlliedSpellNear(
            engine, attackingTower.$1, attackingTower.$2, 2.4)) {
      for (var i = 0; i < 4; i++) {
        final card = deck.cardAt(i);
        if (card.elixir > currentElixir) continue;
        if (card.spellKind == SpellKind.freeze ||
            card.spellKind == SpellKind.poison ||
            card.spellKind == SpellKind.fireball) {
          // Kỹ năng #39: chỉ thả Freeze khi quân đã sát tháp để tránh hết thời gian đóng băng sớm
          if (card.spellKind == SpellKind.freeze &&
              skill >= 0.55 &&
              !ProTactics.isGoodFreezeTiming(
                engine,
                attackingTower.$1,
                attackingTower.$2,
                isPlayerTeam: _isPlayerTeam,
              )) {
            continue;
          }
          var bonus = 0.0;
          if (style == AiPlaystyle.frost && card.spellKind == SpellKind.freeze) {
            bonus = 24.0;
          } else if (style == AiPlaystyle.poisonSiege &&
              card.spellKind == SpellKind.poison) {
            bonus = 26.0;
          } else if (style == AiPlaystyle.airRaid &&
              card.spellKind == SpellKind.freeze) {
            bonus = 20.0;
          }
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: attackingTower.$1,
            y: attackingTower.$2,
            score: 99.0 + bonus,
          ));
        }
      }
    }

    // 4. Ghép combo Tank trước + Tầm xa / Bay hộ tống phía sau
    final alliedTank = _findForwardAlliedTank(engine);
    if (alliedTank != null) {
      for (var i = 0; i < 4; i++) {
        final card = deck.cardAt(i);
        if (card.elixir > currentElixir || card.isSpell) continue;
        if (card.category == CardCategory.ranged ||
            card.category == CardCategory.flying) {
          final suppX = alliedTank.x.clamp(1.6, 16.4);
          final suppY = _isPlayerTeam
              ? (alliedTank.y + 2.1).clamp(13.5, 20.0)
              : (alliedTank.y - 2.1).clamp(4.0, 10.5);
          if (engine.isValidPlacement(team, card, suppX, suppY)) {
            var bonus = character.signatureCards.contains(card.id) ? 10.0 : 0.0;
            if (style == AiPlaystyle.royalSniper &&
                alliedTank.cardId == 'royal_giant' &&
                (card.id == 'musketeer' ||
                    card.id == 'dart_goblin' ||
                    card.id == 'wizard')) {
              bonus += 22.0;
            } else if (style == AiPlaystyle.pekkaFortress &&
                alliedTank.cardId == 'pekka' &&
                (card.id == 'wizard' || card.id == 'ice_wizard')) {
              bonus += 22.0;
            } else if (style == AiPlaystyle.airRaid && card.isFlying) {
              bonus += 20.0;
            }
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: suppX,
              y: suppY,
              score: 94.0 + bonus + _rng.nextDouble() * jitter,
            ));
          }
        }
      }
    }

    // 5. Ngưỡng mở công tùy biến theo 20 phong cách
    final pushElixirThreshold = style == AiPlaystyle.hyperCycle
        ? 3.8
        : isRushStyle
            ? 4.4
            : style == AiPlaystyle.beatdown ||
                    style == AiPlaystyle.pekkaFortress
                ? 7.8
                : style == AiPlaystyle.royalSniper
                    ? 7.2
                    : isTurtleStyle
                        ? (engine.isDoubleElixir ? 7.8 : 9.4)
                        : (engine.isDoubleElixir ? 4.6 : 5.8);

    final shouldPush = (primaryThreat <= (isRushStyle ? 2.8 : 1.0) &&
            currentElixir >= pushElixirThreshold) ||
        (currentElixir >= 9.6 && primaryThreat <= 4.0) ||
        (_tracker.hasRecentHeavyCommit(engine.matchTime) &&
            primaryThreat <= 3.5 &&
            currentElixir >= 4.8 &&
            skill >= 0.55);

    if (shouldPush) {
      final chosenLane = _chooseStrategicPushLane(engine, style);
      final hasRangedInHand = _handContainsRangedOrFlying(deck);

      for (var i = 0; i < 4; i++) {
        final card = deck.cardAt(i);
        if (card.elixir > currentElixir || card.isSpell) continue;

        final pushPoint = _nudgeOutOfDeathBombs(
          engine,
          _pickPushPoint(chosenLane, card, engine: engine),
        );
        final pushSpot = AiMemory.spotCell(
          pushPoint.$1,
          pushPoint.$2,
          isPlayerTeam: _isPlayerTeam,
        );
        final ownLowHpOff = _hasLowTowerHp(engine);
        var score = 50.0 + _rng.nextDouble() * jitter;
        if (character.signatureCards.contains(card.id)) score += 16.0;
        score += AiMemory.instance.scoreBonusFor(
              card.id,
              characterId: character.id,
              isDefense: false,
              isLatePhase: isLatePhase,
              isLowTowerHp: ownLowHpOff,
              roleGroup: _roleGroupFor(card),
              spotCol: pushSpot.$1,
              spotRow: pushSpot.$2,
            ) *
            0.7;
        score += ProTactics.cardScoreDelta(
          engine: engine,
          card: card,
          tracker: _tracker,
          style: style,
          currentElixir: currentElixir,
          skill: skill,
          isPlayerTeam: _isPlayerTeam,
          isDefense: false,
          hasTankOnField: hasAnyAlliedTank,
          hasAlliedSiege: hasAlliedSiege,
          hasAlliedSurvivorPush: hasAlliedSurvivorPush,
          primaryThreat: primaryThreat,
          deckHasSwarm: deckHasSwarm,
          allyIntentCardId: allyIntentCardId,
        );
        score += ProTactics.twoVsTwoScoreDelta(
          engine: engine,
          card: card,
          team: team,
          isDefense: false,
          targetLane: chosenLane,
          primaryThreat: primaryThreat,
          skill: skill,
          partnerLastCardId: _partnerLastCardId,
          partnerLastLane: _partnerLastLane,
          partnerRecentlyPlayed: partnerRecentlyPlayed,
        );
        // Kỹ năng #20: Đặt sẵn Tesla khi dẫn trước hoặc rảnh ở cuối trận
        if (card.id == 'tesla' &&
            primaryThreat < 0.4 &&
            currentElixir >= 8.2 &&
            (isLatePhase || ProTactics.crownLead(engine, isPlayerTeam: _isPlayerTeam) > 0)) {
          score += 20.0 * skill;
        }
        // Kỹ năng #30: Ice Golem / Knight dẫn đầu bọc Hog / Battle Ram / Balloon
        if ((card.id == 'ice_golem' || card.id == 'knight') &&
            List.generate(4, (k) => deck.cardAt(k)).any((c) =>
                c.id == 'hog_rider' ||
                c.id == 'battle_ram' ||
                c.id == 'balloon') &&
            currentElixir >= 7.0) {
          score += 18.0 * skill;
        }
        // Kỹ năng #12: Out-cycle bằng bài rẻ 1–2E khi chưa có khắc chế/phép cần
        if (card.elixir <= 2 &&
            (_tracker.enemyHasHeavy || _tracker.enemyHasSwarm) &&
            currentElixir >= 6.0) {
          score += 12.0 * skill;
        }
        // Không đặt X-Bow nếu không đủ dầu bảo kê
        if (card.id == 'xbow' && currentElixir < 7.0) {
          score -= 34.0;
        }
        // Không đặt Elixir Collector nếu đang bị ép hoặc cuối trận
        if (card.id == 'elixir_collector' &&
            (engine.remainingSeconds < 45.0 || primaryThreat > 0.4)) {
          score -= 40.0;
        }

        if ((style == AiPlaystyle.beatdown ||
                (style == AiPlaystyle.lateOvertime && isLatePhase)) &&
            (card.category == CardCategory.tank || card.id == 'pekka')) {
          score += hasRangedInHand ? 40.0 : 28.0;
        } else if (style == AiPlaystyle.royalSniper &&
            card.id == 'royal_giant') {
          score += 46.0;
        } else if (style == AiPlaystyle.pekkaFortress && card.id == 'pekka') {
          score += 40.0;
        } else if (style == AiPlaystyle.airRaid && card.isFlying) {
          score += card.id == 'balloon' ? 44.0 : 30.0;
        } else if (style == AiPlaystyle.baitTrap && card.isSwarm) {
          score += 38.0;
        } else if (style == AiPlaystyle.hyperCycle && card.elixir <= 3) {
          score += 32.0;
        } else if (style == AiPlaystyle.rageBlitz &&
            (card.id == 'prince' ||
                card.id == 'dark_prince' ||
                card.id == 'battle_ram' ||
                card.id == 'balloon')) {
          score += 40.0;
        } else if (style == AiPlaystyle.rush ||
            style == AiPlaystyle.bridgeSpam ||
            style == AiPlaystyle.dualLane) {
          if (card.id == 'hog_rider' ||
              card.id == 'battle_ram' ||
              card.id == 'prince' ||
              card.id == 'dark_prince' ||
              card.id == 'balloon') {
            score += 36.0;
          }
        } else if (style == AiPlaystyle.swarm && card.isSwarm) {
          score += 34.0;
        } else if (card.category == CardCategory.tank || card.id == 'balloon') {
          score += hasRangedInHand ? 26.0 : 14.0;
        }

        options.add(_PlayOption(
          handIndex: i,
          card: card,
          x: pushPoint.$1,
          y: pushPoint.$2,
          score: score,
        ));
      }
    }

    // 6. Rỉa máu tháp bằng phép (Control, SpellMaster, SpellCycle, PoisonSiege)
    final spellChipThreshold = style == AiPlaystyle.spellCycle ? 6.5 : 8.2;
    if ((style == AiPlaystyle.control ||
            style == AiPlaystyle.spellMaster ||
            style == AiPlaystyle.spellCycle ||
            style == AiPlaystyle.poisonSiege ||
            style == AiPlaystyle.grandmaster) &&
        currentElixir >= spellChipThreshold &&
        primaryThreat <= 0.85) {
      final targetTower = _lowestEnemyTower(engine);
      if (targetTower != null &&
          !_hasIncomingAlliedSpellNear(
              engine, targetTower.$1, targetTower.$2, 2.5)) {
        for (var i = 0; i < 4; i++) {
          final card = deck.cardAt(i);
          if (card.isSpell &&
              card.spellKind != SpellKind.log &&
              card.damage > 0 &&
              card.elixir <= currentElixir) {
            final pref = (style == AiPlaystyle.poisonSiege &&
                    card.spellKind == SpellKind.poison)
                ? 22.0
                : (style == AiPlaystyle.spellCycle ? 18.0 : 0.0);
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: targetTower.$1,
              y: targetTower.$2,
              score: 82.0 + pref + _rng.nextDouble() * jitter,
            ));
          }
        }
      }
    }

    if (options.isEmpty) return false;
    options.sort((a, b) => b.score.compareTo(a.score));

    var chosen = options.first;
    // Thử nghiệm có kiểm soát (~5%) khi 2 phương án tốt nhất sát điểm nhau để tiếp tục học nước mới
    if (options.length >= 2) {
      final gap = options[0].score - options[1].score;
      if (aggressiveness < 0.9 && gap <= 6.0 && _rng.nextDouble() < 0.22) {
        chosen = options[1];
      } else if (gap <= 4.0 && _rng.nextDouble() < 0.05) {
        chosen = options[1];
      }
    }

    if (!chosen.card.isSpell) {
      _lastPushLane = ArenaConstants.laneOfX(chosen.x);
    }
    return playCard(chosen.handIndex, chosen.x, chosen.y);
  }

  _PlayOption? _findSpellFinisher(
    GameEngine engine,
    DeckManager deck,
    double currentElixir,
  ) {
    final enemyTowers = engine.towers
        .where((t) => t.team == _enemyTeam && !t.isDestroyed)
        .toList();
    if (enemyTowers.isEmpty) return null;

    for (var i = 0; i < 4; i++) {
      final card = deck.cardAt(i);
      if (!card.isSpell || card.damage <= 0 || card.elixir > currentElixir) {
        continue;
      }
      if (card.spellKind == SpellKind.log) {
        final logLethal = ProTactics.logLethalTarget(
          engine,
          card,
          isPlayerTeam: _isPlayerTeam,
        );
        if (logLethal != null &&
            !_hasIncomingAlliedSpellNear(
                engine, logLethal.$1, logLethal.$2, 2.2)) {
          return _PlayOption(
            handIndex: i,
            card: card,
            x: logLethal.$1,
            y: logLethal.$2,
            score: 999.0,
          );
        }
        continue;
      }
      for (final tower in enemyTowers) {
        if (tower.hp <= card.crownTowerSpellDamage &&
            !_hasIncomingAlliedSpellNear(engine, tower.x, tower.y, 2.2)) {
          return _PlayOption(
            handIndex: i,
            card: card,
            x: tower.x,
            y: tower.y,
            score: 999.0,
          );
        }
      }
    }
    return null;
  }

  bool _hasIncomingAlliedSpellNear(
    GameEngine engine,
    double x,
    double y,
    double distLimit,
  ) {
    for (final p in engine.projectiles) {
      if (p.isDone || !p.isSpell || p.team != team) continue;
      final dx = p.targetX - x;
      final dy = p.targetY - y;
      if (dx * dx + dy * dy <= distLimit * distLimit) return true;
    }
    return false;
  }

  (double, double) _predictSpellPoint(
    _ClusterResult cluster,
    CardModel card,
    GameEngine engine, {
    required bool preferTowerOverlap,
  }) {
    final leadScale = difficulty == AiDifficulty.superHard
        ? 0.65
        : difficulty == AiDifficulty.hard
            ? 0.50
            : 0.35;
    final leadTime = card.effectiveSpellTravelTime * leadScale;
    var tx = (cluster.x + cluster.vx * leadTime)
        .clamp(1.2, ArenaConstants.width - 1.2);
    var ty = (cluster.y + cluster.vy * leadTime)
        .clamp(1.2, ArenaConstants.height - 1.2);

    if (preferTowerOverlap) {
      for (final t in engine.towers) {
        if (t.team != _enemyTeam || t.isDestroyed) continue;
        final dx = t.x - tx;
        final dy = t.y - ty;
        final d = sqrt(dx * dx + dy * dy);
        if (d > 0.2 && d <= card.spellRadius + t.radius * 0.9) {
          tx = (tx + dx * 0.32).clamp(1.2, ArenaConstants.width - 1.2);
          ty = (ty + dy * 0.32).clamp(1.2, ArenaConstants.height - 1.2);
          break;
        }
      }
    }
    return (tx, ty);
  }

  (double, double)? _findEnemyTowerUnderAlliedPressure(GameEngine engine) {
    for (final t in engine.towers) {
      if (t.team != _enemyTeam || t.isDestroyed) continue;
      for (final u in engine.units) {
        if (u.team == team && !u.isDead && u.distanceTo(t.x, t.y) <= 4.2) {
          return (t.x, t.y);
        }
      }
    }
    return null;
  }

  (double, double)? _lowestEnemyTower(GameEngine engine) {
    double bestHp = double.infinity;
    (double, double)? bestPos;
    for (final t in engine.towers) {
      if (t.team != _enemyTeam || t.isDestroyed) continue;
      if (t.hp < bestHp) {
        bestHp = t.hp;
        bestPos = (t.x, t.y);
      }
    }
    return bestPos;
  }

  List<UnitModel> _enemiesInLane(
    GameEngine engine,
    int lane, {
    required bool dangerZoneOnly,
  }) {
    final result = <UnitModel>[];
    for (final unit in engine.units) {
      if (unit.team != _enemyTeam || unit.isDead) continue;
      if (ArenaConstants.laneOfX(unit.x) != lane) continue;
      if (dangerZoneOnly) {
        if (_isPlayerTeam ? unit.y < 8.5 : unit.y > 15.5) continue;
      }
      result.add(unit);
    }
    return result;
  }

  double _scoreLaneThreat(
    GameEngine engine,
    int lane,
    List<UnitModel> enemies,
  ) {
    var score = _scoreEnemyGroup(enemies);
    if (score <= 0.0) return 0.0;
    final towerId = _isPlayerTeam
        ? (lane == 0 ? 'p_left' : 'p_right')
        : (lane == 0 ? 'ai_left' : 'ai_right');
    final myTower = engine.findTowerById(towerId);

    // Tính máu thực tế còn lại & xem trụ có tự bắn chết sạch (hoặc chỉ mất chip 5-10% khi trụ khỏe) hay không
    final defenseEval = _estimateTowerDefenseOutcome(engine, lane, enemies);
    if (defenseEval.towerHandlesCleanly) {
      return min(score, 0.35);
    }
    if (defenseEval.criticalDanger) {
      score = max(score * 1.35, 3.8);
    }

    if (myTower != null && !myTower.isDestroyed && myTower.hpRatio < 0.45) {
      score *= 1.32;
    }
    // Kỹ năng #44: Bảo vệ tháp yếu nhất trong Overtime / cuối trận
    if (engine.phase == MatchPhase.overtime &&
        myTower != null &&
        !myTower.isDestroyed) {
      final otherId = _isPlayerTeam
          ? (lane == 0 ? 'p_right' : 'p_left')
          : (lane == 0 ? 'ai_right' : 'ai_left');
      final other = engine.findTowerById(otherId);
      if (other != null && !other.isDestroyed && myTower.hp < other.hp) {
        score *= 1.24;
      }
    }
    return score;
  }

  _TowerDefenseEval _estimateTowerDefenseOutcome(
    GameEngine engine,
    int lane,
    List<UnitModel> enemies,
  ) {
    final towerId = _isPlayerTeam
        ? (lane == 0 ? 'p_left' : 'p_right')
        : (lane == 0 ? 'ai_left' : 'ai_right');
    final kingId = _isPlayerTeam ? 'p_king' : 'ai_king';
    final myTower = engine.findTowerById(towerId);
    final kingTower = engine.findTowerById(kingId);

    if (myTower == null || myTower.isDestroyed) {
      return const _TowerDefenseEval(
        expectedTowerDamage: 999.0,
        towerHandlesCleanly: false,
        criticalDanger: true,
      );
    }
    // Khi trụ còn dưới 20% máu: tuyệt đối không để trụ tự xử lý bất kỳ mối nguy nào
    if (myTower.hpRatio < 0.20 && enemies.isNotEmpty) {
      return const _TowerDefenseEval(
        expectedTowerDamage: 999.0,
        towerHandlesCleanly: false,
        criticalDanger: true,
      );
    }

    final towerDisabled = myTower.isFrozen || myTower.stunTimer > 0.0;
    final shotInterval =
        myTower.attackInterval / max(0.3, myTower.effectiveAttackSpeedMultiplier);
    final towerDps = towerDisabled ? 0.0 : myTower.damage / max(0.2, shotInterval);
    final kingActive = kingTower != null &&
        !kingTower.isDestroyed &&
        kingTower.isActive &&
        !kingTower.isFrozen &&
        kingTower.stunTimer <= 0.0;
    final kingDps = kingActive
        ? kingTower.damage /
            max(
              0.2,
              kingTower.attackInterval /
                  max(0.3, kingTower.effectiveAttackSpeedMultiplier),
            )
        : 0.0;

    final ordered = List<UnitModel>.from(enemies);
    ordered.sort((a, b) => a
        .distanceTo(myTower.x, myTower.y)
        .compareTo(b.distanceTo(myTower.x, myTower.y)));

    var totalExpectedDmg = 0.0;
    var cumulativeTime = 0.0;
    var hasLiveTank = false;
    var hasDangerousUnit = false;

    for (final u in ordered) {
      final effHp = max(0.0, u.hp + u.shieldHp);
      if (effHp <= 0.0) continue;
      final dist = u.distanceTo(myTower.x, myTower.y);
      final distToRange = max(0.0, dist - (myTower.range + u.radius));
      final hitReach = u.isRanged
          ? myTower.radius + u.radius + u.range
          : GameEngine.towerAttackReachFor(u, myTower.radius);
      final distToHit = max(0.0, dist - hitReach);
      final spd = (u.isFrozen || u.isStunned)
          ? 0.0
          : max(0.2, u.effectiveMoveSpeed);
      final timeToEnter = spd > 0.25 ? distToRange / spd : 0.0;
      final timeToHit = spd > 0.25 ? distToHit / spd : 0.0;
      final kingHelps = kingActive &&
          u.distanceTo(kingTower.x, kingTower.y) <= kingTower.range + u.radius + 1.0;
      final combinedDps = towerDps + (kingHelps ? kingDps : 0.0);

      final startShoot = max(cumulativeTime, timeToEnter);
      final double ttk;
      if (combinedDps <= 0.1) {
        ttk = 12.0;
      } else if (kingHelps) {
        ttk = effHp / combinedDps;
      } else {
        final shotsNeeded = (effHp / max(1.0, myTower.damage)).ceil();
        ttk = shotsNeeded * shotInterval;
      }
      final dieTime = startShoot + ttk;
      cumulativeTime = dieTime;

      final isHighThreat = u.unitCode == 'balloon' ||
          u.unitCode == 'sparky' ||
          u.unitCode == 'pekka' ||
          u.unitCode == 'mega_knight' ||
          u.unitCode == 'hog_rider' ||
          u.unitCode == 'royal_giant' ||
          u.unitCode == 'golem' ||
          u.unitCode == 'giant';

      if (dieTime > timeToHit + 0.05) {
        final attackWindow = dieTime - timeToHit;
        final hits =
            max(1, (attackWindow / max(0.25, u.attackInterval)).ceil());
        final singleDmg =
            u.damage * (u.isCharged ? u.chargeMultiplier : 1.0);
        final deathBoom = (u.deathDamage >= 120 &&
                distToHit <= u.deathSplashRadius + 1.2)
            ? u.deathDamage
            : 0.0;
        totalExpectedDmg += hits * singleDmg + deathBoom;
        if (isHighThreat && effHp >= myTower.damage * 2.1) {
          hasDangerousUnit = true;
        }
      } else if (hasLiveTank && u.damage >= 35 && distToRange <= 5.5) {
        // Có tank sống đỡ đòn trước mặt -> tính thêm sát thương hỗ trợ phía sau
        totalExpectedDmg += u.damage * 1.6;
        hasDangerousUnit = true;
      }

      if (effHp >= 550.0 && distToRange <= 4.5) {
        hasLiveTank = true;
      }
    }

    // Ngưỡng chịu chip damage 5–10% máu trụ khi trụ khỏe (không áp dụng khi thấp máu / Overtime)
    final double maxChipRatio;
    if (engine.phase == MatchPhase.overtime ||
        myTower.hp < 350.0 ||
        myTower.hpRatio < 0.45) {
      maxChipRatio = 0.0;
    } else if (engine.isAiVsAi || difficulty == AiDifficulty.superHard) {
      maxChipRatio = 0.09;
    } else if (difficulty == AiDifficulty.hard) {
      maxChipRatio = 0.065;
    } else {
      maxChipRatio = 0.03;
    }
    final chipBudget = myTower.maxHp * maxChipRatio;
    final criticalDanger = totalExpectedDmg >= myTower.hp * 0.58 ||
        (myTower.hp < 350.0 && totalExpectedDmg > 0.0) ||
        (engine.phase == MatchPhase.overtime &&
            totalExpectedDmg >= myTower.maxHp * 0.04);
    final towerHandlesCleanly = !criticalDanger &&
        !hasDangerousUnit &&
        totalExpectedDmg <= chipBudget;

    return _TowerDefenseEval(
      expectedTowerDamage: totalExpectedDmg,
      towerHandlesCleanly: towerHandlesCleanly,
      criticalDanger: criticalDanger,
    );
  }

  double _scoreEnemyGroup(List<UnitModel> enemies) {
    var score = 0.0;
    for (final u in enemies) {
      final effHp = max(0.0, u.hp + u.shieldHp);
      if (effHp <= 0.0) continue;
      final hpRatio = (effHp / max(1.0, u.maxHp)).clamp(0.0, 1.0);
      final crossed = _isPlayerTeam
          ? u.y > ArenaConstants.riverCenterY
          : u.y < ArenaConstants.riverCenterY;
      final urgency = crossed ? 1.9 : 1.0;
      final baseWeight = effHp >= 1400
          ? 3.1
          : effHp >= 700
              ? 2.1
              : u.isFlying
                  ? 1.7
                  : u.isSwarmMember
                      ? 0.52
                      : 1.15;
      // Ưu tiên lính còn nhiều máu; lính sắp chết chỉ tính tối thiểu ~22%
      final hpScale = 0.22 + 0.78 * hpRatio;
      score += baseWeight * hpScale * urgency;
    }
    return score;
  }

  String _roleGroupFor(CardModel card) {
    if (card.isSpell) return 'spell';
    if (card.isBuilding) return 'building';
    if (card.category == CardCategory.tank) return 'tank';
    if (card.isSwarm) return 'swarm';
    return 'ranged';
  }

  bool _hasLowTowerHp(GameEngine engine) {
    final leftId = _isPlayerTeam ? 'p_left' : 'ai_left';
    final rightId = _isPlayerTeam ? 'p_right' : 'ai_right';
    final left = engine.findTowerById(leftId);
    final right = engine.findTowerById(rightId);
    return (left != null && !left.isDestroyed && left.hpRatio < 0.45) ||
        (right != null && !right.isDestroyed && right.hpRatio < 0.45);
  }

  int _countSwarmMembers(List<UnitModel> enemies) {
    var count = 0;
    for (final u in enemies) {
      if (u.isSwarmMember) count++;
    }
    return count;
  }

  UnitModel? _findForwardAlliedTank(GameEngine engine) {
    UnitModel? best;
    for (final u in engine.units) {
      if (u.team != team || u.isDead) continue;
      if (!(u.category == CardCategory.tank || u.isHeavyFrontline)) continue;
      if (_isPlayerTeam) {
        if (u.y >= 8.5 && u.y <= 18.0) {
          if (best == null || u.y < best.y) best = u;
        }
      } else {
        if (u.y >= 6.0 && u.y <= 15.5) {
          if (best == null || u.y > best.y) best = u;
        }
      }
    }
    return best;
  }

  bool _handContainsRangedOrFlying(DeckManager deck) {
    for (var i = 0; i < 4; i++) {
      final c = deck.cardAt(i);
      if (c.category == CardCategory.ranged ||
          c.category == CardCategory.flying) {
        return true;
      }
    }
    return false;
  }

  int _chooseStrategicPushLane(GameEngine engine, AiPlaystyle style) {
    // Khi đối thủ vừa thả bài nặng (vd. P.E.K.K.A / Golem cuối nhà) -> đánh úp đúng làn ngược lại!
    if (_tracker.hasRecentHeavyCommit(engine.matchTime) &&
        _tracker.lastHeavyLane != null &&
        ProTactics.skillLevelFor(difficulty) >= 0.55) {
      return _tracker.lastHeavyLane == 0 ? 2 : 0;
    }
    // Học làn đối thủ hay đẩy → ưu tiên đánh úp làn ngược lại (tránh đâm thẳng vào vùng thủ quen)
    final favLane = AiMemory.instance.enemyFavoriteLane;
    if (favLane != -1 && _rng.nextDouble() < 0.42) {
      return favLane == 0 ? 2 : 0;
    }
    // Chia 2 làn / bẫy phép luân phiên đổi làn ngược lần thả trước
    if (style == AiPlaystyle.dualLane || style == AiPlaystyle.baitTrap) {
      return _lastPushLane == 0 ? 2 : 0;
    }
    if (style == AiPlaystyle.swarm || style == AiPlaystyle.bridgeSpam) {
      if (_rng.nextDouble() < 0.52) return _rng.nextBool() ? 0 : 2;
    } else if (_rng.nextDouble() < 0.22) {
      return _rng.nextBool() ? 0 : 2;
    }
    final eLeft = engine.findTowerById(_isPlayerTeam ? 'ai_left' : 'p_left');
    final eRight = engine.findTowerById(_isPlayerTeam ? 'ai_right' : 'p_right');
    if (eLeft != null && eRight != null) {
      if (!eLeft.isDestroyed && !eRight.isDestroyed) {
        return eLeft.hp <= eRight.hp ? 0 : 2;
      }
      if (eLeft.isDestroyed && !eRight.isDestroyed) return 2;
      if (eRight.isDestroyed && !eLeft.isDestroyed) return 0;
    }
    return _rng.nextBool() ? 0 : 2;
  }

  (double, double) _pickSmartDefensePoint(
    GameEngine engine,
    int lane,
    List<UnitModel> laneEnemies,
    CardModel card, {
    double skill = 0.72,
  }) {
    final baseLaneX =
        lane == 0 ? ArenaConstants.leftLaneX : ArenaConstants.rightLaneX;
    if (laneEnemies.isEmpty) return (baseLaneX, _myY(7.6));

    // Kỹ năng Pro: Kite, Chặn Bandit sát, Surround, Xoay lưng splash, Hunter áp sát, Anti-Spell Spacing
    final proPt = ProTactics.pickProDefensePoint(
      engine,
      laneEnemies,
      card,
      isPlayerTeam: _isPlayerTeam,
      skill: skill,
    );
    if (proPt != null) {
      return _nudgeOutOfDeathBombs(engine, proPt);
    }

    // Khi cả Tank lẫn lính hỗ trợ đã qua sông → thả lính cận chiến cắt thẳng vào tuyến sau
    UnitModel? backlineSupport;
    if (card.category == CardCategory.melee && !card.isBuildingHunter) {
      for (final e in laneEnemies) {
        final crossed = _isPlayerTeam
            ? e.y > ArenaConstants.riverBottom + 0.3
            : e.y < ArenaConstants.riverTop - 0.3;
        if (crossed && e.isRanged) {
          backlineSupport = e;
          break;
        }
      }
    }
    if (backlineSupport != null) {
      final bx = backlineSupport.x.clamp(1.5, 16.5);
      final by = _isPlayerTeam
          ? backlineSupport.y.clamp(13.4, 18.6)
          : backlineSupport.y.clamp(5.4, 10.6);
      return (bx, by);
    }

    final sorted = List<UnitModel>.from(laneEnemies)
      ..sort((a, b) => _isPlayerTeam ? b.y.compareTo(a.y) : a.y.compareTo(b.y));
    final front = sorted.first;
    final offsetMag = card.category == CardCategory.ranged ? 2.5 : 0.7;
    final offset = _isPlayerTeam ? offsetMag : -offsetMag;
    final x = (front.x + (_rng.nextDouble() - 0.5) * 0.6).clamp(1.5, 16.5);
    final y = _isPlayerTeam
        ? (front.y + offset).clamp(13.4, 18.8)
        : (front.y + offset).clamp(5.2, 10.6);
    return _nudgeOutOfDeathBombs(engine, (x, y));
  }

  /// Đặt tháp phòng thủ chuẩn xác theo tầm bắn `range`, vùng mù `minRange`
  /// và học vị trí từ `AiMemory.instance.buildingOffsetBias`
  (double, double)? _pickSmartBuildingPoint(
    GameEngine engine,
    int lane,
    List<UnitModel> laneEnemies,
    CardModel card,
  ) {
    if (laneEnemies.isEmpty) return null;
    final sorted = List<UnitModel>.from(laneEnemies)
      ..sort((a, b) => _isPlayerTeam ? b.y.compareTo(a.y) : a.y.compareTo(b.y));
    final front = sorted.first;
    final isSpawner = card.id == 'furnace' ||
        card.id == 'goblin_hut' ||
        card.id == 'barbarian_hut' ||
        card.id == 'tombstone';

    if (isSpawner) {
      final sx = lane == 0 ? 6.8 : 11.2;
      final sy = _myY(6.4);
      return _nudgeOutOfDeathBombs(engine, (sx, sy));
    }

    // Kéo lệch tâm kill-zone để cả 2 tháp Queen đều hỗ trợ bắn được
    final killX = lane == 0 ? 6.0 : 12.0;
    final isMortar = card.id == 'mortar';
    final bias = AiMemory.instance.buildingOffsetBias;

    double targetY = _isPlayerTeam
        ? (15.1 - bias).clamp(13.2, 17.6)
        : (8.9 + bias).clamp(6.4, 10.8);
    if (front.isBuildingHunter) {
      // Kéo Hog/Giant/Balloon ngay trước cầu để dụ thẳng vào giữa sân
      targetY = _isPlayerTeam
          ? (14.4 - bias * 0.6).clamp(13.2, 16.5)
          : (9.6 + bias * 0.6).clamp(7.5, 10.8);
    }

    double px = killX + (_rng.nextDouble() - 0.5) * 0.4;
    double py = targetY;

    final dx = front.x - px;
    final dy = front.y - py;
    final dist = sqrt(dx * dx + dy * dy);
    final effectiveRange = card.range > 0.0 ? card.range : 4.0;

    if (isMortar) {
      // Tránh vùng mù Mortar (minRange = 3.0)
      if (dist < 3.6) return null;
    } else if (card.damage > 0.0 && dist > effectiveRange * 0.88) {
      // Dịch tháp lại gần mục tiêu sao cho chắc chắn bắn trúng ngay (không đặt hụt tầm!)
      final pullRatio = (dist - effectiveRange * 0.78) / dist;
      px = (px + dx * pullRatio).clamp(1.6, 16.4);
      py = _isPlayerTeam
          ? (py + dy * pullRatio).clamp(ArenaConstants.riverBottom + 0.45, 19.2)
          : (py + dy * pullRatio).clamp(4.8, ArenaConstants.riverTop - 0.45);
    }

    final antiSpellPt = ProTactics.applyBuildingAntiSpell(
      (px, py),
      engine,
      isPlayerTeam: _isPlayerTeam,
      hasAirThreat: laneEnemies.any((u) => u.isFlying),
    );
    return _nudgeOutOfDeathBombs(engine, antiSpellPt);
  }

  /// Tránh thả lính / công trình vào vùng bom rơi 1.5s sắp nổ
  (double, double) _nudgeOutOfDeathBombs(GameEngine engine, (double, double) pt) {
    var x = pt.$1;
    var y = pt.$2;
    for (final z in engine.activeZones) {
      if (z.kind != ZoneKind.deathBomb) continue;
      final dx = x - z.x;
      final dy = y - z.y;
      final d = sqrt(dx * dx + dy * dy);
      final safeDist = z.radius + 0.75;
      if (d < safeDist) {
        final nx = d > 0.01 ? dx / d : (x < ArenaConstants.width / 2 ? 1.0 : -1.0);
        final ny = d > 0.01 ? dy / d : (_isPlayerTeam ? 1.0 : -1.0);
        x = (z.x + nx * safeDist).clamp(1.2, ArenaConstants.width - 1.2);
        y = _isPlayerTeam
            ? (z.y + ny * safeDist).clamp(ArenaConstants.riverBottom + 0.35, 21.5)
            : (z.y + ny * safeDist).clamp(2.5, ArenaConstants.riverTop - 0.35);
      }
    }
    return (x, y);
  }

  (double, double) _pickPushPoint(
    int lane,
    CardModel card, {
    GameEngine? engine,
  }) {
    if (engine != null) {
      final proPush = ProTactics.pickProPushPoint(
        engine,
        lane,
        card,
        _tracker,
        isPlayerTeam: _isPlayerTeam,
        skill: ProTactics.skillLevelFor(difficulty),
        isDoubleElixir: engine.isDoubleElixir,
      );
      if (proPush != null) return proPush;
    }
    final baseLaneX =
        lane == 0 ? ArenaConstants.leftLaneX : ArenaConstants.rightLaneX;
    final x = (baseLaneX + (_rng.nextDouble() - 0.5) * 1.2).clamp(1.5, 16.5);

    double aiY;
    if (card.id == 'xbow') {
      aiY = 10.8;
    } else if (card.id == 'mortar') {
      aiY = 10.5;
    } else if (card.id == 'elixir_collector') {
      // Đặt lệch sau / cạnh King Tower tránh dính phép gộp trụ Queen (4.25)
      return (lane == 0 ? 5.6 : 12.4, _myY(2.6));
    } else if (card.id == 'furnace' ||
        card.id == 'goblin_hut' ||
        card.id == 'barbarian_hut' ||
        card.id == 'tombstone') {
      return (lane == 0 ? 6.8 : 11.2, _myY(6.4));
    } else if (card.isBuilding) {
      aiY = 8.4;
    } else if (card.id == 'hog_rider' ||
        card.id == 'battle_ram' ||
        card.id == 'balloon' ||
        card.id == 'royal_giant' ||
        card.id == 'prince' ||
        card.id == 'dark_prince') {
      aiY = 10.3;
    } else if (card.id == 'giant' ||
        card.id == 'mini_golem' ||
        card.id == 'pekka') {
      aiY = 6.0;
    } else if (card.category == CardCategory.ranged) {
      aiY = 7.3;
    } else {
      aiY = 9.4;
    }
    return (x, _myY(aiY));
  }

  _ClusterResult? _findBestCluster(
    GameEngine engine,
    Team targetTeam,
    double radius,
  ) {
    _ClusterResult? best;
    for (final anchor in engine.units) {
      if (anchor.team != targetTeam || anchor.isDead || anchor.isDashing) {
        continue;
      }

      var sx = 0.0;
      var sy = 0.0;
      var svx = 0.0;
      var svy = 0.0;
      var count = 0;
      var value = 0.0;
      for (final other in engine.units) {
        if (other.team != targetTeam || other.isDead || other.isDashing) {
          continue;
        }
        if (anchor.distanceTo(other.x, other.y) <= radius) {
          sx += other.x;
          sy += other.y;
          final spd = other.isDeploying || other.isFrozen || other.isStunned
              ? 0.0
              : other.effectiveMoveSpeed;
          svx += cos(other.facingAngle) * spd;
          svy += sin(other.facingAngle) * spd;
          count++;
          value += targetTeam == team
              ? (other.maxHp >= 700 ? 2.0 : 1.0)
              : (other.maxHp >= 400
                  ? 2.0
                  : other.isSwarmMember
                      ? 0.55
                      : 1.05);
        }
      }
      final isBetter = best == null ||
          (targetTeam == team
              ? value > best.value
              : (count > best.count ||
                  (count == best.count && value > best.value)));
      if (isBetter) {
        best = _ClusterResult(
          x: sx / count,
          y: sy / count,
          vx: svx / count,
          vy: svy / count,
          count: count,
          value: value,
        );
      }
    }
    return best;
  }
}

extension on UnitModel {
  bool get isHeavyFrontline =>
      cardId == 'pekka' || cardId == 'prince' || cardId == 'dark_prince';
}
