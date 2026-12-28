import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sound_manager.dart';
import '../engine/storage_service.dart';
import '../models/card_catalog.dart';
import '../models/card_model.dart';
import '../models/tower_skin.dart';
import '../widgets/card_slot_widget.dart';
import '../widgets/tower_skin_painter.dart';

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
  bool _editingOpponentTower = false;
  late String _playerTowerSkinId;
  late String _opponentTowerSkinId;

  @override
  void initState() {
    super.initState();
    _selectedIds = Set<String>.from(widget.initialDeckIds);
    if (_selectedIds.isNotEmpty) {
      _focusedCard = CardCatalog.byId(_selectedIds.first);
    }
    _playerTowerSkinId = StorageService.instance.playerTowerSkinId;
    _opponentTowerSkinId = StorageService.instance.opponentTowerSkinId;
  }

  void _selectTowerSkin(String skinId) {
    HapticFeedback.selectionClick();
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.55);
    setState(() {
      if (_editingOpponentTower) {
        _opponentTowerSkinId = skinId;
      } else {
        _playerTowerSkinId = skinId;
      }
    });
    if (_editingOpponentTower) {
      StorageService.instance.saveOpponentTowerSkin(skinId);
    } else {
      StorageService.instance.savePlayerTowerSkin(skinId);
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
          '${widget.slotLabel} (${_selectedIds.length}/8 • 32 lá)',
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
                  label: const Text(
                    'Chọn ngẫu nhiên 8 lá (từ 32 lá)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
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
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.78,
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: _TeamTowerToggle(
                  label: 'Tháp của bạn',
                  skinName: TowerSkinCatalog.byId(_playerTowerSkinId).name,
                  accent: const Color(0xFF38BDF8),
                  selected: !_editingOpponentTower,
                  onTap: () => setState(() => _editingOpponentTower = false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TeamTowerToggle(
                  label: 'Tháp đối thủ',
                  skinName: TowerSkinCatalog.byId(_opponentTowerSkinId).name,
                  accent: const Color(0xFFEF4444),
                  selected: _editingOpponentTower,
                  onTap: () => setState(() => _editingOpponentTower = true),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.24,
            ),
            itemCount: TowerSkinCatalog.all.length,
            itemBuilder: (context, index) {
              final skin = TowerSkinCatalog.all[index];
              final isMine = _playerTowerSkinId == skin.id;
              final isEnemy = _opponentTowerSkinId == skin.id;
              final isActive = _editingOpponentTower ? isEnemy : isMine;
              final badgeText = isMine && isEnemy
                  ? 'CẢ HAI'
                  : isMine
                      ? 'BẠN'
                      : isEnemy
                          ? 'ĐỊCH'
                          : null;

              return GestureDetector(
                onTap: () => _selectTowerSkin(skin.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isActive
                          ? const Color(0xFFFDE047)
                          : const Color(0xFF334155),
                      width: isActive ? 2.4 : 1.2,
                    ),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: const Color(0xFFFACC15).withAlpha(110),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: TowerSkinPreviewPainter(
                                  skin: skin,
                                  isPlayer: !_editingOpponentTower,
                                ),
                              ),
                            ),
                            if (badgeText != null)
                              Positioned(
                                top: 4,
                                right: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMine && isEnemy
                                        ? const Color(0xFFF59E0B)
                                        : isMine
                                            ? const Color(0xFF0EA5E9)
                                            : const Color(0xFFDC2626),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 0.9,
                                    ),
                                  ),
                                  child: Text(
                                    badgeText,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w900,
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        skin.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.0,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                        ),
                      ),
                      Text(
                        skin.tagline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 9.2,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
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
      ],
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

class _TeamTowerToggle extends StatelessWidget {
  final String label;
  final String skinName;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  const _TeamTowerToggle({
    required this.label,
    required this.skinName,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent.withAlpha(42) : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? accent : const Color(0xFF334155),
            width: selected ? 2.0 : 1.1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF94A3B8),
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              skinName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: accent,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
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
