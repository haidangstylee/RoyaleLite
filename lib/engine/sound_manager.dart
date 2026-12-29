import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../models/card_model.dart';
import '../models/emote_model.dart';
import '../models/unit_model.dart';
import 'storage_service.dart';

enum BgmTrack { none, menu, battle, intense }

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
  shotTower,
  abilityValkyrieSpin,
  abilityWizardFire,
  abilityIceShard,
  abilityDragonBreath,
  abilityBombBoom,
  abilityPekkaSlash,
  abilityDartZip,
  abilityPrinceLance,
  abilityGiantPunch,
  abilityHogHam,
  abilityRoyalCannon,
  abilitySwarmBite,
  abilityMegaClaw,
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
  emoteGg,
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
/// Phân tầng âm lượng rõ: Thẻ bài & Chiêu thức nổi bật > Bắn trụ nhỏ nền.
class SoundManager {
  SoundManager._();

  static final SoundManager instance = SoundManager._();

  static const Map<SfxKind, _SfxSpec> _specs = {
    SfxKind.uiSelect: _SfxSpec('ui_select.wav', cooldownMs: 45),
    SfxKind.battleStart: _SfxSpec('battle_start.wav', cooldownMs: 300),
    SfxKind.deployTank:
        _SfxSpec('deploy_tank.wav', maxPlayers: 2, cooldownMs: 90),
    SfxKind.deployMelee:
        _SfxSpec('deploy_melee.wav', maxPlayers: 2, cooldownMs: 85),
    SfxKind.deployRanged:
        _SfxSpec('deploy_ranged.wav', maxPlayers: 2, cooldownMs: 85),
    SfxKind.deploySwarm:
        _SfxSpec('deploy_swarm.wav', maxPlayers: 1, cooldownMs: 105),
    SfxKind.deployFlying:
        _SfxSpec('deploy_flying.wav', maxPlayers: 2, cooldownMs: 90),
    SfxKind.deployPekka:
        _SfxSpec('deploy_pekka.wav', maxPlayers: 2, cooldownMs: 110),
    SfxKind.hitMelee: _SfxSpec('hit_melee.wav', maxPlayers: 1, cooldownMs: 220),
    SfxKind.hitHeavy: _SfxSpec('hit_heavy.wav', maxPlayers: 2, cooldownMs: 200),
    SfxKind.shotArrow: _SfxSpec('shot_arrow.wav', maxPlayers: 1, cooldownMs: 230),
    SfxKind.shotCannon:
        _SfxSpec('shot_cannon.wav', maxPlayers: 2, cooldownMs: 200),
    // Bắn trụ có cooldown dài và âm lượng nền rất nhỏ để nhường sân cho phép & thẻ bài
    SfxKind.shotTower: _SfxSpec('shot_tower.wav', cooldownMs: 420),
    SfxKind.abilityValkyrieSpin:
        _SfxSpec('ability_valkyrie_spin.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.abilityWizardFire:
        _SfxSpec('ability_wizard_fire.wav', maxPlayers: 2, cooldownMs: 200),
    SfxKind.abilityIceShard:
        _SfxSpec('ability_ice_shard.wav', maxPlayers: 2, cooldownMs: 200),
    SfxKind.abilityDragonBreath:
        _SfxSpec('ability_dragon_breath.wav', maxPlayers: 2, cooldownMs: 210),
    SfxKind.abilityBombBoom:
        _SfxSpec('ability_bomb_boom.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.abilityPekkaSlash:
        _SfxSpec('ability_pekka_slash.wav', maxPlayers: 2, cooldownMs: 230),
    SfxKind.abilityDartZip:
        _SfxSpec('ability_dart_zip.wav', maxPlayers: 1, cooldownMs: 220),
    SfxKind.abilityPrinceLance:
        _SfxSpec('ability_prince_lance.wav', maxPlayers: 2, cooldownMs: 210),
    SfxKind.abilityGiantPunch:
        _SfxSpec('ability_giant_punch.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.abilityHogHam:
        _SfxSpec('ability_hog_ham.wav', maxPlayers: 2, cooldownMs: 210),
    SfxKind.abilityRoyalCannon:
        _SfxSpec('ability_royal_cannon.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.abilitySwarmBite:
        _SfxSpec('ability_swarm_bite.wav', maxPlayers: 1, cooldownMs: 260),
    SfxKind.abilityMegaClaw:
        _SfxSpec('ability_mega_claw.wav', maxPlayers: 2, cooldownMs: 200),
    SfxKind.chargeDash:
        _SfxSpec('charge_dash.wav', maxPlayers: 2, cooldownMs: 150),
    SfxKind.shieldBreak:
        _SfxSpec('shield_break.wav', maxPlayers: 2, cooldownMs: 130),
    SfxKind.spellArrows:
        _SfxSpec('spell_arrows.wav', maxPlayers: 2, cooldownMs: 130),
    SfxKind.spellFireball:
        _SfxSpec('spell_fireball.wav', maxPlayers: 2, cooldownMs: 120),
    SfxKind.spellZap: _SfxSpec('spell_zap.wav', maxPlayers: 2, cooldownMs: 120),
    SfxKind.spellFreeze:
        _SfxSpec('spell_freeze.wav', maxPlayers: 2, cooldownMs: 160),
    SfxKind.spellRage:
        _SfxSpec('spell_rage.wav', maxPlayers: 2, cooldownMs: 160),
    SfxKind.spellPoison:
        _SfxSpec('spell_poison.wav', maxPlayers: 2, cooldownMs: 160),
    SfxKind.towerDown: _SfxSpec('tower_down.wav', cooldownMs: 250),
    SfxKind.fanfareAlert: _SfxSpec('fanfare_alert.wav', cooldownMs: 250),
    SfxKind.matchWin: _SfxSpec('match_win.wav', cooldownMs: 350),
    SfxKind.matchLose: _SfxSpec('match_lose.wav', cooldownMs: 350),
    SfxKind.emoteLaugh: _SfxSpec('emote_laugh.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.emoteCheer: _SfxSpec('emote_cheer.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.emoteGg: _SfxSpec('emote_gg.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.emoteAngry: _SfxSpec('emote_angry.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.emoteCry: _SfxSpec('emote_cry.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.emoteWow: _SfxSpec('emote_wow.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.emoteFire: _SfxSpec('emote_fire.wav', maxPlayers: 2, cooldownMs: 220),
    SfxKind.emoteCrown: _SfxSpec('emote_crown.wav', maxPlayers: 2, cooldownMs: 220),
  };

  final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);
  final ValueNotifier<bool> bgmEnabled = ValueNotifier<bool>(true);
  final ValueNotifier<double> sfxVolume = ValueNotifier<double>(0.90);
  final ValueNotifier<double> bgmVolume = ValueNotifier<double>(0.30);
  final Map<SfxKind, AudioPool> _pools = {};
  final Map<SfxKind, int> _lastPlayedMs = {};
  AudioPlayer? _bgmPlayer;
  BgmTrack _currentBgm = BgmTrack.none;
  String _currentBgmFile = '';
  int _bgmGen = 0;
  bool _bgmDucked = false;
  bool _bgmPausedByMatch = false;
  bool _initialized = false;

  bool get isAnyAudioOn => enabled.value || bgmEnabled.value;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    bgmVolume.value = StorageService.instance.bgmVolume;
    sfxVolume.value = StorageService.instance.sfxVolume;
    bgmEnabled.value = StorageService.instance.bgmEnabled;
    enabled.value = StorageService.instance.sfxEnabled;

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

    try {
      _bgmPlayer = AudioPlayer()..setReleaseMode(ReleaseMode.loop);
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

    if (_currentBgmFile.isNotEmpty) {
      await _startBgmFile(_currentBgmFile);
    } else if (_currentBgm != BgmTrack.none) {
      await _startBgmInternal(_currentBgm);
    }
  }

  static const Set<String> _arenaBgmIds = {
    'royal_meadow',
    'frozen_peak',
    'desert_oasis',
    'volcano_lava',
    'sakura_grove',
    'moonlit_swamp',
    'autumn_woods',
    'jade_temple',
    'tropical_beach',
    'crystal_dusk',
  };

  double get _effectiveBgmVolume {
    if (!bgmEnabled.value) return 0.0;
    return (bgmVolume.value * (_bgmDucked ? 0.35 : 1.0)).clamp(0.0, 1.0);
  }

  /// Phát nhạc nền riêng theo từng khung cảnh trong 10 đấu trường
  Future<void> playArenaBgm(String arenaThemeId) async {
    _bgmPausedByMatch = false;
    final file = _arenaBgmIds.contains(arenaThemeId)
        ? 'bgm/bgm_arena_$arenaThemeId.wav'
        : 'bgm/bgm_battle.wav';
    if (_currentBgm == BgmTrack.battle && _currentBgmFile == file) {
      if (bgmEnabled.value && _bgmPlayer?.state != PlayerState.playing) {
        await _startBgmFile(file);
      }
      return;
    }
    _currentBgm = BgmTrack.battle;
    _currentBgmFile = file;
    await _startBgmFile(file);
  }

  Future<void> playBgm(BgmTrack track) async {
    _bgmPausedByMatch = false;
    if (track == BgmTrack.none) {
      _currentBgm = BgmTrack.none;
      _currentBgmFile = '';
      _bgmGen++;
      try {
        await _bgmPlayer?.stop();
      } catch (_) {}
      return;
    }
    final file = switch (track) {
      BgmTrack.menu => 'bgm/bgm_menu.wav',
      BgmTrack.battle => 'bgm/bgm_battle.wav',
      BgmTrack.intense => 'bgm/bgm_intense.wav',
      BgmTrack.none => '',
    };
    if (_currentBgm == track && _currentBgmFile == file) return;
    _currentBgm = track;
    _currentBgmFile = file;
    await _startBgmFile(file);
  }

  Future<void> _startBgmInternal(BgmTrack track) async {
    final file = switch (track) {
      BgmTrack.menu => 'bgm/bgm_menu.wav',
      BgmTrack.battle => 'bgm/bgm_battle.wav',
      BgmTrack.intense => 'bgm/bgm_intense.wav',
      BgmTrack.none => '',
    };
    if (file.isEmpty) return;
    _currentBgmFile = file;
    await _startBgmFile(file);
  }

  Future<void> _startBgmFile(String file) async {
    final player = _bgmPlayer;
    if (player == null || file.isEmpty) return;
    final gen = ++_bgmGen;
    try {
      await player.stop();
      if (gen != _bgmGen) return;
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_effectiveBgmVolume);
      if (gen != _bgmGen) return;
      if (bgmEnabled.value && bgmVolume.value > 0.001) {
        await player.play(AssetSource(file), volume: _effectiveBgmVolume);
      }
    } catch (_) {}
  }

  void setBgmDucked(bool ducked) {
    _bgmDucked = ducked;
    _applyBgmVolume();
  }

  void pauseBgm() {
    try {
      _bgmPlayer?.pause();
    } catch (_) {}
  }

  void pauseMatchBgm() {
    _bgmPausedByMatch = true;
    pauseBgm();
  }

  void resumeMatchBgm() {
    _bgmPausedByMatch = false;
    resumeBgm();
  }

  void resumeBgm() {
    if (_bgmPausedByMatch || !bgmEnabled.value || _currentBgm == BgmTrack.none) {
      return;
    }
    final player = _bgmPlayer;
    if (player == null) return;
    try {
      if (player.state == PlayerState.paused) {
        player.resume();
        _applyBgmVolume();
      } else if (player.state != PlayerState.playing &&
          _currentBgmFile.isNotEmpty) {
        _startBgmFile(_currentBgmFile);
      } else {
        _applyBgmVolume();
      }
    } catch (_) {
      if (_currentBgmFile.isNotEmpty) {
        _startBgmFile(_currentBgmFile);
      }
    }
  }

  void toggleBgm() {
    bgmEnabled.value = !bgmEnabled.value;
    if (bgmEnabled.value) {
      if (!_bgmPausedByMatch) {
        if (_currentBgmFile.isNotEmpty) {
          _startBgmFile(_currentBgmFile);
        } else if (_currentBgm != BgmTrack.none) {
          _startBgmInternal(_currentBgm);
        }
      }
    } else {
      _bgmGen++;
      try {
        _bgmPlayer?.stop();
      } catch (_) {}
    }
    _persistAudio();
  }

  /// Tắt/bật toàn bộ cả nhạc nền (BGM) lẫn hiệu ứng (SFX) từ nút loa trên HUD trận đấu
  void toggleMasterMute() {
    if (isAnyAudioOn) {
      enabled.value = false;
      bgmEnabled.value = false;
      _bgmGen++;
      try {
        _bgmPlayer?.stop();
      } catch (_) {}
    } else {
      enabled.value = true;
      bgmEnabled.value = true;
      if (!_bgmPausedByMatch) {
        if (_currentBgmFile.isNotEmpty) {
          _startBgmFile(_currentBgmFile);
        } else if (_currentBgm != BgmTrack.none) {
          _startBgmInternal(_currentBgm);
        }
      }
      play(SfxKind.uiSelect, volume: 0.72);
    }
    _persistAudio();
  }

  void setBgmVolume(double v) {
    final clamped = v.clamp(0.0, 1.0);
    bgmVolume.value = clamped;
    if (clamped > 0.001 && !bgmEnabled.value) {
      bgmEnabled.value = true;
      if (!_bgmPausedByMatch) {
        if (_currentBgmFile.isNotEmpty) {
          _startBgmFile(_currentBgmFile);
        } else if (_currentBgm != BgmTrack.none) {
          _startBgmInternal(_currentBgm);
        }
      }
    } else if (clamped > 0.001 &&
        !_bgmPausedByMatch &&
        _bgmPlayer?.state != PlayerState.playing &&
        _currentBgmFile.isNotEmpty) {
      _startBgmFile(_currentBgmFile);
    }
    _applyBgmVolume();
    _persistAudio();
  }

  void _applyBgmVolume() {
    try {
      _bgmPlayer?.setVolume(_effectiveBgmVolume);
    } catch (_) {}
  }

  void setSfxVolume(double v) {
    final clamped = v.clamp(0.0, 1.0);
    sfxVolume.value = clamped;
    if (clamped > 0.001 && !enabled.value) {
      enabled.value = true;
    }
    _persistAudio();
  }

  void toggleEnabled() {
    enabled.value = !enabled.value;
    if (enabled.value) {
      play(SfxKind.uiSelect, volume: 0.72);
    }
    _persistAudio();
  }

  void _persistAudio() {
    StorageService.instance.saveAudio(
      bgmVol: bgmVolume.value,
      sfxVol: sfxVolume.value,
      bgmOn: bgmEnabled.value,
      sfxOn: enabled.value,
    );
  }

  void play(SfxKind kind, {double volume = 0.85}) {
    if (!enabled.value || sfxVolume.value <= 0.001) return;
    final pool = _pools[kind];
    final spec = _specs[kind];
    if (pool == null || spec == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final last = _lastPlayedMs[kind] ?? 0;
    if (now - last < spec.cooldownMs) return;
    _lastPlayedMs[kind] = now;

    _fire(pool, (volume * sfxVolume.value).clamp(0.0, 1.0));
  }

  Future<void> _fire(AudioPool pool, double volume) async {
    try {
      await pool.start(volume: volume);
    } catch (_) {}
  }

  void playDeployForCard(CardModel card, {required bool isPlayer}) {
    // Tầng 3: Thả bài (rõ nhịp tay, không lấn cao trào)
    final vol = isPlayer ? 0.80 : 0.50;
    if (card.id == 'pekka' ||
        card.id == 'royal_giant' ||
        card.id == 'mini_golem') {
      play(SfxKind.deployPekka, volume: isPlayer ? 0.84 : 0.54);
      return;
    }
    if (card.id == 'ice_golem' || card.id == 'ice_wizard') {
      play(SfxKind.spellFreeze, volume: vol * 0.72);
      return;
    }
    if (card.id == 'wizard' || card.id == 'baby_dragon') {
      play(SfxKind.abilityWizardFire, volume: vol * 0.78);
      return;
    }
    if (card.id == 'prince' || card.id == 'dark_prince') {
      play(SfxKind.chargeDash, volume: vol * 0.78);
      return;
    }
    switch (card.category) {
      case CardCategory.tank:
        play(SfxKind.deployTank, volume: isPlayer ? 0.84 : 0.52);
        break;
      case CardCategory.melee:
        play(SfxKind.deployMelee, volume: 0.78 * (isPlayer ? 1.0 : 0.64));
        break;
      case CardCategory.ranged:
        play(SfxKind.deployRanged, volume: 0.76 * (isPlayer ? 1.0 : 0.64));
        break;
      case CardCategory.swarm:
        play(SfxKind.deploySwarm, volume: 0.76 * (isPlayer ? 1.0 : 0.62));
        break;
      case CardCategory.flying:
        play(SfxKind.deployFlying, volume: 0.76 * (isPlayer ? 1.0 : 0.62));
        break;
      case CardCategory.spell:
        break;
      case CardCategory.building:
        play(SfxKind.deployTank, volume: isPlayer ? 0.76 : 0.48);
        break;
    }
  }

  /// Tầng 4: Âm thanh chiêu thức & đòn đánh lính (mix 5 tầng chuẩn, không lấn phép/sập tháp)
  void playAttackForUnit(
    UnitModel u, {
    required bool isPlayer,
    required bool isCharged,
  }) {
    final scale = isPlayer ? 1.0 : 0.62;
    if (isCharged) {
      // Đột kích x2 là chiêu đặc biệt (Tầng 2)
      play(SfxKind.abilityPrinceLance, volume: 0.82 * scale);
      return;
    }
    switch (u.unitCode) {
      case 'valkyrie':
      case 'dark_prince':
        play(SfxKind.abilityValkyrieSpin, volume: 0.58 * scale);
        break;
      case 'wizard':
        play(SfxKind.abilityWizardFire, volume: 0.52 * scale);
        break;
      case 'ice_wizard':
        play(SfxKind.abilityIceShard, volume: 0.50 * scale);
        break;
      case 'baby_dragon':
        play(SfxKind.abilityDragonBreath, volume: 0.50 * scale);
        break;
      case 'bomber':
      case 'balloon':
        play(SfxKind.abilityBombBoom, volume: 0.60 * scale);
        break;
      case 'pekka':
      case 'mini_pekka':
        play(SfxKind.abilityPekkaSlash, volume: 0.64 * scale);
        break;
      case 'dart_goblin':
        play(SfxKind.abilityDartZip, volume: 0.30 * scale);
        break;
      case 'prince':
      case 'battle_ram':
        play(SfxKind.abilityPrinceLance, volume: 0.56 * scale);
        break;
      case 'giant':
      case 'mini_golem':
      case 'ice_golem':
        play(SfxKind.abilityGiantPunch, volume: 0.50 * scale);
        break;
      case 'hog_rider':
        play(SfxKind.abilityHogHam, volume: 0.58 * scale);
        break;
      case 'royal_giant':
        play(SfxKind.abilityRoyalCannon, volume: 0.62 * scale);
        break;
      case 'mega_minion':
        play(SfxKind.abilityMegaClaw, volume: 0.46 * scale);
        break;
      case 'skeleton':
      case 'bat':
      case 'goblin_stab':
        play(SfxKind.abilitySwarmBite, volume: 0.26 * scale);
        break;
      case 'archer':
      case 'goblin_spear':
        play(SfxKind.shotArrow, volume: 0.32 * scale);
        break;
      case 'musketeer':
        play(SfxKind.shotCannon, volume: 0.48 * scale);
        break;
      case 'minion':
        play(SfxKind.abilityMegaClaw, volume: 0.24 * scale);
        break;
      default:
        play(
          u.damage >= 120 ? SfxKind.hitHeavy : SfxKind.hitMelee,
          volume: (u.damage >= 120 ? 0.50 : 0.38) * scale,
        );
    }
  }

  void playEmote(EmoteKind kind, {bool isPlayer = true}) {
    final vol = isPlayer ? 0.90 : 0.62;
    switch (kind) {
      case EmoteKind.laugh:
        play(SfxKind.emoteLaugh, volume: vol);
        break;
      case EmoteKind.thumbsUp:
        play(SfxKind.emoteCheer, volume: vol);
        break;
      case EmoteKind.gg:
        play(SfxKind.emoteGg, volume: vol);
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
