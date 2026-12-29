import 'dart:math';

import '../engine/arena_constants.dart';
import '../engine/game_engine.dart';
import '../models/ai_character.dart';
import '../models/card_model.dart';
import '../models/game_state.dart';
import '../models/spell_effect_model.dart';
import '../models/tower_model.dart';
import '../models/unit_model.dart';
import 'ai_memory.dart';

/// Theo dõi chu kỳ bài & tài nguyên đối thủ HOÀN TOÀN CÔNG BẰNG
/// (chỉ quan sát thẻ đã đánh ra trên sân, không nhìn trộm bài trên tay bí mật).
class EnemyCycleTracker {
  final List<String> recentQueue = <String>[];
  final Set<String> seenCards = <String>{};
  final Map<int, (double, double)> lastDefensePos = <int, (double, double)>{};

  int? lastHeavyLane;
  double lastHeavyTime = -99.0;
  double lastPumpTime = -99.0;
  double elixirSpentByEnemy = 0.0;
  double elixirSpentByMe = 0.0;

  static const Set<String> smallSpells = {'log', 'zap', 'arrows'};
  static const Set<String> resetCards = {
    'zap',
    'freeze',
    'electro_giant',
    'ice_spirit',
  };
  static const Set<String> tankKillers = {
    'pekka',
    'mini_pekka',
    'inferno_tower',
    'inferno_dragon',
    'hunter',
    'skeleton_army',
  };
  static const Set<String> heavyCards = {
    'golem',
    'lava_hound',
    'pekka',
    'electro_giant',
    'mega_knight',
    'giant_skeleton',
  };
  static const Set<String> swarmCards = {
    'skeleton_army',
    'goblin_gang',
    'barbarians',
    'bats',
    'minions',
    'guards',
  };
  static const Set<String> splashCards = {
    'valkyrie',
    'executioner',
    'wizard',
    'baby_dragon',
    'bomb_tower',
    'dark_prince',
    'firecracker',
    'mega_knight',
  };

  void reset() {
    recentQueue.clear();
    seenCards.clear();
    lastDefensePos.clear();
    lastHeavyLane = null;
    lastHeavyTime = -99.0;
    lastPumpTime = -99.0;
    elixirSpentByEnemy = 0.0;
    elixirSpentByMe = 0.0;
  }

  void observeOwnPlay(CardModel card) {
    elixirSpentByMe += card.elixir;
  }

  void observeEnemyPlay(
    CardModel card, {
    double? x,
    double? y,
    double matchTime = 0.0,
    required bool isPlayerTeam,
    bool isTwoVsTwo = false,
  }) {
    elixirSpentByEnemy += card.elixir * (isTwoVsTwo ? 0.5 : 1.0);
    seenCards.add(card.id);
    recentQueue.remove(card.id);
    recentQueue.add(card.id);
    if (recentQueue.length > 4) {
      recentQueue.removeAt(0);
    }

    if (heavyCards.contains(card.id) || card.elixir >= 6) {
      lastHeavyLane = x != null ? ArenaConstants.laneOfX(x) : null;
      lastHeavyTime = matchTime;
    }
    if (card.id == 'elixir_collector') {
      lastPumpTime = matchTime;
    }
    if (x != null && y != null && !card.isSpell && !card.isBuildingHunter) {
      final enemyHome = isPlayerTeam ? y < 11.0 : y > 13.0;
      if (enemyHome) {
        final lane = ArenaConstants.laneOfX(x);
        lastDefensePos[lane] = (x, y);
      }
    }
  }

  double get elixirAdvantage => (elixirSpentByEnemy - elixirSpentByMe).clamp(-10.0, 10.0);

  bool get enemyHasSmallSpell => seenCards.any(smallSpells.contains);
  bool get enemyHasReset => seenCards.any(resetCards.contains);
  bool get enemyHasSwarm => seenCards.any(swarmCards.contains);
  bool get enemyHasHeavy => seenCards.any(heavyCards.contains);
  bool get enemyHasSplash => seenCards.any(splashCards.contains);
  bool get enemyHasPump => seenCards.contains('elixir_collector');

  /// Lá đối thủ vừa xả → phải quay 3–4 lượt nữa mới cầm lại được
  bool isOutOfCycle(String cardId) => recentQueue.contains(cardId);

  bool get smallSpellOutOfCycle =>
      enemyHasSmallSpell && recentQueue.any(smallSpells.contains);

  bool get resetOutOfCycle =>
      enemyHasReset && recentQueue.any(resetCards.contains);

  bool get tankKillerOutOfCycle => recentQueue.any(tankKillers.contains);

  bool hasRecentHeavyCommit(double matchTime) =>
      lastHeavyLane != null && (matchTime - lastHeavyTime) <= 7.5;

  bool hasRecentPump(double matchTime) => (matchTime - lastPumpTime) <= 8.0;
}

/// Thư viện 58 kỹ năng Pro Player Clash Royale dạng bảng điểm & tọa độ có trọng số
/// (không xung đột if/else cứng, nhẹ 60fps iPhone 6s, phân tầng theo `AiDifficulty` và `AiPlaystyle`).
class ProTactics {
  ProTactics._();

  static double skillLevelFor(AiDifficulty diff) {
    switch (diff) {
      case AiDifficulty.medium:
        return 0.35;
      case AiDifficulty.hard:
        return 0.72;
      case AiDifficulty.superHard:
        return 1.0;
    }
  }

  /// Hệ số ưu tiên chiến thuật theo từng nhóm phong cách AI
  static double styleBoost(AiPlaystyle style, {required String domain}) {
    switch (domain) {
      case 'kite':
        return (style == AiPlaystyle.control ||
                style == AiPlaystyle.grandmaster ||
                style == AiPlaystyle.turtle ||
                style == AiPlaystyle.hyperCycle)
            ? 1.25
            : 0.90;
      case 'punish':
        return (style == AiPlaystyle.counterWait ||
                style == AiPlaystyle.bridgeSpam ||
                style == AiPlaystyle.dualLane ||
                style == AiPlaystyle.baitTrap ||
                style == AiPlaystyle.grandmaster ||
                style == AiPlaystyle.rush)
            ? 1.30
            : 0.95;
      case 'spell':
        return (style == AiPlaystyle.spellMaster ||
                style == AiPlaystyle.spellCycle ||
                style == AiPlaystyle.poisonSiege ||
                style == AiPlaystyle.control ||
                style == AiPlaystyle.grandmaster)
            ? 1.30
            : 0.95;
      case 'beatdown':
        return (style == AiPlaystyle.beatdown ||
                style == AiPlaystyle.pekkaFortress ||
                style == AiPlaystyle.airRaid ||
                style == AiPlaystyle.lateOvertime)
            ? 1.30
            : 0.90;
      default:
        return 1.0;
    }
  }

  /// Chênh lệch điểm vương miện/HP để biết đang dẫn hay thua
  static int crownLead(GameEngine engine, {required bool isPlayerTeam}) =>
      isPlayerTeam
          ? (engine.playerCrowns - engine.aiCrowns)
          : (engine.aiCrowns - engine.playerCrowns);

  static bool isLeadingTowerHp(GameEngine engine, {required bool isPlayerTeam}) {
    final myLow = lowestTowerHp(engine, isPlayerTeam ? Team.player : Team.ai);
    final eLow = lowestTowerHp(engine, isPlayerTeam ? Team.ai : Team.player);
    return myLow > eLow + 120.0;
  }

  static double lowestTowerHp(GameEngine engine, Team team) {
    var best = double.infinity;
    for (final t in engine.towers) {
      if (t.team == team && !t.isDestroyed && t.hp < best) {
        best = t.hp;
      }
    }
    return best.isFinite ? best : 0.0;
  }

  /// Kỹ năng #47: Dứt điểm chính xác bằng phép (The Log lăn 8.2 ô: chỉ tới Queen, KHÔNG chạm King)
  static (double, double)? logLethalTarget(
    GameEngine engine,
    CardModel logCard, {
    required bool isPlayerTeam,
  }) {
    final enemyTeam = isPlayerTeam ? Team.ai : Team.player;
    for (final t in engine.towers) {
      if (t.team != enemyTeam || t.isDestroyed) continue;
      if (t.type != TowerType.princess) continue;
      if (t.hp > logCard.crownTowerSpellDamage) continue;
      final dropY = isPlayerTeam
          ? ArenaConstants.riverBottom + 0.45
          : ArenaConstants.riverTop - 0.45;
      final endY = isPlayerTeam ? dropY - 8.2 : dropY + 8.2;
      if ((t.y - endY).abs() <= 0.62 + t.radius ||
          (isPlayerTeam ? (t.y <= dropY && t.y >= endY) : (t.y >= dropY && t.y <= endY))) {
        return (t.x, dropY);
      }
    }
    return null;
  }

  /// Kỹ năng #1 (8 gốc): Kích hoạt Tháp Vua bằng Tornado
  static (double, double, double)? findKingActivationTornado(
    GameEngine engine, {
    required bool isPlayerTeam,
    required double skill,
    required AiPlaystyle style,
  }) {
    if (skill < 0.55) return null;
    final enemyTeam = isPlayerTeam ? Team.ai : Team.player;
    final king = engine.findTowerById(isPlayerTeam ? 'p_king' : 'ai_king');
    if (king == null || king.isDestroyed || king.isActive) return null;

    for (final u in engine.units) {
      if (u.team != enemyTeam || u.isDead) continue;
      final pullable = u.cardId == 'hog_rider' ||
          u.cardId == 'ram_rider' ||
          u.cardId == 'balloon' ||
          u.cardId == 'bandit' ||
          u.cardId == 'goblin_brawler' ||
          u.cardId == 'royal_ghost';
      if (!pullable) continue;
      final crossed = isPlayerTeam
          ? u.y > ArenaConstants.riverBottom + 0.5
          : u.y < ArenaConstants.riverTop - 0.5;
      if (!crossed) continue;
      final dKing = u.distanceTo(king.x, king.y);
      if (dKing <= 6.2) {
        final pullX = (king.x * 0.65 + u.x * 0.35).clamp(4.0, 14.0);
        final pullY = isPlayerTeam
            ? (king.y - 1.35).clamp(15.0, 21.5)
            : (king.y + 1.35).clamp(2.5, 9.0);
        final myScore = 132.0 * skill * styleBoost(style, domain: 'kite');
        return (pullX, pullY, myScore);
      }
    }
    return null;
  }

  /// Kỹ năng #37 & #43: Tornado gom địch vào đường splash / Electro Giant / bom 1.5s
  static (double, double, double)? findTornadoSynergy(
    GameEngine engine, {
    required bool isPlayerTeam,
    required double skill,
  }) {
    if (skill < 0.50) return null;
    final myTeam = isPlayerTeam ? Team.player : Team.ai;
    final enemyTeam = isPlayerTeam ? Team.ai : Team.player;

    // Ưu tiên 1: gom địch vào bom rơi 1.5s sắp nổ
    for (final z in engine.activeZones) {
      if (z.kind != ZoneKind.deathBomb) continue;
      var nearCount = 0;
      for (final e in engine.units) {
        if (e.team == enemyTeam && !e.isDead && !e.isBuilding && !e.isDashing) {
          if (e.distanceTo(z.x, z.y) <= 4.4) nearCount++;
        }
      }
      if (nearCount >= 2) {
        return (z.x, z.y, (118.0 + nearCount * 8.0) * skill);
      }
    }

    // Ưu tiên 2: gom địch lại sát vòng sét 2.28 ô của Electro Giant
    for (final eg in engine.units) {
      if (eg.team != myTeam || eg.isDead || eg.unitCode != 'electro_giant') {
        continue;
      }
      var nearCount = 0;
      for (final e in engine.units) {
        if (e.team == enemyTeam && !e.isDead && !e.isBuilding && !e.isDashing) {
          if (e.distanceTo(eg.x, eg.y) <= 4.8) nearCount++;
        }
      }
      if (nearCount >= 3) {
        return (eg.x, eg.y, (116.0 + nearCount * 7.0) * skill);
      }
    }

    // Ưu tiên 3: gom địch thẳng trước mặt Executioner / Wizard / Baby Dragon / Firecracker
    for (final s in engine.units) {
      if (s.team != myTeam || s.isDead) continue;
      if (s.unitCode != 'executioner' &&
          s.unitCode != 'wizard' &&
          s.unitCode != 'baby_dragon' &&
          s.unitCode != 'firecracker') {
        continue;
      }
      final fx = s.x + cos(s.facingAngle) * 2.8;
      final fy = s.y + sin(s.facingAngle) * 2.8;
      var nearCount = 0;
      for (final e in engine.units) {
        if (e.team == enemyTeam && !e.isDead && !e.isBuilding && !e.isDashing) {
          if (e.distanceTo(fx, fy) <= 4.0) nearCount++;
        }
      }
      if (nearCount >= 3) {
        return (
          fx.clamp(1.6, ArenaConstants.width - 1.6),
          fy.clamp(1.6, ArenaConstants.height - 1.6),
          (112.0 + nearCount * 6.0) * skill,
        );
      }
    }
    return null;
  }

  /// Kỹ năng #38: Zap ngắt tia Inferno Dragon / Inferno Tower đang đốt Tank
  static (double, double, double)? findZapResetTarget(
    GameEngine engine, {
    required bool isPlayerTeam,
    required double skill,
  }) {
    if (skill < 0.45) return null;
    final myTeam = isPlayerTeam ? Team.player : Team.ai;
    final enemyTeam = isPlayerTeam ? Team.ai : Team.player;
    final hasMyTank = engine.units.any(
      (u) => u.team == myTeam && !u.isDead && u.maxHp >= 1100,
    );
    if (!hasMyTank) return null;

    for (final e in engine.units) {
      if (e.team != enemyTeam || e.isDead || !e.rampDamage) continue;
      if (e.beamChargeTime >= 1.2) {
        return (e.x, e.y, 126.0 * skill);
      }
    }
    return null;
  }

  /// Kỹ năng #40: The Log ngắt đột kích Charge của Prince / Dark Prince / Battle Ram
  static (double, double, double)? findLogChargeInterrupt(
    GameEngine engine, {
    required bool isPlayerTeam,
    required double skill,
  }) {
    if (skill < 0.45) return null;
    final enemyTeam = isPlayerTeam ? Team.ai : Team.player;
    for (final e in engine.units) {
      if (e.team != enemyTeam || e.isDead || e.isFlying || !e.isCharged) {
        continue;
      }
      final dropY = isPlayerTeam
          ? (e.y + 1.8).clamp(ArenaConstants.riverBottom + 0.35, ArenaConstants.height - 1.4)
          : (e.y - 1.8).clamp(1.4, ArenaConstants.riverTop - 0.35);
      final validSide = isPlayerTeam
          ? e.y >= ArenaConstants.riverTop - 1.5
          : e.y <= ArenaConstants.riverBottom + 1.5;
      if (validSide) {
        return (e.x, dropY, 121.0 * skill);
      }
    }
    return null;
  }

  /// Kỹ năng #16 & #41: Poison / Fireball trúng Elixir Collector hoặc nhà sinh quân + tháp
  static (double, double, double)? findStructureSpellValue(
    GameEngine engine,
    CardModel spell, {
    required bool isPlayerTeam,
    required double skill,
  }) {
    if (skill < 0.45) return null;
    final enemyTeam = isPlayerTeam ? Team.ai : Team.player;
    if (spell.spellKind != SpellKind.fireball &&
        spell.spellKind != SpellKind.poison) {
      return null;
    }

    for (final b in engine.units) {
      if (b.team != enemyTeam || b.isDead || !b.isBuilding) continue;
      final isValuable = b.cardId == 'elixir_collector' ||
          b.cardId == 'furnace' ||
          b.cardId == 'goblin_hut' ||
          b.cardId == 'barbarian_hut' ||
          b.cardId == 'tombstone';
      if (!isValuable) continue;

      var sx = b.x;
      var sy = b.y;
      var hitsTower = false;
      for (final t in engine.towers) {
        if (t.team != enemyTeam || t.isDestroyed) continue;
        final d = b.distanceTo(t.x, t.y);
        if (d <= spell.spellRadius * 1.9 + t.radius) {
          sx = (b.x + t.x) * 0.5;
          sy = (b.y + t.y) * 0.5;
          hitsTower = true;
          break;
        }
      }
      final base = b.cardId == 'elixir_collector' ? 118.0 : 104.0;
      return (sx, sy, (base + (hitsTower ? 18.0 : 0.0)) * (0.75 + skill * 0.25));
    }
    return null;
  }

  /// Kỹ năng #36: Phép đón đầu khi Win-Condition sắp áp sát tháp địch (có kiểm tra dầu dư)
  static (double, double, double)? findPredictiveSpell(
    GameEngine engine,
    CardModel spell,
    EnemyCycleTracker tracker, {
    required bool isPlayerTeam,
    required double skill,
    required double currentElixir,
  }) {
    if (skill < 0.70 || !tracker.enemyHasSwarm) return null;
    if (spell.spellKind != SpellKind.log &&
        spell.spellKind != SpellKind.arrows &&
        spell.spellKind != SpellKind.fireball) {
      return null;
    }
    if (spell.spellKind == SpellKind.fireball) {
      if (currentElixir < 7.0) return null;
    } else if (currentElixir < spell.elixir + 2.0) {
      return null;
    }
    final myTeam = isPlayerTeam ? Team.player : Team.ai;
    final enemyTeam = isPlayerTeam ? Team.ai : Team.player;
    for (final u in engine.units) {
      if (u.team != myTeam || u.isDead) continue;
      final isWinCon = u.cardId == 'hog_rider' ||
          u.cardId == 'battle_ram' ||
          u.cardId == 'giant' ||
          u.cardId == 'balloon' ||
          u.cardId == 'ram_rider';
      if (!isWinCon) continue;
      final lane = ArenaConstants.laneOfX(u.x);
      final enemyTower = engine.findTowerById(
        enemyTeam == Team.ai
            ? (lane == 0 ? 'ai_left' : 'ai_right')
            : (lane == 0 ? 'p_left' : 'p_right'),
      );
      if (enemyTower == null || enemyTower.isDestroyed) continue;
      final d = u.distanceTo(enemyTower.x, enemyTower.y);
      if (d >= 2.2 && d <= 4.4) {
        final memPos = tracker.lastDefensePos[lane];
        var px = memPos != null ? memPos.$1 : enemyTower.x;
        var py = memPos != null
            ? memPos.$2
            : (isPlayerTeam ? enemyTower.y + 1.5 : enemyTower.y - 1.5);
        if (spell.spellKind == SpellKind.log) {
          py = isPlayerTeam
              ? ArenaConstants.riverBottom + 0.45
              : ArenaConstants.riverTop - 0.45;
          px = enemyTower.x;
        }
        return (px, py, 93.0 * skill);
      }
    }
    return null;
  }

  /// Kỹ năng #39: Kiểm tra thời điểm thả Freeze hợp lý (không ném sớm khi quân còn xa tháp)
  static bool isGoodFreezeTiming(
    GameEngine engine,
    double towerX,
    double towerY, {
    required bool isPlayerTeam,
  }) {
    final myTeam = isPlayerTeam ? Team.player : Team.ai;
    for (final u in engine.units) {
      if (u.team == myTeam && !u.isDead && u.distanceTo(towerX, towerY) <= 3.0) {
        return true;
      }
    }
    return false;
  }

  /// Kỹ năng #2 (8 gốc) & #18–26: Tọa độ phòng thủ pro (Kite, Chặn Bandit, Surround, Xoay lưng splash, Hunter áp sát)
  static (double, double)? pickProDefensePoint(
    GameEngine engine,
    List<UnitModel> laneEnemies,
    CardModel card, {
    required bool isPlayerTeam,
    required double skill,
  }) {
    if (laneEnemies.isEmpty || skill < 0.45) return null;
    final sorted = List<UnitModel>.from(laneEnemies)
      ..sort((a, b) => isPlayerTeam ? b.y.compareTo(a.y) : a.y.compareTo(b.y));
    final front = sorted.first;
    final crossed = isPlayerTeam
        ? front.y > ArenaConstants.riverBottom + 0.25
        : front.y < ArenaConstants.riverTop - 0.25;

    // #18: Chặn Bandit sát người (< 2.1 ô) để không kịp tụ Dash bất tử
    if (front.unitCode == 'bandit' &&
        crossed &&
        card.category != CardCategory.ranged &&
        skill >= 0.55) {
      final bx = front.x.clamp(1.4, ArenaConstants.width - 1.4);
      final by = isPlayerTeam
          ? (front.y + 1.0).clamp(ArenaConstants.riverBottom + 0.35, 19.2)
          : (front.y - 1.0).clamp(4.8, ArenaConstants.riverTop - 0.35);
      return (bx, by);
    }

    // #24: Hunter áp sát mặt Tank để ăn đủ 6 viên đạn chùm
    if (card.id == 'hunter' && front.maxHp >= 900 && crossed) {
      final hx = front.x.clamp(1.5, ArenaConstants.width - 1.5);
      final hy = isPlayerTeam
          ? (front.y + 1.1).clamp(ArenaConstants.riverBottom + 0.35, 19.2)
          : (front.y - 1.1).clamp(4.8, ArenaConstants.riverTop - 0.35);
      return (hx, hy);
    }

    // #22: Quây Sparky / Wizard / Musketeer khi dùng bầy đàn
    if (card.isSwarm &&
        crossed &&
        (front.unitCode == 'sparky' ||
            front.unitCode == 'wizard' ||
            front.unitCode == 'musketeer' ||
            front.unitCode == 'firecracker') &&
        skill >= 0.60) {
      return (
        front.x.clamp(1.6, ArenaConstants.width - 1.6),
        isPlayerTeam
            ? front.y.clamp(ArenaConstants.riverBottom + 0.45, 19.2)
            : front.y.clamp(4.8, ArenaConstants.riverTop - 0.45),
      );
    }

    // #19: Tránh thả bầy vào tầm nhảy 2.6–4.2 ô của Mega Knight (ưu tiên trước Kiting)
    if (front.unitCode == 'mega_knight' &&
        crossed &&
        card.category != CardCategory.ranged &&
        card.category != CardCategory.flying) {
      final mx = front.x.clamp(1.5, ArenaConstants.width - 1.5);
      final my = isPlayerTeam
          ? (front.y + 0.85).clamp(ArenaConstants.riverBottom + 0.35, 19.0)
          : (front.y - 0.85).clamp(5.0, ArenaConstants.riverTop - 0.35);
      return (mx, my);
    }

    // #23: Thả tank phụ sau lưng Executioner / Hunter (chỉ khi đã qua cầu ≥ 1.2 ô để đủ chỗ)
    final deepCrossed = isPlayerTeam
        ? front.y >= ArenaConstants.riverBottom + 1.2
        : front.y <= ArenaConstants.riverTop - 1.2;
    if (deepCrossed &&
        !card.isSwarm &&
        card.category == CardCategory.melee &&
        (front.unitCode == 'executioner' || front.unitCode == 'hunter') &&
        skill >= 0.68) {
      final behindY = isPlayerTeam
          ? (front.y - 0.95).clamp(ArenaConstants.riverBottom + 0.3, 18.8)
          : (front.y + 0.95).clamp(5.2, ArenaConstants.riverTop - 0.3);
      return (front.x.clamp(1.4, ArenaConstants.width - 1.4), behindY);
    }

    // #2 gốc: Cross-Lane Kiting — kéo P.E.K.K.A / Prince qua giữa sân (chỉ khi chưa sát tháp Queen)
    final canKiteY = isPlayerTeam ? front.y <= 16.2 : front.y >= 7.8;
    final isKiteable = front.unitCode == 'pekka' ||
        front.unitCode == 'mini_pekka' ||
        front.unitCode == 'prince' ||
        front.unitCode == 'dark_prince' ||
        front.unitCode == 'giant_skeleton' ||
        front.unitCode == 'valkyrie';
    final isKiter = card.id == 'ice_golem' ||
        card.id == 'knight' ||
        card.id == 'guards' ||
        card.id == 'goblin_gang' ||
        card.id == 'bats';
    if (isKiteable && isKiter && crossed && canKiteY && skill >= 0.60) {
      final lane = ArenaConstants.laneOfX(front.x);
      final kiteX = lane == 0 ? 10.6 : 7.4;
      final kiteY = isPlayerTeam ? 14.3 : 9.7;
      return (kiteX, kiteY);
    }

    // #6 gốc: Anti-Spell Spacing cho lính tầm xa (tránh chồng sát tháp Queen hoặc bạn)
    if (card.category == CardCategory.ranged) {
      final queenLeft = engine.findTowerById(isPlayerTeam ? 'p_left' : 'ai_left');
      final queenRight =
          engine.findTowerById(isPlayerTeam ? 'p_right' : 'ai_right');
      final baseX = front.x < ArenaConstants.width / 2 ? 2.4 : 15.6;
      var rx = baseX;
      var ry = isPlayerTeam
          ? (front.y + 3.0).clamp(15.2, 21.8)
          : (front.y - 3.0).clamp(2.2, 8.8);
      for (final q in [queenLeft, queenRight]) {
        if (q == null || q.isDestroyed) continue;
        final d = sqrt(pow(rx - q.x, 2) + pow(ry - q.y, 2));
        if (d < 2.6) {
          rx = q.x < ArenaConstants.width / 2 ? 1.8 : 16.2;
          ry = isPlayerTeam
              ? (q.y - 2.0).clamp(14.5, 20.5)
              : (q.y + 2.0).clamp(3.5, 9.5);
        }
      }
      return (rx, ry);
    }

    return null;
  }

  /// Kỹ năng #17 & #21: Đặt công trình lệch tâm tránh ăn phép đôi & kéo không quân vào giữa sân
  static (double, double) applyBuildingAntiSpell(
    (double, double) pt,
    GameEngine engine, {
    required bool isPlayerTeam,
    required bool hasAirThreat,
  }) {
    var x = pt.$1;
    var y = pt.$2;
    if (hasAirThreat) {
      // Kéo Balloon / Lava Hound vào giữa kill-zone
      x = x * 0.45 + (ArenaConstants.width * 0.5) * 0.55;
    }
    final myTeam = isPlayerTeam ? Team.player : Team.ai;
    for (final t in engine.towers) {
      if (t.team != myTeam || t.isDestroyed || t.type != TowerType.princess) {
        continue;
      }
      final dx = x - t.x;
      final dy = y - t.y;
      final d = sqrt(dx * dx + dy * dy);
      if (d < 3.1 && d > 0.01) {
        x = (t.x + (dx / d) * 3.15).clamp(2.0, ArenaConstants.width - 2.0);
        y = isPlayerTeam
            ? (t.y + (dy / d) * 3.15).clamp(ArenaConstants.riverBottom + 0.45, 19.6)
            : (t.y + (dy / d) * 3.15).clamp(4.4, ArenaConstants.riverTop - 0.45);
      }
    }
    return (x, y);
  }

  /// Kỹ năng #27, #29, #45, #46: Chọn tọa độ tấn công pro (Back-play, Split, King Push, Pocket Play)
  static (double, double)? pickProPushPoint(
    GameEngine engine,
    int lane,
    CardModel card,
    EnemyCycleTracker tracker, {
    required bool isPlayerTeam,
    required double skill,
    required bool isDoubleElixir,
  }) {
    if (skill < 0.45) return null;
    final enemyLeft = engine.findTowerById(isPlayerTeam ? 'ai_left' : 'p_left');
    final enemyRight =
        engine.findTowerById(isPlayerTeam ? 'ai_right' : 'p_right');
    final leftDown = enemyLeft?.isDestroyed ?? false;
    final rightDown = enemyRight?.isDestroyed ?? false;

    // #45: Phá hết 2 Queen → dồn thẳng giữa sân đánh King Tower
    if (leftDown && rightDown) {
      final cx = 9.0 + (lane == 0 ? -0.9 : 0.9);
      final cy = isPlayerTeam
          ? (card.isBuildingHunter ? 9.8 : 11.2)
          : (card.isBuildingHunter ? 14.2 : 12.8);
      if (engine.isValidPlacement(isPlayerTeam ? Team.player : Team.ai, card, cx, cy)) {
        return (cx, cy);
      }
    }

    // #46: Pocket Play — thả thẳng vào góc sân địch mới mở khi đã sập 1 tháp Queen
    if (skill >= 0.65 &&
        (leftDown != rightDown) &&
        (card.id == 'hog_rider' ||
            card.id == 'battle_ram' ||
            card.id == 'royal_giant' ||
            card.id == 'mini_pekka' ||
            card.id == 'bandit' ||
            card.id == 'prince')) {
      final openLeft = leftDown;
      final px = openLeft ? 6.4 : 11.6;
      final py = isPlayerTeam ? 8.8 : 15.2;
      if (engine.isValidPlacement(isPlayerTeam ? Team.player : Team.ai, card, px, py)) {
        return (px, py);
      }
    }

    // #29: Split Push — chia 2 làn sau King Tower khi địch có phép lan nặng
    if (skill >= 0.60 &&
        tracker.enemyHasSplash &&
        (card.id == 'barbarians' ||
            card.id == 'archers' ||
            card.id == 'goblin_gang' ||
            card.id == 'minions' ||
            card.id == 'guards')) {
      return (9.0, isPlayerTeam ? 20.6 : 3.4);
    }

    // #27: Back-play Tank sâu sau King Tower để gom thêm dầu ghép hỗ trợ
    if (skill >= 0.55 &&
        !isDoubleElixir &&
        (card.id == 'golem' ||
            card.id == 'lava_hound' ||
            card.id == 'giant' ||
            card.id == 'pekka' ||
            card.id == 'electro_giant' ||
            card.id == 'mega_knight')) {
      final bx = lane == 0 ? 6.2 : 11.8;
      final by = isPlayerTeam ? 21.4 : 2.6;
      return (bx, by);
    }

    return null;
  }

  /// Kỹ năng #1–16, #28, #31–34, #48–49: Tổng hợp chênh lệch điểm chấm bài pro (không xung đột cứng)
  static double cardScoreDelta({
    required GameEngine engine,
    required CardModel card,
    required EnemyCycleTracker tracker,
    required AiPlaystyle style,
    required double currentElixir,
    required double skill,
    required bool isPlayerTeam,
    required bool isDefense,
    required bool hasTankOnField,
    required bool hasAlliedSiege,
    required bool hasAlliedSurvivorPush,
    required double primaryThreat,
    required bool deckHasSwarm,
    required String? allyIntentCardId,
  }) {
    var delta = 0.0;
    final isLate = engine.isDoubleElixir || engine.phase == MatchPhase.overtime;
    final lead = crownLead(engine, isPlayerTeam: isPlayerTeam);

    // #1: Tránh rò Elixir khi gần đầy (9.5+)
    if (!isDefense && currentElixir >= 9.5) {
      delta += (card.elixir <= 4 ? 22.0 : 12.0) * skill;
    }

    // #2: Nhẫn nhịn 10s đầu — không vội ném Win-Con đắt tiền ở cầu
    if (!isDefense && engine.matchTime < 10.0 && currentElixir < 9.5) {
      if (card.isBuildingHunter && card.elixir >= 4) {
        delta -= 18.0 * skill;
      }
      if (card.elixir <= 2) {
        delta += 10.0 * skill;
      }
    }

    // #4: Hãm nhịp khi dẫn trước tháp
    if (!isDefense && lead > 0 && currentElixir < 7.8) {
      delta -= 14.0 * skill;
    }

    // #5: Đẩy mạnh khi lời dầu ≥ 3.5 Elixir
    if (!isDefense && tracker.elixirAdvantage >= 3.5) {
      delta += (card.isBuildingHunter || card.category == CardCategory.tank
              ? 20.0
              : 10.0) *
          skill;
    }

    // #6: Safe Cycle bằng bài 1–2E
    if (!isDefense &&
        primaryThreat < 0.5 &&
        (card.id == 'ice_spirit' ||
            card.id == 'fire_spirit' ||
            card.id == 'bats')) {
      delta += 12.0 * skill;
    }

    // #8: Giấu bài nặng tới x2 Elixir nếu chưa an toàn
    if (!isDefense &&
        !isLate &&
        currentElixir < 9.5 &&
        (card.id == 'golem' ||
            card.id == 'lava_hound' ||
            card.id == 'electro_giant')) {
      delta -= 16.0 * skill * (style == AiPlaystyle.beatdown ? 0.4 : 1.0);
    }

    // #10: Save the Counter — giữ Valkyrie / Inferno / Log nếu địch có bài khắc chế tương ứng
    if (!isDefense && primaryThreat < 1.0) {
      if (tracker.enemyHasSwarm &&
          (card.id == 'valkyrie' || card.id == 'executioner')) {
        delta -= 14.0 * skill;
      }
      if (tracker.enemyHasHeavy &&
          (card.id == 'inferno_tower' ||
              card.id == 'inferno_dragon' ||
              card.id == 'pekka')) {
        delta -= 18.0 * skill;
      }
    }

    // #11: Bait Probe — tung Goblin Gang / Dart Goblin thăm phép trước khi xả Skarmy
    if (!isDefense && tracker.enemyHasSmallSpell && !tracker.smallSpellOutOfCycle) {
      if (card.id == 'goblin_gang' || card.id == 'dart_goblin') {
        delta += 12.0 * skill;
      } else if (card.id == 'skeleton_army') {
        delta -= 14.0 * skill;
      }
    }

    // #13: Trừng phạt khi địch vừa xả phép nhỏ / Reset / Tank Killer
    if (!isDefense && tracker.smallSpellOutOfCycle && card.isSwarm) {
      delta += 24.0 * skill;
    }
    if (tracker.resetOutOfCycle &&
        (card.id == 'inferno_dragon' ||
            card.id == 'inferno_tower' ||
            card.id == 'prince' ||
            card.id == 'dark_prince')) {
      delta += 20.0 * skill;
    }
    if (!isDefense &&
        tracker.tankKillerOutOfCycle &&
        (card.category == CardCategory.tank || card.id == 'mega_knight')) {
      delta += 22.0 * skill;
    }

    // #14: Tránh chồng bài bay dễ dính Arrows/Zap
    if (!isDefense &&
        deckHasSwarm &&
        tracker.enemyHasSmallSpell &&
        !tracker.smallSpellOutOfCycle &&
        (card.id == 'bats' || card.id == 'minions')) {
      delta -= 9.0 * skill;
    }

    // #15: Giấu Surprise Card (Freeze / Rage / Balloon) tới pha quyết định
    if (!isDefense &&
        !isLate &&
        engine.matchTime < 75.0 &&
        !hasTankOnField &&
        (card.id == 'freeze' || card.id == 'rage')) {
      delta -= 20.0 * skill;
    }

    // #16: Phá nhịp Pump — địch vừa đặt Elixir Collector thì công gấp
    if (!isDefense && tracker.hasRecentPump(engine.matchTime)) {
      if (card.isBuildingHunter || card.id == 'bandit' || card.id == 'prince') {
        delta += 24.0 * skill;
      }
    }

    // #26: Royal Ghost ám sát khi địch đã qua cầu
    if (isDefense && card.id == 'royal_ghost') {
      delta += 12.0 * skill;
    }

    // #31: True Counter-Push — có quân thủ còn > 40% máu đi lên thì ưu tiên bọc Tank / support
    if (!isDefense && hasAlliedSurvivorPush) {
      if (card.category == CardCategory.tank ||
          card.id == 'hog_rider' ||
          card.id == 'battle_ram' ||
          card.id == 'balloon' ||
          card.id == 'ice_golem') {
        delta += 16.0 * skill;
      }
    }

    // #32: Tank & Spank — Tank đang hứng trụ → đẩy Bandit / Mini P.E.K.K.A
    if (!isDefense &&
        hasTankOnField &&
        (card.id == 'bandit' || card.id == 'mini_pekka')) {
      delta += 18.0 * skill;
    }

    // #33: Che vùng mù Mortar / X-Bow (< 3.0 ô)
    if (hasAlliedSiege &&
        (card.id == 'knight' ||
            card.id == 'valkyrie' ||
            card.id == 'ice_golem' ||
            card.id == 'guards')) {
      delta += 26.0 * skill;
    }

    // #34: Lumberjack dẫn trước Tank / Balloon để rơi Rage
    if (!isDefense && hasTankOnField && card.id == 'lumberjack') {
      delta += 20.0 * skill;
    }

    // #48: Phối hợp 2v2 — tránh chọn trùng vai trò với lá đồng đội đang nhô lên
    if (engine.isTwoVsTwo && allyIntentCardId != null) {
      if (allyIntentCardId == card.id) {
        delta -= 24.0 * skill;
      }
    }

    // #49: Thận trọng với Inferno khi địch sẵn Zap/Freeze trên vòng bài
    if (isDefense &&
        tracker.enemyHasReset &&
        !tracker.resetOutOfCycle &&
        (card.id == 'inferno_dragon' || card.id == 'inferno_tower')) {
      delta -= 8.0 * skill;
    }

    return delta;
  }

  /// 8 kỹ năng phối hợp 2v2 (chỉ phản ứng SAU KHI đồng đội đã thả bài xuống sân, không nhìn bài cầm tay)
  static double twoVsTwoScoreDelta({
    required GameEngine engine,
    required CardModel card,
    required Team team,
    required bool isDefense,
    required int targetLane,
    required double primaryThreat,
    required double skill,
    required String? partnerLastCardId,
    required int? partnerLastLane,
    required bool partnerRecentlyPlayed,
  }) {
    if (!engine.isTwoVsTwo) return 0.0;
    var delta = 0.0;

    // Đếm công trình / bầy đàn / lính thủ đồng đội đang ở làn mục tiêu
    var hasAllyBuildingInLane = false;
    var allySwarmCountInLane = 0;
    var hasStrongAllyDefender = false;
    var hasAllyWinConForward = false;
    for (final u in engine.units) {
      if (u.team != team || u.isDead) continue;
      final uLane = ArenaConstants.laneOfX(u.x);
      if (uLane == targetLane) {
        if (u.isBuilding && u.damage > 0.0) hasAllyBuildingInLane = true;
        if (u.isSwarmMember) allySwarmCountInLane++;
        if (!u.isBuilding && u.maxHp >= 450) {
          final isHome = team == Team.player ? u.y >= 12.2 : u.y <= 11.8;
          if (isHome) hasStrongAllyDefender = true;
        }
      }
      final isWinCon = u.cardId == 'hog_rider' ||
          u.cardId == 'battle_ram' ||
          u.cardId == 'balloon' ||
          u.cardId == 'giant' ||
          u.cardId == 'ram_rider' ||
          u.cardId == 'royal_giant';
      if (isWinCon) {
        final forward = team == Team.player ? u.y <= 12.5 : u.y >= 11.5;
        if (forward) hasAllyWinConForward = true;
      }
    }

    // #2v2-1: Phân vai Tank <-> Support sau khi đồng đội vừa thả bài
    if (partnerRecentlyPlayed && partnerLastCardId != null) {
      final partnerIsTank = partnerLastCardId == 'golem' ||
          partnerLastCardId == 'giant' ||
          partnerLastCardId == 'pekka' ||
          partnerLastCardId == 'mega_knight' ||
          partnerLastCardId == 'electro_giant' ||
          partnerLastCardId == 'lava_hound' ||
          partnerLastCardId == 'giant_skeleton';
      final partnerIsSupport = partnerLastCardId == 'wizard' ||
          partnerLastCardId == 'ice_wizard' ||
          partnerLastCardId == 'musketeer' ||
          partnerLastCardId == 'baby_dragon' ||
          partnerLastCardId == 'executioner' ||
          partnerLastCardId == 'firecracker' ||
          partnerLastCardId == 'dart_goblin';
      if (partnerIsTank) {
        if (card.category == CardCategory.ranged ||
            card.category == CardCategory.flying ||
            card.spellKind == SpellKind.rage) {
          delta += 22.0 * skill;
        } else if (card.category == CardCategory.tank ||
            card.id == 'pekka' ||
            card.id == 'mega_knight') {
          delta -= 18.0 * skill;
        }
      } else if (partnerIsSupport && !isDefense) {
        if (card.category == CardCategory.tank ||
            card.id == 'knight' ||
            card.id == 'ice_golem' ||
            card.id == 'pekka') {
          delta += 20.0 * skill;
        }
      }

      // #2v2-6: Combo đôi kinh điển
      if (partnerLastCardId == 'tornado' &&
          (card.id == 'executioner' ||
              card.id == 'wizard' ||
              card.id == 'firecracker' ||
              card.id == 'baby_dragon')) {
        delta += 20.0 * skill;
      } else if (partnerLastCardId == 'lumberjack' &&
          (card.id == 'balloon' ||
              card.id == 'giant' ||
              card.id == 'hog_rider')) {
        delta += 20.0 * skill;
      } else if ((partnerLastCardId == 'electro_giant' ||
              partnerLastCardId == 'golem') &&
          (card.id == 'tornado' || card.id == 'baby_dragon')) {
        delta += 18.0 * skill;
      }

      // #2v2-7: Tránh thả trùng đúng lá đồng đội vừa đánh
      if (partnerLastCardId == card.id) {
        delta -= 24.0 * skill;
      }

      // #2v2-8: Học combo đôi ăn ý (AiMemory.duoSynergyBonus)
      delta += AiMemory.instance.duoScoreFor(partnerLastCardId, card.id) * 0.85;
    }

    // #2v2-2: Không chồng 2 tháp phòng thủ hoặc dồn 2 bầy đàn cùng làn
    if (isDefense && card.isBuilding && hasAllyBuildingInLane) {
      delta -= 34.0 * skill;
    }
    if (card.isSwarm && allySwarmCountInLane >= 3) {
      delta -= 24.0 * skill;
    }

    // #2v2-3: Bảo kê Win-Condition đồng đội bằng phép hỗ trợ
    if (hasAllyWinConForward && card.isSpell) {
      if (card.spellKind == SpellKind.freeze ||
          card.spellKind == SpellKind.rage ||
          card.spellKind == SpellKind.zap ||
          card.spellKind == SpellKind.log ||
          card.spellKind == SpellKind.arrows ||
          card.spellKind == SpellKind.fireball) {
        delta += 18.0 * skill;
      }
    }

    // #2v2-5: Chống Over-defend — đồng đội đã đủ sức thủ làn nhỏ thì giữ dầu
    if (isDefense &&
        primaryThreat < 2.2 &&
        (hasStrongAllyDefender || allySwarmCountInLane >= 3) &&
        !card.isSpell) {
      delta -= 26.0 * skill;
    }

    // Nếu đồng đội vừa đánh làn kia và không phải phòng thủ khẩn -> có thể hỗ trợ đúng làn công của đồng đội
    if (!isDefense &&
        partnerRecentlyPlayed &&
        partnerLastLane != null &&
        partnerLastLane == targetLane) {
      delta += 6.0 * skill;
    }

    return delta;
  }
}
