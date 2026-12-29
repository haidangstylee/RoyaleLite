import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sound_manager.dart';
import '../engine/storage_service.dart';
import '../models/tower_skin.dart';
import 'tower_skin_painter.dart';

/// Giao diện chọn 6 kiểu tháp 2.5D & 3 chế độ Tháp Queen cho Bạn & Đối thủ.
/// Dùng trực tiếp trên tab Kho bài ở HomeScreen lẫn trong DeckScreen.
class TowerSkinPickerView extends StatefulWidget {
  final Widget? bottomAction;

  const TowerSkinPickerView({
    super.key,
    this.bottomAction,
  });

  @override
  State<TowerSkinPickerView> createState() => _TowerSkinPickerViewState();
}

class _TowerSkinPickerViewState extends State<TowerSkinPickerView> {
  bool _editingOpponentTower = false;
  late String _playerTowerSkinId;
  late String _opponentTowerSkinId;
  late QueenTowerMode _playerQueenMode;
  late QueenTowerMode _opponentQueenMode;

  @override
  void initState() {
    super.initState();
    _playerTowerSkinId = StorageService.instance.playerTowerSkinId;
    _opponentTowerSkinId = StorageService.instance.opponentTowerSkinId;
    _playerQueenMode = StorageService.instance.playerQueenMode;
    _opponentQueenMode = StorageService.instance.opponentQueenMode;
  }

  void _selectQueenMode(QueenTowerMode mode) {
    HapticFeedback.selectionClick();
    SoundManager.instance.play(SfxKind.uiSelect, volume: 0.55);
    setState(() {
      if (_editingOpponentTower) {
        _opponentQueenMode = mode;
      } else {
        _playerQueenMode = mode;
      }
    });
    if (_editingOpponentTower) {
      StorageService.instance.saveOpponentQueenMode(mode);
    } else {
      StorageService.instance.savePlayerQueenMode(mode);
    }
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Row(
            children: List.generate(QueenTowerMode.values.length, (i) {
              final qm = QueenTowerMode.values[i];
              final curMode = _editingOpponentTower
                  ? _opponentQueenMode
                  : _playerQueenMode;
              final active = curMode == qm;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: i < QueenTowerMode.values.length - 1 ? 6 : 0,
                  ),
                  child: GestureDetector(
                    onTap: () => _selectQueenMode(qm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: active
                              ? const [Color(0xFFFACC15), Color(0xFFD97706)]
                              : const [Color(0xFF1E293B), Color(0xFF0F172A)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: active
                              ? const Color(0xFFFEF08A)
                              : const Color(0xFF475569),
                          width: active ? 1.8 : 1.0,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            qm.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: active
                                  ? const Color(0xFF451A03)
                                  : Colors.white,
                              fontSize: 10.6,
                              fontWeight: FontWeight.w900,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            qm.tagline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: active
                                  ? const Color(0xFF78350F)
                                  : const Color(0xFF94A3B8),
                              fontSize: 8.2,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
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
        if (widget.bottomAction != null) widget.bottomAction!,
      ],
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
