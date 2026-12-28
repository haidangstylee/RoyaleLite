import 'dart:math';

import '../engine/arena_constants.dart';
import '../engine/deck_manager.dart';
import '../engine/game_engine.dart';
import '../models/ai_character.dart';
import '../models/card_model.dart';
import '../models/game_state.dart';
import '../models/unit_model.dart';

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

class _ClusterResult {
  final double x;
  final double y;
  final int count;
  final double value;

  const _ClusterResult({
    required this.x,
    required this.y,
    required this.count,
    required this.value,
  });
}

/// Bộ điều khiển AI đối xứng — dùng chung cho cả AI địch (`Team.ai`)
/// và Đồng đội AI trong chế độ 2v2 (`Team.player`).
class AiController {
  final AiDifficulty difficulty;
  final Team team;
  final double initialDelay;
  AiCharacter character;
  final Random _rng;
  double _decisionTimer = 0.6;

  AiController({
    required this.difficulty,
    required this.character,
    required Random rng,
    this.team = Team.ai,
    this.initialDelay = 0.0,
  }) : _rng = rng;

  bool get _isPlayerTeam => team == Team.player;
  Team get _enemyTeam => _isPlayerTeam ? Team.ai : Team.player;

  /// Đổi tọa độ dọc quy chuẩn theo phe địch (`Team.ai`: 0→11.2) sang phe hiện tại
  double _myY(double aiY) =>
      _isPlayerTeam ? (ArenaConstants.height - aiY) : aiY;

  void reset(AiCharacter newCharacter) {
    character = newCharacter;
    final base = difficulty == AiDifficulty.hard
        ? 0.30
        : difficulty == AiDifficulty.medium
            ? 0.55
            : 1.05;
    _decisionTimer = base + initialDelay;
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

    _decisionTimer -= dt;
    if (_decisionTimer > 0.0) return;

    final played = _tryTakeAction(
      engine,
      deck: deck,
      currentElixir: currentElixir,
      opponentHasPlayedCard: opponentHasPlayedCard,
      playCard: playCard,
    );

    final base = difficulty.reactionInterval;
    if (played) {
      _decisionTimer = base * (0.75 + _rng.nextDouble() * 0.45);
    } else {
      _decisionTimer = (base * 0.55).clamp(0.14, 0.50);
    }
  }

  bool _tryTakeAction(
    GameEngine engine, {
    required DeckManager deck,
    required double currentElixir,
    required bool opponentHasPlayedCard,
    required bool Function(int handIndex, double x, double y) playCard,
  }) {
    // Luật tính cách "Chỉ thủ / Đợi đối phương đi trước" (Trần Kiên, An Tĩnh)
    final mustWaitForOpponent = character.waitsForPlayerFirst &&
        !opponentHasPlayedCard &&
        currentElixir < 9.7 &&
        engine.matchTime < 35.0;
    if (mustWaitForOpponent) {
      return false;
    }

    switch (difficulty) {
      case AiDifficulty.easy:
        return _playEasy(engine, deck, currentElixir, playCard);
      case AiDifficulty.medium:
        return _playMedium(engine, deck, currentElixir, playCard);
      case AiDifficulty.hard:
        return _playHard(engine, deck, currentElixir, playCard);
    }
  }

  bool _playEasy(
    GameEngine engine,
    DeckManager deck,
    double currentElixir,
    bool Function(int handIndex, double x, double y) playCard,
  ) {
    final leftThreat = _computeLaneThreat(engine, 0);
    final rightThreat = _computeLaneThreat(engine, 2);
    final maxThreat = max(leftThreat, rightThreat);

    final affordable = <int>[];
    for (var i = 0; i < 4; i++) {
      final c = deck.cardAt(i);
      if (c.elixir <= currentElixir && (!c.isSpell || c.damage > 0)) {
        affordable.add(i);
      }
    }
    if (affordable.isEmpty) return false;

    if (maxThreat <= 0.8 &&
        character.waitsForPlayerFirst &&
        currentElixir < 9.5) {
      return false;
    }

    if (maxThreat <= 0.8 && currentElixir < 6.5 && _rng.nextDouble() < 0.30) {
      return false;
    }

    final lane = maxThreat > 0.8
        ? (leftThreat >= rightThreat ? 0 : 2)
        : (_rng.nextBool() ? 0 : 2);
    final handIndex = affordable[_rng.nextInt(affordable.length)];
    final card = deck.cardAt(handIndex);

    if (card.isSpell) {
      final cluster = _findBestCluster(engine, _enemyTeam, card.spellRadius);
      if (cluster != null && cluster.count >= 2) {
        return playCard(handIndex, cluster.x, cluster.y);
      }
      return false;
    }

    final pt = maxThreat > 0.8
        ? _pickDefensePoint(engine, lane, card)
        : _pickPushPoint(lane, card);
    return playCard(handIndex, pt.$1, pt.$2);
  }

  bool _playMedium(
    GameEngine engine,
    DeckManager deck,
    double currentElixir,
    bool Function(int handIndex, double x, double y) playCard,
  ) {
    final finish = _findSpellFinisher(engine, deck, currentElixir);
    if (finish != null) {
      return playCard(finish.handIndex, finish.x, finish.y);
    }
    return _playSmart(
      engine,
      deck,
      currentElixir,
      playCard,
      aggressiveness: 0.72,
      jitter: 10.0,
    );
  }

  bool _playHard(
    GameEngine engine,
    DeckManager deck,
    double currentElixir,
    bool Function(int handIndex, double x, double y) playCard,
  ) {
    final finish = _findSpellFinisher(engine, deck, currentElixir);
    if (finish != null) {
      return playCard(finish.handIndex, finish.x, finish.y);
    }
    return _playSmart(
      engine,
      deck,
      currentElixir,
      playCard,
      aggressiveness: 1.0,
      jitter: 4.5,
    );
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
    final isRushStyle = style == AiPlaystyle.rush ||
        style == AiPlaystyle.bridgeSpam ||
        style == AiPlaystyle.swarm;
    final isTurtleStyle =
        style == AiPlaystyle.turtle || style == AiPlaystyle.counterWait;

    final leftEnemies = _enemiesInLane(engine, 0, dangerZoneOnly: true);
    final rightEnemies = _enemiesInLane(engine, 2, dangerZoneOnly: true);
    final leftThreat = _scoreEnemyGroup(leftEnemies);
    final rightThreat = _scoreEnemyGroup(rightEnemies);
    final primaryLane = leftThreat >= rightThreat ? 0 : 2;
    final primaryEnemies = primaryLane == 0 ? leftEnemies : rightEnemies;
    final primaryThreat = max(leftThreat, rightThreat);

    final options = <_PlayOption>[];

    // 1. Hỗ trợ Rage đúng lúc lên cụm đồng minh đang ép sân địch
    for (var i = 0; i < 4; i++) {
      final card = deck.cardAt(i);
      if (card.spellKind == SpellKind.rage && card.elixir <= currentElixir) {
        final allyCluster = _findBestCluster(engine, team, card.spellRadius);
        final pushedForward = allyCluster != null &&
            (_isPlayerTeam ? allyCluster.y <= 12.2 : allyCluster.y >= 11.8);
        if (pushedForward && allyCluster.count >= 2) {
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: allyCluster.x,
            y: allyCluster.y,
            score: 102.0 +
                allyCluster.value * 6.0 +
                (style == AiPlaystyle.rush || style == AiPlaystyle.beatdown
                    ? 14.0
                    : 0.0),
          ));
        }
      }
    }

    // 2. Phòng thủ & khắc chế tối ưu (Trade Elixir dương)
    final hasTankThreat = primaryEnemies.any((u) => u.maxHp >= 840);
    final hasChargeThreat =
        primaryEnemies.any((u) => u.isCharged || u.unitCode == 'balloon');
    final hasSwarmThreat = _countSwarmMembers(primaryEnemies) >= 3;
    final hasAirThreat = primaryEnemies.any((u) => u.isFlying);
    final hasHighValueRanged =
        primaryEnemies.any((u) => u.isRanged && u.maxHp >= 350);

    if (primaryThreat > 0.75) {
      for (var i = 0; i < 4; i++) {
        final card = deck.cardAt(i);
        if (card.elixir > currentElixir) continue;

        if (card.isSpell) {
          if (card.spellKind == SpellKind.rage) continue;
          final cluster =
              _findBestCluster(engine, _enemyTeam, card.spellRadius);
          if (cluster == null) continue;

          if (card.spellKind == SpellKind.arrows &&
              (cluster.count >= 3 || (hasAirThreat && cluster.count >= 2))) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: cluster.x,
              y: cluster.y,
              score: 112.0 + cluster.count * 5.0,
            ));
          } else if (card.spellKind == SpellKind.zap &&
              (cluster.count >= 4 || hasChargeThreat)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: cluster.x,
              y: cluster.y,
              score: 108.0 + (hasChargeThreat ? 18.0 : cluster.count * 3.5),
            ));
          } else if (card.spellKind == SpellKind.freeze &&
              (primaryThreat >= 4.2 || hasChargeThreat)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: cluster.x,
              y: cluster.y,
              score: 106.0 +
                  cluster.value * 5.5 +
                  (style == AiPlaystyle.frost ? 18.0 : 0.0),
            ));
          } else if (card.spellKind == SpellKind.poison &&
              (cluster.count >= 3 || hasHighValueRanged)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: cluster.x,
              y: cluster.y,
              score: 105.0 +
                  cluster.value * 7.5 +
                  (style == AiPlaystyle.spellMaster ? 15.0 : 0.0),
            ));
          } else if (card.spellKind == SpellKind.fireball &&
              (hasHighValueRanged || cluster.value >= 3.2)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: cluster.x,
              y: cluster.y,
              score: 108.0 +
                  cluster.value * 8.0 +
                  (style == AiPlaystyle.spellMaster ? 15.0 : 0.0),
            ));
          }
          continue;
        }

        var score = isTurtleStyle ? 72.0 : 58.0;
        if (character.signatureCards.contains(card.id)) score += 8.0;

        if (hasSwarmThreat) {
          if (card.id == 'valkyrie' || card.id == 'dark_prince') score += 54.0;
          if (card.id == 'bomber' || card.id == 'ice_wizard') score += 48.0;
          if (card.id == 'wizard' || card.id == 'baby_dragon') score += 42.0;
        }

        if (hasTankThreat && !hasSwarmThreat) {
          if (card.id == 'pekka' || card.id == 'mini_pekka') score += 58.0;
          if (card.id == 'skeleton_army' || card.id == 'bats') score += 50.0;
          if (card.id == 'barbarians') score += 44.0;
          if (card.id == 'prince' || card.id == 'goblin_gang') score += 36.0;
          if (card.id == 'minions' || card.id == 'mega_minion') score += 30.0;
        }

        if (hasAirThreat) {
          if (card.hitsAir) {
            score += 48.0;
            if (card.id == 'musketeer' ||
                card.id == 'dart_goblin' ||
                card.id == 'mega_minion' ||
                card.id == 'wizard' ||
                card.id == 'ice_wizard' ||
                card.id == 'baby_dragon') {
              score += 18.0;
            }
          } else {
            score -= 42.0;
          }
        }

        if (card.isBuildingHunter && card.id != 'ice_golem') {
          score -= isRushStyle ? 18.0 : 48.0;
        }

        // Lối đánh "Đợi đi trước rồi phản làn ngược" (An Tĩnh)
        if (style == AiPlaystyle.counterWait &&
            currentElixir >= 7.5 &&
            (card.id == 'hog_rider' ||
                card.id == 'battle_ram' ||
                card.id == 'balloon')) {
          final oppLane = primaryLane == 0 ? 2 : 0;
          final oppPt = _pickPushPoint(oppLane, card);
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: oppPt.$1,
            y: oppPt.$2,
            score: 88.0 + _rng.nextDouble() * jitter,
          ));
        }

        final defPoint = _pickDefensePoint(engine, primaryLane, card);
        options.add(_PlayOption(
          handIndex: i,
          card: card,
          x: defPoint.$1,
          y: defPoint.$2,
          score: score + _rng.nextDouble() * jitter,
        ));
      }
    }

    // 3. Combo Freeze / Poison tấn công lên tháp địch khi lính đồng minh áp sát tháp
    final attackingTower = _findEnemyTowerUnderAlliedPressure(engine);
    if (attackingTower != null) {
      for (var i = 0; i < 4; i++) {
        final card = deck.cardAt(i);
        if (card.elixir > currentElixir) continue;
        if (card.spellKind == SpellKind.freeze ||
            card.spellKind == SpellKind.poison ||
            card.spellKind == SpellKind.fireball) {
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: attackingTower.$1,
            y: attackingTower.$2,
            score: 98.0 +
                (style == AiPlaystyle.frost &&
                        card.spellKind == SpellKind.freeze
                    ? 22.0
                    : 0.0),
          ));
        }
      }
    }

    // 4. Ghép combo Tank trước + Tầm xa / Bay sau lưng
    final alliedTank = _findForwardAlliedTank(engine);
    if (alliedTank != null) {
      for (var i = 0; i < 4; i++) {
        final card = deck.cardAt(i);
        if (card.elixir > currentElixir || card.isSpell) continue;
        if (card.category == CardCategory.ranged ||
            card.category == CardCategory.flying) {
          final suppX = alliedTank.x.clamp(1.6, 16.4);
          final suppY = _isPlayerTeam
              ? (alliedTank.y + 2.3).clamp(13.4, 20.0)
              : (alliedTank.y - 2.3).clamp(4.0, 10.6);
          if (engine.isValidPlacement(team, card, suppX, suppY)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: suppX,
              y: suppY,
              score: 92.0 +
                  (character.signatureCards.contains(card.id) ? 10.0 : 0.0) +
                  _rng.nextDouble() * jitter,
            ));
          }
        }
      }
    }

    // 5. Ngưỡng mở công tùy thuộc phong cách nhân vật
    final pushElixirThreshold = isRushStyle
        ? 4.2
        : style == AiPlaystyle.beatdown
            ? 8.0
            : isTurtleStyle
                ? (engine.isDoubleElixir ? 8.2 : 9.6)
                : (engine.isDoubleElixir ? 4.8 : 6.0);

    final shouldPush = primaryThreat <= (isRushStyle ? 3.0 : 1.1) &&
        currentElixir >= pushElixirThreshold;

    if (shouldPush) {
      final chosenLane = _chooseStrategicPushLane(engine, style);
      final hasRangedInHand = _handContainsRangedOrFlying(deck);

      for (var i = 0; i < 4; i++) {
        final card = deck.cardAt(i);
        if (card.elixir > currentElixir || card.isSpell) continue;

        final pushPoint = _pickPushPoint(chosenLane, card);
        var score = 50.0 + _rng.nextDouble() * jitter;
        if (character.signatureCards.contains(card.id)) score += 16.0;
        if (style == AiPlaystyle.beatdown &&
            (card.category == CardCategory.tank || card.id == 'pekka')) {
          score += hasRangedInHand ? 38.0 : 28.0;
        } else if (style == AiPlaystyle.rush ||
            style == AiPlaystyle.bridgeSpam) {
          if (card.id == 'hog_rider' ||
              card.id == 'battle_ram' ||
              card.id == 'prince' ||
              card.id == 'dark_prince' ||
              card.id == 'balloon') {
            score += 36.0;
          }
        } else if (style == AiPlaystyle.swarm && card.isSwarm) {
          score += 32.0;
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

    // 6. Rỉa máu tháp bằng phép ở lối chơi Control / SpellMaster khi gần đầy Elixir
    if ((style == AiPlaystyle.control || style == AiPlaystyle.spellMaster) &&
        currentElixir >= 8.5 &&
        primaryThreat <= 0.8) {
      final targetTower = _lowestEnemyTower(engine);
      if (targetTower != null) {
        for (var i = 0; i < 4; i++) {
          final card = deck.cardAt(i);
          if (card.isSpell && card.damage > 0 && card.elixir <= currentElixir) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: targetTower.$1,
              y: targetTower.$2,
              score: 80.0 + _rng.nextDouble() * jitter,
            ));
          }
        }
      }
    }

    if (options.isEmpty) return false;
    options.sort((a, b) => b.score.compareTo(a.score));

    var chosen = options.first;
    if (aggressiveness < 0.9 &&
        options.length >= 2 &&
        (options[0].score - options[1].score) <= 8.0 &&
        _rng.nextDouble() < 0.25) {
      chosen = options[1];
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
      for (final tower in enemyTowers) {
        if (tower.hp <= card.crownTowerSpellDamage) {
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

  double _computeLaneThreat(GameEngine engine, int lane) =>
      _scoreEnemyGroup(_enemiesInLane(engine, lane, dangerZoneOnly: true));

  double _scoreEnemyGroup(List<UnitModel> enemies) {
    var score = 0.0;
    for (final u in enemies) {
      final crossed = _isPlayerTeam
          ? u.y > ArenaConstants.riverCenterY
          : u.y < ArenaConstants.riverCenterY;
      final urgency = crossed ? 1.85 : 1.0;
      final weight = u.maxHp >= 1400
          ? 3.0
          : u.maxHp >= 700
              ? 2.0
              : u.isFlying
                  ? 1.6
                  : u.isSwarmMember
                      ? 0.50
                      : 1.1;
      score += weight * urgency;
    }
    return score;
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
    if (style == AiPlaystyle.swarm || style == AiPlaystyle.bridgeSpam) {
      if (_rng.nextDouble() < 0.55) return _rng.nextBool() ? 0 : 2;
    } else if (_rng.nextDouble() < 0.25) {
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

  (double, double) _pickDefensePoint(
    GameEngine engine,
    int lane,
    CardModel card,
  ) {
    final enemies = _enemiesInLane(engine, lane, dangerZoneOnly: true);
    final baseLaneX =
        lane == 0 ? ArenaConstants.leftLaneX : ArenaConstants.rightLaneX;
    if (enemies.isEmpty) return (baseLaneX, _myY(7.6));

    enemies.sort(
      (a, b) => _isPlayerTeam ? b.y.compareTo(a.y) : a.y.compareTo(b.y),
    );
    final front = enemies.first;
    final offsetMag = card.category == CardCategory.ranged ? 2.8 : 0.8;
    final offset = _isPlayerTeam ? offsetMag : -offsetMag;
    final x = (front.x + (_rng.nextDouble() - 0.5) * 0.8).clamp(1.5, 16.5);
    final y = _isPlayerTeam
        ? (front.y + offset).clamp(13.4, 18.4)
        : (front.y + offset).clamp(5.6, 10.6);
    return (x, y);
  }

  (double, double) _pickPushPoint(int lane, CardModel card) {
    final baseLaneX =
        lane == 0 ? ArenaConstants.leftLaneX : ArenaConstants.rightLaneX;
    final x = (baseLaneX + (_rng.nextDouble() - 0.5) * 1.4).clamp(1.5, 16.5);

    double aiY;
    if (card.id == 'hog_rider' ||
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
      if (anchor.team != targetTeam || anchor.isDead) continue;

      var sx = 0.0;
      var sy = 0.0;
      var count = 0;
      var value = 0.0;
      for (final other in engine.units) {
        if (other.team != targetTeam || other.isDead) continue;
        if (anchor.distanceTo(other.x, other.y) <= radius) {
          sx += other.x;
          sy += other.y;
          count++;
          value += targetTeam == team
              ? (other.maxHp >= 700 ? 2.0 : 1.0)
              : (other.maxHp >= 400
                  ? 1.9
                  : other.isSwarmMember
                      ? 0.5
                      : 1.0);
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
