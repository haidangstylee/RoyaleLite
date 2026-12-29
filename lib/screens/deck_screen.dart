import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sound_manager.dart';
import '../models/card_catalog.dart';
import '../models/card_model.dart';
import '../models/tower_skin.dart';
import '../widgets/card_art_view.dart';
import '../widgets/card_slot_widget.dart';
import '../widgets/tower_skin_picker.dart';

class DeckScreen extends StatefulWidget {
  final List<String> initialDeckIds;
  final String slotLabel;

  const DeckScreen({
    super.key,
    required this.initialDeckIds,
    this.slotLabel = 'Bộ bài',
  });

  @override
  State<DeckScreen> createState() => _DeckScreenState();
}

class _DeckScreenState extends State<DeckScreen> {
  final Random _rng = Random();
  late final Set<String> _selectedIds;
  CardModel _focusedCard = CardCatalog.allCards.first;
  CardCategory? _filter;
  int _activeTab = 0; // 0 = Thẻ bài, 1 = Kiểu tháp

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

  List<CardModel> get _visibleCards {
    if (_filter == null) return CardCatalog.allCards;
    return CardCatalog.allCards
        .where((c) => c.category == _filter)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = _selectedIds.length == CardCatalog.deckSize;
    final avgElixir = CardCatalog.averageElixir(_selectedIds);
    final cards = _visibleCards;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          '${widget.slotLabel} (${_selectedIds.length}/8 • ${CardCatalog.allCards.length} lá)',
          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900),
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
            // Thanh chuyển tab Thẻ bài / Kiểu tháp ngay trong màn Kho bài
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: Row(
                  children: [
                    _TopTabBtn(
                      label: 'Thẻ bài (${_selectedIds.length}/8)',
                      icon: Icons.style_rounded,
                      selected: _activeTab == 0,
                      onTap: () => setState(() => _activeTab = 0),
                    ),
                    _TopTabBtn(
                      label: 'Kiểu tháp (${TowerSkinCatalog.all.length})',
                      icon: Icons.castle_rounded,
                      selected: _activeTab == 1,
                      onTap: () => setState(() => _activeTab = 1),
                    ),
                  ],
                ),
              ),
            ),
            if (_activeTab == 1)
              Expanded(child: _buildTowerSkinTab())
            else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _randomizeDeck,
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: Text(
                    'Chọn ngẫu nhiên 8 lá (từ ${CardCatalog.allCards.length} lá)',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF93C5FD),
                    side: const BorderSide(color: Color(0xFF3B82F6)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  _FilterChipBtn(
                    label: 'Tất cả',
                    selected: _filter == null,
                    onTap: () => setState(() => _filter = null),
                  ),
                  _FilterChipBtn(
                    label: 'Tank',
                    selected: _filter == CardCategory.tank,
                    onTap: () => setState(() => _filter = CardCategory.tank),
                  ),
                  _FilterChipBtn(
                    label: 'Cận chiến',
                    selected: _filter == CardCategory.melee,
                    onTap: () => setState(() => _filter = CardCategory.melee),
                  ),
                  _FilterChipBtn(
                    label: 'Tầm xa',
                    selected: _filter == CardCategory.ranged,
                    onTap: () => setState(() => _filter = CardCategory.ranged),
                  ),
                  _FilterChipBtn(
                    label: 'Bầy đàn',
                    selected: _filter == CardCategory.swarm,
                    onTap: () => setState(() => _filter = CardCategory.swarm),
                  ),
                  _FilterChipBtn(
                    label: 'Bay',
                    selected: _filter == CardCategory.flying,
                    onTap: () => setState(() => _filter = CardCategory.flying),
                  ),
                  _FilterChipBtn(
                    label: 'Phép',
                    selected: _filter == CardCategory.spell,
                    onTap: () => setState(() => _filter = CardCategory.spell),
                  ),
                  _FilterChipBtn(
                    label: 'Công trình',
                    selected: _filter == CardCategory.building,
                    onTap: () =>
                        setState(() => _filter = CardCategory.building),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: GridView.builder(
                padding: EdgeInsets.fromLTRB(
                  MediaQuery.sizeOf(context).shortestSide >= 600.0 ? 20 : 12,
                  4,
                  MediaQuery.sizeOf(context).shortestSide >= 600.0 ? 20 : 12,
                  12,
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:
                      MediaQuery.sizeOf(context).shortestSide >= 600.0 ? 6 : 4,
                  crossAxisSpacing:
                      MediaQuery.sizeOf(context).shortestSide >= 600.0 ? 12 : 8,
                  mainAxisSpacing:
                      MediaQuery.sizeOf(context).shortestSide >= 600.0 ? 12 : 8,
                  childAspectRatio:
                      MediaQuery.sizeOf(context).shortestSide >= 600.0
                          ? 0.80
                          : 0.78,
                ),
                itemCount: cards.length,
                itemBuilder: (context, index) {
                  final card = cards[index];
                  final selected = _selectedIds.contains(card.id);
                  final focused = _focusedCard.id == card.id;

                  return GestureDetector(
                    onTap: () => _toggleCard(card),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 110),
                      transform: Matrix4.translationValues(
                        0.0,
                        selected ? -2.5 : 0.0,
                        0.0,
                      ),
                      padding: const EdgeInsets.only(bottom: 4.0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: selected
                            ? const Color(0xFF92400E)
                            : const Color(0xFF0B1120),
                        boxShadow: [
                          BoxShadow(
                            color: selected
                                ? const Color(0xFFFACC15).withAlpha(95)
                                : Colors.black54,
                            blurRadius: selected ? 6 : 2,
                            offset: const Offset(0, 2.5),
                          ),
                        ],
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFFFDE047)
                                : focused
                                    ? Colors.white
                                    : card.frameColor.withAlpha(140),
                            width: selected ? 2.4 : 1.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8.2),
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
                                      stops: const [0.0, 0.30, 0.50, 1.0],
                                      colors: [
                                        Colors.white.withAlpha(55),
                                        Colors.white.withAlpha(12),
                                        Colors.transparent,
                                        Colors.black.withAlpha(45),
                                      ],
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
                                        fontSize: 9.8,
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
                                        fontSize: 8.0,
                                        fontWeight: FontWeight.w600,
                                        height: 1.15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                top: 2.5,
                                left: 2.5,
                                child: ElixirCostBadge(
                                  cost: card.elixir,
                                  active: selected,
                                  size: 20,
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
                      child: CardArtView(card: _focusedCard),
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
                          _buildDetailText(_focusedCard),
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
          ],
        ),
      ),
    );
  }

  Widget _buildTowerSkinTab() {
    return TowerSkinPickerView(
      bottomAction: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: SizedBox(
          width: double.infinity,
          height: 44,
          child: FilledButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.of(context).pop(
                _selectedIds.length == CardCatalog.deckSize
                    ? _selectedIds.toList(growable: false)
                    : null,
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0EA5E9),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'ĐÃ TỰ ĐỘNG LƯU • QUAY LẠI',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ),
    );
  }

  String _buildDetailText(CardModel c) {
    if (c.isSpell) {
      final parts = <String>[
        if (c.damage > 0)
          'ST ${c.damage.round()} (Tháp ${c.crownTowerSpellDamage.round()})',
        'BK ${c.spellRadius.toStringAsFixed(1)}',
        if (c.stunDuration > 0) 'Choáng ${c.stunDuration.toStringAsFixed(2)}s',
        if (c.freezeDuration > 0)
          'Đóng băng ${c.freezeDuration.toStringAsFixed(1)}s',
        if (c.spellDuration > 0)
          'Duy trì ${c.spellDuration.toStringAsFixed(1)}s',
        if (c.knockback > 0) 'Đẩy lùi',
      ];
      return parts.join(' • ');
    }
    final parts = <String>[
      'SL x${c.spawnCount}',
      c.shieldHp > 0
          ? 'HP ${c.hp.round()}+${c.shieldHp.round()}'
          : 'HP ${c.hp.round()}',
      'ST ${c.damage.round()}',
      'Đánh ${c.attackInterval.toStringAsFixed(2)}s',
      'Tầm ${c.range.toStringAsFixed(1)}',
      if (c.chargeMultiplier > 1.0) 'Đột kích x${c.chargeMultiplier.toStringAsFixed(1)}',
      if (c.slowOnHitDuration > 0) 'Làm chậm',
    ];
    return parts.join(' • ');
  }
}

class _TopTabBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TopTabBtn({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 34,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF59E0B) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? const Color(0xFF0F172A) : Colors.white70,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: selected ? const Color(0xFF0F172A) : Colors.white70,
                  fontSize: 12.0,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF59E0B) : const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? Colors.white : const Color(0xFF475569),
              width: 1.0,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFF0F172A) : Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}
