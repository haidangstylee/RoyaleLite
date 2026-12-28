import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../models/card_model.dart';
import '../models/emote_model.dart';

enum SfxKind {
  uiSelect,
  battleStart,
  deployTank,
  deployMelee,
  deployRanged,
  deploySwarm,
  deployFlying,
  deployPekka,
  hitMelee,
  hitHeavy,
  shotArrow,
  shotCannon,
  chargeDash,
  shieldBreak,
  spellArrows,
  spellFireball,
  spellZap,
  spellFreeze,
  spellRage,
  spellPoison,
  towerDown,
  fanfareAlert,
  matchWin,
  matchLose,
  emoteLaugh,
  emoteCheer,
  emoteAngry,
  emoteCry,
  emoteWow,
  emoteFire,
  emoteCrown,
}

class _SfxSpec {
  final String fileName;
  final int maxPlayers;
  final int cooldownMs;

  const _SfxSpec(
    this.fileName, {
    this.maxPlayers = 1,
    this.cooldownMs = 55,
  });
}

/// Trình phát SFX offline độ trễ thấp bằng AudioPool (audioplayers 6.x).
/// Tương thích iOS 15+, tôn trọng cần gạt im lặng & không ngắt nhạc nền.
class SoundManager {
  SoundManager._();

  static final SoundManager instance = SoundManager._();

  static const Map<SfxKind, _SfxSpec> _specs = {
    SfxKind.uiSelect: _SfxSpec('ui_select.wav', cooldownMs: 40),
    SfxKind.battleStart: _SfxSpec('battle_start.wav', cooldownMs: 300),
    SfxKind.deployTank: _SfxSpec('deploy_tank.wav', cooldownMs: 80),
    SfxKind.deployMelee: _SfxSpec('deploy_melee.wav', cooldownMs: 80),
    SfxKind.deployRanged: _SfxSpec('deploy_ranged.wav', cooldownMs: 80),
    SfxKind.deploySwarm: _SfxSpec('deploy_swarm.wav', cooldownMs: 80),
    SfxKind.deployFlying: _SfxSpec('deploy_flying.wav', cooldownMs: 80),
    SfxKind.deployPekka: _SfxSpec('deploy_pekka.wav', cooldownMs: 120),
    SfxKind.hitMelee: _SfxSpec('hit_melee.wav', maxPlayers: 2, cooldownMs: 130),
    SfxKind.hitHeavy: _SfxSpec('hit_heavy.wav', maxPlayers: 2, cooldownMs: 150),
    SfxKind.shotArrow: _SfxSpec('shot_arrow.wav', maxPlayers: 2, cooldownMs: 120),
    SfxKind.shotCannon:
        _SfxSpec('shot_cannon.wav', maxPlayers: 2, cooldownMs: 185),
    SfxKind.chargeDash: _SfxSpec('charge_dash.wav', cooldownMs: 140),
    SfxKind.shieldBreak: _SfxSpec('shield_break.wav', cooldownMs: 120),
    SfxKind.spellArrows: _SfxSpec('spell_arrows.wav', cooldownMs: 120),
    SfxKind.spellFireball: _SfxSpec('spell_fireball.wav', cooldownMs: 120),
    SfxKind.spellZap: _SfxSpec('spell_zap.wav', cooldownMs: 100),
    SfxKind.spellFreeze: _SfxSpec('spell_freeze.wav', cooldownMs: 160),
    SfxKind.spellRage: _SfxSpec('spell_rage.wav', cooldownMs: 160),
    SfxKind.spellPoison: _SfxSpec('spell_poison.wav', cooldownMs: 160),
    SfxKind.towerDown: _SfxSpec('tower_down.wav', cooldownMs: 250),
    SfxKind.fanfareAlert: _SfxSpec('fanfare_alert.wav', cooldownMs: 250),
    SfxKind.matchWin: _SfxSpec('match_win.wav', cooldownMs: 350),
    SfxKind.matchLose: _SfxSpec('match_lose.wav', cooldownMs: 350),
    SfxKind.emoteLaugh: _SfxSpec('emote_laugh.wav', cooldownMs: 250),
    SfxKind.emoteCheer: _SfxSpec('emote_cheer.wav', cooldownMs: 250),
    SfxKind.emoteAngry: _SfxSpec('emote_angry.wav', cooldownMs: 250),
    SfxKind.emoteCry: _SfxSpec('emote_cry.wav', cooldownMs: 250),
    SfxKind.emoteWow: _SfxSpec('emote_wow.wav', cooldownMs: 250),
    SfxKind.emoteFire: _SfxSpec('emote_fire.wav', cooldownMs: 250),
    SfxKind.emoteCrown: _SfxSpec('emote_crown.wav', cooldownMs: 250),
  };

  final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);
  final Map<SfxKind, AudioPool> _pools = {};
  final Map<SfxKind, int> _lastPlayedMs = {};
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.ambient,
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
          android: const AudioContextAndroid(
            audioFocus: AndroidAudioFocus.none,
            usageType: AndroidUsageType.assistanceSonification,
            contentType: AndroidContentType.sonification,
          ),
        ),
      );
    } catch (_) {}

    for (final entry in _specs.entries) {
      try {
        final pool = await AudioPool.createFromAsset(
          path: 'sfx/${entry.value.fileName}',
          maxPlayers: entry.value.maxPlayers,
        );
        _pools[entry.key] = pool;
      } catch (_) {}
    }
  }

  void toggleEnabled() {
    enabled.value = !enabled.value;
    if (enabled.value) {
      play(SfxKind.uiSelect, volume: 0.65);
    }
  }

  void play(SfxKind kind, {double volume = 0.85}) {
    if (!enabled.value) return;
    final pool = _pools[kind];
    final spec = _specs[kind];
    if (pool == null || spec == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final last = _lastPlayedMs[kind] ?? 0;
    if (now - last < spec.cooldownMs) return;
    _lastPlayedMs[kind] = now;

    _fire(pool, volume.clamp(0.0, 1.0));
  }

  Future<void> _fire(AudioPool pool, double volume) async {
    try {
      await pool.start(volume: volume);
    } catch (_) {}
  }

  void playDeployForCard(CardModel card, {required bool isPlayer}) {
    final vol = isPlayer ? 0.90 : 0.50;
    if (card.id == 'pekka' ||
        card.id == 'royal_giant' ||
        card.id == 'mini_golem') {
      play(SfxKind.deployPekka, volume: vol);
      return;
    }
    if (card.id == 'ice_golem' || card.id == 'ice_wizard') {
      play(SfxKind.spellFreeze, volume: vol * 0.55);
      return;
    }
    switch (card.category) {
      case CardCategory.tank:
        play(SfxKind.deployTank, volume: vol);
        break;
      case CardCategory.melee:
        play(SfxKind.deployMelee, volume: vol);
        break;
      case CardCategory.ranged:
        play(SfxKind.deployRanged, volume: vol);
        break;
      case CardCategory.swarm:
        play(SfxKind.deploySwarm, volume: vol);
        break;
      case CardCategory.flying:
        play(SfxKind.deployFlying, volume: vol);
        break;
      case CardCategory.spell:
        break;
    }
  }

  void playEmote(EmoteKind kind, {bool isPlayer = true}) {
    final vol = isPlayer ? 0.85 : 0.58;
    switch (kind) {
      case EmoteKind.laugh:
        play(SfxKind.emoteLaugh, volume: vol);
        break;
      case EmoteKind.thumbsUp:
      case EmoteKind.gg:
        play(SfxKind.emoteCheer, volume: vol);
        break;
      case EmoteKind.angry:
        play(SfxKind.emoteAngry, volume: vol);
        break;
      case EmoteKind.cry:
        play(SfxKind.emoteCry, volume: vol);
        break;
      case EmoteKind.wow:
        play(SfxKind.emoteWow, volume: vol);
        break;
      case EmoteKind.fire:
        play(SfxKind.emoteFire, volume: vol);
        break;
      case EmoteKind.crown:
        play(SfxKind.emoteCrown, volume: vol);
        break;
    }
  }
}
