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
  double buildingOffsetBias = 0.0;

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
  }) {
    final cur = cardBonus[cardId] ?? 0.0;
    cardBonus[cardId] = (cur + reward).clamp(-16.0, 16.0);
    if (againstCardId != null && againstCardId.isNotEmpty) {
      final key = '$againstCardId|$cardId';
      final cCur = counterBonus[key] ?? 0.0;
      counterBonus[key] = (cCur + reward * 0.9).clamp(-14.0, 14.0);
    }
  }

  void recordBuildingZeroShotMistake(String cardId) {
    // Dịch vị trí đặt tháp hơi sát cầu hơn ở những trận sau để không bị đặt hụt tầm
    buildingOffsetBias = (buildingOffsetBias + 0.16).clamp(-0.6, 1.4);
    recordPlayOutcome(cardId, reward: -1.6);
  }

  void recordBuildingEffective(String cardId) {
    recordPlayOutcome(cardId, reward: 0.9);
  }

  double scoreBonusFor(String cardId, {Iterable<String>? threatCardIds}) {
    var score = cardBonus[cardId] ?? 0.0;
    if (threatCardIds != null) {
      var bestPair = 0.0;
      for (final enemyId in threatCardIds) {
        final pair = counterBonus['$enemyId|$cardId'] ?? 0.0;
        if (pair.abs() > bestPair.abs()) bestPair = pair;
      }
      score += bestPair;
    }
    return score;
  }

  void finishMatch({required bool aiWon}) {
    matchesLearned.value = matchesLearned.value + 1;
    if (aiWon) {
      buildingOffsetBias *= 0.95;
    }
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
    } catch (_) {}
  }

  void reset() {
    matchesLearned.value = 0;
    enemyCardFreq.clear();
    enemyLaneCount[0] = 0;
    enemyLaneCount[1] = 0;
    cardBonus.clear();
    counterBonus.clear();
    buildingOffsetBias = 0.0;
  }
}
