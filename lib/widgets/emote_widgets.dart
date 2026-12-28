import 'package:flutter/material.dart';

import '../models/emote_model.dart';

class EmotePickerPopup extends StatelessWidget {
  final double cooldownSeconds;
  final void Function(EmoteKind kind) onSelect;

  const EmotePickerPopup({
    super.key,
    required this.cooldownSeconds,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isCooling = cooldownSeconds > 0.0;

    return Container(
      width: 300,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF283A63), Color(0xFF15203B)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFACC15), width: 2.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(175),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCooling)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                'Chờ ${cooldownSeconds.toStringAsFixed(1)}s...',
                style: const TextStyle(
                  color: Color(0xFFFDE047),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 7,
            crossAxisSpacing: 7,
            childAspectRatio: 0.90,
            children: EmoteKind.values.map((kind) {
              return GestureDetector(
                onTap: isCooling ? null : () => onSelect(kind),
                child: AnimatedOpacity(
                  opacity: isCooling ? 0.45 : 1.0,
                  duration: const Duration(milliseconds: 120),
                  child: Container(
                    padding: const EdgeInsets.only(bottom: 2.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(145),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            kind.accentColor.withAlpha(110),
                            kind.accentColor.withAlpha(46),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: kind.accentColor.withAlpha(235),
                          width: 1.5,
                        ),
                      ),
                      child: kind == EmoteKind.gg
                          ? const Center(
                              child: Text(
                                'GG',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFFDE047),
                                  height: 1.0,
                                ),
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  kind.emoji,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    height: 1.05,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  kind.label,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    height: 1.0,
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
    );
  }
}

/// Bóng thoại Emoji nhỏ gọn trở lại như cũ để không che sân đấu 4.7".
class EmoteSpeechBubble extends StatelessWidget {
  final ActiveEmote emote;
  final bool isPlayer;

  const EmoteSpeechBubble({
    super.key,
    required this.emote,
    required this.isPlayer,
  });

  @override
  Widget build(BuildContext context) {
    final p = emote.progress;
    final scale = p < 0.12
        ? (0.5 + (p / 0.12) * 0.62)
        : p < 0.22
            ? (1.12 - ((p - 0.12) / 0.10) * 0.12)
            : p > 0.85
                ? (1.0 - (p - 0.85) / 0.15)
                : 1.0;
    final opacity = p > 0.80 ? (1.0 - (p - 0.80) / 0.20).clamp(0.0, 1.0) : 1.0;

    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale.clamp(0.0, 1.2),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Color(0xFFF1F5F9)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isPlayer
                    ? const Color(0xFF2563EB)
                    : const Color(0xFFDC2626),
                width: 2.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(110),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: emote.kind == EmoteKind.gg
                ? const Text(
                    'GG',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFD97706),
                      height: 1.0,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        emote.kind.emoji,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        emote.kind.label,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
