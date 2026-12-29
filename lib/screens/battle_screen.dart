import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../engine/arena_constants.dart';
import '../engine/game_engine.dart';
import '../engine/sound_manager.dart';
import '../engine/storage_service.dart';
import '../models/card_catalog.dart';
import '../models/card_model.dart';
import '../models/game_state.dart';
import '../models/player_banner.dart';
import '../models/tower_skin.dart';
import '../widgets/arena_painter.dart';
import '../widgets/battle_banner_widget.dart';
import '../widgets/card_art_view.dart';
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
  final GlobalKey _stackKey = GlobalKey();
  bool _showEmotePicker = false;
  bool _showSettings = false;
  double _spectatorSpeed = 1.0;
  int? _draggingHandIndex;
  Offset? _dragStackPos;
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
      playerQueenMode: StorageService.instance.playerQueenMode,
      opponentQueenMode: StorageService.instance.opponentQueenMode,
      onHaptic: _handleHaptic,
      onSfx: (kind, vol) => SoundManager.instance.play(kind, volume: vol),
      onCardDeploySfx: (card, isPlayer) =>
          SoundManager.instance.playDeployForCard(card, isPlayer: isPlayer),
      onUnitAttackSfx: (unit, isPlayer, isCharged) => SoundManager.instance
          .playAttackForUnit(unit, isPlayer: isPlayer, isCharged: isCharged),
      onMatchFinished: (entry) => StorageService.instance.recordMatch(
        entry.result,
        entry.playerCrowns,
        historyEntry: entry,
      ),
    );

    SoundManager.instance.setBgmDucked(false);
    SoundManager.instance.playArenaBgm(_engine.arenaTheme.id);
    SoundManager.instance.play(SfxKind.battleStart, volume: 0.78);
    _ticker = createTicker(_onTick)..start();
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
    final rawDt = (elapsed - _lastTick!).inMicroseconds / 1000000.0;
    _lastTick = elapsed;
    final scaledDt =
        widget.mode == GameMode.aiVsAi ? rawDt * _spectatorSpeed : rawDt;
    if (scaledDt > 0.045 && widget.mode == GameMode.aiVsAi) {
      _engine.update(scaledDt * 0.5);
      _engine.update(scaledDt * 0.5);
    } else {
      _engine.update(scaledDt);
    }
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
      SoundManager.instance.pauseMatchBgm();
    } else if (state == AppLifecycleState.resumed && !_engine.isPaused) {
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

  (double, double)? _globalToArenaCoords(Offset globalPos) {
    final renderBox =
        _arenaKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return null;
    // Lệch nhẹ lên trên 22pt để ngón tay không che vị trí thả bài
    final local = renderBox.globalToLocal(globalPos - const Offset(0, 22));
    if (local.dx < 0 ||
        local.dy < 0 ||
        local.dx > renderBox.size.width ||
        local.dy > renderBox.size.height) {
      return null;
    }
    final ax = (local.dx / renderBox.size.width) * ArenaConstants.width;
    final ay = (local.dy / renderBox.size.height) * ArenaConstants.height;
    return (ax, ay);
  }

  void _updateDragGhost(Offset globalPos) {
    final stackBox =
        _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || !stackBox.hasSize) return;
    setState(() {
      _dragStackPos = stackBox.globalToLocal(globalPos - const Offset(0, 26));
    });
  }

  void _handleCardDragStart(int i, DragStartDetails d) {
    if (_engine.phase == MatchPhase.ended ||
        _engine.phase == MatchPhase.tiebreaker) {
      return;
    }
    final card = _engine.playerDeck.cardAt(i);
    if (_engine.playerElixir < card.elixir) return;
    HapticFeedback.selectionClick();
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.50);
    _draggingHandIndex = i;
    _engine.selectHandIndex(i);
    _updateDragGhost(d.globalPosition);
    final pos = _globalToArenaCoords(d.globalPosition);
    if (pos != null) {
      _engine.updatePreview(pos.$1, pos.$2);
    } else {
      _engine.updatePreview(null, null);
    }
  }

  void _handleCardDragUpdate(int i, DragUpdateDetails d) {
    if (_draggingHandIndex != i) return;
    _updateDragGhost(d.globalPosition);
    final pos = _globalToArenaCoords(d.globalPosition);
    if (pos != null) {
      _engine.updatePreview(pos.$1, pos.$2);
    } else {
      _engine.updatePreview(null, null);
    }
  }

  void _handleCardDragEnd(int i, DragEndDetails d) {
    if (_draggingHandIndex != i) return;
    final px = _engine.previewX;
    final py = _engine.previewY;
    setState(() {
      _draggingHandIndex = null;
      _dragStackPos = null;
    });
    if (px != null && py != null) {
      final (snapX, snapY) = ArenaConstants.snapToTile(px, py);
      final played = _engine.tryPlayPlayerCard(i, snapX, snapY);
      if (!played) {
        _engine.updatePreview(null, null);
      }
    } else {
      _engine.selectHandIndex(null);
    }
  }

  void _handleCardDragCancel() {
    if (_draggingHandIndex == null) return;
    setState(() {
      _draggingHandIndex = null;
      _dragStackPos = null;
    });
    _engine.updatePreview(null, null);
  }

  void _handleArenaTapUp(TapUpDetails details) {
    final selectedIdx = _engine.selectedHandIndex;
    if (selectedIdx == null) return;
    final pos = _toArenaCoords(details.localPosition);
    if (pos == null) return;
    final (snapX, snapY) = ArenaConstants.snapToTile(pos.$1, pos.$2);
    _engine.tryPlayPlayerCard(selectedIdx, snapX, snapY);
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
    final (snapX, snapY) = ArenaConstants.snapToTile(px, py);
    _engine.tryPlayPlayerCard(selectedIdx, snapX, snapY);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _engine.dispose();
    SoundManager.instance.setBgmDucked(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: ValueListenableBuilder<bool>(
        valueListenable: StorageService.instance.fullScreenNotifier,
        builder: (context, fullOn, _) {
          return SafeArea(
            top: !fullOn,
            bottom: !fullOn,
            child: ValueListenableBuilder<HudSnapshot>(
              valueListenable: _engine.hud,
              builder: (context, snap, _) {
            return Stack(
              key: _stackKey,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListenableBuilder(
                      listenable: Listenable.merge([
                        SoundManager.instance.enabled,
                        SoundManager.instance.bgmEnabled,
                      ]),
                      builder: (context, _) {
                        return HudOverlay(
                          snapshot: snap,
                          difficulty: widget.difficulty,
                          soundEnabled: SoundManager.instance.isAnyAudioOn,
                          onToggleSound: SoundManager.instance.toggleMasterMute,
                          onPauseTap: () {
                            _engine.togglePause();
                            if (_engine.isPaused) {
                              SoundManager.instance.pauseMatchBgm();
                            } else {
                              SoundManager.instance.resumeMatchBgm();
                            }
                          },
                        );
                      },
                    ),
                    // Mở rộng sân đấu 100% full-bleed (Stack ở AI vs AI để thẻ nhô xuống của AI Đỏ nổi lên trên sân)
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            top: snap.mode == GameMode.aiVsAi ? 36.0 : 0.0,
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
                                  size: Size.infinite,
                                  painter: ArenaPainter(
                                    engine: _engine,
                                    playerTowerSkin: TowerSkinCatalog.byId(
                                      StorageService.instance.playerTowerSkinId,
                                    ),
                                    opponentTowerSkin: TowerSkinCatalog.byId(
                                      StorageService
                                          .instance.opponentTowerSkinId,
                                    ),
                                  ),
                                  isComplex: true,
                                  willChange: true,
                                ),
                              ),
                            ),
                          ),
                          if (snap.mode == GameMode.aiVsAi)
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: _AiHandStrip(
                                title:
                                    '${snap.opponentBadge} ${snap.opponentName}',
                                elixir: snap.aiElixir,
                                handCardIds: snap.aiHandCardIds,
                                nextCardId: snap.aiNextCardId,
                                selectedHandIndex: snap.aiIntentHandIndex,
                                accent: const Color(0xFFEF4444),
                                isTop: true,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (snap.mode == GameMode.twoVsTwo)
                      _AiHandStrip(
                        title: '${snap.allyBadge} ${snap.allyName}',
                        elixir: snap.allyElixir,
                        handCardIds: snap.allyHandCardIds,
                        nextCardId: snap.allyNextCardId,
                        selectedHandIndex: snap.allyIntentHandIndex,
                        accent: const Color(0xFF38BDF8),
                        isTop: false,
                      ),
                    if (snap.mode == GameMode.aiVsAi)
                      _SpectatorBottomTray(
                        title: '${snap.allyBadge} ${snap.allyName}',
                        elixir: snap.allyElixir,
                        isDoubleElixir: snap.isDoubleElixir,
                        handCardIds: snap.allyHandCardIds,
                        nextCardId: snap.allyNextCardId,
                        selectedHandIndex: snap.allyIntentHandIndex,
                        speed: _spectatorSpeed,
                        onToggleSpeed: () {
                          HapticFeedback.selectionClick();
                          SoundManager.instance
                              .play(SfxKind.uiSelect, volume: 0.55);
                          setState(() {
                            _spectatorSpeed =
                                _spectatorSpeed >= 1.5 ? 1.0 : 2.0;
                          });
                        },
                      )
                    else
                      Container(
                        padding: const EdgeInsets.fromLTRB(5, 5, 5, 5),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF4A2E1B), Color(0xFF24140B)],
                          ),
                          border: Border(
                            top: BorderSide(
                              color: Color(0xFFF59E0B),
                              width: 2.0,
                            ),
                          ),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.sizeOf(context).shortestSide >= 600.0
                                      ? 640
                                      : double.infinity,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Khay thẻ tự phóng rộng hơn trên iPad mini 6 (104pt) và giữ gọn trên iPhone 6s (70pt)
                                SizedBox(
                                  height:
                                      MediaQuery.sizeOf(context).shortestSide >=
                                              600.0
                                          ? 104
                                          : 70,
                                  child: Row(
                                children: [
                                  NextCardWidget(
                                    card: CardCatalog.byId(snap.nextCardId),
                                  ),
                                  const SizedBox(width: 4),
                                  ...List.generate(4, (i) {
                                    final card =
                                        CardCatalog.byId(snap.handCardIds[i]);
                                    return Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2.0,
                                        ),
                                        child: AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 185,
                                          ),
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
                                            isDragging:
                                                _draggingHandIndex == i,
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
                                            onPanStart: (d) =>
                                                _handleCardDragStart(i, d),
                                            onPanUpdate: (d) =>
                                                _handleCardDragUpdate(i, d),
                                            onPanEnd: (d) =>
                                                _handleCardDragEnd(i, d),
                                            onPanCancel: _handleCardDragCancel,
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    SoundManager.instance
                                        .play(SfxKind.uiSelect, volume: 0.55);
                                    setState(
                                      () =>
                                          _showEmotePicker = !_showEmotePicker,
                                    );
                                  },
                                  child: Container(
                                    width: 48,
                                    height: 28,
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
                                      borderRadius: BorderRadius.circular(9),
                                      border: Border.all(
                                        color: _showEmotePicker
                                            ? Colors.white
                                            : const Color(0xFFFACC15),
                                        width: 1.5,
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
                                      size: 20,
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
                        ),
                      ),
                  ],
                ),
                if (snap.aiEmote != null)
                  Positioned(
                    top: snap.mode == GameMode.aiVsAi ? 82 : 46,
                    left: 12,
                    child: EmoteSpeechBubble(
                      emote: snap.aiEmote!,
                      isPlayer: false,
                    ),
                  ),
                if (snap.playerEmote != null)
                  Positioned(
                    bottom: snap.mode == GameMode.twoVsTwo
                        ? 162
                        : snap.mode == GameMode.aiVsAi
                            ? 100
                            : 122,
                    right: 12,
                    child: EmoteSpeechBubble(
                      emote: snap.playerEmote!,
                      isPlayer: true,
                    ),
                  ),
                if (_showEmotePicker &&
                    snap.mode != GameMode.aiVsAi &&
                    !snap.isPaused &&
                    snap.phase != MatchPhase.ended)
                  Positioned(
                    bottom: snap.mode == GameMode.twoVsTwo ? 156 : 118,
                    left: 8,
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
                if (_draggingHandIndex != null &&
                    _dragStackPos != null &&
                    _draggingHandIndex! < snap.handCardIds.length)
                  Positioned(
                    // Khi đã kéo vào sân: thu nhỏ & đặt lệch xuống dưới để không che ô mục tiêu đang khóa
                    left: _dragStackPos!.dx -
                        (_engine.previewX != null ? 18 : 29),
                    top: _dragStackPos!.dy +
                        (_engine.previewX != null ? 24 : -36),
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: _engine.previewX != null ? 0.58 : 0.96,
                        child: SizedBox(
                          width: _engine.previewX != null ? 36 : 58,
                          height: _engine.previewX != null ? 44 : 72,
                          child: _MiniLiveCard(
                            card: CardCatalog.byId(
                              snap.handCardIds[_draggingHandIndex!],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (snap.introTimer > 0.0 && !snap.showResultOverlay)
                  Positioned.fill(
                    child: Builder(
                      builder: (_) {
                        final aiStyle = PlayerBannerCatalog.forAiCharacter(
                          _engine.aiCharacter,
                          isBlueTeam: false,
                        );
                        final ai2Char = _engine.ai2Character;
                        final ai2Style = ai2Char != null
                            ? PlayerBannerCatalog.forAiCharacter(
                                ai2Char,
                                isBlueTeam: false,
                              )
                            : null;
                        final allyChar = _engine.allyCharacter;
                        final allyStyle = allyChar != null
                            ? PlayerBannerCatalog.forAiCharacter(
                                allyChar,
                                isBlueTeam: true,
                              )
                            : null;
                        return MatchIntroOverlay(
                          snapshot: snap,
                          playerBanner: StorageService.instance.playerBanner,
                          aiBg: aiStyle.bg,
                          aiFrame: aiStyle.frame,
                          aiCardId: aiStyle.cardId,
                          ai2Bg: ai2Style?.bg,
                          ai2Frame: ai2Style?.frame,
                          ai2CardId: ai2Style?.cardId,
                          allyBg: allyStyle?.bg,
                          allyFrame: allyStyle?.frame,
                          allyCardId: allyStyle?.cardId,
                        );
                      },
                    ),
                  ),
                if (snap.bannerText != null &&
                    snap.introTimer <= 0.0 &&
                    !snap.showResultOverlay)
                  Builder(
                    builder: (_) {
                      final isCompactAlert = snap.phase != MatchPhase.ended;
                      final isAiVsAi = snap.mode == GameMode.aiVsAi;
                      return Positioned(
                        top: isCompactAlert
                            ? (isAiVsAi ? 86 : 52)
                            : (isAiVsAi ? 128 : 108),
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: Center(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isCompactAlert ? 10 : 18,
                                vertical: isCompactAlert ? 3.5 : 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A).withAlpha(
                                  isCompactAlert ? 205 : 220,
                                ),
                                borderRadius: BorderRadius.circular(
                                  isCompactAlert ? 12 : 18,
                                ),
                                border: Border.all(
                                  color: const Color(0xFFFACC15),
                                  width: isCompactAlert ? 1.2 : 1.8,
                                ),
                              ),
                              child: Text(
                                snap.bannerText!,
                                style: TextStyle(
                                  color: const Color(0xFFFACC15),
                                  fontSize: isCompactAlert ? 11.5 : 16,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: isCompactAlert ? 0.4 : 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                if (snap.isPaused &&
                    snap.phase != MatchPhase.ended &&
                    !_showSettings)
                  PauseDialog(
                    onResume: () {
                      _engine.togglePause();
                      SoundManager.instance.setBgmDucked(false);
                      SoundManager.instance.resumeMatchBgm();
                    },
                    onOpenSettings: () => setState(() => _showSettings = true),
                    onRestart: () {
                      _lastTick = null;
                      _lastBgmPhase = MatchPhase.regular;
                      SoundManager.instance.setBgmDucked(false);
                      SoundManager.instance
                          .play(SfxKind.battleStart, volume: 0.78);
                      _engine.restartMatch();
                      SoundManager.instance
                          .playArenaBgm(_engine.arenaTheme.id);
                    },
                    onExitHome: () {
                      SoundManager.instance.setBgmDucked(false);
                      Navigator.of(context).pop();
                    },
                  ),
                if (_showSettings)
                  SettingsDialog(
                    onClose: () => setState(() => _showSettings = false),
                  ),
                if (snap.showResultOverlay && snap.result != null)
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
                      SoundManager.instance
                          .play(SfxKind.battleStart, volume: 0.78);
                      _engine.restartMatch();
                      SoundManager.instance
                          .playArenaBgm(_engine.arenaTheme.id);
                    },
                    onExitHome: () => Navigator.of(context).pop(),
                  ),
              ],
            );
              },
            ),
          );
        },
      ),
    );
  }
}

class _AiHandStrip extends StatelessWidget {
  final String title;
  final double elixir;
  final List<String> handCardIds;
  final String nextCardId;
  final int? selectedHandIndex;
  final Color accent;
  final bool isTop;

  const _AiHandStrip({
    required this.title,
    required this.elixir,
    required this.handCardIds,
    required this.nextCardId,
    this.selectedHandIndex,
    required this.accent,
    required this.isTop,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isTop
              ? const [Color(0xFF3F1D24), Color(0xFF1F1016)]
              : const [Color(0xFF13294B), Color(0xFF0C1A33)],
        ),
        border: Border(
          top: isTop ? BorderSide.none : BorderSide(color: accent, width: 1.5),
          bottom:
              isTop ? BorderSide(color: accent, width: 1.5) : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.2,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 2.5),
                Row(
                  children: [
                    Text(
                      elixir.floor().toString(),
                      style: const TextStyle(
                        color: Color(0xFFE879F9),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: Container(
                          height: 6,
                          color: const Color(0xFF1E293B),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: (elixir / 10.0).clamp(0.0, 1.0),
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFC084FC),
                                    Color(0xFF9333EA),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          ...List.generate(handCardIds.length, (i) {
            final card = CardCatalog.byId(handCardIds[i]);
            final affordable = elixir >= card.elixir;
            final isIntent = selectedHandIndex == i;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOutBack,
                  transform: Matrix4.translationValues(
                    0.0,
                    isIntent ? (isTop ? 9.0 : -11.0) : 0.0,
                    0.0,
                  ),
                  decoration: isIntent
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(7.5),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFDE047).withAlpha(190),
                              blurRadius: 8,
                              spreadRadius: 0.5,
                            ),
                          ],
                        )
                      : null,
                  child: Opacity(
                    opacity: isIntent ? 1.0 : (affordable ? 1.0 : 0.45),
                    child: _MiniLiveCard(
                      card: card,
                      isHighlighted: isIntent,
                    ),
                  ),
                ),
              ),
            );
          }),
          if (nextCardId.isNotEmpty) ...[
            const SizedBox(width: 4),
            SizedBox(
              width: 28,
              child: Opacity(
                opacity: 0.72,
                child: _MiniLiveCard(
                  card: CardCatalog.byId(nextCardId),
                  isNext: true,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpectatorBottomTray extends StatelessWidget {
  final String title;
  final double elixir;
  final bool isDoubleElixir;
  final List<String> handCardIds;
  final String nextCardId;
  final int? selectedHandIndex;
  final double speed;
  final VoidCallback onToggleSpeed;

  const _SpectatorBottomTray({
    required this.title,
    required this.elixir,
    required this.isDoubleElixir,
    required this.handCardIds,
    required this.nextCardId,
    this.selectedHandIndex,
    required this.speed,
    required this.onToggleSpeed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E3A8A), Color(0xFF0F172A)],
        ),
        border: Border(
          top: BorderSide(color: Color(0xFF38BDF8), width: 2.0),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 54,
            child: Row(
              children: [
                if (nextCardId.isNotEmpty) ...[
                  SizedBox(
                    width: 34,
                    child: Opacity(
                      opacity: 0.78,
                      child: _MiniLiveCard(
                        card: CardCatalog.byId(nextCardId),
                        isNext: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                ...List.generate(handCardIds.length, (i) {
                  final card = CardCatalog.byId(handCardIds[i]);
                  final affordable = elixir >= card.elixir;
                  final isIntent = selectedHandIndex == i;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        curve: Curves.easeOutBack,
                        transform: Matrix4.translationValues(
                          0.0,
                          isIntent ? -11.0 : 0.0,
                          0.0,
                        ),
                        decoration: isIntent
                            ? BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        const Color(0xFFFDE047).withAlpha(200),
                                    blurRadius: 8,
                                  ),
                                ],
                              )
                            : null,
                        child: Opacity(
                          opacity: isIntent || affordable ? 1.0 : 0.45,
                          child: _MiniLiveCard(
                            card: card,
                            isHighlighted: isIntent,
                          ),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$title (AI Xanh)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFBAE6FD),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    ElixirBarWidget(
                      elixir: elixir,
                      isDoubleElixir: isDoubleElixir,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onToggleSpeed,
                child: Container(
                  width: 52,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: speed >= 1.5
                          ? const [Color(0xFFFDE047), Color(0xFFF59E0B)]
                          : const [Color(0xFF334155), Color(0xFF1E293B)],
                    ),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: speed >= 1.5
                          ? Colors.white
                          : const Color(0xFF64748B),
                      width: 1.4,
                    ),
                  ),
                  child: Text(
                    speed >= 1.5 ? '2×' : '1×',
                    style: TextStyle(
                      color: speed >= 1.5
                          ? const Color(0xFF0F172A)
                          : Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniLiveCard extends StatelessWidget {
  final CardModel card;
  final bool isNext;
  final bool isHighlighted;

  const _MiniLiveCard({
    required this.card,
    this.isNext = false,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: isNext ? 2.0 : 2.8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6.5),
        color: isHighlighted
            ? const Color(0xFF92400E)
            : isNext
                ? const Color(0xFF0F172A)
                : (Color.lerp(card.frameColor, Colors.black, 0.5) ??
                    const Color(0xFF0F172A)),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5.5),
          border: Border.all(
            color: isHighlighted
                ? const Color(0xFFFDE047)
                : isNext
                    ? const Color(0xFF94A3B8)
                    : card.frameColor,
            width: isHighlighted ? 2.0 : (isNext ? 1.0 : 1.3),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4.4),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CardArtView(card: card),
              Positioned(
                top: 1,
                left: 1,
                child: Container(
                  width: 12,
                  height: 12,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF5D0FE), Color(0xFF7E22CE)],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 0.7),
                  ),
                  child: Text(
                    '${card.elixir}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 7.0,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
              if (isNext)
                Positioned(
                  right: 0,
                  bottom: 0,
                  left: 0,
                  child: Container(
                    color: Colors.black.withAlpha(170),
                    alignment: Alignment.center,
                    child: const Text(
                      'NEXT',
                      style: TextStyle(
                        color: Color(0xFFE2E8F0),
                        fontSize: 6.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
