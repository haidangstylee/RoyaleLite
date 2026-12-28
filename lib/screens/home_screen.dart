import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sound_manager.dart';
import '../engine/storage_service.dart';
import '../models/ai_character.dart';
import '../models/card_catalog.dart';
import '../models/game_state.dart';
import '../models/match_history_model.dart';
import '../widgets/card_slot_widget.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/stats_dialog.dart';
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
  int _pickSeat = 1; // 0: Đồng đội / AI Xanh, 1: Địch 1 / AI Đỏ, 2: Địch 2
  bool _battlePressed = false;
  bool _showSettings = false;
  bool _showOpponentPicker = false;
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
    final values = AiDifficulty.values;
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
          SafeArea(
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
          ),
          if (_showOpponentPicker) _buildOpponentPickerOverlay(),
          if (_showSettings)
            SettingsDialog(
              onClose: () => setState(() => _showSettings = false),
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

  /// Thanh tài nguyên trên cùng giống Clash Royale (Cúp, Vương miện, Lịch sử, Cài đặt)
  Widget _buildTopBar() {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 10),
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
          Expanded(
            child: ValueListenableBuilder<PlayerStats>(
              valueListenable: StorageService.instance.stats,
              builder: (context, st, _) {
                final trophies = st.wins * 30;
                return Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        _playTap();
                        setState(() {
                          _statsModalInitialTab = 0;
                          _showStatsModal = true;
                        });
                      },
                      child: _TopResourcePill(
                        icon: Icons.emoji_events_rounded,
                        iconColor: const Color(0xFFFDE047),
                        value: '$trophies',
                        borderColor: const Color(0xFFFACC15),
                        bgColor: const Color(0xFF1E3A8A),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        _playTap();
                        setState(() {
                          _statsModalInitialTab = 0;
                          _showStatsModal = true;
                        });
                      },
                      child: _TopResourcePill(
                        icon: Icons.military_tech_rounded,
                        iconColor: const Color(0xFF38BDF8),
                        value: '${st.totalCrowns}',
                        borderColor: const Color(0xFF38BDF8),
                        bgColor: const Color(0xFF172554),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0B1120).withAlpha(185),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: const Color(0xFF475569),
                            width: 1.1,
                          ),
                        ),
                        child: Text(
                          '${st.wins}W-${st.losses}L',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: 6),
          _TopIconButton(
            icon: Icons.history_rounded,
            color: const Color(0xFF93C5FD),
            onTap: () {
              _playTap();
              setState(() => _navTab = 2);
            },
          ),
          const SizedBox(width: 6),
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
                ? '🎲 Ngẫu nhiên (10 tướng AI)'
                : '${AiCharacterCatalog.byId(_selectedOpponentId!).badge} ${AiCharacterCatalog.byId(_selectedOpponentId!).name} • ${AiCharacterCatalog.byId(_selectedOpponentId!).styleLabel}';

    final battleLabel = isAiVsAi
        ? 'XEM AI ĐẤU'
        : isTwoVsTwo
            ? 'CHIẾN ĐẤU 2v2'
            : 'CHIẾN ĐẤU';

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(
        children: [
          // 1. Sân khấu Đấu trường Hoàng gia ở trung tâm (giống hòn đảo Arena của Clash Royale)
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  // Logo vương miện nổi trên sân đấu mini
                  SizedBox(
                    width: 230,
                    height: 158,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Đảo sân đấu mini vẽ bằng CustomPainter (đổi theo chế độ 1v1 / 2v2 / AI vs AI)
                        Positioned(
                          bottom: 6,
                          child: SizedBox(
                            width: 224,
                            height: 108,
                            child: CustomPaint(
                              painter: _ArenaIslandPainter(mode: _mode),
                            ),
                          ),
                        ),
                        // Khiên vương miện nổi phía trên đảo (đổi màu & biểu tượng theo chế độ)
                        Positioned(
                          top: 0,
                          child: Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isTwoVsTwo
                                    ? const [
                                        Color(0xFFFDE047),
                                        Color(0xFFEA580C),
                                        Color(0xFF991B1B),
                                      ]
                                    : isAiVsAi
                                        ? const [
                                            Color(0xFF67E8F9),
                                            Color(0xFF9333EA),
                                            Color(0xFF3B0764),
                                          ]
                                        : const [
                                            Color(0xFF60A5FA),
                                            Color(0xFF2563EB),
                                            Color(0xFF1E3A8A),
                                          ],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFFDE047),
                                width: 4.0,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFF78350F),
                                  offset: Offset(0, 4),
                                ),
                                BoxShadow(
                                  color: Colors.black54,
                                  offset: Offset(0, 9),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Icon(
                              isTwoVsTwo
                                  ? Icons.groups_rounded
                                  : isAiVsAi
                                      ? Icons.visibility_rounded
                                      : Icons.emoji_events_rounded,
                              color: const Color(0xFFFDE047),
                              size: 46,
                            ),
                          ),
                        ),
                        // Dải ruy-băng tên game kiểu Clash Royale
                        Positioned(
                          bottom: 18,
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
                  const SizedBox(height: 6),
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

          // 2. Thanh tab chế độ 1v1 | 2v2 | AI vs AI (phong cách tab Event/Battle 3D)
          Row(
            children: [
              Expanded(
                child: _RoyalModeTab(
                  label: '1v1',
                  icon: Icons.person_rounded,
                  selected: _mode == GameMode.oneVsOne,
                  topColor: const Color(0xFF38BDF8),
                  botColor: const Color(0xFF0284C7),
                  lipColor: const Color(0xFF075985),
                  onTap: () => _setMode(GameMode.oneVsOne),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _RoyalModeTab(
                  label: '2v2',
                  icon: Icons.groups_rounded,
                  selected: isTwoVsTwo,
                  topColor: const Color(0xFFFACC15),
                  botColor: const Color(0xFFD97706),
                  lipColor: const Color(0xFF92400E),
                  onTap: () => _setMode(GameMode.twoVsTwo),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _RoyalModeTab(
                  label: 'AI vs AI',
                  icon: Icons.smart_toy_rounded,
                  selected: isAiVsAi,
                  topColor: const Color(0xFFC084FC),
                  botColor: const Color(0xFF7E22CE),
                  lipColor: const Color(0xFF581C87),
                  onTap: () => _setMode(GameMode.aiVsAi),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 3. Hàng chọn Đối thủ / Đồng đội & Độ khó AI gọn sắc nét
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
                    height: 50,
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
                    height: 50,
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
          const SizedBox(height: 12),

          // 4. Nút CHIẾN ĐẤU 3D nhỏ gọn ~50%, căn giữa trung tâm, bỏ dấu !
          Center(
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
                  width: 204,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isAiVsAi
                          ? const [Color(0xFFD8B4FE), Color(0xFF9333EA)]
                          : const [Color(0xFFFDE047), Color(0xFFF59E0B)],
                    ),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: const Color(0xFFFEF9C3),
                      width: 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isAiVsAi
                            ? const Color(0xFF581C87)
                            : const Color(0xFF92400E),
                        offset: const Offset(0, 4.5),
                      ),
                      BoxShadow(
                        color: Colors.black.withAlpha(120),
                        offset: const Offset(0, 7),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: 2.5,
                        left: 10,
                        right: 10,
                        height: 14,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(78),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isAiVsAi
                                ? Icons.visibility_rounded
                                : Icons.sports_kabaddi_rounded,
                            color: isAiVsAi
                                ? Colors.white
                                : const Color(0xFF451A03),
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            battleLabel,
                            style: TextStyle(
                              color: isAiVsAi
                                  ? Colors.white
                                  : const Color(0xFF451A03),
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                              shadows: [
                                Shadow(
                                  color: isAiVsAi
                                      ? Colors.black54
                                      : const Color(0xFFFEF9C3),
                                  offset: const Offset(0, 1.2),
                                ),
                              ],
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
          const SizedBox(height: 12),

          // 5. Hàng 3 ô Bộ bài nhanh dưới đáy (đã xóa ô Lịch sử cạnh thẻ bài)
          Row(
            children: List.generate(StorageService.deckSlotCount, (slot) {
              final active = slot == _activeSlot;
              final slotDeck = StorageService.instance.deckAt(slot);
              final leadCard = CardCatalog.byId(slotDeck.first);
              final avgE = CardCatalog.averageElixir(slotDeck);
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: slot < StorageService.deckSlotCount - 1 ? 8 : 0,
                  ),
                  child: _QuickChestSlot(
                    title: 'Bộ ${slot + 1}',
                    subtitle: '${avgE.toStringAsFixed(1)} E',
                    active: active,
                    imageAsset: leadCard.imageAsset,
                    fallbackGlyph: leadCard.glyph,
                    accent: active
                        ? const Color(0xFFFACC15)
                        : leadCard.frameColor,
                    onTap: () => _selectDeckSlot(slot),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  /// Tab 0: Kho bài phong cách Clash Royale (Bộ 1/2/3 + lưới 4×2 lá lớn + nút chỉnh sửa)
  Widget _buildDeckCollectionTab() {
    final avgElixir = CardCatalog.averageElixir(_deckIds);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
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
                      'BỘ CHIẾN ĐẤU ${_activeSlot + 1} (8/32 LÁ)',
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
                              Image.asset(
                                card.imageAsset,
                                fit: BoxFit.cover,
                                cacheWidth: 160,
                                errorBuilder: (_, __, ___) => Container(
                                  color: card.primaryColor,
                                  alignment: Alignment.center,
                                  child: Text(
                                    card.glyph,
                                    style: TextStyle(
                                      color: card.secondaryColor,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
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
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.edit_rounded, color: Colors.white, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'MỞ KHO 32 LÁ BÀI',
                    style: TextStyle(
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
                    _MiniStat(
                      'Chuỗi',
                      '${s.bestStreak}',
                      const Color(0xFFE879F9),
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
                                        child: Image.asset(
                                          card.imageAsset,
                                          fit: BoxFit.cover,
                                          cacheWidth: 64,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                            color: card.primaryColor,
                                          ),
                                        ),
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

class _TopResourcePill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final Color borderColor;
  final Color bgColor;

  const _TopResourcePill({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.borderColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 1.4),
        boxShadow: const [
          BoxShadow(color: Colors.black45, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 15),
          const SizedBox(width: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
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

class _RoyalModeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color topColor;
  final Color botColor;
  final Color lipColor;
  final VoidCallback onTap;

  const _RoyalModeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.topColor,
    required this.botColor,
    required this.lipColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        height: 38,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: selected
                ? [topColor, botColor]
                : const [Color(0xFF283552), Color(0xFF151E33)],
          ),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? Colors.white : const Color(0xFF475569),
            width: selected ? 1.9 : 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: selected ? lipColor : const Color(0xFF090D16),
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected
                  ? const Color(0xFF0F172A)
                  : const Color(0xFFCBD5E1),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: selected ? const Color(0xFF0F172A) : Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickChestSlot extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool active;
  final String? imageAsset;
  final String? fallbackGlyph;
  final IconData? icon;
  final Color accent;
  final VoidCallback onTap;

  const _QuickChestSlot({
    required this.title,
    required this.subtitle,
    required this.active,
    this.imageAsset,
    this.fallbackGlyph,
    this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 70,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: active
                ? const [Color(0xFF78350F), Color(0xFF451A03)]
                : const [Color(0xFF283C6E), Color(0xFF15203B)],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? const Color(0xFFFDE047) : accent.withAlpha(180),
            width: active ? 2.2 : 1.4,
          ),
          boxShadow: const [
            BoxShadow(color: Color(0xFF090D16), offset: Offset(0, 3)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (imageAsset != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: 30,
                  height: 30,
                  child: Image.asset(
                    imageAsset!,
                    fit: BoxFit.cover,
                    cacheWidth: 96,
                    errorBuilder: (_, __, ___) => Container(
                      color: accent,
                      alignment: Alignment.center,
                      child: Text(
                        fallbackGlyph ?? '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
              Icon(icon ?? Icons.history_rounded, color: accent, size: 26),
            const SizedBox(height: 3),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: active ? const Color(0xFFFDE047) : Colors.white,
                fontSize: 9.8,
                fontWeight: FontWeight.w900,
                height: 1.0,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFCBD5E1),
                fontSize: 8.2,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
          ],
        ),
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
