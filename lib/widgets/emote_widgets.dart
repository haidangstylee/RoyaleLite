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
      width: 304,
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
            color: Colors.black.withAlpha(185),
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
              final isGg = kind == EmoteKind.gg;
              return GestureDetector(
                onTap: isCooling ? null : () => onSelect(kind),
                child: AnimatedOpacity(
                  opacity: isCooling ? 0.45 : 1.0,
                  duration: const Duration(milliseconds: 120),
                  child: Container(
                    padding: const EdgeInsets.only(bottom: 2.8),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(155),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: kind.accentColor,
                          width: 2.0,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              kind.imageAsset,
                              fit: BoxFit.cover,
                              cacheWidth: 128,
                              errorBuilder: (_, __, ___) => Center(
                                child: Text(
                                  kind.emoji,
                                  style: TextStyle(
                                    fontSize: isGg ? 20 : 28,
                                    fontWeight: FontWeight.w900,
                                    color: isGg
                                        ? const Color(0xFFD97706)
                                        : Colors.black,
                                  ),
                                ),
                              ),
                            ),
                            // GG chỉ hiển thị đúng 1 từ GG (không kèm nhãn phụ bên dưới)
                            if (!isGg)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  color: Colors.black.withAlpha(175),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 1.5,
                                  ),
                                  child: Text(
                                    kind.label,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8.6,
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
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Bóng thoại Emoji 3D nhỏ gọn nền trắng kiểu Clash Royale (GG chỉ có 1 từ)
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
    final isGg = emote.kind == EmoteKind.gg;

    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale.clamp(0.0, 1.2),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isGg ? 7 : 8,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isPlayer
                    ? const Color(0xFF2563EB)
                    : const Color(0xFFDC2626),
                width: 2.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(125),
                  blurRadius: 6,
                  offset: const Offset(0, 2.5),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: isGg ? 42 : 34,
                    height: isGg ? 30 : 34,
                    child: Image.asset(
                      emote.kind.imageAsset,
                      fit: BoxFit.cover,
                      cacheWidth: 128,
                      errorBuilder: (_, __, ___) => Center(
                        child: Text(
                          emote.kind.emoji,
                          style: TextStyle(
                            fontSize: isGg ? 16 : 22,
                            fontWeight: FontWeight.w900,
                            color: isGg
                                ? const Color(0xFFD97706)
                                : Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (!isGg) ...[
                  const SizedBox(width: 5),
                  Text(
                    emote.kind.label,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
