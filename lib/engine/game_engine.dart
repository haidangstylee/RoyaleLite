import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../ai/ai_controller.dart';
import '../models/card_catalog.dart';
import '../models/card_model.dart';
import '../models/floating_text_model.dart';
import '../models/game_state.dart';
import '../models/projectile_model.dart';
import '../models/spell_effect_model.dart';
import '../models/tower_model.dart';
import '../models/unit_model.dart';
import 'arena_constants.dart';
import 'deck_manager.dart';
import 'sound_manager.dart';

enum HapticKind { dropCard, towerDown, spellHit, phaseAlert }

class GameEngine extends ChangeNotifier {
  static const int _maxFloatingTexts = 36;
  static const int _maxEffects = 44;

  final AiDifficulty difficulty;
  final List<String> playerDeckIds;
  final void Function(HapticKind kind)? onHaptic;
  final void Function(SfxKind kind, double volume)? onSfx;
  final void Function(CardModel card, bool isPlayer)? onCardDeploySfx;

  final Random _rng = Random();
  late final DeckManager playerDeck;
  late DeckManager aiDeck;
  late final AiController _ai;

  final List<TowerModel> towers = [];
  final List<UnitModel> units = [];
  final List<ProjectileModel> projectiles = [];
  final List<SpellEffectModel> effects = [];
  final List<FloatingTextModel> floatingTexts = [];

  double playerElixir = ArenaConstants.startingElixir;
  double aiElixir = ArenaConstants.startingElixir;
  double remainingSeconds = ArenaConstants.regularDuration;
  double matchTime = 0.0;
  double screenShakeTimer = 0.0;
  double screenShakeIntensity = 0.0;

  MatchPhase phase = MatchPhase.regular;
  MatchResult? result;
  String resultReason = '';
  bool isPaused = false;

  int playerCrowns = 0;
  int aiCrowns = 0;
  int? selectedHandIndex;

  double? previewX;
  double? previewY;

  String? _bannerText;
  double _bannerTimer = 0.0;
  double _hudSyncTimer = 0.0;
  int _nextUid = 1;

  late final ValueNotifier<HudSnapshot> hud;

  GameEngine({
    required this.difficulty,
    required this.playerDeckIds,
    this.onHaptic,
    this.onSfx,
    this.onCardDeploySfx,
  }) {
    playerDeck = DeckManager(playerDeckIds, _rng);
    aiDeck = DeckManager(_pickAiDeckIds(), _rng);
    _ai = AiController(difficulty: difficulty, rng: _rng);
    hud = ValueNotifier<HudSnapshot>(_buildSnapshot());
    _initMatchState();
  }

  bool get isDoubleElixir =>
      phase == MatchPhase.doubleElixir || phase == MatchPhase.overtime;

  List<String> _pickAiDeckIds() {
    if (difficulty == AiDifficulty.hard) {
      return CardCatalog.generateBalancedRandomDeckIds(_rng);
    }
    return CardCatalog.generateRandomDeckIds(_rng);
  }

  void _initMatchState() {
    towers
      ..clear()
      ..addAll(ArenaConstants.createInitialTowers());
    units.clear();
    projectiles.clear();
    effects.clear();
    floatingTexts.clear();

    playerDeck.reset(playerDeckIds, _rng);
    aiDeck.reset(_pickAiDeckIds(), _rng);
    _ai.reset();

    playerElixir = ArenaConstants.startingElixir;
    aiElixir = ArenaConstants.startingElixir;
    remainingSeconds = ArenaConstants.regularDuration;
    matchTime = 0.0;
    screenShakeTimer = 0.0;
    screenShakeIntensity = 0.0;

    phase = MatchPhase.regular;
    result = null;
    resultReason = '';
    isPaused = false;
    playerCrowns = 0;
    aiCrowns = 0;
    selectedHandIndex = null;
    previewX = null;
    previewY = null;
    _hudSyncTimer = 0.0;

    _showBanner('BẮT ĐẦU!', 1.25);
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

  void selectHandIndex(int? index) {
    if (phase == MatchPhase.ended || phase == MatchPhase.tiebreaker) return;
    if (index == selectedHandIndex) {
      selectedHandIndex = null;
      previewX = null;
      previewY = null;
    } else {
      selectedHandIndex = index;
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
    if (x < 0.6 ||
        x > ArenaConstants.width - 0.6 ||
        y < 0.6 ||
        y > ArenaConstants.height - 0.6) {
      return false;
    }

    if (card.isSpell) return true;

    if (team == Team.player) {
      final aiLeft = findTowerById('ai_left');
      final aiRight = findTowerById('ai_right');
      var minY = ArenaConstants.riverBottom + 0.15;
      if (x <= ArenaConstants.width / 2 &&
          aiLeft != null &&
          aiLeft.isDestroyed) {
        minY = ArenaConstants.playerExtendedMinY;
      } else if (x > ArenaConstants.width / 2 &&
          aiRight != null &&
          aiRight.isDestroyed) {
        minY = ArenaConstants.playerExtendedMinY;
      }
      return y >= minY && !_isInsideRiver(x, y);
    } else {
      final pLeft = findTowerById('p_left');
      final pRight = findTowerById('p_right');
      var maxY = ArenaConstants.riverTop - 0.15;
      if (x <= ArenaConstants.width / 2 &&
          pLeft != null &&
          pLeft.isDestroyed) {
        maxY = ArenaConstants.aiExtendedMaxY;
      } else if (x > ArenaConstants.width / 2 &&
          pRight != null &&
          pRight.isDestroyed) {
        maxY = ArenaConstants.aiExtendedMaxY;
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
    if (isPaused ||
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

    _executeCard(Team.player, card, x, y);
    onHaptic?.call(HapticKind.dropCard);
    _emitHudNow();
    notifyListeners();
    return true;
  }

  bool playAiCard(int handIndex, double x, double y) {
    if (isPaused ||
        phase == MatchPhase.ended ||
        phase == MatchPhase.tiebreaker) {
      return false;
    }
    if (handIndex < 0 || handIndex >= 4) return false;
    final card = aiDeck.cardAt(handIndex);
    if (aiElixir < card.elixir) return false;

    final clampedX = x.clamp(1.0, ArenaConstants.width - 1.0);
    final clampedY = card.isSpell
        ? y.clamp(1.0, ArenaConstants.height - 1.0)
        : y.clamp(1.2, ArenaConstants.riverTop - 0.25);

    if (!isValidPlacement(Team.ai, card, clampedX, clampedY)) {
      return false;
    }

    aiElixir -= card.elixir;
    aiDeck.playCardAt(handIndex);
    _executeCard(Team.ai, card, clampedX, clampedY);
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
      radius: max(1.0, card.radius * 1.9),
      color: team == Team.player
          ? const Color(0xFF38BDF8)
          : const Color(0xFFF87171),
      duration: 0.45,
    ));

    var spawnedOffsetIndex = 0;
    final total = card.spawnCount;
    for (final spec in card.spawns) {
      for (var i = 0; i < spec.count; i++) {
        final offset = _spawnOffset(spawnedOffsetIndex, total, spec.radius);
        final ux = (x + offset.$1).clamp(0.7, ArenaConstants.width - 0.7);
        final uy = (y + offset.$2).clamp(0.7, ArenaConstants.height - 0.7);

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
          primaryColor: card.primaryColor,
          secondaryColor: spec.accentColor,
          deployTimer: card.deployTime,
          facingAngle: team == Team.player ? -pi / 2 : pi / 2,
        );
        _pushOutOfTowers(unit);
        units.add(unit);
        spawnedOffsetIndex++;
      }
    }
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

    if (card.spellKind == SpellKind.zap) {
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
        travelDuration: card.spellTravelTime,
      ));
      return;
    }

    if (card.spellKind == SpellKind.arrows) {
      onSfx?.call(SfxKind.spellArrows, team == Team.player ? 0.78 : 0.48);
    }

    projectiles.add(ProjectileModel(
      uid: _nextUid++,
      team: team,
      kind: card.spellKind == SpellKind.arrows
          ? ProjectileKind.spellArrows
          : ProjectileKind.spellFireball,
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
      travelDuration: card.spellTravelTime,
    ));
  }

  void update(double rawDt) {
    if (isPaused || phase == MatchPhase.ended) return;

    final dt = rawDt.clamp(0.0, 0.05);
    matchTime += dt;

    if (screenShakeTimer > 0.0) {
      screenShakeTimer = max(0.0, screenShakeTimer - dt);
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
      _updateElixir(dt);
      _ai.update(dt, this);
    }

    _updateTowers(dt);
    _updateUnits(dt);
    _applyUnitSeparation(dt);
    _processDeaths();
    _updateProjectiles(dt);
    _processDeaths();
    _updateEffects(dt);
    _updateFloatingTexts(dt);

    _hudSyncTimer += dt;
    if (_hudSyncTimer >= 0.08) {
      _hudSyncTimer = 0.0;
      _emitHudNow();
    }

    notifyListeners();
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
      _showBanner('⚡ x2 ELIXIR!', 1.8);
      onHaptic?.call(HapticKind.phaseAlert);
      onSfx?.call(SfxKind.fanfareAlert, 0.85);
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
        _showBanner('OVERTIME!', 2.0);
        onHaptic?.call(HapticKind.phaseAlert);
        onSfx?.call(SfxKind.fanfareAlert, 0.85);
        _emitHudNow();
      } else if (phase == MatchPhase.overtime) {
        phase = MatchPhase.tiebreaker;
        selectedHandIndex = null;
        previewX = null;
        previewY = null;
        _showBanner('TIEBREAKER!', 2.2);
        onHaptic?.call(HapticKind.phaseAlert);
        onSfx?.call(SfxKind.fanfareAlert, 0.90);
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
      t.hp = max(0.0, t.hp - drain);
      t.hitFlashTimer = 0.08;
      if (t.team == Team.player) {
        if (t.hp < lowestPlayerHp) lowestPlayerHp = t.hp;
        if (t.hp <= 0.0) {
          t.isDestroyed = true;
          playerLostTower = true;
          aiCrowns = min(3, aiCrowns + (t.type == TowerType.king ? 3 : 1));
        }
      } else {
        if (t.hp < lowestAiHp) lowestAiHp = t.hp;
        if (t.hp <= 0.0) {
          t.isDestroyed = true;
          aiLostTower = true;
          playerCrowns =
              min(3, playerCrowns + (t.type == TowerType.king ? 3 : 1));
        }
      }
    }

    if (playerLostTower || aiLostTower) {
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
    playerElixir = min(ArenaConstants.maxElixir, playerElixir + baseRate * dt);
    aiElixir = min(
      ArenaConstants.maxElixir,
      aiElixir + baseRate * difficulty.elixirRateMultiplier * dt,
    );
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
      if (tower.stunTimer > 0.0) {
        tower.stunTimer = max(0.0, tower.stunTimer - dt);
        continue;
      }
      if (!tower.isActive) continue;

      if (tower.attackCooldown > 0.0) {
        tower.attackCooldown -= dt;
      }

      final target = _findNearestEnemyUnitForTower(tower);
      if (target != null) {
        tower.turretAngle = atan2(target.y - tower.y, target.x - tower.x);
        if (tower.attackCooldown <= 0.0) {
          tower.attackCooldown = tower.attackInterval;
          tower.recoilTimer = 0.14;
          onSfx?.call(
            SfxKind.shotCannon,
            tower.team == Team.player ? 0.34 : 0.24,
          );
          projectiles.add(ProjectileModel(
            uid: _nextUid++,
            team: tower.team,
            kind: ProjectileKind.towerShot,
            color: tower.team == Team.player
                ? const Color(0xFF93C5FD)
                : const Color(0xFFFCA5A5),
            startX: tower.x,
            startY: tower.y - 0.35,
            targetX: target.x,
            targetY: target.y,
            speed: 14.5,
            damage: tower.damage,
            targetUid: target.uid,
          ));
        }
      }
    }
  }

  void _updateUnits(double dt) {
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
      }

      if (u.knockbackVx.abs() > 0.05 || u.knockbackVy.abs() > 0.05) {
        u.x = (u.x + u.knockbackVx * dt).clamp(0.6, ArenaConstants.width - 0.6);
        u.y =
            (u.y + u.knockbackVy * dt).clamp(0.6, ArenaConstants.height - 0.6);
        final damp = pow(0.04, dt).toDouble();
        u.knockbackVx *= damp;
        u.knockbackVy *= damp;
      }

      if (u.deployTimer > 0.0) {
        u.deployTimer = max(0.0, u.deployTimer - dt);
        continue;
      }

      if (u.stunTimer > 0.0) {
        u.stunTimer = max(0.0, u.stunTimer - dt);
        continue;
      }

      if (u.attackCooldown > 0.0) {
        u.attackCooldown -= dt;
      }

      final targetInfo = _acquireTarget(u);
      if (targetInfo == null) continue;

      final (tx, ty, targetRadius, unitTarget, towerTarget) = targetInfo;
      final dx = tx - u.x;
      final dy = ty - u.y;
      final dist = sqrt(dx * dx + dy * dy);
      u.facingAngle = atan2(dy, dx);

      final attackReach = u.range + targetRadius;
      if (dist <= attackReach) {
        if (u.attackCooldown <= 0.0) {
          u.attackCooldown = u.attackInterval;
          u.attackAnimTimer = 0.22;
          _performUnitAttack(u, unitTarget, towerTarget, tx, ty);
        }
      } else {
        final (moveX, moveY) = _computeMoveDestination(u, tx, ty);
        final mdx = moveX - u.x;
        final mdy = moveY - u.y;
        final mlen = sqrt(mdx * mdx + mdy * mdy);
        if (mlen > 0.01) {
          final step = u.moveSpeed * dt;
          u.x = (u.x + (mdx / mlen) * step)
              .clamp(0.55, ArenaConstants.width - 0.55);
          u.y = (u.y + (mdy / mlen) * step)
              .clamp(0.55, ArenaConstants.height - 0.55);
          u.walkPhase += dt * (u.moveSpeed * 5.2);

          if (u.canJumpRiver &&
              u.y >= ArenaConstants.riverTop - 0.15 &&
              u.y <= ArenaConstants.riverBottom + 0.15 &&
              !ArenaConstants.isOnBridgeX(u.x) &&
              u.riverJumpTimer <= 0.0) {
            u.riverJumpTimer = 0.55;
          }
        }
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
    if (u.isBuildingHunter) {
      final tower = _findNearestEnemyTower(u);
      if (tower == null) return null;
      u.targetUid = null;
      u.targetTowerId = tower.id;
      return (tower.x, tower.y, tower.radius, null, tower);
    }

    if (u.targetUid != null) {
      final locked = _findUnitByUid(u.targetUid!);
      if (locked != null &&
          !locked.isDead &&
          _canTargetUnit(u, locked) &&
          u.distanceTo(locked.x, locked.y) <= max(u.range + 2.0, 6.2)) {
        return (locked.x, locked.y, locked.radius, locked, null);
      }
    }

    final aggroRange = max(u.range + 1.1, 5.6);
    UnitModel? bestUnit;
    var bestUnitDist = double.infinity;

    for (final other in units) {
      if (other.team == u.team || other.isDead) continue;
      if (!_canTargetUnit(u, other)) continue;
      final d = u.distanceTo(other.x, other.y);
      if (d <= aggroRange && d < bestUnitDist) {
        bestUnitDist = d;
        bestUnit = other;
      }
    }

    if (bestUnit != null) {
      u.targetUid = bestUnit.uid;
      u.targetTowerId = null;
      return (bestUnit.x, bestUnit.y, bestUnit.radius, bestUnit, null);
    }

    final tower = _findNearestEnemyTower(u);
    if (tower == null) return null;
    u.targetUid = null;
    u.targetTowerId = tower.id;
    return (tower.x, tower.y, tower.radius, null, tower);
  }

  bool _canTargetUnit(UnitModel attacker, UnitModel target) {
    if (target.isFlying && !attacker.hitsAir) return false;
    return true;
  }

  void _performUnitAttack(
    UnitModel u,
    UnitModel? unitTarget,
    TowerModel? towerTarget,
    double tx,
    double ty,
  ) {
    if (u.isRanged) {
      final kind = u.unitCode == 'archer'
          ? ProjectileKind.arrow
          : u.unitCode == 'goblin_spear'
              ? ProjectileKind.spear
              : u.unitCode == 'baby_dragon'
                  ? ProjectileKind.fireBreath
                  : ProjectileKind.magicOrb;

      if (kind == ProjectileKind.arrow || kind == ProjectileKind.spear) {
        onSfx?.call(SfxKind.shotArrow, u.team == Team.player ? 0.36 : 0.24);
      } else {
        onSfx?.call(SfxKind.shotCannon, u.team == Team.player ? 0.32 : 0.22);
      }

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
        targetUid: unitTarget?.uid,
        targetTowerId: towerTarget?.id,
      ));
      return;
    }

    if (u.isSelfSplash) {
      onSfx?.call(SfxKind.hitHeavy, u.team == Team.player ? 0.48 : 0.32);
      _addEffect(SpellEffectModel(
        kind: EffectKind.ring,
        x: u.x,
        y: u.y,
        radius: u.splashRadius,
        color: const Color(0xFFFB923C),
        duration: 0.28,
      ));
      for (final other in units) {
        if (other.team == u.team || other.isDead) continue;
        if (other.isFlying && !u.hitsAir) continue;
        if (u.distanceTo(other.x, other.y) <= u.splashRadius + other.radius) {
          _damageUnit(other, u.damage, showNumber: true);
        }
      }
      for (final t in towers) {
        if (t.team == u.team || t.isDestroyed) continue;
        if (u.distanceTo(t.x, t.y) <= u.splashRadius + t.radius) {
          _damageTower(t, u.damage);
        }
      }
      return;
    }

    if (unitTarget != null) {
      final isHeavyHit = u.damage >= 120.0;
      onSfx?.call(
        isHeavyHit ? SfxKind.hitHeavy : SfxKind.hitMelee,
        u.team == Team.player ? (isHeavyHit ? 0.46 : 0.32) : 0.22,
      );
      _damageUnit(
        unitTarget,
        u.damage,
        showNumber: u.damage >= 95.0 || !unitTarget.isSwarmMember,
      );
    } else if (towerTarget != null) {
      final isHeavyHit = u.damage >= 120.0;
      onSfx?.call(
        isHeavyHit ? SfxKind.hitHeavy : SfxKind.hitMelee,
        u.team == Team.player ? 0.46 : 0.28,
      );
      _damageTower(towerTarget, u.damage);
    }
  }

  void _applyUnitSeparation(double dt) {
    final len = units.length;
    for (var i = 0; i < len; i++) {
      final a = units[i];
      if (a.isDead) continue;

      for (var j = i + 1; j < len; j++) {
        final b = units[j];
        if (b.isDead || a.movementLayer != b.movementLayer) continue;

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

          a.x = (a.x - nx * push).clamp(0.55, ArenaConstants.width - 0.55);
          a.y = (a.y - ny * push).clamp(0.55, ArenaConstants.height - 0.55);
          b.x = (b.x + nx * push).clamp(0.55, ArenaConstants.width - 0.55);
          b.y = (b.y + ny * push).clamp(0.55, ArenaConstants.height - 0.55);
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
        u.x = (t.x + nx * minDist).clamp(0.55, ArenaConstants.width - 0.55);
        u.y = (t.y + ny * minDist).clamp(0.55, ArenaConstants.height - 0.55);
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
        if (t >= 1.0) {
          p.isDone = true;
          _resolveSpellImpact(p);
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
      _triggerShake(isZap ? 0.14 : 0.25, isZap ? 2.5 : 5.0);
      onSfx?.call(
        isZap ? SfxKind.spellZap : SfxKind.spellFireball,
        p.team == Team.player ? 0.92 : 0.65,
      );
    }
    onHaptic?.call(HapticKind.spellHit);

    for (final u in units) {
      if (u.team == p.team || u.isDead) continue;
      if (u.distanceTo(p.targetX, p.targetY) <= p.splashRadius + u.radius * 0.6) {
        _damageUnit(u, p.damage, showNumber: true);
        if (p.stunDuration > 0.0) {
          u.applyStun(p.stunDuration);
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
        final towerDmg = p.damage * p.crownTowerDamageRatio;
        _damageTower(t, towerDmg);
        if (p.stunDuration > 0.0) {
          t.applyStun(p.stunDuration);
        }
      }
    }
  }

  void _resolveProjectileImpact(ProjectileModel p) {
    if (p.splashRadius > 0.0) {
      _addEffect(SpellEffectModel(
        kind: EffectKind.ring,
        x: p.targetX,
        y: p.targetY,
        radius: p.splashRadius,
        color: p.color,
        duration: 0.25,
      ));
      for (final u in units) {
        if (u.team == p.team || u.isDead) continue;
        if (u.distanceTo(p.targetX, p.targetY) <= p.splashRadius + u.radius) {
          _damageUnit(u, p.damage, showNumber: true);
        }
      }
      for (final t in towers) {
        if (t.team == p.team || t.isDestroyed) continue;
        if (t.distanceTo(p.targetX, p.targetY) <= p.splashRadius + t.radius) {
          _damageTower(t, p.damage);
        }
      }
      return;
    }

    if (p.targetUid != null) {
      final target = _findUnitByUid(p.targetUid!);
      if (target != null && !target.isDead) {
        _damageUnit(
          target,
          p.damage,
          showNumber: p.damage >= 90.0 || !target.isSwarmMember,
        );
      }
    } else if (p.targetTowerId != null) {
      final tower = findTowerById(p.targetTowerId!);
      if (tower != null && !tower.isDestroyed) {
        _damageTower(tower, p.damage);
      }
    }
  }

  void _damageUnit(UnitModel u, double amount, {bool showNumber = false}) {
    if (u.isDead) return;
    u.applyDamage(amount);
    if (showNumber) {
      _addFloatingText(FloatingTextModel(
        text: '-${amount.round()}',
        x: u.x + (_rng.nextDouble() - 0.5) * 0.45,
        y: u.y - u.radius - 0.25,
        color: u.team == Team.ai
            ? const Color(0xFFFEF08A)
            : const Color(0xFFFCA5A5),
        fontSize: amount >= 250 ? 13.5 : 10.5,
      ));
    }
  }

  void _damageTower(TowerModel t, double amount) {
    if (t.isDestroyed) return;
    final wasDestroyed = t.isDestroyed;
    t.applyDamage(amount);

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
    _triggerShake(0.38, 7.5);
    onHaptic?.call(HapticKind.towerDown);
    onSfx?.call(SfxKind.towerDown, 0.95);

    _addFloatingText(FloatingTextModel(
      text: t.type == TowerType.king ? 'K.O.!' : 'THÁP SẬP!',
      x: t.x,
      y: t.y - 0.6,
      color: const Color(0xFFFFFFFF),
      fontSize: 15.0,
      duration: 1.25,
    ));

    final allyKing = findTowerById(t.team == Team.player ? 'p_king' : 'ai_king');
    if (allyKing != null && !allyKing.isDestroyed) {
      allyKing.isActive = true;
    }

    if (t.team == Team.ai) {
      if (t.type == TowerType.king) {
        playerCrowns = 3;
        _finishMatch(MatchResult.playerWin, 'Phá hủy Tháp Vua đối phương!');
        return;
      } else {
        playerCrowns = min(3, playerCrowns + 1);
      }
    } else {
      if (t.type == TowerType.king) {
        aiCrowns = 3;
        _finishMatch(MatchResult.aiWin, 'Tháp Vua đã bị phá hủy!');
        return;
      } else {
        aiCrowns = min(3, aiCrowns + 1);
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

  void _processDeaths() {
    final explosions = <UnitModel>[];
    for (final u in units) {
      if (u.isDead && u.deathDamage > 0.0) {
        explosions.add(u);
      }
    }

    units.removeWhere((u) => u.isDead);

    for (final g in explosions) {
      _addEffect(SpellEffectModel(
        kind: EffectKind.deathBoom,
        x: g.x,
        y: g.y,
        radius: g.deathSplashRadius,
        color: const Color(0xFF38BDF8),
        duration: 0.45,
      ));
      _triggerShake(0.18, 3.8);
      onSfx?.call(SfxKind.spellFireball, 0.72);
      for (final other in units) {
        if (other.team == g.team || other.isDead) continue;
        if (g.distanceTo(other.x, other.y) <=
            g.deathSplashRadius + other.radius) {
          _damageUnit(other, g.deathDamage, showNumber: true);
          other.applyKnockback(g.x, g.y, g.deathKnockback);
        }
      }
      for (final t in towers) {
        if (t.team == g.team || t.isDestroyed) continue;
        if (g.distanceTo(t.x, t.y) <= g.deathSplashRadius + t.radius) {
          _damageTower(t, g.deathDamage * 0.65);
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
    selectedHandIndex = null;
    previewX = null;
    previewY = null;
    _bannerText = matchResult == MatchResult.playerWin
        ? 'CHIẾN THẮNG!'
        : matchResult == MatchResult.aiWin
            ? 'THẤT BẠI!'
            : 'HÒA!';
    onSfx?.call(
      matchResult == MatchResult.playerWin
          ? SfxKind.matchWin
          : matchResult == MatchResult.aiWin
              ? SfxKind.matchLose
              : SfxKind.fanfareAlert,
      0.92,
    );
    _emitHudNow();
  }

  void _triggerShake(double duration, double intensity) {
    if (duration > screenShakeTimer) screenShakeTimer = duration;
    if (intensity > screenShakeIntensity) screenShakeIntensity = intensity;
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

  UnitModel? _findNearestEnemyUnitForTower(TowerModel tower) {
    UnitModel? best;
    var bestDist = double.infinity;
    for (final u in units) {
      if (u.team == tower.team || u.isDead) continue;
      final d = tower.distanceTo(u.x, u.y);
      if (d <= tower.range + u.radius && d < bestDist) {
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

  HudSnapshot _buildSnapshot() {
    return HudSnapshot(
      playerElixir: playerElixir,
      remainingSeconds: remainingSeconds,
      phase: phase,
      isDoubleElixir: isDoubleElixir,
      isPaused: isPaused,
      playerCrowns: playerCrowns,
      aiCrowns: aiCrowns,
      handCardIds: playerDeck.handIds,
      nextCardId: playerDeck.nextCardId,
      selectedHandIndex: selectedHandIndex,
      bannerText: _bannerText,
      result: result,
      resultReason: resultReason,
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
