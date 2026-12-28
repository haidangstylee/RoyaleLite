import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sound_manager.dart';
import '../engine/storage_service.dart';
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
  late int _activeSlot;
  late List<String> _deckIds;
  bool _showSettings = false;
  bool _showStats = false;

  @override
  void initState() {
    super.initState();
    _difficulty = StorageService.instance.difficulty;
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
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BattleScreen(
          difficulty: _difficulty,
          playerDeckIds: List<String>.from(_deckIds),
        ),
      ),
    );
    SoundManager.instance.playBgm(BgmTrack.menu);
  }

  @override
  Widget build(BuildContext context) {
    final avgElixir = CardCatalog.averageElixir(_deckIds);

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
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Nút Thành tích / Thống kê góc trên trái
                        ValueListenableBuilder<PlayerStats>(
                          valueListenable: StorageService.instance.stats,
                          builder: (context, st, _) {
                            return GestureDetector(
                              onTap: () {
                                SoundManager.instance
                                    .play(SfxKind.uiSelect, volume: 0.65);
                                setState(() => _showStats = true);
                              },
                              child: Container(
                                height: 38,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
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
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.emoji_events_rounded,
                                      color: Color(0xFFFDE047),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${st.wins}W • ${st.totalCrowns}👑',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        // Nút Cài đặt âm thanh góc trên phải
                        GestureDetector(
                          onTap: () {
                            SoundManager.instance
                                .play(SfxKind.uiSelect, volume: 0.65);
                            setState(() => _showSettings = true);
                          },
                          child: Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFF334155), Color(0xFF1E293B)],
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
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),

                // Biểu trưng Vương miện Hoàng gia phong cách đấu trường
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF3B82F6), Color(0xFF1E3A8A)],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFACC15),
                      width: 3.5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF0F172A),
                        offset: Offset(0, 6),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFFFDE047),
                    size: 46,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'ROYALE LITE',
                  style: TextStyle(
                    color: Color(0xFFFDE047),
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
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

                const Spacer(),

                // Khung chọn độ khó kiểu bảng gỗ/vàng hoàng gia
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF283C6E), Color(0xFF162244)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFFACC15),
                      width: 2.0,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF090D16),
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(
                        child: Text(
                          'CHỌN ĐỘ KHÓ AI',
                          style: TextStyle(
                            color: Color(0xFFFDE047),
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: AiDifficulty.values.map((diff) {
                          final selected = diff == _difficulty;
                          final (top, bot, lip) = _difficultyColors(diff);
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3),
                              child: GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  SoundManager.instance
                                      .play(SfxKind.uiSelect, volume: 0.65);
                                  StorageService.instance.saveDifficulty(diff);
                                  setState(() => _difficulty = diff);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 110),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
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
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(
                                      color: selected
                                          ? const Color(0xFFFEF08A)
                                          : const Color(0xFF475569),
                                      width: selected ? 2.0 : 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: selected
                                            ? lip
                                            : const Color(0xFF0F172A),
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    diff.label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black54,
                                          offset: Offset(0, 1.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: Text(
                          _difficulty.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFDBEAFE),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Khay xem trước 8 lá bài kiểu gỗ hoàng gia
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
                    border: Border.all(
                      color: const Color(0xFFD97706),
                      width: 2.0,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF140B06),
                        offset: Offset(0, 5),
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
                                onTap: () => _selectDeckSlot(slot),
                                child: Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? const Color(0xFFF59E0B)
                                        : const Color(0xFF2B190E),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: active
                                          ? const Color(0xFFFEF08A)
                                          : const Color(0xFF78350F),
                                    ),
                                  ),
                                  child: Text(
                                    'Bộ ${slot + 1}',
                                    style: TextStyle(
                                      color: active
                                          ? const Color(0xFF451A03)
                                          : const Color(0xFFFDE68A),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'BỘ ${_activeSlot + 1} • 8/32 LÁ',
                            style: const TextStyle(
                              color: Color(0xFFFDE68A),
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF581C87),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFE879F9),
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              'TB ${avgElixir.toStringAsFixed(1)} E',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: _deckIds.map((id) {
                          final card = CardCatalog.byId(id);
                          return Expanded(
                            child: AspectRatio(
                              aspectRatio: 0.76,
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(
                                    color: card.frameColor,
                                    width: 1.6,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black54,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(5.5),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        card.imageAsset,
                                        fit: BoxFit.cover,
                                        cacheWidth: 128,
                                        errorBuilder: (_, __, ___) => Container(
                                          color: card.primaryColor,
                                          alignment: Alignment.center,
                                          child: Text(
                                            card.glyph,
                                            style: TextStyle(
                                              color: card.secondaryColor,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w900,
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
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF9333EA),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 0.8,
                                            ),
                                          ),
                                          child: Text(
                                            '${card.elixir}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 7.5,
                                              fontWeight: FontWeight.w900,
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

                const Spacer(),

                // Nút Kho bài 3D xanh dương
                _RoyalButton(
                  height: 48,
                  topColor: const Color(0xFF3B82F6),
                  bottomColor: const Color(0xFF1D4ED8),
                  lipColor: const Color(0xFF1E3A8A),
                  borderColor: const Color(0xFF93C5FD),
                  icon: Icons.style_rounded,
                  label: 'KHO BÀI (8/32 LÁ)',
                  textColor: Colors.white,
                  fontSize: 15,
                  onTap: _openDeckScreen,
                ),
                const SizedBox(height: 12),

                // Nút CHIẾN ĐẤU 3D vàng rực kiểu Clash Royale
                _RoyalButton(
                  height: 58,
                  topColor: const Color(0xFFFDE047),
                  bottomColor: const Color(0xFFF59E0B),
                  lipColor: const Color(0xFF92400E),
                  borderColor: const Color(0xFFFEF9C3),
                  icon: Icons.play_arrow_rounded,
                  label: 'CHIẾN ĐẤU!',
                  textColor: const Color(0xFF451A03),
                  fontSize: 20,
                  onTap: _startBattle,
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
      if (_showSettings)
        SettingsDialog(onClose: () => setState(() => _showSettings = false)),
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
            // Dải bóng kính phía trên nút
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
