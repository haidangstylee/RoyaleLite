import 'dart:math';

import '../engine/arena_constants.dart';
import '../engine/game_engine.dart';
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

class AiController {
  final AiDifficulty difficulty;
  final Random _rng;
  double _decisionTimer = 1.2;

  AiController({
    required this.difficulty,
    required Random rng,
  }) : _rng = rng;

  void reset() {
    _decisionTimer = difficulty == AiDifficulty.hard
        ? 0.9
        : difficulty == AiDifficulty.medium
            ? 1.4
            : 2.2;
  }

  void update(double dt, GameEngine engine) {
    if (engine.phase == MatchPhase.tiebreaker ||
        engine.phase == MatchPhase.ended) {
      return;
    }

    _decisionTimer -= dt;
    if (_decisionTimer > 0.0) return;

    final played = _tryTakeAction(engine);

    final base = difficulty.reactionInterval;
    if (played) {
      _decisionTimer = base * (0.85 + _rng.nextDouble() * 0.45);
    } else {
      _decisionTimer = (base * 0.45).clamp(0.25, 0.85);
    }
  }

  bool _tryTakeAction(GameEngine engine) {
    switch (difficulty) {
      case AiDifficulty.easy:
        return _playEasy(engine);
      case AiDifficulty.medium:
        return _playMedium(engine);
      case AiDifficulty.hard:
        return _playHard(engine);
    }
  }

  bool _playEasy(GameEngine engine) {
    final affordable = <int>[];
    final affordableTroops = <int>[];

    for (var i = 0; i < 4; i++) {
      final card = engine.aiDeck.cardAt(i);
      if (card.elixir <= engine.aiElixir) {
        affordable.add(i);
        if (!card.isSpell) affordableTroops.add(i);
      }
    }
    if (affordable.isEmpty) return false;
    if (engine.aiElixir < 8.5 && _rng.nextDouble() < 0.30) return false;

    final pool = affordableTroops.isNotEmpty ? affordableTroops : affordable;
    final handIndex = pool[_rng.nextInt(pool.length)];
    final card = engine.aiDeck.cardAt(handIndex);

    final laneX = _rng.nextBool()
        ? ArenaConstants.leftLaneX
        : ArenaConstants.rightLaneX;
    final x = (laneX + (_rng.nextDouble() - 0.5) * 3.8).clamp(1.2, 16.8);
    final y = card.isSpell
        ? 14.5 + _rng.nextDouble() * 6.0
        : 6.2 + _rng.nextDouble() * 4.2;

    return engine.playAiCard(handIndex, x, y);
  }

  bool _playMedium(GameEngine engine) {
    final leftThreat = _computeLaneThreat(engine, 0);
    final rightThreat = _computeLaneThreat(engine, 2);
    final maxThreat = max(leftThreat, rightThreat);

    final options = <_PlayOption>[];

    for (var i = 0; i < 4; i++) {
      final card = engine.aiDeck.cardAt(i);
      if (card.elixir > engine.aiElixir) continue;

      if (card.isSpell) {
        if (card.spellKind == SpellKind.rage) {
          final allyCluster = _findBestAlliedCluster(engine, card.spellRadius);
          if (allyCluster != null && allyCluster.count >= 3) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: allyCluster.x,
              y: allyCluster.y,
              score: 54.0 + allyCluster.count * 5.0,
            ));
          }
          continue;
        }
        final cluster = _findBestEnemyCluster(engine, card.spellRadius);
        if (cluster != null && cluster.count >= 3) {
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: cluster.x,
            y: cluster.y,
            score: 52.0 + cluster.count * 7.0,
          ));
        }
        continue;
      }

      if (maxThreat > 1.2) {
        final defLane = leftThreat >= rightThreat ? 0 : 2;
        final defPoint = _pickDefensePoint(engine, defLane, card);
        var score = 45.0;
        if (card.category == CardCategory.tank) score -= 18.0;
        if (card.isSplashUnit && _laneHasSwarm(engine, defLane)) score += 18.0;
        if (card.hitsAir && _laneHasFlying(engine, defLane)) score += 22.0;
        options.add(_PlayOption(
          handIndex: i,
          card: card,
          x: defPoint.$1,
          y: defPoint.$2,
          score: score + _rng.nextDouble() * 14.0,
        ));

        if (engine.aiElixir >= 6.5 && _rng.nextDouble() < 0.25) {
          final offLane = defLane == 0 ? 2 : 0;
          final offPoint = _pickPushPoint(offLane, card);
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: offPoint.$1,
            y: offPoint.$2,
            score: 36.0 + _rng.nextDouble() * 16.0,
          ));
        }
      } else if (engine.aiElixir >= 6.0 || _rng.nextDouble() < 0.45) {
        final lane = _rng.nextBool() ? 0 : 2;
        final pushPoint = _pickPushPoint(lane, card);
        var score = 32.0 + _rng.nextDouble() * 18.0;
        if (card.category == CardCategory.tank) score += 14.0;
        if (card.category == CardCategory.melee) score += 6.0;
        options.add(_PlayOption(
          handIndex: i,
          card: card,
          x: pushPoint.$1,
          y: pushPoint.$2,
          score: score,
        ));
      }
    }

    if (options.isEmpty) return false;
    options.sort((a, b) => b.score.compareTo(a.score));
    final pick = options.length > 1 && _rng.nextDouble() < 0.25
        ? options[1]
        : options.first;
    return engine.playAiCard(pick.handIndex, pick.x, pick.y);
  }

  bool _playHard(GameEngine engine) {
    final finishSpell = _findSpellFinisher(engine);
    if (finishSpell != null) {
      return engine.playAiCard(
        finishSpell.handIndex,
        finishSpell.x,
        finishSpell.y,
      );
    }

    final leftEnemies = _enemiesInLane(engine, 0, dangerZoneOnly: true);
    final rightEnemies = _enemiesInLane(engine, 2, dangerZoneOnly: true);
    final leftThreat = _scoreEnemyGroup(leftEnemies);
    final rightThreat = _scoreEnemyGroup(rightEnemies);

    final options = <_PlayOption>[];

    // Rage hỗ trợ khi đồng minh đang ép mạnh bên phần sân địch
    for (var i = 0; i < 4; i++) {
      final card = engine.aiDeck.cardAt(i);
      if (card.spellKind == SpellKind.rage && card.elixir <= engine.aiElixir) {
        final allyCluster = _findBestAlliedCluster(engine, card.spellRadius);
        if (allyCluster != null && allyCluster.y >= 12.5 && allyCluster.count >= 2) {
          options.add(_PlayOption(
            handIndex: i,
            card: card,
            x: allyCluster.x,
            y: allyCluster.y,
            score: 82.0 + allyCluster.value * 5.0,
          ));
        }
      }
    }

    final primaryLane = leftThreat >= rightThreat ? 0 : 2;
    final primaryEnemies = primaryLane == 0 ? leftEnemies : rightEnemies;
    final primaryThreat = max(leftThreat, rightThreat);

    final hasTankThreat = primaryEnemies.any((u) => u.maxHp >= 840);
    final hasSwarmThreat = _countSwarmMembers(primaryEnemies) >= 4;
    final hasAirThreat = primaryEnemies.any((u) => u.isFlying);
    final hasHighValueRanged = primaryEnemies.any(
      (u) => u.isRanged && u.maxHp >= 350,
    );

    if (primaryThreat > 1.0) {
      for (var i = 0; i < 4; i++) {
        final card = engine.aiDeck.cardAt(i);
        if (card.elixir > engine.aiElixir) continue;

        if (card.isSpell) {
          if (card.spellKind == SpellKind.rage) continue;
          final cluster = _findBestEnemyCluster(engine, card.spellRadius);
          if (cluster == null) continue;

          if (card.spellKind == SpellKind.arrows &&
              (cluster.count >= 4 || (hasAirThreat && cluster.count >= 3))) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: cluster.x,
              y: cluster.y,
              score: 96.0 + cluster.count * 4.5,
            ));
          } else if (card.spellKind == SpellKind.zap && cluster.count >= 5) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: cluster.x,
              y: cluster.y,
              score: 92.0 + cluster.count * 3.0,
            ));
          } else if (card.spellKind == SpellKind.poison &&
              (cluster.count >= 4 || hasHighValueRanged)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: cluster.x,
              y: cluster.y,
              score: 90.0 + cluster.value * 6.5,
            ));
          } else if (card.spellKind == SpellKind.freeze &&
              (primaryThreat >= 5.5 || cluster.value >= 5.0)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: cluster.x,
              y: cluster.y,
              score: 88.0 + cluster.value * 5.0,
            ));
          } else if (card.spellKind == SpellKind.fireball &&
              (hasHighValueRanged || cluster.value >= 4.0)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: cluster.x,
              y: cluster.y,
              score: 90.0 + cluster.value * 7.0,
            ));
          }
          continue;
        }

        var score = 48.0;

        if (hasSwarmThreat) {
          if (card.id == 'valkyrie' || card.id == 'dark_prince') score += 48.0;
          if (card.id == 'bomber' || card.id == 'ice_wizard') score += 44.0;
          if (card.id == 'wizard' || card.id == 'baby_dragon') score += 40.0;
        }

        if (hasTankThreat && !hasSwarmThreat) {
          if (card.id == 'pekka' || card.id == 'mini_pekka') score += 52.0;
          if (card.id == 'skeleton_army' || card.id == 'bats') score += 46.0;
          if (card.id == 'barbarians') score += 42.0;
          if (card.id == 'prince' || card.id == 'goblin_gang') score += 34.0;
          if (card.id == 'minions' || card.id == 'mega_minion') score += 28.0;
        }

        if (hasAirThreat) {
          if (card.hitsAir) {
            score += 42.0;
            if (card.id == 'musketeer' ||
                card.id == 'dart_goblin' ||
                card.id == 'mega_minion' ||
                card.id == 'wizard' ||
                card.id == 'baby_dragon' ||
                card.id == 'ice_wizard') {
              score += 14.0;
            }
          } else {
            score -= 32.0;
          }
        }

        if (card.isBuildingHunter && card.id != 'ice_golem') {
          score -= 38.0;
        }

        final defPoint = _pickDefensePoint(engine, primaryLane, card);
        options.add(_PlayOption(
          handIndex: i,
          card: card,
          x: defPoint.$1,
          y: defPoint.$2,
          score: score + _rng.nextDouble() * 9.0,
        ));
      }
    }

    final alliedTank = _findForwardAlliedTank(engine);
    if (alliedTank != null) {
      for (var i = 0; i < 4; i++) {
        final card = engine.aiDeck.cardAt(i);
        if (card.elixir > engine.aiElixir || card.isSpell) continue;
        if (card.category == CardCategory.ranged ||
            card.category == CardCategory.flying) {
          final suppX = alliedTank.x.clamp(1.6, 16.4);
          final suppY = (alliedTank.y - 2.3).clamp(4.0, 10.6);
          if (engine.isValidPlacement(Team.ai, card, suppX, suppY)) {
            options.add(_PlayOption(
              handIndex: i,
              card: card,
              x: suppX,
              y: suppY,
              score: 76.0 +
                  (card.id == 'wizard' ||
                          card.id == 'baby_dragon' ||
                          card.id == 'ice_wizard' ||
                          card.id == 'dart_goblin'
                      ? 12.0
                      : 6.0) +
                  _rng.nextDouble() * 10.0,
            ));
          }
        }
      }
    }

    final shouldInitiatePush = primaryThreat <= 1.2 &&
        (engine.aiElixir >= 7.5 ||
            (engine.isDoubleElixir && engine.aiElixir >= 5.5) ||
            (engine.aiElixir >= 5.5 && _rng.nextDouble() < 0.25));

    if (shouldInitiatePush) {
      final chosenLane = _chooseStrategicPushLane(engine);
      final hasRangedInHand = _handContainsRangedOrFlying(engine);

      for (var i = 0; i < 4; i++) {
        final card = engine.aiDeck.cardAt(i);
        if (card.elixir > engine.aiElixir || card.isSpell) continue;

        final pushPoint = _pickPushPoint(chosenLane, card);
        var score = 40.0 + _rng.nextDouble() * 14.0;
        if (card.category == CardCategory.tank || card.id == 'balloon') {
          score += hasRangedInHand ? 34.0 : 20.0;
        } else if (card.id == 'hog_rider' ||
            card.id == 'battle_ram' ||
            card.id == 'prince') {
          score += 24.0;
        } else if (card.category == CardCategory.melee) {
          score += 12.0;
        } else if (card.isSwarm) {
          score -= 10.0;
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

    if (options.isEmpty) return false;
    options.sort((a, b) => b.score.compareTo(a.score));

    var chosen = options.first;
    if (options.length >= 2 &&
        (options[0].score - options[1].score) <= 10.0 &&
        _rng.nextDouble() < 0.30) {
      chosen = options[1];
    }

    return engine.playAiCard(chosen.handIndex, chosen.x, chosen.y);
  }

  _PlayOption? _findSpellFinisher(GameEngine engine) {
    final playerTowers = engine.towers
        .where((t) => t.team == Team.player && !t.isDestroyed)
        .toList();
    if (playerTowers.isEmpty) return null;

    for (var i = 0; i < 4; i++) {
      final card = engine.aiDeck.cardAt(i);
      if (!card.isSpell || card.damage <= 0 || card.elixir > engine.aiElixir) {
        continue;
      }
      for (final tower in playerTowers) {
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

  List<UnitModel> _enemiesInLane(
    GameEngine engine,
    int lane, {
    required bool dangerZoneOnly,
  }) {
    final result = <UnitModel>[];
    for (final unit in engine.units) {
      if (unit.team != Team.player || unit.isDead) continue;
      if (ArenaConstants.laneOfX(unit.x) != lane) continue;
      if (dangerZoneOnly && unit.y > 14.5) continue;
      result.add(unit);
    }
    return result;
  }

  double _computeLaneThreat(GameEngine engine, int lane) {
    return _scoreEnemyGroup(_enemiesInLane(engine, lane, dangerZoneOnly: true));
  }

  double _scoreEnemyGroup(List<UnitModel> enemies) {
    var score = 0.0;
    for (final u in enemies) {
      final urgency = u.y < ArenaConstants.riverCenterY ? 1.7 : 1.0;
      final weight = u.maxHp >= 1400
          ? 2.8
          : u.maxHp >= 700
              ? 1.9
              : u.isFlying
                  ? 1.5
                  : u.isSwarmMember
                      ? 0.45
                      : 1.0;
      score += weight * urgency;
    }
    return score;
  }

  bool _laneHasSwarm(GameEngine engine, int lane) =>
      _countSwarmMembers(_enemiesInLane(engine, lane, dangerZoneOnly: true)) >=
      4;

  bool _laneHasFlying(GameEngine engine, int lane) =>
      _enemiesInLane(engine, lane, dangerZoneOnly: true).any((u) => u.isFlying);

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
      if (u.team != Team.ai || u.isDead) continue;
      if ((u.category == CardCategory.tank ||
              u.idIsHeavyFrontline) &&
          u.y >= 6.5 &&
          u.y <= 15.5) {
        if (best == null || u.y > best.y) best = u;
      }
    }
    return best;
  }

  bool _handContainsRangedOrFlying(GameEngine engine) {
    for (var i = 0; i < 4; i++) {
      final c = engine.aiDeck.cardAt(i);
      if (c.category == CardCategory.ranged ||
          c.category == CardCategory.flying) {
        return true;
      }
    }
    return false;
  }

  int _chooseStrategicPushLane(GameEngine engine) {
    final pLeft = engine.findTowerById('p_left');
    final pRight = engine.findTowerById('p_right');
    if (_rng.nextDouble() < 0.35) return _rng.nextBool() ? 0 : 2;
    if (pLeft != null && pRight != null) {
      if (!pLeft.isDestroyed && !pRight.isDestroyed) {
        return pLeft.hp <= pRight.hp ? 0 : 2;
      }
      if (pLeft.isDestroyed && !pRight.isDestroyed) return 2;
      if (pRight.isDestroyed && !pLeft.isDestroyed) return 0;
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
    if (enemies.isEmpty) return (baseLaneX, 7.6);

    enemies.sort((a, b) => a.y.compareTo(b.y));
    final front = enemies.first;
    final offset = card.category == CardCategory.ranged ? -2.6 : -0.9;
    final x = (front.x + (_rng.nextDouble() - 0.5) * 0.9).clamp(1.5, 16.5);
    final y = (front.y + offset).clamp(5.8, 10.6);
    return (x, y);
  }

  (double, double) _pickPushPoint(int lane, CardModel card) {
    final baseLaneX =
        lane == 0 ? ArenaConstants.leftLaneX : ArenaConstants.rightLaneX;
    final x = (baseLaneX + (_rng.nextDouble() - 0.5) * 1.4).clamp(1.5, 16.5);

    double y;
    if (card.id == 'hog_rider' ||
        card.id == 'battle_ram' ||
        card.id == 'balloon' ||
        card.id == 'royal_giant') {
      y = 10.2;
    } else if (card.id == 'giant' ||
        card.id == 'mini_golem' ||
        card.id == 'pekka') {
      y = 6.2;
    } else if (card.category == CardCategory.ranged) {
      y = 7.4;
    } else {
      y = 9.4;
    }
    return (x, y);
  }

  _ClusterResult? _findBestEnemyCluster(GameEngine engine, double radius) {
    _ClusterResult? best;
    for (final anchor in engine.units) {
      if (anchor.team != Team.player || anchor.isDead) continue;

      var sx = 0.0;
      var sy = 0.0;
      var count = 0;
      var value = 0.0;
      for (final other in engine.units) {
        if (other.team != Team.player || other.isDead) continue;
        if (anchor.distanceTo(other.x, other.y) <= radius) {
          sx += other.x;
          sy += other.y;
          count++;
          value += other.maxHp >= 400
              ? 1.8
              : other.isSwarmMember
                  ? 0.45
                  : 1.0;
        }
      }
      if (best == null ||
          count > best.count ||
          (count == best.count && value > best.value)) {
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

  _ClusterResult? _findBestAlliedCluster(GameEngine engine, double radius) {
    _ClusterResult? best;
    for (final anchor in engine.units) {
      if (anchor.team != Team.ai || anchor.isDead) continue;
      var sx = 0.0;
      var sy = 0.0;
      var count = 0;
      var value = 0.0;
      for (final other in engine.units) {
        if (other.team != Team.ai || other.isDead) continue;
        if (anchor.distanceTo(other.x, other.y) <= radius) {
          sx += other.x;
          sy += other.y;
          count++;
          value += other.maxHp >= 700 ? 2.0 : 1.0;
        }
      }
      if (best == null || value > best.value) {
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
  bool get idIsHeavyFrontline =>
      cardId == 'pekka' || cardId == 'prince' || cardId == 'dark_prince';
}
