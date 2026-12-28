import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sound_manager.dart';
import '../models/card_catalog.dart';
import '../models/card_model.dart';
import '../widgets/card_slot_widget.dart';

class DeckScreen extends StatefulWidget {
  final List<String> initialDeckIds;

  const DeckScreen({super.key, required this.initialDeckIds});

  @override
  State<DeckScreen> createState() => _DeckScreenState();
}

class _DeckScreenState extends State<DeckScreen> {
  final Random _rng = Random();
  late final Set<String> _selectedIds;
  CardModel _focusedCard = CardCatalog.allCards.first;

  @override
  void initState() {
    super.initState();
    _selectedIds = Set<String>.from(widget.initialDeckIds);
    if (_selectedIds.isNotEmpty) {
      _focusedCard = CardCatalog.byId(_selectedIds.first);
    }
  }

  void _toggleCard(CardModel card) {
    HapticFeedback.selectionClick();
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.55);
    setState(() {
      _focusedCard = card;
      if (_selectedIds.contains(card.id)) {
        _selectedIds.remove(card.id);
      } else if (_selectedIds.length < CardCatalog.deckSize) {
        _selectedIds.add(card.id);
      }
    });
  }

  void _randomizeDeck() {
    HapticFeedback.lightImpact();
    SoundManager.instance.play(SfxKind.deploySwarm, volume: 0.6);
    setState(() {
      _selectedIds
        ..clear()
        ..addAll(CardCatalog.generateRandomDeckIds(_rng));
      _focusedCard = CardCatalog.byId(_selectedIds.first);
    });
  }

  void _saveAndClose() {
    if (_selectedIds.length != CardCatalog.deckSize) return;
    HapticFeedback.mediumImpact();
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.72);
    Navigator.of(context).pop(_selectedIds.toList(growable: false));
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = _selectedIds.length == CardCatalog.deckSize;
    final avgElixir = CardCatalog.averageElixir(_selectedIds);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Kho bài (${_selectedIds.length}/8)',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                'TB ${avgElixir.toStringAsFixed(1)} E',
                style: const TextStyle(
                  color: Color(0xFFE879F9),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _randomizeDeck,
                      icon: const Icon(Icons.shuffle_rounded, size: 18),
                      label: const Text(
                        'Chọn ngẫu nhiên 8 lá',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF93C5FD),
                        side: const BorderSide(color: Color(0xFF3B82F6)),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.78,
                ),
                itemCount: CardCatalog.allCards.length,
                itemBuilder: (context, index) {
                  final card = CardCatalog.allCards[index];
                  final selected = _selectedIds.contains(card.id);
                  final focused = _focusedCard.id == card.id;

                  return GestureDetector(
                    onTap: () => _toggleCard(card),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 100),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFFFACC15)
                              : focused
                                  ? Colors.white
                                  : card.frameColor.withAlpha(110),
                          width: selected ? 2.6 : 1.5,
                        ),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFFACC15).withAlpha(105),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8.5),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              card.imageAsset,
                              fit: BoxFit.cover,
                              cacheWidth: 256,
                              errorBuilder: (_, __, ___) => Container(
                                color: card.primaryColor,
                                alignment: Alignment.center,
                                child: Text(
                                  card.glyph,
                                  style: TextStyle(
                                    color: card.secondaryColor,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            if (!selected)
                              Container(color: Colors.black.withAlpha(90)),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 30,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withAlpha(220),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 2,
                              right: 2,
                              bottom: 3,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    card.shortName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      height: 1.0,
                                    ),
                                  ),
                                  Text(
                                    card.roleLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withAlpha(210),
                                      fontSize: 8.2,
                                      fontWeight: FontWeight.w600,
                                      height: 1.15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              top: 3,
                              left: 3,
                              child: ElixirCostBadge(
                                cost: card.elixir,
                                active: selected,
                                size: 19,
                              ),
                            ),
                            if (selected)
                              const Positioned(
                                top: 3,
                                right: 3,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    size: 17,
                                    color: Color(0xFFFACC15),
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
            ),
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _focusedCard.frameColor.withAlpha(170)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _focusedCard.frameColor,
                        width: 1.5,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6.5),
                      child: Image.asset(
                        _focusedCard.imageAsset,
                        fit: BoxFit.cover,
                        cacheWidth: 128,
                        errorBuilder: (_, __, ___) => Container(
                          color: _focusedCard.primaryColor,
                          alignment: Alignment.center,
                          child: Text(
                            _focusedCard.glyph,
                            style: TextStyle(
                              color: _focusedCard.secondaryColor,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _focusedCard.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: _focusedCard.frameColor.withAlpha(65),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: _focusedCard.frameColor,
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                _focusedCard.roleLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.0,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${_focusedCard.elixir}E • ${_focusedCard.targetLabel}',
                              style: const TextStyle(
                                color: Color(0xFFE879F9),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _focusedCard.isSpell
                              ? 'ST: ${_focusedCard.damage.round()} (Tháp: ${_focusedCard.crownTowerSpellDamage.round()}) • BK: ${_focusedCard.spellRadius.toStringAsFixed(1)}'
                                  '${_focusedCard.stunDuration > 0 ? ' • Choáng ${_focusedCard.stunDuration.toStringAsFixed(2)}s' : ''}'
                                  '${_focusedCard.knockback > 0 ? ' • Đẩy lùi' : ''}'
                              : 'SL x${_focusedCard.spawnCount} • HP ${_focusedCard.hp.round()} • ST ${_focusedCard.damage.round()} • Đánh ${_focusedCard.attackInterval.toStringAsFixed(2)}s • Chạy ${_focusedCard.moveSpeed.toStringAsFixed(1)} • Tầm ${_focusedCard.range.toStringAsFixed(1)}',
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 10.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  onPressed: isComplete ? _saveAndClose : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: const Color(0xFF0F172A),
                    disabledBackgroundColor: const Color(0xFF334155),
                    disabledForegroundColor: const Color(0xFF94A3B8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    isComplete
                        ? 'LƯU BỘ BÀI (8/8)'
                        : 'Chọn đủ 8 lá (thiếu ${8 - _selectedIds.length})',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
