import 'package:flutter/material.dart';

import '../ai/ai_memory.dart';
import '../models/card_catalog.dart';

class AiMemoryDialog extends StatefulWidget {
  const AiMemoryDialog({super.key});

  @override
  State<AiMemoryDialog> createState() => _AiMemoryDialogState();
}

class _AiMemoryDialogState extends State<AiMemoryDialog> {
  String _selectedRole = 'building';

  static const List<(String id, String label)> _roles = [
    ('building', 'Tháp'),
    ('tank', 'Tank'),
    ('ranged', 'Tầm xa'),
    ('swarm', 'Đàn'),
    ('spell', 'Phép'),
  ];

  static final Map<String, String> _cardNames = {
    for (final c in CardCatalog.allCards) c.id: c.shortName,
  };

  String _nameOf(String id) => _cardNames[id] ?? id;

  List<MapEntry<String, double>> _topPositive(
    Map<String, double> source, {
    int limit = 5,
    double minVal = 0.15,
  }) {
    final list = source.entries.where((e) => e.value >= minVal).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (list.length > limit) return list.sublist(0, limit);
    return list;
  }

  String _formatCtxKey(String key) {
    final parts = key.split('|');
    if (parts.length < 4) return key;
    final card = _nameOf(parts[0]);
    final phase = parts[1] == 'def' ? 'Thủ' : 'Công';
    final timing = parts[2] == 'late' ? 'Cuối trận' : 'Đầu trận';
    final hp = parts[3] == 'low' ? 'Tháp yếu' : 'Tháp khỏe';
    return '$card • $phase • $timing • $hp';
  }

  @override
  Widget build(BuildContext context) {
    final mem = AiMemory.instance;
    final topCards = _topPositive(mem.cardBonus, limit: 5, minVal: 0.15);
    final topCounters = _topPositive(mem.counterBonus, limit: 5, minVal: 0.2);
    final topCtx = _topPositive(mem.contextBonus, limit: 4, minVal: 0.2);
    final topDuo = _topPositive(mem.duoSynergyBonus, limit: 4, minVal: 0.2);

    final favLane = mem.enemyFavoriteLane;
    final laneText = favLane == 0
        ? 'Làn trái'
        : favLane == 2
            ? 'Làn phải'
            : 'Cân bằng';
    final habits = <String>[
      if (mem.enemyLovesSwarm) 'Ưa đàn lính',
      if (mem.enemyLovesAir) 'Ưa không quân',
      if (mem.enemyLovesTank) 'Ưa Tank',
    ];
    final hasAnyData = mem.matchesLearned.value > 0 ||
        mem.cardBonus.isNotEmpty ||
        mem.contextBonus.isNotEmpty ||
        mem.spotBonus.isNotEmpty;

    final isTablet = MediaQuery.sizeOf(context).shortestSide >= 600.0;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isTablet ? 40 : 16,
        vertical: isTablet ? 28 : 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isTablet ? 520 : 360,
          maxHeight: isTablet ? 760 : 560,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFC084FC).withAlpha(140),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(165),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.psychology_rounded,
                      color: Color(0xFFC084FC),
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Chi tiết Trí nhớ AI',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF94A3B8),
                        size: 20,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFF1E293B)),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 4 ô tổng quan số mẫu đã học
                      Row(
                        children: [
                          _statChip(
                            'Trận học',
                            '${mem.matchesLearned.value}',
                            const Color(0xFFC084FC),
                          ),
                          const SizedBox(width: 6),
                          _statChip(
                            'Ngữ cảnh',
                            '${mem.contextBonus.length}',
                            const Color(0xFF38BDF8),
                          ),
                          const SizedBox(width: 6),
                          _statChip(
                            'Khắc chế',
                            '${mem.counterBonus.length}',
                            const Color(0xFF34D399),
                          ),
                          const SizedBox(width: 6),
                          _statChip(
                            'Ô 3×3 / 2v2',
                            '${mem.spotBonus.length}/${mem.duoSynergyBonus.length}',
                            const Color(0xFFFBBF24),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Thói quen AI đọc được ở người chơi
                      _sectionBox(
                        title: 'Thói quen AI đang đọc được',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Làn ưa đánh: $laneText • Lệch đặt tháp: ${mem.buildingOffsetBias >= 0 ? '+' : ''}${mem.buildingOffsetBias.toStringAsFixed(2)} ô',
                              style: const TextStyle(
                                color: Color(0xFFE2E8F0),
                                fontSize: 11.0,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              habits.isEmpty
                                  ? 'Xu hướng bộ bài: Chưa đủ dữ liệu'
                                  : 'Xu hướng bộ bài: ${habits.join(' • ')}',
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 10.6,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Bản đồ nhiệt vị trí 3x3
                      _sectionBox(
                        title: 'Bản đồ nhiệt vị trí đặt bài (3×3)',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: _roles.map((r) {
                                  final selected = _selectedRole == r.$1;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 5),
                                    child: GestureDetector(
                                      onTap: () => setState(
                                        () => _selectedRole = r.$1,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? const Color(0xFF7C3AED)
                                              : const Color(0xFF1E293B),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: selected
                                                ? const Color(0xFFC084FC)
                                                : const Color(0xFF334155),
                                          ),
                                        ),
                                        child: Text(
                                          r.$2,
                                          style: TextStyle(
                                            color: selected
                                                ? Colors.white
                                                : const Color(0xFFCBD5E1),
                                            fontSize: 10.4,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildHeatmapGrid(mem),
                            const SizedBox(height: 4),
                            const Text(
                              'Hàng trên: Sát cầu • Giữa: Giữa sân • Dưới: Sau trụ (màu xanh = hiệu quả, đỏ = lỗ dầu)',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 9.2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!hasAnyData) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B).withAlpha(140),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Chưa có dữ liệu học tập nào. Hãy chơi vài trận 1v1, 2v2 hoặc AI vs AI để AI bắt đầu ghi nhớ nhé!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11.0,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      if (topCards.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _sectionBox(
                          title: 'Top thẻ AI đánh giá hiệu quả',
                          child: Column(
                            children: topCards
                                .map(
                                  (e) => _scoreRow(
                                    _nameOf(e.key),
                                    e.value,
                                    const Color(0xFF34D399),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ],
                      if (topCounters.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _sectionBox(
                          title: 'Top cặp khắc chế mạnh nhất',
                          child: Column(
                            children: topCounters.map((e) {
                              final parts = e.key.split('|');
                              final label = parts.length == 2
                                  ? '${_nameOf(parts[0])} → ${_nameOf(parts[1])}'
                                  : e.key;
                              return _scoreRow(
                                label,
                                e.value,
                                const Color(0xFF38BDF8),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                      if (topCtx.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _sectionBox(
                          title: 'Top mẫu ngữ cảnh (Q-Learning)',
                          child: Column(
                            children: topCtx
                                .map(
                                  (e) => _scoreRow(
                                    _formatCtxKey(e.key),
                                    e.value,
                                    const Color(0xFFC084FC),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ],
                      if (topDuo.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _sectionBox(
                          title: 'Top cặp phối hợp 2v2',
                          child: Column(
                            children: topDuo.map((e) {
                              final parts = e.key.split('|');
                              final label = parts.length == 2
                                  ? '${_nameOf(parts[0])} + ${_nameOf(parts[1])}'
                                  : e.key;
                              return _scoreRow(
                                label,
                                e.value,
                                const Color(0xFFFBBF24),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeatmapGrid(AiMemory mem) {
    const rowLabels = ['Cầu', 'Giữa', 'Sau'];
    const colLabels = ['Trái', 'Giữa', 'Phải'];
    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 34),
            for (var c = 0; c < 3; c++)
              Expanded(
                child: Text(
                  colLabels[c],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 9.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var r = 0; r < 3; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    rowLabels[r],
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 9.6,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                for (var c = 0; c < 3; c++)
                  Expanded(
                    child: _heatCell(
                      mem.spotBonus[AiMemory.spotKey(
                            roleGroup: _selectedRole,
                            col: c,
                            row: r,
                          )] ??
                          0.0,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _heatCell(double value) {
    final absV = value.abs().clamp(0.0, 6.0);
    final intensity = (absV / 6.0).clamp(0.0, 1.0);
    final Color bg;
    final Color border;
    final Color textColor;
    if (value.abs() < 0.05) {
      bg = const Color(0xFF1E293B);
      border = const Color(0xFF334155);
      textColor = const Color(0xFF64748B);
    } else if (value > 0) {
      bg = const Color(0xFF10B981).withAlpha((55 + intensity * 145).round());
      border = const Color(0xFF34D399).withAlpha(160);
      textColor = const Color(0xFFECFDF5);
    } else {
      bg = const Color(0xFFEF4444).withAlpha((55 + intensity * 145).round());
      border = const Color(0xFFFCA5A5).withAlpha(160);
      textColor = const Color(0xFFFEF2F2);
    }
    final label = value.abs() < 0.05
        ? '—'
        : '${value > 0 ? '+' : ''}${value.toStringAsFixed(1)}';
    return Container(
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 10.2,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _statChip(String label, String value, Color accent) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B).withAlpha(185),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: accent.withAlpha(110), width: 0.9),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: accent,
                fontSize: 12.2,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 8.6,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionBox({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withAlpha(140),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155), width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }

  Widget _scoreRow(String label, double score, Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFE2E8F0),
                fontSize: 10.6,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
            decoration: BoxDecoration(
              color: accent.withAlpha(42),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '+${score.toStringAsFixed(1)}',
              style: TextStyle(
                color: accent,
                fontSize: 10.0,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
