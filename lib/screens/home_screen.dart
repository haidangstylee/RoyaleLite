import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sound_manager.dart';
import '../models/card_catalog.dart';
import '../models/game_state.dart';
import 'battle_screen.dart';
import 'deck_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AiDifficulty _difficulty = AiDifficulty.medium;
  List<String> _deckIds = List<String>.from(CardCatalog.defaultPlayerDeckIds);

  Future<void> _openDeckScreen() async {
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.6);
    final updated = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute(
        builder: (_) => DeckScreen(initialDeckIds: _deckIds),
      ),
    );
    if (updated != null && updated.length == CardCatalog.deckSize) {
      setState(() => _deckIds = updated);
    }
  }

  void _startBattle() {
    HapticFeedback.mediumImpact();
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.7);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BattleScreen(
          difficulty: _difficulty,
          playerDeckIds: List<String>.from(_deckIds),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avgElixir = CardCatalog.averageElixir(_deckIds);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0F172A),
              Color(0xFF1E3A8A),
              Color(0xFF0F172A),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: SoundManager.instance.enabled,
                    builder: (context, soundOn, _) {
                      return IconButton(
                        onPressed: SoundManager.instance.toggleEnabled,
                        style: IconButton.styleFrom(
                          backgroundColor:
                              const Color(0xFF1E293B).withAlpha(220),
                          side: const BorderSide(color: Color(0xFF475569)),
                        ),
                        icon: Icon(
                          soundOn
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          color: soundOn
                              ? const Color(0xFFFACC15)
                              : const Color(0xFF94A3B8),
                          size: 20,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B).withAlpha(220),
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFFFACC15), width: 2.5),
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    color: Color(0xFFFACC15),
                    size: 40,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'ROYALE LITE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Chiến thuật 2 làn • Offline • 60fps',
                  style: TextStyle(
                    color: Color(0xFF93C5FD),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withAlpha(210),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ĐỘ KHÓ AI',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: AiDifficulty.values.map((diff) {
                          final selected = diff == _difficulty;
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3),
                              child: GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  SoundManager.instance
                                      .play(SfxKind.uiSelect, volume: 0.6);
                                  setState(() => _difficulty = diff);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 120),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? _difficultyColor(diff)
                                        : const Color(0xFF1E293B),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: selected
                                          ? Colors.white
                                          : const Color(0xFF475569),
                                      width: selected ? 1.8 : 1.0,
                                    ),
                                  ),
                                  child: Text(
                                    diff.label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _difficulty.description,
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withAlpha(210),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'BỘ BÀI HIỆN TẠI (8/16)',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            'TB ${avgElixir.toStringAsFixed(1)} Elixir',
                            style: const TextStyle(
                              color: Color(0xFFE879F9),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: _deckIds.map((id) {
                          final card = CardCatalog.byId(id);
                          return Expanded(
                            child: AspectRatio(
                              aspectRatio: 0.78,
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(
                                    color: card.frameColor,
                                    width: 1.4,
                                  ),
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
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: _openDeckScreen,
                    icon: const Icon(Icons.style_rounded, size: 20),
                    label: const Text(
                      'Kho bài (Chọn 8/16 lá)',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(
                        color: Color(0xFF93C5FD),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _startBattle,
                    icon: const Icon(Icons.play_arrow_rounded, size: 28),
                    label: const Text(
                      'BẮT ĐẦU TRẬN',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: const Color(0xFF0F172A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _difficultyColor(AiDifficulty diff) {
    switch (diff) {
      case AiDifficulty.easy:
        return const Color(0xFF16A34A);
      case AiDifficulty.medium:
        return const Color(0xFFD97706);
      case AiDifficulty.hard:
        return const Color(0xFFDC2626);
    }
  }
}
