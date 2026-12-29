import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sound_manager.dart';
import '../engine/storage_service.dart';
import '../models/ai_character.dart';
import '../models/card_catalog.dart';
import '../models/card_model.dart';
import '../models/game_state.dart';
import '../models/match_history_model.dart';
import '../models/player_banner.dart';
import '../models/tower_skin.dart';
import '../widgets/battle_banner_widget.dart';
import '../widgets/card_art_view.dart';
import '../widgets/card_slot_widget.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/stats_dialog.dart';
import '../widgets/tower_skin_picker.dart';
import 'battle_screen.dart';
import 'deck_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late AiDifficulty _difficulty;
  late GameMode _mode;
  late int _activeSlot;
  late List<String> _deckIds;
  String? _selectedAllyId;
  String? _selectedOpponentId;
  String? _selectedOpponent2Id;

  int _navTab = 1; // 0: Kho bài, 1: Đấu trường (mặc định), 2: Lịch sử
  int _deckSubTab = 0; // 0: Bộ bài, 1: Kiểu tháp (ngay trên HomeScreen)
  int _pickSeat = 1; // 0: Đồng đội / AI Xanh, 1: Địch 1 / AI Đỏ, 2: Địch 2
  bool _battlePressed = false;
  bool _showSettings = false;
  bool _showBannerEditor = false;
  bool _showOpponentPicker = false;
  bool _showDeckPreview = false;
  int _previewDeckSlot = 0;
  bool _showModePicker = false;
  bool _showStatsModal = false;
  int _statsModalInitialTab = 0;

  @override
  void initState() {
    super.initState();
    _difficulty = StorageService.instance.difficulty;
    _mode = StorageService.instance.gameMode;
    _activeSlot = StorageService.instance.activeSlot;
    _deckIds = StorageService.instance.activeDeck;
    SoundManager.instance.playBgm(BgmTrack.menu);
  }

  void _playTap([double vol = 0.65]) {
    HapticFeedback.selectionClick();
    SoundManager.instance.play(SfxKind.uiSelect, volume: vol);
  }

  List<CardModel> _featuredDeckCards() {
    final ids = _deckIds.isNotEmpty
        ? _deckIds
        : CardCatalog.defaultPlayerDeckIds;
    final cards = ids.map(CardCatalog.byId).toList()
      ..sort((a, b) => b.elixir.compareTo(a.elixir));
    final top = cards.take(3).toList();
    while (top.length < 3) {
      top.add(CardCatalog.byId(CardCatalog.defaultPlayerDeckIds[top.length]));
    }
    // Đặt lá nổi bật nhất ở giữa cánh quạt [trái, giữa, phải]
    return [top[1], top[0], top[2]];
  }

  void _openDeckPreview([int? slot]) {
    _playTap(0.62);
    setState(() {
      _previewDeckSlot = slot ?? _activeSlot;
      _showDeckPreview = true;
    });
  }

  void _selectDeckSlot(int slot) {
    _playTap(0.62);
    StorageService.instance.setActiveSlot(slot);
    setState(() {
      _activeSlot = slot;
      _deckIds = StorageService.instance.deckAt(slot);
    });
  }

  void _setMode(GameMode mode) {
    _playTap(0.68);
    StorageService.instance.saveGameMode(mode);
    setState(() {
      _mode = mode;
      if (mode == GameMode.oneVsOne) {
        _pickSeat = 1;
      } else if (mode == GameMode.aiVsAi && _pickSeat == 2) {
        _pickSeat = 0;
      }
    });
  }

  void _setDifficulty(AiDifficulty diff) {
    _playTap(0.68);
    StorageService.instance.saveDifficulty(diff);
    setState(() => _difficulty = diff);
  }

  void _cycleDifficulty() {
    const values = AiDifficulty.values;
    final next = values[(_difficulty.index + 1) % values.length];
    _setDifficulty(next);
  }

  Future<void> _openDeckScreen() async {
    _playTap(0.72);
    final updated = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute(
        builder: (_) => DeckScreen(
          initialDeckIds: _deckIds,
          slotLabel: 'Bộ ${_activeSlot + 1}',
        ),
      ),
    );
    if (updated != null && updated.length == CardCatalog.deckSize) {
      await StorageService.instance.saveDeck(_activeSlot, updated);
      setState(() => _deckIds = updated);
    }
  }

  void _startBattle() async {
    HapticFeedback.mediumImpact();
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.85);
    final needsBlueAi =
        _mode == GameMode.twoVsTwo || _mode == GameMode.aiVsAi;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BattleScreen(
          mode: _mode,
          difficulty: _difficulty,
          playerDeckIds: List<String>.from(_deckIds),
          preferredAllyId: needsBlueAi ? _selectedAllyId : null,
          preferredOpponentId: _selectedOpponentId,
          preferredOpponent2Id:
              _mode == GameMode.twoVsTwo ? _selectedOpponent2Id : null,
        ),
      ),
    );
    SoundManager.instance.playBgm(BgmTrack.menu);
  }

  String? get _currentPickedId {
    if (_mode == GameMode.oneVsOne) return _selectedOpponentId;
    if (_pickSeat == 0) return _selectedAllyId;
    if (_mode == GameMode.twoVsTwo && _pickSeat == 2) {
      return _selectedOpponent2Id;
    }
    return _selectedOpponentId;
  }

  void _setCurrentPickedId(String? id) {
    setState(() {
      if (_mode == GameMode.oneVsOne) {
        _selectedOpponentId = id;
      } else if (_pickSeat == 0) {
        _selectedAllyId = id;
      } else if (_mode == GameMode.twoVsTwo && _pickSeat == 2) {
        _selectedOpponent2Id = id;
      } else {
        _selectedOpponentId = id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      body: Stack(
        children: [
          // Nền trời thay đổi theo từng chế độ đấu (1v1 Xanh / 2v2 Vàng-Đỏ / AI vs AI Tím-Cyan)
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: _mode == GameMode.twoVsTwo
                      ? const [
                          Color(0xFFB45309),
                          Color(0xFF7C2D12),
                          Color(0xFF3B0E14),
                          Color(0xFF1C1014),
                        ]
                      : _mode == GameMode.aiVsAi
                          ? const [
                              Color(0xFF6B21A8),
                              Color(0xFF3B0764),
                              Color(0xFF0C4A6E),
                              Color(0xFF082F49),
                            ]
                          : const [
                              Color(0xFF1E58C8),
                              Color(0xFF153A8A),
                              Color(0xFF0D214F),
                              Color(0xFF09132B),
                            ],
                ),
              ),
            ),
          ),
          // Họa tiết tia sáng & sườn đấu trường nhẹ 60fps
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _RoyalHomeBackdropPainter(),
              ),
            ),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: StorageService.instance.fullScreenNotifier,
            builder: (context, fullOn, _) {
              return SafeArea(
                top: !fullOn,
                bottom: !fullOn,
                child: Column(
                  children: [
                    _buildTopBar(),
                    Expanded(
                      child: _navTab == 0
                          ? _buildDeckCollectionTab()
                          : _navTab == 2
                              ? _buildHistoryTab()
                              : _buildBattleArenaTab(),
                    ),
                    _buildBottomNavBar(),
                  ],
                ),
              );
            },
          ),
          if (_showOpponentPicker) _buildOpponentPickerOverlay(),
          if (_showDeckPreview) _buildDeckPreviewOverlay(),
          if (_showModePicker) _buildModePickerOverlay(),
          if (_showSettings)
            SettingsDialog(
              onClose: () => setState(() => _showSettings = false),
            ),
          if (_showBannerEditor)
            PlayerBannerDialog(
              onClose: () => setState(() => _showBannerEditor = false),
            ),
          if (_showStatsModal)
            StatsDialog(
              initialTab: _statsModalInitialTab,
              onClose: () => setState(() => _showStatsModal = false),
            ),
        ],
      ),
    );
  }

  /// Thanh tiêu đề tối giản trên cùng (không hiện cúp/thành tích, lịch sử giữ ở tab dưới)
  Widget _buildTopBar() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1C2D52), Color(0xFF0F1930)],
        ),
        border: Border(
          bottom: BorderSide(color: Color(0xFFF59E0B), width: 1.8),
        ),
        boxShadow: [
          BoxShadow(color: Colors.black54, offset: Offset(0, 3), blurRadius: 4),
        ],
      ),
      child: Row(
        children: [
          ValueListenableBuilder<PlayerBannerConfig>(
            valueListenable: StorageService.instance.playerBannerNotifier,
            builder: (context, banner, _) {
              final card = CardCatalog.byId(banner.cardId);
              return GestureDetector(
                onTap: () {
                  _playTap();
                  setState(() => _showBannerEditor = true);
                },
                child: Container(
                  width: 34,
                  height: 34,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: banner.frame.outerColor,
                      width: 2.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: banner.frame.glowColor.withAlpha(110),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipOval(
                        child: CardArtView(card: card, fit: BoxFit.cover),
                      ),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: banner.frame.innerColor,
                              width: 1.0,
                            ),
                          ),
                          child: const Icon(
                            Icons.brush_rounded,
                            size: 7.5,
                            color: Color(0xFFFDE047),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const Text(
            'ROYALE LITE',
            style: TextStyle(
              color: Color(0xFFFDE047),
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
            ),
          ),
          const Spacer(),
          _TopIconButton(
            icon: Icons.settings_rounded,
            color: const Color(0xFFFDE047),
            onTap: () {
              _playTap();
              setState(() => _showSettings = true);
            },
          ),
        ],
      ),
    );
  }

  /// Tab chính: Đấu trường kiểu Clash Royale
  Widget _buildBattleArenaTab() {
    final isTwoVsTwo = _mode == GameMode.twoVsTwo;
    final isAiVsAi = _mode == GameMode.aiVsAi;
    final (diffTop, diffBot, diffLip) = _difficultyColors(_difficulty);

    final rivalSummary = isTwoVsTwo
        ? '${_shortChar(_selectedAllyId, '🤝')} + Bạn  VS  ${_shortChar(_selectedOpponentId, '⚔')} + ${_shortChar(_selectedOpponent2Id, '🔥')}'
        : isAiVsAi
            ? '${_shortChar(_selectedAllyId, '🔵')}  VS  ${_shortChar(_selectedOpponentId, '🔴')}'
            : _selectedOpponentId == null
                ? '🎲 Ngẫu nhiên (20 tướng AI)'
                : '${AiCharacterCatalog.byId(_selectedOpponentId!).badge} ${AiCharacterCatalog.byId(_selectedOpponentId!).name} • ${AiCharacterCatalog.byId(_selectedOpponentId!).styleLabel}';

    final battleLabel = isAiVsAi ? 'XEM AI' : 'BATTLE';
    final featured = _featuredDeckCards();
    final activeAvgElixir = CardCatalog.averageElixir(_deckIds);
    final (modeTop, modeBot, modeLip, modeIcon) = isTwoVsTwo
        ? (
            const Color(0xFFFACC15),
            const Color(0xFFD97706),
            const Color(0xFF92400E),
            Icons.groups_rounded,
          )
        : isAiVsAi
            ? (
                const Color(0xFFC084FC),
                const Color(0xFF7E22CE),
                const Color(0xFF581C87),
                Icons.smart_toy_rounded,
              )
            : (
                const Color(0xFF38BDF8),
                const Color(0xFF0284C7),
                const Color(0xFF075985),
                Icons.person_rounded,
              );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      child: Column(
        children: [
          // 1. Sân khấu Đấu trường Hoàng gia: đảo mini + biểu tượng 3 thẻ bài 2.5D xòe quạt
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: _openDeckPreview,
                      child: SizedBox(
                        width: 248,
                        height: 206,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Đảo sân đấu mini vẽ bằng CustomPainter (đổi theo chế độ)
                            Positioned(
                              bottom: 10,
                              child: SizedBox(
                                width: 236,
                                height: 114,
                                child: CustomPaint(
                                  painter: _ArenaIslandPainter(mode: _mode),
                                ),
                              ),
                            ),
                            // Hào quang tròn sau cụm 3 thẻ đại diện
                            Positioned(
                              top: 22,
                              child: Container(
                                width: 122,
                                height: 122,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: (isTwoVsTwo
                                          ? const Color(0xFFF59E0B)
                                          : isAiVsAi
                                              ? const Color(0xFFC084FC)
                                              : const Color(0xFF38BDF8))
                                      .withAlpha(65),
                                  border: Border.all(
                                    color: const Color(0xFFFDE047).withAlpha(115),
                                    width: 2.0,
                                  ),
                                ),
                              ),
                            ),
                            // Thẻ trái xòe cánh quạt
                            Positioned(
                              top: 38,
                              left: 34,
                              child: Transform.rotate(
                                angle: -0.24,
                                child: _EmblemCardTile(
                                  card: featured[0],
                                  width: 60,
                                  height: 76,
                                  isCenter: false,
                                ),
                              ),
                            ),
                            // Thẻ phải xòe cánh quạt
                            Positioned(
                              top: 38,
                              right: 34,
                              child: Transform.rotate(
                                angle: 0.24,
                                child: _EmblemCardTile(
                                  card: featured[2],
                                  width: 60,
                                  height: 76,
                                  isCenter: false,
                                ),
                              ),
                            ),
                            // Thẻ chủ lực ở chính giữa nổi bật
                            Positioned(
                              top: 22,
                              child: _EmblemCardTile(
                                card: featured[1],
                                width: 72,
                                height: 92,
                                isCenter: true,
                              ),
                            ),
                            // Vương miện vàng kiểu Clash Royale ngự trên đỉnh cụm thẻ
                            Positioned(
                              top: 2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFFFEF08A),
                                      Color(0xFFF59E0B),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFF78350F),
                                    width: 1.8,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF451A03),
                                      offset: Offset(0, 2.5),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.workspace_premium_rounded,
                                  color: Color(0xFF451A03),
                                  size: 20,
                                ),
                              ),
                            ),
                            // Dải ruy-băng tên game kiểu Clash Royale
                            Positioned(
                              bottom: 24,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: isTwoVsTwo
                                        ? const [
                                            Color(0xFFEA580C),
                                            Color(0xFF9A3412),
                                          ]
                                        : isAiVsAi
                                            ? const [
                                                Color(0xFF7E22CE),
                                                Color(0xFF0E7490),
                                              ]
                                            : const [
                                                Color(0xFF2563EB),
                                                Color(0xFF1E3A8A),
                                              ],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFFDE047),
                                    width: 2.2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF0B1120),
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  'ROYALE LITE',
                                  style: TextStyle(
                                    color: Color(0xFFFDE047),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.6,
                                    height: 1.05,
                                    shadows: [
                                      Shadow(
                                        color: Color(0xFF78350F),
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Thanh trạng thái đấu trường hiện tại
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withAlpha(190),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFACC15).withAlpha(165),
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        isTwoVsTwo
                            ? 'Đấu trường 2v2 • Tháp +45% HP'
                            : isAiVsAi
                                ? 'Khán đài trực tiếp • Hồi dầu 1.0× công bằng'
                                : 'Đấu trường Hoàng gia • Khởi đầu 0 Elixir',
                        style: const TextStyle(
                          color: Color(0xFFFDE68A),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Hàng chọn Đối thủ / Đồng đội & Độ khó AI gọn sắc nét ngay trên cụm Battle
          Row(
            children: [
              Expanded(
                flex: 7,
                child: GestureDetector(
                  onTap: () {
                    _playTap();
                    setState(() => _showOpponentPicker = true);
                  },
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF283C6E), Color(0xFF162244)],
                      ),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: const Color(0xFF93C5FD),
                        width: 1.6,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFF090D16),
                          offset: Offset(0, 3.5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isTwoVsTwo
                                    ? 'ĐỘI HÌNH 2v2 (CHẠM CHỌN)'
                                    : isAiVsAi
                                        ? 'CẶP AI ĐẤU (CHẠM CHỌN)'
                                        : 'ĐỐI THỦ AI (CHẠM CHỌN)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF93C5FD),
                                  fontSize: 8.4,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                rivalSummary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.tune_rounded,
                          color: Color(0xFFFDE047),
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: GestureDetector(
                  onTap: _cycleDifficulty,
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [diffTop, diffBot],
                      ),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: const Color(0xFFFEF08A),
                        width: 1.7,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: diffLip,
                          offset: const Offset(0, 3.5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'ĐỘ KHÓ',
                          style: TextStyle(
                            color: Color(0xFFFEF9C3),
                            fontSize: 8.0,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                        Text(
                          _difficulty.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.2,
                            fontWeight: FontWeight.w900,
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                offset: Offset(0, 1.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 3. Hàng hành động chính kiểu Clash Royale hiện tại: [Ô Thẻ Bài]  [BATTLE]  [Chế Độ]
          Row(
            children: [
              // Bên trái: Ô Thẻ Bài (chạm mở popup xem đủ 8 lá & đổi Bộ 1/2/3)
              GestureDetector(
                onTap: _openDeckPreview,
                child: Container(
                  width: 78,
                  height: 70,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFBFDBFE),
                      width: 2.2,
                    ),
                    boxShadow: [
                      const BoxShadow(
                        color: Color(0xFF1E3A8A),
                        offset: Offset(0, 5.5),
                      ),
                      BoxShadow(
                        color: Colors.black.withAlpha(110),
                        offset: const Offset(0, 8),
                        blurRadius: 7,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 56,
                        height: 36,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              left: 2,
                              top: 4,
                              child: Transform.rotate(
                                angle: -0.22,
                                child: _MiniFanCard(card: featured[0]),
                              ),
                            ),
                            Positioned(
                              right: 2,
                              top: 4,
                              child: Transform.rotate(
                                angle: 0.22,
                                child: _MiniFanCard(card: featured[2]),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              child: _MiniFanCard(
                                card: featured[1],
                                highlight: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Bộ ${_activeSlot + 1} • ${activeAvgElixir.toStringAsFixed(1)}E',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.2,
                          fontWeight: FontWeight.w900,
                          shadows: [
                            Shadow(color: Colors.black54, offset: Offset(0, 1)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Chính giữa: Nút BATTLE 3D dày kiểu Clash Royale
              Expanded(
                child: GestureDetector(
                  onTapDown: (_) => setState(() => _battlePressed = true),
                  onTapUp: (_) {
                    setState(() => _battlePressed = false);
                    _startBattle();
                  },
                  onTapCancel: () => setState(() => _battlePressed = false),
                  child: AnimatedScale(
                    scale: _battlePressed ? 0.95 : 1.0,
                    duration: const Duration(milliseconds: 90),
                    child: Container(
                      height: 70,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: isAiVsAi
                              ? const [
                                  Color(0xFFE9D5FF),
                                  Color(0xFFA855F7),
                                  Color(0xFF7E22CE),
                                ]
                              : const [
                                  Color(0xFFFEF08A),
                                  Color(0xFFFACC15),
                                  Color(0xFFEA580C),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(
                          color: const Color(0xFFFEF9C3),
                          width: 3.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isAiVsAi
                                ? const Color(0xFF4C1D95)
                                : const Color(0xFF78350F),
                            offset: const Offset(0, 7.0),
                          ),
                          BoxShadow(
                            color: Colors.black.withAlpha(140),
                            offset: const Offset(0, 10),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            top: 4,
                            left: 12,
                            right: 12,
                            height: 20,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(90),
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                battleLabel,
                                style: TextStyle(
                                  color: isAiVsAi
                                      ? Colors.white
                                      : const Color(0xFF451A03),
                                  fontSize: isAiVsAi ? 19 : 23,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                  height: 1.0,
                                  shadows: [
                                    Shadow(
                                      color: isAiVsAi
                                          ? Colors.black54
                                          : const Color(0xFFFEF9C3),
                                      offset: const Offset(0, 1.5),
                                    ),
                                  ],
                                ),
                              ),
                              if (isTwoVsTwo)
                                Container(
                                  margin: const EdgeInsets.only(top: 3),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF78350F).withAlpha(210),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    '2v2',
                                    style: TextStyle(
                                      color: Color(0xFFFEF08A),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Bên phải: Nút Chọn Chế Độ (1v1 / 2v2 / AI vs AI)
              GestureDetector(
                onTap: () {
                  _playTap(0.65);
                  setState(() => _showModePicker = true);
                },
                child: Container(
                  width: 78,
                  height: 70,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [modeTop, modeBot],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFFEF9C3),
                      width: 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: modeLip,
                        offset: const Offset(0, 5.5),
                      ),
                      BoxShadow(
                        color: Colors.black.withAlpha(110),
                        offset: const Offset(0, 8),
                        blurRadius: 7,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(modeIcon, color: Colors.white, size: 25),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              _mode.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.2,
                                fontWeight: FontWeight.w900,
                                shadows: [
                                  Shadow(
                                    color: Colors.black54,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.arrow_drop_down_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  /// Popup xem đủ 8 lá của từng bộ bài khi ấn vào Ô Thẻ Bài trên HomeScreen
  Widget _buildDeckPreviewOverlay() {
    final slotIds = StorageService.instance.deckAt(_previewDeckSlot);
    final avgE = CardCatalog.averageElixir(slotIds);
    final isEquipped = _previewDeckSlot == _activeSlot;

    return GestureDetector(
      onTap: () => setState(() => _showDeckPreview = false),
      child: Container(
        color: Colors.black.withAlpha(170),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: GestureDetector(
          onTap: () {},
          child: Container(
            width: 332,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF283C6E), Color(0xFF15203B)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFACC15), width: 2.4),
              boxShadow: const [
                BoxShadow(color: Color(0xFF090D16), offset: Offset(0, 6)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.style_rounded,
                      color: Color(0xFFFDE047),
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'BỘ THẺ BÀI',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF581C87),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFE879F9),
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        'TB ${avgE.toStringAsFixed(1)} E',
                        style: const TextStyle(
                          color: Color(0xFFF5D0FE),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: List.generate(StorageService.deckSlotCount, (slot) {
                    final selected = slot == _previewDeckSlot;
                    final active = slot == _activeSlot;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: slot < StorageService.deckSlotCount - 1 ? 6 : 0,
                        ),
                        child: GestureDetector(
                          onTap: () {
                            _playTap(0.55);
                            setState(() => _previewDeckSlot = slot);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: selected
                                    ? const [
                                        Color(0xFFFACC15),
                                        Color(0xFFD97706),
                                      ]
                                    : const [
                                        Color(0xFF1E293B),
                                        Color(0xFF0F172A),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: active
                                    ? const Color(0xFFFEF08A)
                                    : const Color(0xFF475569),
                                width: active ? 2.0 : 1.0,
                              ),
                            ),
                            child: Text(
                              active ? '★ Bộ ${slot + 1}' : 'Bộ ${slot + 1}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: selected
                                    ? const Color(0xFF451A03)
                                    : Colors.white,
                                fontSize: 11.2,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: slotIds.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.72,
                  ),
                  itemBuilder: (context, idx) {
                    final card = CardCatalog.byId(slotIds[idx]);
                    return Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: card.frameColor, width: 1.8),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(7),
                                    ),
                                    child: CardArtView(card: card),
                                  ),
                                ),
                                Positioned(
                                  top: 2,
                                  left: 2,
                                  child: Container(
                                    width: 17,
                                    height: 17,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF9333EA),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFF5D0FE),
                                        width: 1.0,
                                      ),
                                    ),
                                    child: Text(
                                      '${card.elixir}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 3,
                            ),
                            child: Text(
                              card.shortName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8.8,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (!isEquipped) ...[
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            _selectDeckSlot(_previewDeckSlot);
                            setState(() => _showDeckPreview = false);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF22C55E),
                            foregroundColor: const Color(0xFF052E16),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                          child: const Text(
                            'Dùng bộ này',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          _selectDeckSlot(_previewDeckSlot);
                          setState(() => _showDeckPreview = false);
                          _openDeckScreen();
                        },
                        icon: const Icon(Icons.edit_rounded, size: 15),
                        label: const Text(
                          'Sửa bộ',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton(
                      onPressed: () => setState(() => _showDeckPreview = false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFDE047),
                        side: const BorderSide(color: Color(0xFFFACC15)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                      ),
                      child: const Text(
                        'Đóng',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Popup chọn nhanh chế độ 1v1 / 2v2 / AI vs AI bên phải nút Battle
  Widget _buildModePickerOverlay() {
    final items = <(GameMode, IconData, Color, Color, String)>[
      (
        GameMode.oneVsOne,
        Icons.person_rounded,
        const Color(0xFF38BDF8),
        const Color(0xFF0284C7),
        'Solo 1v1 đối đầu 20 nhân vật AI',
      ),
      (
        GameMode.twoVsTwo,
        Icons.groups_rounded,
        const Color(0xFFFACC15),
        const Color(0xFFD97706),
        'Bạn + Đồng đội AI đấu 2 AI địch',
      ),
      (
        GameMode.aiVsAi,
        Icons.smart_toy_rounded,
        const Color(0xFFC084FC),
        const Color(0xFF7E22CE),
        'Xem 2 nhân vật AI tự động đấu',
      ),
    ];

    return GestureDetector(
      onTap: () => setState(() => _showModePicker = false),
      child: Container(
        color: Colors.black.withAlpha(165),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: GestureDetector(
          onTap: () {},
          child: Container(
            width: 294,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF283C6E), Color(0xFF15203B)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFACC15), width: 2.3),
              boxShadow: const [
                BoxShadow(color: Color(0xFF090D16), offset: Offset(0, 6)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'CHỌN CHẾ ĐỘ ĐẤU',
                  style: TextStyle(
                    color: Color(0xFFFDE047),
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 12),
                for (final (mode, icon, topC, botC, desc) in items) ...[
                  GestureDetector(
                    onTap: () {
                      _setMode(mode);
                      setState(() => _showModePicker = false);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: _mode == mode
                              ? [topC, botC]
                              : const [Color(0xFF1E293B), Color(0xFF0F172A)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _mode == mode
                              ? const Color(0xFFFEF08A)
                              : const Color(0xFF475569),
                          width: _mode == mode ? 2.2 : 1.1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(icon, color: Colors.white, size: 24),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mode.label,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  desc,
                                  style: const TextStyle(
                                    color: Color(0xFFE2E8F0),
                                    fontSize: 9.8,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_mode == mode)
                            const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFFFEF08A),
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Tab 0: Kho bài chia sẵn 2 tab con Bộ bài | Kiểu tháp (chọn trực tiếp, không phải mở màn phụ)
  Widget _buildDeckCollectionTab() {
    final avgElixir = CardCatalog.averageElixir(_deckIds);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _playTap(0.55);
                      setState(() => _deckSubTab = 0);
                    },
                    child: Container(
                      height: 34,
                      decoration: BoxDecoration(
                        color: _deckSubTab == 0
                            ? const Color(0xFFF59E0B)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.style_rounded,
                            size: 16,
                            color: _deckSubTab == 0
                                ? const Color(0xFF0F172A)
                                : Colors.white70,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Bộ bài (8/8)',
                            style: TextStyle(
                              color: _deckSubTab == 0
                                  ? const Color(0xFF0F172A)
                                  : Colors.white70,
                              fontSize: 12.0,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _playTap(0.55);
                      setState(() => _deckSubTab = 1);
                    },
                    child: Container(
                      height: 34,
                      decoration: BoxDecoration(
                        color: _deckSubTab == 1
                            ? const Color(0xFFF59E0B)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.castle_rounded,
                            size: 16,
                            color: _deckSubTab == 1
                                ? const Color(0xFF0F172A)
                                : Colors.white70,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Kiểu tháp (${TowerSkinCatalog.all.length})',
                            style: TextStyle(
                              color: _deckSubTab == 1
                                  ? const Color(0xFF0F172A)
                                  : Colors.white70,
                              fontSize: 12.0,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_deckSubTab == 1)
          const Expanded(child: TowerSkinPickerView())
        else
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              child: Column(
                children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF4A2E1B), Color(0xFF2B190E)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFD97706), width: 2.2),
              boxShadow: const [
                BoxShadow(color: Color(0xFF140B06), offset: Offset(0, 5)),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: List.generate(StorageService.deckSlotCount, (slot) {
                    final active = slot == _activeSlot;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => _selectDeckSlot(slot),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: active
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFFFDE047),
                                      Color(0xFFF59E0B),
                                    ],
                                  )
                                : const LinearGradient(
                                    colors: [
                                      Color(0xFF3A2315),
                                      Color(0xFF24140B),
                                    ],
                                  ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active
                                  ? Colors.white
                                  : const Color(0xFF92400E),
                              width: active ? 1.8 : 1.1,
                            ),
                          ),
                          child: Text(
                            'Bộ ${slot + 1}',
                            style: TextStyle(
                              color: active
                                  ? const Color(0xFF451A03)
                                  : const Color(0xFFFDE68A),
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'BỘ CHIẾN ĐẤU ${_activeSlot + 1} (8/${CardCatalog.allCards.length} LÁ)',
                      style: const TextStyle(
                        color: Color(0xFFFDE68A),
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF581C87),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: const Color(0xFFE879F9),
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        'TB ${avgElixir.toStringAsFixed(1)} E',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _deckIds.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.74,
                  ),
                  itemBuilder: (context, idx) {
                    final card = CardCatalog.byId(_deckIds[idx]);
                    return Container(
                      padding: const EdgeInsets.only(bottom: 4.0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        color: const Color(0xFF0B1120),
                        boxShadow: const [
                          BoxShadow(color: Colors.black54, offset: Offset(0, 3)),
                        ],
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: card.frameColor,
                            width: 2.0,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CardArtView(card: card),
                              // Ánh kính chéo 2.5D
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      stops: const [0.0, 0.30, 0.48, 1.0],
                                      colors: [
                                        Colors.white.withAlpha(65),
                                        Colors.white.withAlpha(14),
                                        Colors.transparent,
                                        Colors.black.withAlpha(50),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 2.5,
                                left: 2.5,
                                child: ElixirCostBadge(
                                  cost: card.elixir,
                                  active: true,
                                  size: 20,
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  color: Colors.black.withAlpha(190),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                    vertical: 3,
                                  ),
                                  child: Text(
                                    card.shortName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.2,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: _openDeckScreen,
            child: Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                ),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFF93C5FD), width: 2.0),
                boxShadow: const [
                  BoxShadow(color: Color(0xFF1E3A8A), offset: Offset(0, 5)),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.edit_rounded, color: Colors.white, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'MỞ KHO ${CardCatalog.allCards.length} LÁ BÀI',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Tab 2: Thành tích & Lịch sử 10 trận gần nhất
  Widget _buildHistoryTab() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        children: [
          ValueListenableBuilder<PlayerStats>(
            valueListenable: StorageService.instance.stats,
            builder: (context, s, _) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF283C6E), Color(0xFF15203B)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFACC15), width: 1.6),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MiniStat('Thắng', '${s.wins}', const Color(0xFF4ADE80)),
                    _MiniStat('Thua', '${s.losses}', const Color(0xFFF87171)),
                    _MiniStat(
                      'Tỉ lệ',
                      '${s.winRate.toStringAsFixed(0)}%',
                      const Color(0xFF38BDF8),
                    ),
                    GestureDetector(
                      onTap: () {
                        _playTap();
                        setState(() {
                          _statsModalInitialTab = 0;
                          _showStatsModal = true;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Text(
                          'Theo tướng',
                          style: TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ValueListenableBuilder<List<MatchHistoryEntry>>(
              valueListenable: StorageService.instance.history,
              builder: (context, rawEntries, _) {
                final entries = rawEntries
                    .where((e) => e.mode != GameMode.aiVsAi)
                    .toList(growable: false);
                if (entries.isEmpty) {
                  return Center(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withAlpha(185),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF334155)),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history_toggle_off_rounded,
                            color: Color(0xFF64748B),
                            size: 38,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Chưa có lịch sử đấu.\nChiến đấu ngay để lưu 10 trận gần nhất!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final e = entries[idx];
                    final (badgeText, badgeColor) = switch (e.result) {
                      MatchResult.playerWin => ('THẮNG', const Color(0xFF22C55E)),
                      MatchResult.aiWin => ('THUA', const Color(0xFFEF4444)),
                      MatchResult.draw => ('HÒA', const Color(0xFF38BDF8)),
                    };
                    return GestureDetector(
                      onTap: () {
                        _playTap();
                        setState(() {
                          _statsModalInitialTab = 1;
                          _showStatsModal = true;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withAlpha(210),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: badgeColor.withAlpha(155),
                            width: 1.3,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeColor,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    badgeText,
                                    style: const TextStyle(
                                      color: Color(0xFF0F172A),
                                      fontSize: 9.2,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                if (e.mode != GameMode.oneVsOne) ...[
                                  const SizedBox(width: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: e.mode == GameMode.aiVsAi
                                          ? const Color(0xFFC084FC)
                                          : const Color(0xFFFACC15),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      e.mode.label,
                                      style: const TextStyle(
                                        color: Color(0xFF0F172A),
                                        fontSize: 8.6,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 6),
                                Text(
                                  '${e.playerCrowns} - ${e.aiCrowns} 👑',
                                  style: const TextStyle(
                                    color: Color(0xFFFDE047),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  e.difficulty.label,
                                  style: const TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              e.isTwoVsTwo
                                  ? '${e.allyBadge}${e.allyName} + Bạn VS ${e.opponentBadge}${e.opponentName} + ${e.opponent2Badge}${e.opponent2Name}'
                                  : e.mode == GameMode.aiVsAi
                                      ? '${e.allyBadge}${e.allyName} VS ${e.opponentBadge}${e.opponentName}'
                                      : '${e.opponentBadge} ${e.opponentName} • ${e.opponentStyle}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: e.aiDeckIds.map((id) {
                                final card = CardCatalog.byId(id);
                                return Expanded(
                                  child: AspectRatio(
                                    aspectRatio: 0.78,
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 1.2,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: card.frameColor,
                                          width: 1.0,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(3),
                                        child: CardArtView(card: card),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Thanh điều hướng 3 tab kiểu Clash Royale dưới đáy màn hình
  Widget _buildBottomNavBar() {
    return Container(
      height: 62,
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF283C6E), Color(0xFF111C34)],
        ),
        border: Border(
          top: BorderSide(color: Color(0xFFF59E0B), width: 2.0),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _BottomNavItem(
              icon: Icons.style_rounded,
              label: 'Kho bài',
              selected: _navTab == 0,
              accent: const Color(0xFF38BDF8),
              onTap: () {
                _playTap();
                setState(() => _navTab = 0);
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 2,
            child: _BottomNavItem(
              icon: Icons.sports_kabaddi_rounded,
              label: 'Đấu trường',
              selected: _navTab == 1,
              accent: const Color(0xFFFDE047),
              isCenter: true,
              onTap: () {
                _playTap();
                setState(() => _navTab = 1);
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _BottomNavItem(
              icon: Icons.emoji_events_rounded,
              label: 'Lịch sử',
              selected: _navTab == 2,
              accent: const Color(0xFF4ADE80),
              onTap: () {
                _playTap();
                setState(() => _navTab = 2);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Hộp thoại chọn 10 nhân vật AI + độ khó (mở khi chạm ô Đối thủ ở sảnh chính)
  Widget _buildOpponentPickerOverlay() {
    final isTwoVsTwo = _mode == GameMode.twoVsTwo;
    final isAiVsAi = _mode == GameMode.aiVsAi;
    final pickedId = _currentPickedId;
    final selectedChar =
        pickedId == null ? null : AiCharacterCatalog.byId(pickedId);

    return Container(
      color: Colors.black.withAlpha(178),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 344, maxHeight: 540),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF312E81), Color(0xFF1E1B4B)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selectedChar?.color ?? const Color(0xFFFACC15),
              width: 2.2,
            ),
            boxShadow: const [
              BoxShadow(color: Color(0xFF090D16), offset: Offset(0, 6)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text(
                    'CHỌN TƯỚNG AI & ĐỘ KHÓ',
                    style: TextStyle(
                      color: Color(0xFFFDE047),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _showOpponentPicker = false),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Chọn độ khó AI trực tiếp
              Row(
                children: AiDifficulty.values.map((diff) {
                  final selected = diff == _difficulty;
                  final (top, bot, lip) = _difficultyColors(diff);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () => _setDifficulty(diff),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: selected
                                  ? [top, bot]
                                  : const [
                                      Color(0xFF334155),
                                      Color(0xFF1E293B),
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFFFEF08A)
                                  : const Color(0xFF475569),
                              width: selected ? 1.8 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    selected ? lip : const Color(0xFF0F172A),
                                offset: const Offset(0, 2.5),
                              ),
                            ],
                          ),
                          child: Text(
                            diff.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 5),
              Text(
                _difficulty.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFDBEAFE),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (isTwoVsTwo || isAiVsAi) ...[
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: _SeatTab(
                        label: isAiVsAi ? '🔵 AI Xanh' : '🤝 Đồng đội',
                        selected: _pickSeat == 0,
                        accent: const Color(0xFF38BDF8),
                        onTap: () => setState(() => _pickSeat = 0),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _SeatTab(
                        label: isAiVsAi ? '🔴 AI Đỏ' : '⚔ Địch 1',
                        selected: _pickSeat == 1,
                        accent: const Color(0xFFF87171),
                        onTap: () => setState(() => _pickSeat = 1),
                      ),
                    ),
                    if (isTwoVsTwo) ...[
                      const SizedBox(width: 4),
                      Expanded(
                        child: _SeatTab(
                          label: '🔥 Địch 2',
                          selected: _pickSeat == 2,
                          accent: const Color(0xFFFB923C),
                          onTap: () => setState(() => _pickSeat = 2),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  itemCount: AiCharacterCatalog.all.length + 1,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 7,
                    mainAxisSpacing: 7,
                    childAspectRatio: 1.05,
                  ),
                  itemBuilder: (context, idx) {
                    if (idx == 0) {
                      return _OpponentChip(
                        badge: '🎲',
                        name: 'Ngẫu nhiên',
                        style: '10 tướng',
                        accent: const Color(0xFFFACC15),
                        selected: pickedId == null,
                        onTap: () {
                          _playTap(0.6);
                          _setCurrentPickedId(null);
                        },
                      );
                    }
                    final ch = AiCharacterCatalog.all[idx - 1];
                    return _OpponentChip(
                      badge: ch.badge,
                      name: ch.name,
                      style: ch.styleLabel,
                      accent: ch.color,
                      selected: pickedId == ch.id,
                      onTap: () {
                        _playTap(0.6);
                        _setCurrentPickedId(ch.id);
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withAlpha(185),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF475569)),
                ),
                child: Text(
                  selectedChar == null
                      ? '🎲 Tự động bốc ngẫu nhiên nhân vật AI kèm bộ bài riêng.'
                      : '${selectedChar.badge} ${selectedChar.name} (${selectedChar.styleLabel}): ${selectedChar.description}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFE9D5FF),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => setState(() => _showOpponentPicker = false),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text(
                    'Xong',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortChar(String? id, String fallbackIcon) {
    if (id == null) return '$fallbackIcon Ngẫu nhiên';
    final ch = AiCharacterCatalog.byId(id);
    return '${ch.badge} ${ch.name}';
  }

  (Color, Color, Color) _difficultyColors(AiDifficulty diff) {
    switch (diff) {
      case AiDifficulty.medium:
        return (
          const Color(0xFFF59E0B),
          const Color(0xFFD97706),
          const Color(0xFF78350F),
        );
      case AiDifficulty.hard:
        return (
          const Color(0xFFEF4444),
          const Color(0xFFB91C1C),
          const Color(0xFF7F1D1D),
        );
      case AiDifficulty.superHard:
        return (
          const Color(0xFFC084FC),
          const Color(0xFF7E22CE),
          const Color(0xFF4A044E),
        );
    }
  }
}

/// Tia sáng mặt trời hoàng gia xoay nhẹ tĩnh phía sau sảnh chính (siêu nhẹ 60fps)
class _RoyalHomeBackdropPainter extends CustomPainter {
  const _RoyalHomeBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.28);
    final maxR = max(size.width, size.height) * 0.92;
    final rayPaint = Paint()..color = Colors.white.withAlpha(13);

    for (var i = 0; i < 12; i++) {
      final a1 = (i * 2 * pi / 12) - 0.12;
      final a2 = a1 + 0.19;
      final p = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + cos(a1) * maxR, center.dy + sin(a1) * maxR)
        ..lineTo(center.dx + cos(a2) * maxR, center.dy + sin(a2) * maxR)
        ..close();
      canvas.drawPath(p, rayPaint);
    }

    // Quầng sáng vàng ấm trung tâm sau logo
    final glowPaint = Paint()..color = const Color(0xFFFDE047).withAlpha(24);
    canvas.drawCircle(center, size.width * 0.34, glowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Đảo sân đấu mini hoàng gia vẽ vector 2.5D biến đổi theo chế độ 1v1 / 2v2 / AI vs AI
class _ArenaIslandPainter extends CustomPainter {
  final GameMode mode;

  const _ArenaIslandPainter({this.mode = GameMode.oneVsOne});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final isTwo = mode == GameMode.twoVsTwo;
    final isSpec = mode == GameMode.aiVsAi;

    // Bóng đổ đáy đảo
    canvas.drawOval(
      Rect.fromLTWH(w * 0.08, h * 0.72, w * 0.84, h * 0.28),
      Paint()..color = Colors.black.withAlpha(115),
    );
    // Thành đá dưới đảo
    final stoneRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.26, w * 0.84, h * 0.56),
      const Radius.circular(22),
    );
    canvas.drawRRect(
      stoneRect,
      Paint()
        ..color = isSpec ? const Color(0xFF312E81) : const Color(0xFF475569),
    );
    // Mặt cỏ / sân đấu đổi tông màu theo chế độ
    final grassRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.16, w * 0.80, h * 0.50),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      grassRect,
      Paint()
        ..color = isTwo
            ? const Color(0xFF16A34A)
            : isSpec
                ? const Color(0xFF0E7490)
                : const Color(0xFF22C55E),
    );
    // Sông giữa sân
    canvas.drawRect(
      Rect.fromLTWH(w * 0.10, h * 0.36, w * 0.80, h * 0.11),
      Paint()
        ..color = isSpec ? const Color(0xFFC084FC) : const Color(0xFF38BDF8),
    );
    // Hai cầu gỗ đặc trưng Clash Royale
    final bridgePaint = Paint()..color = const Color(0xFFB45309);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.22, h * 0.33, w * 0.14, h * 0.17),
        const Radius.circular(3),
      ),
      bridgePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.64, h * 0.33, w * 0.14, h * 0.17),
        const Radius.circular(3),
      ),
      bridgePaint,
    );
    // Trụ đỏ (trên) & trụ xanh (dưới) — ở 2v2 vẽ thêm đôi trụ vua nổi bật
    final redPaint = Paint()..color = const Color(0xFFEF4444);
    final bluePaint = Paint()
      ..color = isSpec ? const Color(0xFF38BDF8) : const Color(0xFF2563EB);
    canvas.drawCircle(Offset(w * 0.29, h * 0.25), 6.5, redPaint);
    canvas.drawCircle(Offset(w * 0.71, h * 0.25), 6.5, redPaint);
    canvas.drawCircle(Offset(w * 0.29, h * 0.56), 6.5, bluePaint);
    canvas.drawCircle(Offset(w * 0.71, h * 0.56), 6.5, bluePaint);
    if (isTwo) {
      final goldPaint = Paint()..color = const Color(0xFFFDE047);
      canvas.drawCircle(Offset(w * 0.44, h * 0.22), 5.5, redPaint);
      canvas.drawCircle(Offset(w * 0.56, h * 0.22), 5.5, redPaint);
      canvas.drawCircle(Offset(w * 0.44, h * 0.59), 5.5, bluePaint);
      canvas.drawCircle(Offset(w * 0.56, h * 0.59), 5.5, bluePaint);
      canvas.drawCircle(Offset(w * 0.50, h * 0.415), 4.0, goldPaint);
    }
    // Viền vàng/cyan quanh đảo
    canvas.drawRRect(
      grassRect,
      Paint()
        ..color = (isSpec ? const Color(0xFF67E8F9) : const Color(0xFFFDE047))
            .withAlpha(220)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
  }

  @override
  bool shouldRepaint(covariant _ArenaIslandPainter oldDelegate) =>
      oldDelegate.mode != mode;
}

class _TopIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _TopIconButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF334155), Color(0xFF1E293B)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFACC15), width: 1.4),
          boxShadow: const [
            BoxShadow(color: Color(0xFF090D16), offset: Offset(0, 2.5)),
          ],
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }
}

class _EmblemCardTile extends StatelessWidget {
  final CardModel card;
  final double width;
  final double height;
  final bool isCenter;

  const _EmblemCardTile({
    required this.card,
    required this.width,
    required this.height,
    required this.isCenter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: isCenter ? const Color(0xFFFDE047) : card.frameColor,
          width: isCenter ? 2.6 : 2.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isCenter ? const Color(0xFF78350F) : const Color(0xFF090D16),
            offset: Offset(0, isCenter ? 4 : 3),
          ),
          BoxShadow(
            color: Colors.black.withAlpha(115),
            offset: const Offset(0, 6),
            blurRadius: 6,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8.5),
        child: CardArtView(card: card),
      ),
    );
  }
}

class _MiniFanCard extends StatelessWidget {
  final CardModel card;
  final bool highlight;

  const _MiniFanCard({
    required this.card,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: highlight ? 25 : 21,
      height: highlight ? 31 : 27,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(4.5),
        border: Border.all(
          color: highlight ? const Color(0xFFFDE047) : card.frameColor,
          width: highlight ? 1.5 : 1.1,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0xFF090D16), offset: Offset(0, 1.5)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3.0),
        child: CardArtView(card: card),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final bool isCenter;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    this.isCenter = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    accent.withAlpha(isCenter ? 235 : 195),
                    accent.withAlpha(isCenter ? 140 : 105),
                  ],
                )
              : null,
          borderRadius: BorderRadius.circular(12),
          border: selected
              ? Border.all(color: Colors.white.withAlpha(220), width: 1.6)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: isCenter ? 24 : 20,
              color: selected
                  ? const Color(0xFF0F172A)
                  : const Color(0xFFCBD5E1),
            ),
            const SizedBox(height: 1.5),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? const Color(0xFF0F172A)
                    : const Color(0xFFCBD5E1),
                fontSize: isCenter ? 11.5 : 10.0,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            height: 1.05,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFCBD5E1),
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SeatTab extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _SeatTab({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? accent.withAlpha(225) : const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? Colors.white : accent.withAlpha(130),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
            fontSize: 9.8,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _OpponentChip extends StatelessWidget {
  final String badge;
  final String name;
  final String style;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  const _OpponentChip({
    required this.badge,
    required this.name,
    required this.style,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final useDarkText = selected && accent.computeLuminance() > 0.42;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: selected
                ? [accent.withAlpha(230), accent.withAlpha(145)]
                : const [Color(0xFF1E293B), Color(0xFF0F172A)],
          ),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? Colors.white : accent.withAlpha(135),
            width: selected ? 2.0 : 1.1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(badge, style: const TextStyle(fontSize: 20, height: 1.0)),
            const SizedBox(height: 3),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: useDarkText ? const Color(0xFF0F172A) : Colors.white,
                fontSize: 9.8,
                fontWeight: FontWeight.w900,
                height: 1.05,
              ),
            ),
            Text(
              style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: useDarkText
                    ? const Color(0xFF1E293B)
                    : selected
                        ? Colors.white.withAlpha(235)
                        : const Color(0xFF94A3B8),
                fontSize: 8.2,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
