import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

/// Bộ nhớ học hỏi thích nghi offline dùng chung cho toàn bộ 20 nhân vật AI.
/// Gọn nhẹ (chỉ vài KB JSON qua SharedPreferences), giới hạn biên để AI
/// ngày càng thông minh hơn nhưng không bao giờ bị học lệch hoặc nặng máy.
class AiMemory {
  AiMemory._();

  static final AiMemory instance = AiMemory._();

  final ValueNotifier<int> matchesLearned = ValueNotifier<int>(0);
  final Map<String, int> enemyCardFreq = <String, int>{};
  final List<int> enemyLaneCount = <int>[0, 0];
  final Map<String, double> cardBonus = <String, double>{};
  final Map<String, double> counterBonus = <String, double>{};
  final Map<String, Map<String, double>> charCounterBonus =
      <String, Map<String, double>>{};
  final Map<String, double> duoSynergyBonus = <String, double>{};
  final Map<String, double> contextBonus = <String, double>{};
  final Map<String, double> spotBonus = <String, double>{};
  double buildingOffsetBias = 0.0;

  static String contextKey({
    required String cardId,
    required bool isDefense,
    required bool isLatePhase,
    required bool isLowTowerHp,
  }) =>
      '$cardId|${isDefense ? 'def' : 'atk'}|${isLatePhase ? 'late' : 'early'}|${isLowTowerHp ? 'low' : 'ok'}';

  static (int col, int row) spotCell(
    double x,
    double y, {
    required bool isPlayerTeam,
  }) {
    final col = x < 6.0 ? 0 : (x < 12.0 ? 1 : 2);
    final relY = isPlayerTeam
        ? (y.clamp(12.0, 24.0) - 12.0) / 12.0
        : (12.0 - y.clamp(0.0, 12.0)) / 12.0;
    final row = relY < 0.34 ? 0 : (relY < 0.68 ? 1 : 2);
    return (col, row);
  }

  static String spotKey({
    required String roleGroup,
    required int col,
    required int row,
  }) =>
      '$roleGroup|$col|$row';

  static const Set<String> _swarmIds = {
    'skeleton_army',
    'goblin_gang',
    'barbarians',
    'bats',
    'minions',
    'guards',
    'fire_spirit',
    'ice_spirit',
  };

  static const Set<String> _airIds = {
    'balloon',
    'lava_hound',
    'baby_dragon',
    'minions',
    'bats',
    'mega_minion',
    'inferno_dragon',
  };

  static const Set<String> _tankIds = {
    'giant',
    'golem',
    'mini_golem',
    'royal_giant',
    'electro_giant',
    'giant_skeleton',
    'pekka',
    'mega_knight',
    'hog_rider',
    'ram_rider',
  };

  int get enemyFavoriteLane {
    final left = enemyLaneCount[0];
    final right = enemyLaneCount[1];
    if ((left - right).abs() < 3) return -1;
    return left > right ? 0 : 2;
  }

  bool get enemyLovesSwarm => _sumFreq(_swarmIds) >= 6;
  bool get enemyLovesAir => _sumFreq(_airIds) >= 5;
  bool get enemyLovesTank => _sumFreq(_tankIds) >= 5;

  int _sumFreq(Set<String> ids) {
    var total = 0;
    for (final id in ids) {
      total += enemyCardFreq[id] ?? 0;
    }
    return total;
  }

  void recordEnemyCard(String cardId, int lane) {
    enemyCardFreq[cardId] = min(99, (enemyCardFreq[cardId] ?? 0) + 1);
    final idx = lane == 0 ? 0 : 1;
    enemyLaneCount[idx] = min(200, enemyLaneCount[idx] + 1);
  }

  void recordPlayOutcome(
    String cardId, {
    required double reward,
    String? againstCardId,
    String? characterId,
  }) {
    final cur = cardBonus[cardId] ?? 0.0;
    cardBonus[cardId] = (cur + reward).clamp(-16.0, 16.0);
    if (againstCardId != null && againstCardId.isNotEmpty) {
      final key = '$againstCardId|$cardId';
      final cCur = counterBonus[key] ?? 0.0;
      counterBonus[key] = (cCur + reward * 0.9).clamp(-14.0, 14.0);
      if (characterId != null && characterId.isNotEmpty) {
        final bucket = charCounterBonus.putIfAbsent(
          characterId,
          () => <String, double>{},
        );
        final pCur = bucket[key] ?? 0.0;
        bucket[key] = (pCur + reward).clamp(-16.0, 16.0);
        if (bucket.length > 28) {
          bucket.removeWhere((_, v) => v.abs() < 0.9);
        }
      }
    }
  }

  void recordBuildingZeroShotMistake(
    String cardId, {
    String? againstCardId,
    String? characterId,
  }) {
    // Dịch vị trí đặt tháp hơi sát cầu hơn ở những trận sau để không bị đặt hụt tầm
    buildingOffsetBias = (buildingOffsetBias + 0.16).clamp(-0.6, 1.4);
    recordPlayOutcome(
      cardId,
      reward: -1.6,
      againstCardId: againstCardId,
      characterId: characterId,
    );
  }

  void recordBuildingEffective(
    String cardId, {
    String? againstCardId,
    String? characterId,
  }) {
    recordPlayOutcome(
      cardId,
      reward: 0.9,
      againstCardId: againstCardId,
      characterId: characterId,
    );
  }

  void recordDuoSynergy(
    String partnerCardId,
    String myCardId, {
    required double reward,
  }) {
    if (partnerCardId.isEmpty || myCardId.isEmpty) return;
    final key = '$partnerCardId|$myCardId';
    final cur = duoSynergyBonus[key] ?? 0.0;
    duoSynergyBonus[key] = (cur + reward).clamp(-12.0, 14.0);
    if (duoSynergyBonus.length > 140) {
      duoSynergyBonus.removeWhere((_, v) => v.abs() < 0.8);
    }
  }

  double duoScoreFor(String? partnerCardId, String myCardId) {
    if (partnerCardId == null || partnerCardId.isEmpty) return 0.0;
    return duoSynergyBonus['$partnerCardId|$myCardId'] ?? 0.0;
  }

  void recordContextualTrade({
    required String cardId,
    required String roleGroup,
    required bool isDefense,
    required bool isLatePhase,
    required bool isLowTowerHp,
    required int spotCol,
    required int spotRow,
    required double reward,
    String? againstCardId,
    String? characterId,
  }) {
    recordPlayOutcome(
      cardId,
      reward: reward * 0.65,
      againstCardId: againstCardId,
      characterId: characterId,
    );
    final cKey = contextKey(
      cardId: cardId,
      isDefense: isDefense,
      isLatePhase: isLatePhase,
      isLowTowerHp: isLowTowerHp,
    );
    contextBonus[cKey] = ((contextBonus[cKey] ?? 0.0) + reward).clamp(-14.0, 14.0);
    if (contextBonus.length > 220) {
      contextBonus.removeWhere((_, v) => v.abs() < 0.6);
    }

    final sKey = spotKey(roleGroup: roleGroup, col: spotCol, row: spotRow);
    spotBonus[sKey] = ((spotBonus[sKey] ?? 0.0) + reward * 0.55).clamp(-8.0, 8.0);
    if (spotBonus.length > 180) {
      spotBonus.removeWhere((_, v) => v.abs() < 0.5);
    }
  }

  double scoreBonusFor(
    String cardId, {
    Iterable<String>? threatCardIds,
    String? characterId,
    bool? isDefense,
    bool? isLatePhase,
    bool? isLowTowerHp,
    String? roleGroup,
    int? spotCol,
    int? spotRow,
  }) {
    var score = cardBonus[cardId] ?? 0.0;
    if (threatCardIds != null) {
      var bestPair = 0.0;
      final charBucket =
          characterId != null ? charCounterBonus[characterId] : null;
      for (final enemyId in threatCardIds) {
        final key = '$enemyId|$cardId';
        final globalPair = counterBonus[key] ?? 0.0;
        final charPair = charBucket != null ? (charBucket[key] ?? 0.0) : 0.0;
        final combined = globalPair * 0.55 + charPair * 0.75;
        if (combined.abs() > bestPair.abs()) bestPair = combined;
      }
      score += bestPair.clamp(-14.0, 14.0);
    }
    if (isDefense != null && isLatePhase != null && isLowTowerHp != null) {
      final cKey = contextKey(
        cardId: cardId,
        isDefense: isDefense,
        isLatePhase: isLatePhase,
        isLowTowerHp: isLowTowerHp,
      );
      score += (contextBonus[cKey] ?? 0.0) * 0.65;
    }
    if (roleGroup != null && spotCol != null && spotRow != null) {
      final sKey = spotKey(roleGroup: roleGroup, col: spotCol, row: spotRow);
      score += (spotBonus[sKey] ?? 0.0) * 0.55;
    }
    return score;
  }

  void finishMatch({required bool aiWon}) {
    matchesLearned.value = matchesLearned.value + 1;
    if (aiWon) {
      buildingOffsetBias *= 0.95;
    }
    // Độ quên thích nghi (× 0.96 mỗi trận) giúp AI bắt kịp khi bạn đổi bộ bài
    cardBonus.updateAll((_, v) => v * 0.96);
    cardBonus.removeWhere((_, v) => v.abs() < 0.25);
    counterBonus.updateAll((_, v) => v * 0.96);
    counterBonus.removeWhere((_, v) => v.abs() < 0.25);
    duoSynergyBonus.updateAll((_, v) => v * 0.96);
    duoSynergyBonus.removeWhere((_, v) => v.abs() < 0.25);
    contextBonus.updateAll((_, v) => v * 0.96);
    contextBonus.removeWhere((_, v) => v.abs() < 0.25);
    spotBonus.updateAll((_, v) => v * 0.96);
    spotBonus.removeWhere((_, v) => v.abs() < 0.20);
    charCounterBonus.forEach((_, bucket) {
      bucket.updateAll((_, v) => v * 0.96);
      bucket.removeWhere((_, v) => v.abs() < 0.25);
      if (bucket.length > 24) {
        bucket.removeWhere((_, v) => v.abs() < 1.2);
      }
    });
    // Giảm nhẹ tần suất cũ nếu dữ liệu đã dày để AI thích nghi nhanh khi bạn đổi bộ bài
    var totalPlays = 0;
    for (final v in enemyCardFreq.values) {
      totalPlays += v;
    }
    if (totalPlays > 160) {
      enemyCardFreq.updateAll((_, v) => max(0, (v * 0.90).round()));
      enemyCardFreq.removeWhere((_, v) => v == 0);
      enemyLaneCount[0] = (enemyLaneCount[0] * 0.85).round();
      enemyLaneCount[1] = (enemyLaneCount[1] * 0.85).round();
    }
    if (counterBonus.length > 180) {
      counterBonus.removeWhere((_, v) => v.abs() < 1.0);
    }
  }

  String toJsonString() => jsonEncode({
        'matches': matchesLearned.value,
        'freq': enemyCardFreq,
        'lanes': enemyLaneCount,
        'bonus': cardBonus,
        'counter': counterBonus,
        'cCounter': charCounterBonus,
        'duo': duoSynergyBonus,
        'ctx': contextBonus,
        'spot': spotBonus,
        'bBias': buildingOffsetBias,
      });

  void loadFromJson(String? raw) {
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      matchesLearned.value = (decoded['matches'] as int?) ?? 0;
      buildingOffsetBias =
          ((decoded['bBias'] as num?)?.toDouble() ?? 0.0).clamp(-0.6, 1.4);

      enemyCardFreq.clear();
      final freq = decoded['freq'];
      if (freq is Map<String, dynamic>) {
        freq.forEach((k, v) {
          if (v is num) enemyCardFreq[k] = v.round().clamp(0, 99);
        });
      }

      final lanes = decoded['lanes'];
      if (lanes is List && lanes.length >= 2) {
        enemyLaneCount[0] = ((lanes[0] as num?)?.round() ?? 0).clamp(0, 200);
        enemyLaneCount[1] = ((lanes[1] as num?)?.round() ?? 0).clamp(0, 200);
      }

      cardBonus.clear();
      final bonus = decoded['bonus'];
      if (bonus is Map<String, dynamic>) {
        bonus.forEach((k, v) {
          if (v is num) cardBonus[k] = v.toDouble().clamp(-16.0, 16.0);
        });
      }

      counterBonus.clear();
      final counter = decoded['counter'];
      if (counter is Map<String, dynamic>) {
        counter.forEach((k, v) {
          if (v is num) counterBonus[k] = v.toDouble().clamp(-14.0, 14.0);
        });
      }

      charCounterBonus.clear();
      final cc = decoded['cCounter'];
      if (cc is Map<String, dynamic>) {
        cc.forEach((charId, rawBucket) {
          if (rawBucket is Map<String, dynamic>) {
            final bucket = <String, double>{};
            rawBucket.forEach((k, v) {
              if (v is num) bucket[k] = v.toDouble().clamp(-16.0, 16.0);
            });
            if (bucket.isNotEmpty) charCounterBonus[charId] = bucket;
          }
        });
      }
      duoSynergyBonus.clear();
      final duo = decoded['duo'];
      if (duo is Map<String, dynamic>) {
        duo.forEach((k, v) {
          if (v is num) duoSynergyBonus[k] = v.toDouble().clamp(-12.0, 14.0);
        });
      }
      contextBonus.clear();
      final ctx = decoded['ctx'];
      if (ctx is Map<String, dynamic>) {
        ctx.forEach((k, v) {
          if (v is num) contextBonus[k] = v.toDouble().clamp(-14.0, 14.0);
        });
      }
      spotBonus.clear();
      final spot = decoded['spot'];
      if (spot is Map<String, dynamic>) {
        spot.forEach((k, v) {
          if (v is num) spotBonus[k] = v.toDouble().clamp(-8.0, 8.0);
        });
      }
    } catch (_) {}
  }

  void reset() {
    matchesLearned.value = 0;
    enemyCardFreq.clear();
    enemyLaneCount[0] = 0;
    enemyLaneCount[1] = 0;
    cardBonus.clear();
    counterBonus.clear();
    charCounterBonus.clear();
    duoSynergyBonus.clear();
    contextBonus.clear();
    spotBonus.clear();
    buildingOffsetBias = 0.0;
  }
}
