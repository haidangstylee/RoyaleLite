import 'package:flutter/material.dart';

import '../ai/ai_memory.dart';
import '../engine/sound_manager.dart';
import '../engine/storage_service.dart';
import '../models/arena_theme.dart';
import '../models/game_state.dart';
import 'ai_memory_dialog.dart';

class SettingsDialog extends StatelessWidget {
  final VoidCallback onClose;

  const SettingsDialog({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).shortestSide >= 600.0;
    return Container(
      color: Colors.black.withAlpha(165),
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 28 : 14,
        vertical: isTablet ? 26 : 18,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isTablet ? 480 : 306,
          maxHeight: isTablet ? 760 : 560,
        ),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF283C6E), Color(0xFF15203B)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFACC15), width: 2.2),
            boxShadow: const [
              BoxShadow(color: Color(0xFF090D16), offset: Offset(0, 6)),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.settings_rounded, color: Color(0xFFFDE047), size: 22),
                SizedBox(width: 6),
                Text(
                  'CÀI ĐẶT',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<bool>(
              valueListenable: StorageService.instance.fullScreenNotifier,
              builder: (context, fullOn, _) {
                return GestureDetector(
                  onTap: () => StorageService.instance.saveFullScreen(!fullOn),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A).withAlpha(170),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: fullOn
                            ? const Color(0xFF4ADE80)
                            : const Color(0xFF334155),
                        width: fullOn ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          fullOn
                              ? Icons.fullscreen_rounded
                              : Icons.fullscreen_exit_rounded,
                          color: fullOn
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFF94A3B8),
                          size: 21,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Toàn màn hình',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Ẩn thanh trạng thái khi chơi',
                                style: TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 9.8,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: fullOn,
                          activeTrackColor: const Color(0xFF22C55E),
                          onChanged: (v) =>
                              StorageService.instance.saveFullScreen(v),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<double>(
              valueListenable: SoundManager.instance.bgmVolume,
              builder: (context, bgmVol, _) {
                return ValueListenableBuilder<bool>(
                  valueListenable: SoundManager.instance.bgmEnabled,
                  builder: (context, bgmOn, _) {
                    return _VolumeRow(
                      icon: Icons.music_note_rounded,
                      label: 'Nhạc nền (BGM)',
                      enabled: bgmOn,
                      volume: bgmVol,
                      accent: const Color(0xFF38BDF8),
                      onToggle: SoundManager.instance.toggleBgm,
                      onChanged: SoundManager.instance.setBgmVolume,
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<double>(
              valueListenable: SoundManager.instance.sfxVolume,
              builder: (context, sfxVol, _) {
                return ValueListenableBuilder<bool>(
                  valueListenable: SoundManager.instance.enabled,
                  builder: (context, sfxOn, _) {
                    return _VolumeRow(
                      icon: Icons.graphic_eq_rounded,
                      label: 'Hiệu ứng (SFX)',
                      enabled: sfxOn,
                      volume: sfxVol,
                      accent: const Color(0xFFFACC15),
                      onToggle: SoundManager.instance.toggleEnabled,
                      onChanged: SoundManager.instance.setSfxVolume,
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<String>(
              valueListenable: StorageService.instance.arenaThemeIdNotifier,
              builder: (context, activeThemeId, _) {
                return Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withAlpha(170),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF334155),
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.landscape_rounded,
                            color: Color(0xFF4ADE80),
                            size: 19,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Khung cảnh đấu trường',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 32,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _ArenaThemeChip(
                              label: '🎲 Ngẫu nhiên',
                              selected:
                                  activeThemeId == ArenaThemeCatalog.randomId,
                              onTap: () => StorageService.instance
                                  .saveArenaThemeId(ArenaThemeCatalog.randomId),
                            ),
                            ...ArenaThemeCatalog.all.map(
                              (t) => Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: _ArenaThemeChip(
                                  label: '${t.emoji} ${t.name}',
                                  selected: activeThemeId == t.id,
                                  accent: t.lightGrass,
                                  onTap: () => StorageService.instance
                                      .saveArenaThemeId(t.id),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<int>(
              valueListenable: AiMemory.instance.matchesLearned,
              builder: (context, learnedCount, _) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withAlpha(170),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF334155),
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.psychology_rounded,
                            color: Color(0xFFC084FC),
                            size: 21,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Trí nhớ AI học hỏi',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Đã học từ $learnedCount trận đấu',
                                  style: const TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 9.8,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                showDialog<void>(
                                  context: context,
                                  builder: (_) => const AiMemoryDialog(),
                                );
                              },
                              icon: const Icon(
                                Icons.insights_rounded,
                                size: 14,
                              ),
                              label: const Text(
                                'Chi tiết',
                                style: TextStyle(
                                  fontSize: 10.8,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFD8B4FE),
                                side: BorderSide(
                                  color: const Color(0xFFC084FC).withAlpha(130),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: const Size(0, 28),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: learnedCount == 0
                                ? null
                                : () => StorageService.instance.resetAiMemory(),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFFCA5A5),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              minimumSize: const Size(0, 28),
                            ),
                            child: const Text(
                              'Đặt lại',
                              style: TextStyle(
                                fontSize: 11.0,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<GraphicsQuality>(
              valueListenable: StorageService.instance.graphicsQualityNotifier,
              builder: (context, quality, _) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withAlpha(170),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF334155),
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            color: Color(0xFF38BDF8),
                            size: 19,
                          ),
                          SizedBox(width: 7),
                          Text(
                            'Chất lượng đồ họa',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: GraphicsQuality.values.map((q) {
                          final selected = quality == q;
                          final accent = q == GraphicsQuality.ultra
                              ? const Color(0xFFC084FC)
                              : q == GraphicsQuality.high
                                  ? const Color(0xFF38BDF8)
                                  : const Color(0xFF34D399);
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2.5),
                              child: GestureDetector(
                                onTap: () {
                                  SoundManager.instance.play(
                                    SfxKind.uiSelect,
                                    volume: 0.55,
                                  );
                                  StorageService.instance.saveGraphicsQuality(q);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                    horizontal: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? accent.withAlpha(65)
                                        : const Color(0xFF1E293B),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: selected
                                          ? accent
                                          : const Color(0xFF334155),
                                      width: selected ? 1.4 : 0.9,
                                    ),
                                  ),
                                  child: Text(
                                    q.label,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : const Color(0xFFCBD5E1),
                                      fontSize: 10.6,
                                      fontWeight: FontWeight.w800,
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
                        quality.hint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 9.6,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        SoundManager.instance.play(SfxKind.emoteCrown, volume: 0.9),
                    icon: const Icon(Icons.volume_up_rounded, size: 17),
                    label: const Text(
                      'Thử SFX',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFFDE047),
                      side: const BorderSide(color: Color(0xFFFACC15)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: onClose,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: const Color(0xFF0F172A),
                    ),
                    child: const Text(
                      'Xong',
                      style: TextStyle(fontWeight: FontWeight.w900),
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
}

class _ArenaThemeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _ArenaThemeChip({
    required this.label,
    required this.selected,
    this.accent = const Color(0xFFFACC15),
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFFACC15)
              : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? const Color(0xFFFEF08A) : accent.withAlpha(140),
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF0F172A) : Colors.white,
            fontSize: 10.6,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _VolumeRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final double volume;
  final Color accent;
  final VoidCallback onToggle;
  final ValueChanged<double> onChanged;

  const _VolumeRow({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.volume,
    required this.accent,
    required this.onToggle,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withAlpha(170),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onToggle,
                child: Icon(
                  enabled ? icon : Icons.volume_off_rounded,
                  color: enabled ? accent : const Color(0xFF64748B),
                  size: 20,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                enabled ? '${(volume * 100).round()}%' : 'Tắt',
                style: TextStyle(
                  color: enabled ? accent : const Color(0xFF64748B),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accent,
              inactiveTrackColor: const Color(0xFF334155),
              thumbColor: Colors.white,
              overlayColor: accent.withAlpha(50),
              trackHeight: 4,
            ),
            child: Slider(
              value: enabled ? volume : 0.0,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
