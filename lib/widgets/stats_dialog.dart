import 'package:flutter/material.dart';

import '../engine/storage_service.dart';

class StatsDialog extends StatelessWidget {
  final VoidCallback onClose;

  const StatsDialog({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withAlpha(165),
      alignment: Alignment.center,
      child: Container(
        width: 292,
        padding: const EdgeInsets.all(20),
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
        child: ValueListenableBuilder<PlayerStats>(
          valueListenable: StorageService.instance.stats,
          builder: (context, s, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.emoji_events_rounded,
                      color: Color(0xFFFDE047),
                      size: 24,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'THÀNH TÍCH CỦA BẠN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.85,
                  children: [
                    _StatCard(
                      label: 'Chiến thắng',
                      value: '${s.wins}',
                      color: const Color(0xFF4ADE80),
                    ),
                    _StatCard(
                      label: 'Thất bại',
                      value: '${s.losses}',
                      color: const Color(0xFFF87171),
                    ),
                    _StatCard(
                      label: 'Tỉ lệ thắng',
                      value: '${s.winRate.toStringAsFixed(0)}%',
                      color: const Color(0xFF38BDF8),
                    ),
                    _StatCard(
                      label: 'Tổng vương miện',
                      value: '${s.totalCrowns}',
                      color: const Color(0xFFFACC15),
                    ),
                    _StatCard(
                      label: 'Chuỗi hiện tại',
                      value: '${s.currentStreak}',
                      color: const Color(0xFFFB923C),
                    ),
                    _StatCard(
                      label: 'Kỷ lục chuỗi',
                      value: '${s.bestStreak}',
                      color: const Color(0xFFE879F9),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: StorageService.instance.resetStats,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFCA5A5),
                          side: const BorderSide(color: Color(0xFFEF4444)),
                        ),
                        child: const Text(
                          'Đặt lại',
                          style: TextStyle(fontWeight: FontWeight.w800),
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
                          'Đóng',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withAlpha(185),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withAlpha(155), width: 1.3),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
