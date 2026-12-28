import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sound_manager.dart';
import '../engine/storage_service.dart';
import '../models/ai_character.dart';
import '../models/card_catalog.dart';
import '../models/game_state.dart';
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
  int _pickSeat = 1; // 0: Đồng đội, 1: Đối thủ 1, 2: Đối thủ 2
  bool _showSettings = false;
  bool _showStats = false;

  @override
  void initState() {
    super.initState();
    _difficulty = StorageService.instance.difficulty;
    _mode = StorageService.instance.gameMode;
    _activeSlot = StorageService.instance.activeSlot;
    _deckIds = StorageService.instance.activeDeck;
    SoundManager.instance.playBgm(BgmTrack.menu);
  }

  void _selectDeckSlot(int slot) {
    HapticFeedback.selectionClick();
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.62);
    StorageService.instance.setActiveSlot(slot);
    setState(() {
      _activeSlot = slot;
      _deckIds = StorageService.instance.deckAt(slot);
    });
  }

  Future<void> _openDeckScreen() async {
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.7);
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
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.8);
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
    final avgElixir = CardCatalog.averageElixir(_deckIds);
    final isTwoVsTwo = _mode == GameMode.twoVsTwo;
    final isAiVsAi = _mode == GameMode.aiVsAi;
    final pickedId = _currentPickedId;
    final selectedChar =
        pickedId == null ? null : AiCharacterCatalog.byId(pickedId);

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1D4ED8),
                  Color(0xFF172554),
                  Color(0xFF0B1120),
                ],
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - 20)
                            .clamp(0.0, double.infinity),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  ValueListenableBuilder<PlayerStats>(
                                    valueListenable:
                                        StorageService.instance.stats,
                                    builder: (context, st, _) {
                                      return GestureDetector(
                                        onTap: () {
                                          SoundManager.instance.play(
                                            SfxKind.uiSelect,
                                            volume: 0.65,
                                          );
                                          setState(() => _showStats = true);
                                        },
                                        child: Container(
                                          height: 36,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Color(0xFF334155),
                                                Color(0xFF1E293B),
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(11),
                                            border: Border.all(
                                              color: const Color(0xFFFACC15),
                                              width: 1.6,
                                            ),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0xFF090D16),
                                                offset: Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.emoji_events_rounded,
                                                color: Color(0xFFFDE047),
                                                size: 17,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${st.wins}W • ${st.totalCrowns}👑',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              const Icon(
                                                Icons.history_rounded,
                                                color: Color(0xFF93C5FD),
                                                size: 15,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      SoundManager.instance.play(
                                        SfxKind.uiSelect,
                                        volume: 0.65,
                                      );
                                      setState(() => _showSettings = true);
                                    },
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color(0xFF334155),
                                            Color(0xFF1E293B),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(11),
                                        border: Border.all(
                                          color: const Color(0xFFFACC15),
                                          width: 1.6,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0xFF090D16),
                                            offset: Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.settings_rounded,
                                        color: Color(0xFFFACC15),
                                        size: 19,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF3B82F6),
                                      Color(0xFF1E3A8A),
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFFACC15),
                                    width: 3.0,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF0F172A),
                                      offset: Offset(0, 5),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.emoji_events_rounded,
                                  color: Color(0xFFFDE047),
                                  size: 36,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'ROYALE LITE',
                                style: TextStyle(
                                  color: Color(0xFFFDE047),
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.8,
                                  shadows: [
                                    Shadow(
                                      color: Color(0xFF78350F),
                                      offset: Offset(0, 3),
                                    ),
                                    Shadow(
                                      color: Colors.black,
                                      offset: Offset(0, 5),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Column(
                            children: [
                              // Khung chọn độ khó AI
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF283C6E),
                                      Color(0xFF162244),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFFACC15),
                                    width: 1.8,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF090D16),
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        const Text(
                                          'CHẾ ĐỘ',
                                          style: TextStyle(
                                            color: Color(0xFFFDE047),
                                            fontSize: 10.2,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                        const Spacer(),
                                        _ModePill(
                                          label: '1v1',
                                          selected:
                                              _mode == GameMode.oneVsOne,
                                          accent: const Color(0xFF38BDF8),
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            SoundManager.instance.play(
                                              SfxKind.uiSelect,
                                              volume: 0.65,
                                            );
                                            StorageService.instance
                                                .saveGameMode(
                                              GameMode.oneVsOne,
                                            );
                                            setState(() {
                                              _mode = GameMode.oneVsOne;
                                              _pickSeat = 1;
                                            });
                                          },
                                        ),
                                        const SizedBox(width: 4),
                                        _ModePill(
                                          label: '2v2',
                                          selected: isTwoVsTwo,
                                          accent: const Color(0xFFFACC15),
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            SoundManager.instance.play(
                                              SfxKind.uiSelect,
                                              volume: 0.65,
                                            );
                                            StorageService.instance
                                                .saveGameMode(
                                              GameMode.twoVsTwo,
                                            );
                                            setState(() {
                                              _mode = GameMode.twoVsTwo;
                                            });
                                          },
                                        ),
                                        const SizedBox(width: 4),
                                        _ModePill(
                                          label: 'AI vs AI',
                                          selected: isAiVsAi,
                                          accent: const Color(0xFFC084FC),
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            SoundManager.instance.play(
                                              SfxKind.uiSelect,
                                              volume: 0.65,
                                            );
                                            StorageService.instance
                                                .saveGameMode(
                                              GameMode.aiVsAi,
                                            );
                                            setState(() {
                                              _mode = GameMode.aiVsAi;
                                              if (_pickSeat == 2) _pickSeat = 0;
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 7),
                                    Row(
                                      children: AiDifficulty.values.map((diff) {
                                        final selected = diff == _difficulty;
                                        final (top, bot, lip) =
                                            _difficultyColors(diff);
                                        return Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 3,
                                            ),
                                            child: GestureDetector(
                                              onTap: () {
                                                HapticFeedback.selectionClick();
                                                SoundManager.instance.play(
                                                  SfxKind.uiSelect,
                                                  volume: 0.65,
                                                );
                                                StorageService.instance
                                                    .saveDifficulty(diff);
                                                setState(
                                                  () => _difficulty = diff,
                                                );
                                              },
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 110,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  vertical: 7.5,
                                                ),
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: selected
                                                        ? [top, bot]
                                                        : const [
                                                            Color(0xFF334155),
                                                            Color(0xFF1E293B),
                                                          ],
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: selected
                                                        ? const Color(
                                                            0xFFFEF08A,
                                                          )
                                                        : const Color(
                                                            0xFF475569,
                                                          ),
                                                    width: selected ? 2.0 : 1.2,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: selected
                                                          ? lip
                                                          : const Color(
                                                              0xFF0F172A,
                                                            ),
                                                      offset:
                                                          const Offset(0, 2.5),
                                                    ),
                                                  ],
                                                ),
                                                child: Text(
                                                  diff.label,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _difficulty.description,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFDBEAFE),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 9),

                              // Khung chọn 10 nhân vật đối thủ AI
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF312E81),
                                      Color(0xFF1E1B4B),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: selectedChar?.color ??
                                        const Color(0xFFA78BFA),
                                    width: 1.8,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF090D16),
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (_mode == GameMode.oneVsOne)
                                      Row(
                                        children: [
                                          const Text(
                                            'ĐỐI THỦ AI (10 NHÂN VẬT)',
                                            style: TextStyle(
                                              color: Color(0xFFE9D5FF),
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.9,
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            selectedChar == null
                                                ? '🎲 Ngẫu nhiên'
                                                : '${selectedChar.badge} ${selectedChar.styleLabel}',
                                            style: TextStyle(
                                              color: selectedChar?.color ??
                                                  const Color(0xFFFDE047),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      )
                                    else if (isAiVsAi)
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _SeatTab(
                                              label: _selectedAllyId == null
                                                  ? '🔵 AI Xanh (Ngẫu nhiên)'
                                                  : '🔵 ${AiCharacterCatalog.byId(_selectedAllyId!).name}',
                                              selected: _pickSeat == 0,
                                              accent: const Color(0xFF38BDF8),
                                              onTap: () =>
                                                  setState(() => _pickSeat = 0),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: _SeatTab(
                                              label: _selectedOpponentId == null
                                                  ? '🔴 AI Đỏ (Ngẫu nhiên)'
                                                  : '🔴 ${AiCharacterCatalog.byId(_selectedOpponentId!).name}',
                                              selected: _pickSeat == 1,
                                              accent: const Color(0xFFF87171),
                                              onTap: () =>
                                                  setState(() => _pickSeat = 1),
                                            ),
                                          ),
                                        ],
                                      )
                                    else
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _SeatTab(
                                              label: _selectedAllyId == null
                                                  ? '🤝 Đồng đội'
                                                  : '🤝 ${AiCharacterCatalog.byId(_selectedAllyId!).name}',
                                              selected: _pickSeat == 0,
                                              accent: const Color(0xFF38BDF8),
                                              onTap: () =>
                                                  setState(() => _pickSeat = 0),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: _SeatTab(
                                              label: _selectedOpponentId == null
                                                  ? '⚔ Địch 1'
                                                  : '⚔ ${AiCharacterCatalog.byId(_selectedOpponentId!).name}',
                                              selected: _pickSeat == 1,
                                              accent: const Color(0xFFF87171),
                                              onTap: () =>
                                                  setState(() => _pickSeat = 1),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: _SeatTab(
                                              label: _selectedOpponent2Id == null
                                                  ? '🔥 Địch 2'
                                                  : '🔥 ${AiCharacterCatalog.byId(_selectedOpponent2Id!).name}',
                                              selected: _pickSeat == 2,
                                              accent: const Color(0xFFFB923C),
                                              onTap: () =>
                                                  setState(() => _pickSeat = 2),
                                            ),
                                          ),
                                        ],
                                      ),
                                    const SizedBox(height: 7),
                                    SizedBox(
                                      height: 54,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount:
                                            AiCharacterCatalog.all.length + 1,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(width: 6),
                                        itemBuilder: (context, idx) {
                                          if (idx == 0) {
                                            final active = pickedId == null;
                                            return _OpponentChip(
                                              badge: '🎲',
                                              name: 'Ngẫu nhiên',
                                              style: '10 tướng',
                                              accent: const Color(0xFFFACC15),
                                              selected: active,
                                              onTap: () {
                                                HapticFeedback.selectionClick();
                                                SoundManager.instance.play(
                                                  SfxKind.uiSelect,
                                                  volume: 0.6,
                                                );
                                                _setCurrentPickedId(null);
                                              },
                                            );
                                          }
                                          final ch =
                                              AiCharacterCatalog.all[idx - 1];
                                          final active = pickedId == ch.id;
                                          return _OpponentChip(
                                            badge: ch.badge,
                                            name: ch.name,
                                            style: ch.styleLabel,
                                            accent: ch.color,
                                            selected: active,
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              SoundManager.instance.play(
                                                SfxKind.uiSelect,
                                                volume: 0.6,
                                              );
                                              _setCurrentPickedId(ch.id);
                                            },
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      selectedChar == null
                                          ? (isAiVsAi
                                              ? 'Xem 2 AI tự đấu với nhau (hồi dầu 1.0× công bằng, có nút tua 1×/2×)'
                                              : isTwoVsTwo
                                                  ? 'Chế độ 2v2: bốc ngẫu nhiên Đồng đội & 2 Đối thủ AI (tháp +45% HP)'
                                                  : 'Tự động bốc ngẫu nhiên 1 trong 10 nhân vật với lối đánh & bộ bài riêng')
                                          : '${selectedChar.name}: ${selectedChar.description}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFDDD6FE),
                                        fontSize: 10.2,
                                        fontWeight: FontWeight.w600,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 9),

                              // Khay xem trước 8 lá bài kiểu gỗ hoàng gia
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF4A2E1B),
                                      Color(0xFF2B190E),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFD97706),
                                    width: 1.8,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF140B06),
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: List.generate(
                                        StorageService.deckSlotCount,
                                        (slot) {
                                          final active = slot == _activeSlot;
                                          return Expanded(
                                            child: GestureDetector(
                                              onTap: () =>
                                                  _selectDeckSlot(slot),
                                              child: Container(
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 2,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  vertical: 3.5,
                                                ),
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  color: active
                                                      ? const Color(0xFFF59E0B)
                                                      : const Color(0xFF2B190E),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: active
                                                        ? const Color(
                                                            0xFFFEF08A,
                                                          )
                                                        : const Color(
                                                            0xFF78350F,
                                                          ),
                                                  ),
                                                ),
                                                child: Text(
                                                  'Bộ ${slot + 1}',
                                                  style: TextStyle(
                                                    color: active
                                                        ? const Color(
                                                            0xFF451A03,
                                                          )
                                                        : const Color(
                                                            0xFFFDE68A,
                                                          ),
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'BỘ ${_activeSlot + 1} • 8/32 LÁ',
                                          style: const TextStyle(
                                            color: Color(0xFFFDE68A),
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.7,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF581C87),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: const Color(0xFFE879F9),
                                              width: 1.0,
                                            ),
                                          ),
                                          child: Text(
                                            'TB ${avgElixir.toStringAsFixed(1)} E',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 7),
                                    Row(
                                      children: _deckIds.map((id) {
                                        final card = CardCatalog.byId(id);
                                        return Expanded(
                                          child: AspectRatio(
                                            aspectRatio: 0.76,
                                            child: Container(
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 1.8,
                                              ),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(6.5),
                                                border: Border.all(
                                                  color: card.frameColor,
                                                  width: 1.5,
                                                ),
                                                boxShadow: const [
                                                  BoxShadow(
                                                    color: Colors.black54,
                                                    offset: Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                                child: Stack(
                                                  fit: StackFit.expand,
                                                  children: [
                                                    Image.asset(
                                                      card.imageAsset,
                                                      fit: BoxFit.cover,
                                                      cacheWidth: 128,
                                                      errorBuilder:
                                                          (_, __, ___) =>
                                                              Container(
                                                        color:
                                                            card.primaryColor,
                                                        alignment:
                                                            Alignment.center,
                                                        child: Text(
                                                          card.glyph,
                                                          style: TextStyle(
                                                            color: card
                                                                .secondaryColor,
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    Positioned(
                                                      top: 1.5,
                                                      left: 1.5,
                                                      child: Container(
                                                        width: 13,
                                                        height: 13,
                                                        alignment:
                                                            Alignment.center,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: const Color(
                                                            0xFF9333EA,
                                                          ),
                                                          shape:
                                                              BoxShape.circle,
                                                          border: Border.all(
                                                            color: Colors.white,
                                                            width: 0.8,
                                                          ),
                                                        ),
                                                        child: Text(
                                                          '${card.elixir}',
                                                          style:
                                                              const TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 7.5,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                            height: 1.0,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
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
                            ],
                          ),
                          const SizedBox(height: 12),
                          Column(
                            children: [
                              _RoyalButton(
                                height: 44,
                                topColor: const Color(0xFF3B82F6),
                                bottomColor: const Color(0xFF1D4ED8),
                                lipColor: const Color(0xFF1E3A8A),
                                borderColor: const Color(0xFF93C5FD),
                                icon: Icons.style_rounded,
                                label: 'KHO BÀI (8/32 LÁ)',
                                textColor: Colors.white,
                                fontSize: 14,
                                onTap: _openDeckScreen,
                              ),
                              const SizedBox(height: 9),
                              _RoyalButton(
                                height: 54,
                                topColor: const Color(0xFFFDE047),
                                bottomColor: const Color(0xFFF59E0B),
                                lipColor: const Color(0xFF92400E),
                                borderColor: const Color(0xFFFEF9C3),
                                icon: Icons.play_arrow_rounded,
                                label: isAiVsAi
                                    ? 'XEM AI ĐẤU!'
                                    : isTwoVsTwo
                                        ? 'CHIẾN ĐẤU 2v2!'
                                        : 'CHIẾN ĐẤU!',
                                textColor: const Color(0xFF451A03),
                                fontSize: 19,
                                onTap: _startBattle,
                              ),
                              const SizedBox(height: 4),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (_showSettings)
            SettingsDialog(
              onClose: () => setState(() => _showSettings = false),
            ),
          if (_showStats)
            StatsDialog(onClose: () => setState(() => _showStats = false)),
        ],
      ),
    );
  }

  (Color, Color, Color) _difficultyColors(AiDifficulty diff) {
    switch (diff) {
      case AiDifficulty.easy:
        return (
          const Color(0xFF22C55E),
          const Color(0xFF15803D),
          const Color(0xFF14532D),
        );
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
    }
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _ModePill({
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
        decoration: BoxDecoration(
          color: selected ? accent : const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? Colors.white : const Color(0xFF475569),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? accent.withAlpha(220) : const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: selected ? Colors.white : accent.withAlpha(130),
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
            fontSize: 9.0,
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
        width: 82,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: selected
                ? [accent.withAlpha(225), accent.withAlpha(140)]
                : const [Color(0xFF1E293B), Color(0xFF0F172A)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? Colors.white : accent.withAlpha(130),
            width: selected ? 2.0 : 1.1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: accent.withAlpha(90),
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(badge, style: const TextStyle(fontSize: 15, height: 1.0)),
            const SizedBox(height: 2),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: useDarkText ? const Color(0xFF0F172A) : Colors.white,
                fontSize: 9.2,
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
                fontSize: 7.8,
                fontWeight: FontWeight.w700,
                height: 1.05,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoyalButton extends StatelessWidget {
  final double height;
  final Color topColor;
  final Color bottomColor;
  final Color lipColor;
  final Color borderColor;
  final Color textColor;
  final IconData icon;
  final String label;
  final double fontSize;
  final VoidCallback onTap;

  const _RoyalButton({
    required this.height,
    required this.topColor,
    required this.bottomColor,
    required this.lipColor,
    required this.borderColor,
    required this.textColor,
    required this.icon,
    required this.label,
    required this.fontSize,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topColor, bottomColor],
          ),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: borderColor, width: 2.0),
          boxShadow: [
            BoxShadow(
              color: lipColor,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: Colors.black.withAlpha(110),
              offset: const Offset(0, 7),
              blurRadius: 8,
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 2,
              left: 10,
              right: 10,
              height: height * 0.34,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(62),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: textColor, size: fontSize + 8),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
