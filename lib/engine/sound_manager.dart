import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../models/card_model.dart';

enum SfxKind {
  uiSelect,
  battleStart,
  deployTank,
  deployMelee,
  deployRanged,
  deploySwarm,
  deployFlying,
  hitMelee,
  hitHeavy,
  shotArrow,
  shotCannon,
  spellArrows,
  spellFireball,
  spellZap,
  towerDown,
  fanfareAlert,
  matchWin,
  matchLose,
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
    SfxKind.hitMelee: _SfxSpec('hit_melee.wav', maxPlayers: 2, cooldownMs: 130),
    SfxKind.hitHeavy: _SfxSpec('hit_heavy.wav', maxPlayers: 2, cooldownMs: 150),
    SfxKind.shotArrow: _SfxSpec('shot_arrow.wav', maxPlayers: 2, cooldownMs: 120),
    SfxKind.shotCannon:
        _SfxSpec('shot_cannon.wav', maxPlayers: 2, cooldownMs: 185),
    SfxKind.spellArrows: _SfxSpec('spell_arrows.wav', cooldownMs: 120),
    SfxKind.spellFireball: _SfxSpec('spell_fireball.wav', cooldownMs: 120),
    SfxKind.spellZap: _SfxSpec('spell_zap.wav', cooldownMs: 100),
    SfxKind.towerDown: _SfxSpec('tower_down.wav', cooldownMs: 250),
    SfxKind.fanfareAlert: _SfxSpec('fanfare_alert.wav', cooldownMs: 250),
    SfxKind.matchWin: _SfxSpec('match_win.wav', cooldownMs: 350),
    SfxKind.matchLose: _SfxSpec('match_lose.wav', cooldownMs: 350),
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
    } catch (_) {
      // Bỏ qua nếu môi trường test không hỗ trợ audio session
    }

    for (final entry in _specs.entries) {
      try {
        final pool = await AudioPool.createFromAsset(
          path: 'sfx/${entry.value.fileName}',
          maxPlayers: entry.value.maxPlayers,
        );
        _pools[entry.key] = pool;
      } catch (_) {
        // Không làm crash game nếu thiếu 1 sound
      }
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
    } catch (_) {
      // Bỏ qua lỗi phát audio tạm thời
    }
  }

  void playDeployForCard(CardModel card, {required bool isPlayer}) {
    final vol = isPlayer ? 0.90 : 0.50;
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
        // Spell xử lý riêng (Arrows khi phóng, Fireball/Zap khi nổ trúng đích)
        break;
    }
  }
}
