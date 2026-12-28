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
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          kind.accentColor.withAlpha(90),
                          kind.accentColor.withAlpha(38),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: kind.accentColor.withAlpha(220),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          kind.emoji,
                          style: TextStyle(
                            fontSize: kind == EmoteKind.gg ? 20 : 28,
                            fontWeight: FontWeight.w900,
                            color: kind == EmoteKind.gg
                                ? const Color(0xFFFDE047)
                                : Colors.white,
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
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Bóng thoại Emoji phóng lớn gấp >2 lần diện tích để nổi bật rõ rệt trên màn 4.7".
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
        ? (0.45 + (p / 0.12) * 0.68)
        : p < 0.22
            ? (1.13 - ((p - 0.12) / 0.10) * 0.13)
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
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Color(0xFFF1F5F9)],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: isPlayer
                    ? const Color(0xFF2563EB)
                    : const Color(0xFFDC2626),
                width: 3.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(135),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  emote.kind.emoji,
                  style: TextStyle(
                    fontSize: emote.kind == EmoteKind.gg ? 24 : 36,
                    fontWeight: FontWeight.w900,
                    color: emote.kind == EmoteKind.gg
                        ? const Color(0xFFD97706)
                        : Colors.black,
                    height: 1.0,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  emote.kind.label,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 16,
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
