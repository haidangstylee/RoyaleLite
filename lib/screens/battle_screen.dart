import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../engine/arena_constants.dart';
import '../engine/game_engine.dart';
import '../engine/sound_manager.dart';
import '../engine/storage_service.dart';
import '../models/card_catalog.dart';
import '../models/game_state.dart';
import '../widgets/arena_painter.dart';
import '../widgets/card_slot_widget.dart';
import '../widgets/elixir_bar_widget.dart';
import '../widgets/emote_widgets.dart';
import '../widgets/hud_overlay.dart';
import '../widgets/pause_dialog.dart';
import '../widgets/settings_dialog.dart';
import 'result_screen.dart';

class BattleScreen extends StatefulWidget {
  final GameMode mode;
  final AiDifficulty difficulty;
  final List<String> playerDeckIds;
  final String? preferredAllyId;
  final String? preferredOpponentId;
  final String? preferredOpponent2Id;

  const BattleScreen({
    super.key,
    this.mode = GameMode.oneVsOne,
    required this.difficulty,
    required this.playerDeckIds,
    this.preferredAllyId,
    this.preferredOpponentId,
    this.preferredOpponent2Id,
  });

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final GameEngine _engine;
  late final Ticker _ticker;
  Duration? _lastTick;
  final GlobalKey _arenaKey = GlobalKey();
  Map<String, ui.Image> _cardImages = const {};
  bool _showEmotePicker = false;
  bool _showSettings = false;
  MatchPhase _lastBgmPhase = MatchPhase.regular;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _engine = GameEngine(
      mode: widget.mode,
      difficulty: widget.difficulty,
      playerDeckIds: widget.playerDeckIds,
      preferredAllyId: widget.preferredAllyId,
      preferredOpponentId: widget.preferredOpponentId,
      preferredOpponent2Id: widget.preferredOpponent2Id,
      onHaptic: _handleHaptic,
      onSfx: (kind, vol) => SoundManager.instance.play(kind, volume: vol),
      onCardDeploySfx: (card, isPlayer) =>
          SoundManager.instance.playDeployForCard(card, isPlayer: isPlayer),
      onUnitAttackSfx: (unit, isPlayer, isCharged) => SoundManager.instance
          .playAttackForUnit(unit, isPlayer: isPlayer, isCharged: isCharged),
      onEmoteSfx: (kind, isPlayer) =>
          SoundManager.instance.playEmote(kind, isPlayer: isPlayer),
      onMatchFinished: (entry) => StorageService.instance.recordMatch(
        entry.result,
        entry.playerCrowns,
        historyEntry: entry,
      ),
    );

    _preloadCardPortraits();
    SoundManager.instance.setBgmDucked(false);
    SoundManager.instance.playBgm(BgmTrack.battle);
    SoundManager.instance.play(SfxKind.battleStart, volume: 0.78);
    _ticker = createTicker(_onTick)..start();
  }

  /// Giải mã & cắt tròn sẵn ảnh lính (128×128 sắc nét Retina @2x trên iPhone 6s)
  Future<void> _preloadCardPortraits() async {
    final loaded = <String, ui.Image>{};
    for (final card in CardCatalog.allCards) {
      if (card.isSpell) continue;
      try {
        final data = await rootBundle.load(card.imageAsset);
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(),
          targetWidth: 128,
          targetHeight: 128,
        );
        final frame = await codec.getNextFrame();
        final raw = frame.image;
        final circular = await _clipCircleImage(raw, 128);
        raw.dispose();
        codec.dispose();
        loaded[card.id] = circular;
      } catch (_) {
        // Giữ fallback vector nếu không đọc được ảnh
      }
    }
    if (!mounted) {
      for (final img in loaded.values) {
        img.dispose();
      }
      return;
    }
    setState(() {
      _cardImages = loaded;
    });
  }

  Future<ui.Image> _clipCircleImage(ui.Image src, int size) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final dim = size.toDouble();
    final rect = Rect.fromLTWH(0, 0, dim, dim);
    canvas.clipPath(Path()..addOval(rect));
    canvas.drawImageRect(
      src,
      Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
      rect,
      Paint()..filterQuality = FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    picture.dispose();
    return image;
  }

  void _handleHaptic(HapticKind kind) {
    switch (kind) {
      case HapticKind.dropCard:
        HapticFeedback.lightImpact();
        break;
      case HapticKind.spellHit:
        HapticFeedback.mediumImpact();
        break;
      case HapticKind.towerDown:
        HapticFeedback.heavyImpact();
        break;
      case HapticKind.phaseAlert:
        HapticFeedback.selectionClick();
        break;
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == null) {
      _lastTick = elapsed;
      return;
    }
    final dt = (elapsed - _lastTick!).inMicroseconds / 1000000.0;
    _lastTick = elapsed;
    _engine.update(dt);
    final phase = _engine.phase;
    if (phase != _lastBgmPhase) {
      _lastBgmPhase = phase;
      if (phase == MatchPhase.ended) {
        SoundManager.instance.playBgm(BgmTrack.none);
      } else if (phase == MatchPhase.doubleElixir ||
          phase == MatchPhase.overtime ||
          phase == MatchPhase.tiebreaker) {
        SoundManager.instance.playBgm(BgmTrack.intense);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _engine.setPaused(true);
      SoundManager.instance.pauseBgm();
    } else if (state == AppLifecycleState.resumed) {
      SoundManager.instance.resumeBgm();
    }
  }

  (double, double)? _toArenaCoords(Offset localPosition) {
    final renderBox =
        _arenaKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return null;
    final size = renderBox.size;
    final ax = (localPosition.dx / size.width) * ArenaConstants.width;
    final ay = (localPosition.dy / size.height) * ArenaConstants.height;
    return (ax, ay);
  }

  void _handleArenaTapUp(TapUpDetails details) {
    final selectedIdx = _engine.selectedHandIndex;
    if (selectedIdx == null) return;
    final pos = _toArenaCoords(details.localPosition);
    if (pos == null) return;
    _engine.tryPlayPlayerCard(selectedIdx, pos.$1, pos.$2);
  }

  void _handleArenaPanUpdate(DragUpdateDetails details) {
    if (_engine.selectedHandIndex == null) return;
    final pos = _toArenaCoords(details.localPosition);
    if (pos == null) return;
    _engine.updatePreview(pos.$1, pos.$2);
  }

  void _handleArenaPanEnd(DragEndDetails details) {
    final selectedIdx = _engine.selectedHandIndex;
    final px = _engine.previewX;
    final py = _engine.previewY;
    if (selectedIdx == null || px == null || py == null) return;
    _engine.tryPlayPlayerCard(selectedIdx, px, py);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    for (final img in _cardImages.values) {
      img.dispose();
    }
    _engine.dispose();
    SoundManager.instance.setBgmDucked(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: ValueListenableBuilder<HudSnapshot>(
          valueListenable: _engine.hud,
          builder: (context, snap, _) {
            return Stack(
              children: [
                Column(
                  children: [
                    ValueListenableBuilder<bool>(
                      valueListenable: SoundManager.instance.enabled,
                      builder: (context, soundOn, _) {
                        return HudOverlay(
                          snapshot: snap,
                          difficulty: widget.difficulty,
                          soundEnabled: soundOn,
                          onToggleSound: SoundManager.instance.toggleEnabled,
                          onPauseTap: () {
                            _engine.togglePause();
                            SoundManager.instance
                                .setBgmDucked(_engine.isPaused);
                          },
                        );
                      },
                    ),
                    Expanded(
                      child: Container(
                        color: const Color(0xFF142716),
                        alignment: Alignment.center,
                        child: AspectRatio(
                          aspectRatio:
                              ArenaConstants.width / ArenaConstants.height,
                          child: RepaintBoundary(
                            child: GestureDetector(
                              key: _arenaKey,
                              behavior: HitTestBehavior.opaque,
                              onTapUp: _handleArenaTapUp,
                              onPanStart: (d) {
                                if (_engine.selectedHandIndex == null) return;
                                final pos = _toArenaCoords(d.localPosition);
                                if (pos != null) {
                                  _engine.updatePreview(pos.$1, pos.$2);
                                }
                              },
                              onPanUpdate: _handleArenaPanUpdate,
                              onPanEnd: _handleArenaPanEnd,
                              child: CustomPaint(
                                painter: ArenaPainter(
                                  engine: _engine,
                                  cardImages: _cardImages,
                                ),
                                isComplex: true,
                                willChange: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF4A2E1B), Color(0xFF24140B)],
                        ),
                        border: Border(
                          top: BorderSide(color: Color(0xFFF59E0B), width: 2.2),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 76,
                            child: Row(
                              children: [
                                NextCardWidget(
                                  card: CardCatalog.byId(snap.nextCardId),
                                ),
                                const SizedBox(width: 6),
                                ...List.generate(4, (i) {
                                  final card =
                                      CardCatalog.byId(snap.handCardIds[i]);
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2.5,
                                      ),
                                      child: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 190),
                                        transitionBuilder: (child, anim) =>
                                            ScaleTransition(
                                          scale: CurvedAnimation(
                                            parent: anim,
                                            curve: Curves.easeOutBack,
                                          ),
                                          child: child,
                                        ),
                                        child: CardSlotWidget(
                                          key: ValueKey('${i}_${card.id}'),
                                          card: card,
                                          currentElixir: snap.playerElixir,
                                          isSelected:
                                              snap.selectedHandIndex == i,
                                          isLocked: snap.phase ==
                                              MatchPhase.tiebreaker,
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            SoundManager.instance.play(
                                              SfxKind.uiSelect,
                                              volume: 0.55,
                                            );
                                            _engine.selectHandIndex(i);
                                          },
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  SoundManager.instance
                                      .play(SfxKind.uiSelect, volume: 0.55);
                                  setState(
                                    () => _showEmotePicker = !_showEmotePicker,
                                  );
                                },
                                child: Container(
                                  // Gấp 2× diện tích nút cũ (34×24 = 816 → 48×34 = 1632)
                                  width: 48,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: _showEmotePicker
                                          ? const [
                                              Color(0xFFFDE047),
                                              Color(0xFFF59E0B),
                                            ]
                                          : const [
                                              Color(0xFF334155),
                                              Color(0xFF1E293B),
                                            ],
                                    ),
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(
                                      color: _showEmotePicker
                                          ? Colors.white
                                          : const Color(0xFFFACC15),
                                      width: 1.6,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black54,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.sentiment_satisfied_alt_rounded,
                                    size: 24,
                                    color: _showEmotePicker
                                        ? const Color(0xFF0F172A)
                                        : const Color(0xFFFACC15),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: ElixirBarWidget(
                                  elixir: snap.playerElixir,
                                  isDoubleElixir: snap.isDoubleElixir,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (snap.aiEmote != null)
                  Positioned(
                    top: 60,
                    left: 14,
                    child: EmoteSpeechBubble(
                      emote: snap.aiEmote!,
                      isPlayer: false,
                    ),
                  ),
                if (snap.playerEmote != null)
                  Positioned(
                    bottom: 146,
                    right: 14,
                    child: EmoteSpeechBubble(
                      emote: snap.playerEmote!,
                      isPlayer: true,
                    ),
                  ),
                if (_showEmotePicker && !snap.isPaused && snap.phase != MatchPhase.ended)
                  Positioned(
                    bottom: 136,
                    left: 10,
                    child: EmotePickerPopup(
                      cooldownSeconds: snap.emoteCooldown,
                      onSelect: (kind) {
                        final sent = _engine.triggerPlayerEmote(kind);
                        if (sent) {
                          setState(() => _showEmotePicker = false);
                        }
                      },
                    ),
                  ),
                if (snap.bannerText != null && snap.phase != MatchPhase.ended)
                  Positioned(
                    top: 64,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A).withAlpha(220),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFFFACC15),
                              width: 1.8,
                            ),
                          ),
                          child: Text(
                            snap.bannerText!,
                            style: const TextStyle(
                              color: Color(0xFFFACC15),
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (snap.isPaused &&
                    snap.phase != MatchPhase.ended &&
                    !_showSettings)
                  PauseDialog(
                    onResume: () {
                      _engine.togglePause();
                      SoundManager.instance.setBgmDucked(false);
                    },
                    onOpenSettings: () => setState(() => _showSettings = true),
                    onRestart: () {
                      _lastTick = null;
                      _lastBgmPhase = MatchPhase.regular;
                      SoundManager.instance.setBgmDucked(false);
                      SoundManager.instance.playBgm(BgmTrack.battle);
                      SoundManager.instance
                          .play(SfxKind.battleStart, volume: 0.78);
                      _engine.restartMatch();
                    },
                    onExitHome: () => Navigator.of(context).pop(),
                  ),
                if (_showSettings)
                  SettingsDialog(
                    onClose: () => setState(() => _showSettings = false),
                  ),
                if (snap.phase == MatchPhase.ended && snap.result != null)
                  ResultOverlay(
                    mode: snap.mode,
                    result: snap.result!,
                    reason: snap.resultReason,
                    playerCrowns: snap.playerCrowns,
                    aiCrowns: snap.aiCrowns,
                    difficulty: widget.difficulty,
                    opponentName: snap.opponentName,
                    opponentBadge: snap.opponentBadge,
                    opponentStyle: snap.opponentStyle,
                    aiDeckIds: snap.aiDeckIds,
                    opponent2Name: snap.opponent2Name,
                    opponent2Badge: snap.opponent2Badge,
                    opponent2Style: snap.opponent2Style,
                    ai2DeckIds: snap.ai2DeckIds,
                    allyName: snap.allyName,
                    allyBadge: snap.allyBadge,
                    allyStyle: snap.allyStyle,
                    allyDeckIds: snap.allyDeckIds,
                    onRematch: () {
                      _lastTick = null;
                      _lastBgmPhase = MatchPhase.regular;
                      SoundManager.instance.setBgmDucked(false);
                      SoundManager.instance.playBgm(BgmTrack.battle);
                      SoundManager.instance
                          .play(SfxKind.battleStart, volume: 0.78);
                      _engine.restartMatch();
                    },
                    onExitHome: () => Navigator.of(context).pop(),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
