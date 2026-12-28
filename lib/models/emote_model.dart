import 'dart:ui';

enum EmoteKind {
  laugh,
  thumbsUp,
  angry,
  cry,
  wow,
  gg,
  fire,
  crown, // Con gà gáy 3D
}

extension EmoteKindX on EmoteKind {
  String get emoji {
    switch (this) {
      case EmoteKind.laugh:
        return '😂';
      case EmoteKind.thumbsUp:
        return '👍';
      case EmoteKind.angry:
        return '😡';
      case EmoteKind.cry:
        return '😭';
      case EmoteKind.wow:
        return '😲';
      case EmoteKind.gg:
        return 'GG';
      case EmoteKind.fire:
        return '🔥';
      case EmoteKind.crown:
        return '🐓';
    }
  }

  String get imageAsset {
    switch (this) {
      case EmoteKind.laugh:
        return 'assets/emotes/laugh.jpg';
      case EmoteKind.thumbsUp:
        return 'assets/emotes/thumbs_up.jpg';
      case EmoteKind.angry:
        return 'assets/emotes/angry.jpg';
      case EmoteKind.cry:
        return 'assets/emotes/cry.jpg';
      case EmoteKind.wow:
        return 'assets/emotes/wow.jpg';
      case EmoteKind.gg:
        return 'assets/emotes/gg.jpg';
      case EmoteKind.fire:
        return 'assets/emotes/fire.jpg';
      case EmoteKind.crown:
        return 'assets/emotes/rooster.jpg';
    }
  }

  String get label {
    switch (this) {
      case EmoteKind.laugh:
        return 'Cười';
      case EmoteKind.thumbsUp:
        return 'Tuyệt!';
      case EmoteKind.angry:
        return 'Tức!';
      case EmoteKind.cry:
        return 'Khóc';
      case EmoteKind.wow:
        return 'Wow!';
      case EmoteKind.gg:
        return 'GG';
      case EmoteKind.fire:
        return 'Cháy!';
      case EmoteKind.crown:
        return 'Gà gáy';
    }
  }

  Color get accentColor {
    switch (this) {
      case EmoteKind.laugh:
        return const Color(0xFFFACC15);
      case EmoteKind.thumbsUp:
        return const Color(0xFF4ADE80);
      case EmoteKind.angry:
        return const Color(0xFFEF4444);
      case EmoteKind.cry:
        return const Color(0xFF38BDF8);
      case EmoteKind.wow:
        return const Color(0xFFFBBF24);
      case EmoteKind.gg:
        return const Color(0xFFF59E0B);
      case EmoteKind.fire:
        return const Color(0xFFF97316);
      case EmoteKind.crown:
        return const Color(0xFFEAB308);
    }
  }
}

class ActiveEmote {
  final EmoteKind kind;
  final double remainingSeconds;
  final double totalDuration;

  const ActiveEmote({
    required this.kind,
    required this.remainingSeconds,
    this.totalDuration = 2.6,
  });

  double get progress =>
      ((totalDuration - remainingSeconds) / totalDuration).clamp(0.0, 1.0);
}
