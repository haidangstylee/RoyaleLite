import 'dart:math';
import 'dart:ui';

import 'card_catalog.dart';
import 'emote_model.dart';

enum AiPlaystyle {
  turtle, // Chỉ thủ đợi địch đi trước
  rush, // Chỉ công dồn dập
  control, // Bắt bài khắc chế + rỉa phép
  spellMaster, // Chuyên phép & đánh lan
  frost, // Khống chế băng giá
  beatdown, // Tích Elixir thả Tank lớn
  swarm, // Biển quân ép 2 làn
  bridgeSpam, // Đột kích thần tốc qua cầu
  counterWait, // Đợi đi trước rồi phản công làn ngược
  grandmaster, // Toàn diện cao thủ
  airRaid, // Không kích áp đảo bầu trời
  dualLane, // Chia bài ép đều 2 làn liên tục
  spellCycle, // Quay vòng phép rỉa thẳng tháp yếu
  royalSniper, // Pháo tỉa Royal Giant có bảo kê
  pekkaFortress, // Pháo đài P.E.K.K.A thủ rồi phản công
  baitTrap, // Bẫy phép bằng bầy mồi rồi úp làn đối diện
  hyperCycle, // Bộ bài rẻ 2–3E quay tốc độ cao
  rageBlitz, // Dồn bình Rage đúng lúc quân qua cầu
  poisonSiege, // Độc dược bao trùm tháp & lính thủ
  lateOvertime, // Giữ sức nửa đầu, bùng nổ x2 / Overtime
}

class AiCharacter {
  final String id;
  final String name;
  final String badge;
  final String styleLabel;
  final String description;
  final AiPlaystyle playstyle;
  final Color color;
  final List<String> signatureCards;
  final EmoteKind greetingEmote;
  final EmoteKind victoryEmote;
  final EmoteKind angryEmote;

  const AiCharacter({
    required this.id,
    required this.name,
    required this.badge,
    required this.styleLabel,
    required this.description,
    required this.playstyle,
    required this.color,
    required this.signatureCards,
    required this.greetingEmote,
    required this.victoryEmote,
    required this.angryEmote,
  });

  /// Chỉ thủ / đợi đối phương đánh trước (trừ khi tràn Elixir hoặc sắp hết giờ)
  bool get waitsForPlayerFirst =>
      playstyle == AiPlaystyle.turtle || playstyle == AiPlaystyle.counterWait;

  /// Tạo bộ bài 8 lá mang đậm dấu ấn của nhân vật (luôn ưu tiên thẻ tủ + ngẫu nhiên cho đa dạng)
  List<String> buildDeck(Random rng) {
    final picked = <String>{};
    final sig = List<String>.from(signatureCards)..shuffle(rng);
    for (final id in sig) {
      if (picked.length >= 5) break;
      picked.add(id);
    }

    // Luôn đảm bảo có ≥1 phép gây sát thương và ≥1 chống bay
    final damageSpells = CardCatalog.allCards
        .where((c) => c.isSpell && c.damage > 0 && !picked.contains(c.id))
        .toList()
      ..shuffle(rng);
    if (!picked.any((id) =>
        CardCatalog.byId(id).isSpell && CardCatalog.byId(id).damage > 0)) {
      picked.add(damageSpells.first.id);
    }

    final antiAir = CardCatalog.allCards
        .where((c) => !c.isSpell && c.hitsAir && !picked.contains(c.id))
        .toList()
      ..shuffle(rng);
    if (!picked.any((id) {
      final c = CardCatalog.byId(id);
      return !c.isSpell && c.hitsAir;
    })) {
      picked.add(antiAir.first.id);
    }

    final rest = CardCatalog.allCards
        .map((c) => c.id)
        .where((id) => !picked.contains(id))
        .toList()
      ..shuffle(rng);
    for (final id in rest) {
      if (picked.length >= CardCatalog.deckSize) break;
      picked.add(id);
    }
    return picked.toList()..shuffle(rng);
  }
}

class AiCharacterCatalog {
  AiCharacterCatalog._();

  static const List<AiCharacter> all = [
    AiCharacter(
      id: 'tran_kien',
      name: 'Trần Kiên',
      badge: '🛡',
      styleLabel: 'Chỉ thủ',
      description: 'Luôn đợi bạn đi trước, phòng thủ chặt rồi mới phản công',
      playstyle: AiPlaystyle.turtle,
      color: Color(0xFF0EA5E9),
      signatureCards: [
        'valkyrie',
        'ice_wizard',
        'mini_pekka',
        'skeleton_army',
        'musketeer',
        'arrows',
        'poison',
      ],
      greetingEmote: EmoteKind.thumbsUp,
      victoryEmote: EmoteKind.gg,
      angryEmote: EmoteKind.angry,
    ),
    AiCharacter(
      id: 'le_bao',
      name: 'Lê Bạo',
      badge: '⚔',
      styleLabel: 'Chỉ công',
      description: 'Ép tấn công dồn dập ngay từ đầu trận, ít khi phòng thủ',
      playstyle: AiPlaystyle.rush,
      color: Color(0xFFEF4444),
      signatureCards: [
        'hog_rider',
        'battle_ram',
        'prince',
        'balloon',
        'rage',
        'zap',
        'fireball',
      ],
      greetingEmote: EmoteKind.fire,
      victoryEmote: EmoteKind.laugh,
      angryEmote: EmoteKind.angry,
    ),
    AiCharacter(
      id: 'minh_khon',
      name: 'Minh Khôn',
      badge: '🧠',
      styleLabel: 'Kiểm soát',
      description: 'Bắt bài khắc chế cực gắt, rỉa máu tháp bằng phép liên tục',
      playstyle: AiPlaystyle.control,
      color: Color(0xFF8B5CF6),
      signatureCards: [
        'knight',
        'dart_goblin',
        'mega_minion',
        'goblin_gang',
        'poison',
        'fireball',
        'zap',
      ],
      greetingEmote: EmoteKind.gg,
      victoryEmote: EmoteKind.crown,
      angryEmote: EmoteKind.wow,
    ),
    AiCharacter(
      id: 'ba_lua',
      name: 'Bà Lửa',
      badge: '🔥',
      styleLabel: 'Phép lan',
      description: 'Chuyên dọn bầy đàn bằng phép thuật và sát thương diện rộng',
      playstyle: AiPlaystyle.spellMaster,
      color: Color(0xFFF97316),
      signatureCards: [
        'wizard',
        'baby_dragon',
        'bomber',
        'valkyrie',
        'fireball',
        'arrows',
        'poison',
      ],
      greetingEmote: EmoteKind.fire,
      victoryEmote: EmoteKind.laugh,
      angryEmote: EmoteKind.angry,
    ),
    AiCharacter(
      id: 'hoang_bang',
      name: 'Hoàng Băng',
      badge: '❄',
      styleLabel: 'Đóng băng',
      description: 'Khống chế làm chậm rồi đóng băng tháp bất ngờ cùng Balloon/Hog',
      playstyle: AiPlaystyle.frost,
      color: Color(0xFF38BDF8),
      signatureCards: [
        'ice_wizard',
        'ice_golem',
        'freeze',
        'balloon',
        'hog_rider',
        'bats',
        'zap',
      ],
      greetingEmote: EmoteKind.wow,
      victoryEmote: EmoteKind.crown,
      angryEmote: EmoteKind.cry,
    ),
    AiCharacter(
      id: 'hung_titan',
      name: 'Hùng Titan',
      badge: '🏰',
      styleLabel: 'Đập nặng',
      description: 'Tích Elixir thả Tank khổng lồ sau lưng rồi đẩy nguyên đàn',
      playstyle: AiPlaystyle.beatdown,
      color: Color(0xFF6366F1),
      signatureCards: [
        'pekka',
        'mini_golem',
        'royal_giant',
        'giant',
        'wizard',
        'baby_dragon',
        'rage',
      ],
      greetingEmote: EmoteKind.thumbsUp,
      victoryEmote: EmoteKind.crown,
      angryEmote: EmoteKind.angry,
    ),
    AiCharacter(
      id: 'vy_bay_dan',
      name: 'Vy Bầy Đàn',
      badge: '🦇',
      styleLabel: 'Biển quân',
      description: 'Tràn ngập 2 làn bằng bầy đàn để ép bạn cạn sạch phép thuật',
      playstyle: AiPlaystyle.swarm,
      color: Color(0xFF22C55E),
      signatureCards: [
        'skeleton_army',
        'goblin_gang',
        'barbarians',
        'bats',
        'minions',
        'archers',
        'arrows',
      ],
      greetingEmote: EmoteKind.laugh,
      victoryEmote: EmoteKind.laugh,
      angryEmote: EmoteKind.cry,
    ),
    AiCharacter(
      id: 'kha_sam_set',
      name: 'Kha Sấm Sét',
      badge: '⚡',
      styleLabel: 'Đột kích',
      description: 'Liên tục đột kích x2 sát thương thẳng cầu khiến bạn không kịp trở tay',
      playstyle: AiPlaystyle.bridgeSpam,
      color: Color(0xFFEAB308),
      signatureCards: [
        'prince',
        'dark_prince',
        'battle_ram',
        'dart_goblin',
        'mini_pekka',
        'zap',
        'fireball',
      ],
      greetingEmote: EmoteKind.fire,
      victoryEmote: EmoteKind.fire,
      angryEmote: EmoteKind.wow,
    ),
    AiCharacter(
      id: 'an_tinh',
      name: 'An Tĩnh',
      badge: '⚖',
      styleLabel: 'Phản làn',
      description: 'Chờ bạn đánh trước, thủ tiết kiệm rồi đánh úp làn đối diện',
      playstyle: AiPlaystyle.counterWait,
      color: Color(0xFF14B8A6),
      signatureCards: [
        'knight',
        'ice_golem',
        'hog_rider',
        'musketeer',
        'mega_minion',
        'bats',
        'poison',
      ],
      greetingEmote: EmoteKind.thumbsUp,
      victoryEmote: EmoteKind.gg,
      angryEmote: EmoteKind.cry,
    ),
    AiCharacter(
      id: 'vua_dau_truong',
      name: 'Vua Đấu Trường',
      badge: '👑',
      styleLabel: 'Trùm toàn diện',
      description: 'Biến hóa cả thủ, phản công, đẩy combo kép & cực kỳ hay gáy!',
      playstyle: AiPlaystyle.grandmaster,
      color: Color(0xFFFACC15),
      signatureCards: [
        'pekka',
        'royal_giant',
        'dark_prince',
        'ice_wizard',
        'dart_goblin',
        'balloon',
        'freeze',
        'fireball',
      ],
      greetingEmote: EmoteKind.crown,
      victoryEmote: EmoteKind.laugh,
      angryEmote: EmoteKind.angry,
    ),
    AiCharacter(
      id: 'phong_khong',
      name: 'Phong Không',
      badge: '🦅',
      styleLabel: 'Không kích',
      description: 'Đẩy áp đảo bằng đội hình bay kết hợp Freeze & Rage trên không',
      playstyle: AiPlaystyle.airRaid,
      color: Color(0xFF06B6D4),
      signatureCards: [
        'balloon',
        'baby_dragon',
        'mega_minion',
        'minions',
        'bats',
        'freeze',
        'arrows',
      ],
      greetingEmote: EmoteKind.wow,
      victoryEmote: EmoteKind.crown,
      angryEmote: EmoteKind.cry,
    ),
    AiCharacter(
      id: 'song_nhi',
      name: 'Song Nhi',
      badge: '🎭',
      styleLabel: 'Chia 2 làn',
      description: 'Luân phiên đánh cả hai làn để kéo giãn Elixir đối thủ liên tục',
      playstyle: AiPlaystyle.dualLane,
      color: Color(0xFFEC4899),
      signatureCards: [
        'battle_ram',
        'hog_rider',
        'dark_prince',
        'archers',
        'goblin_gang',
        'bats',
        'zap',
      ],
      greetingEmote: EmoteKind.laugh,
      victoryEmote: EmoteKind.gg,
      angryEmote: EmoteKind.wow,
    ),
    AiCharacter(
      id: 'cu_set',
      name: 'Cụ Sét',
      badge: '⚗',
      styleLabel: 'Xoay phép',
      description: 'Thủ siêu rẻ để quay vòng bình phép ném thẳng vào tháp yếu máu',
      playstyle: AiPlaystyle.spellCycle,
      color: Color(0xFF6366F1),
      signatureCards: [
        'ice_golem',
        'knight',
        'skeleton_army',
        'dart_goblin',
        'fireball',
        'poison',
        'zap',
        'arrows',
      ],
      greetingEmote: EmoteKind.gg,
      victoryEmote: EmoteKind.laugh,
      angryEmote: EmoteKind.angry,
    ),
    AiCharacter(
      id: 'lao_phao',
      name: 'Lão Pháo',
      badge: '🎯',
      styleLabel: 'Pháo tỉa',
      description: 'Bảo kê Royal Giant & xạ thủ phía sau cầu để bắn phá trụ chắc tay',
      playstyle: AiPlaystyle.royalSniper,
      color: Color(0xFFD97706),
      signatureCards: [
        'royal_giant',
        'musketeer',
        'dart_goblin',
        'wizard',
        'valkyrie',
        'arrows',
        'zap',
      ],
      greetingEmote: EmoteKind.thumbsUp,
      victoryEmote: EmoteKind.crown,
      angryEmote: EmoteKind.angry,
    ),
    AiCharacter(
      id: 'thep_den',
      name: 'Thép Đen',
      badge: '🦾',
      styleLabel: 'Pháo đài',
      description: 'Chặn đứng Tank bằng P.E.K.K.A rồi phản công cả cụm kèm pháp sư',
      playstyle: AiPlaystyle.pekkaFortress,
      color: Color(0xFF4F46E5),
      signatureCards: [
        'pekka',
        'mini_pekka',
        'wizard',
        'ice_wizard',
        'dark_prince',
        'zap',
        'poison',
      ],
      greetingEmote: EmoteKind.thumbsUp,
      victoryEmote: EmoteKind.crown,
      angryEmote: EmoteKind.wow,
    ),
    AiCharacter(
      id: 'linh_muu',
      name: 'Linh Mưu',
      badge: '🪤',
      styleLabel: 'Bẫy phép',
      description: 'Thả bầy mồi dụ đối thủ mất phép rồi bung combo chủ lực làn ngược',
      playstyle: AiPlaystyle.baitTrap,
      color: Color(0xFF10B981),
      signatureCards: [
        'goblin_gang',
        'skeleton_army',
        'bats',
        'minions',
        'hog_rider',
        'balloon',
        'arrows',
      ],
      greetingEmote: EmoteKind.laugh,
      victoryEmote: EmoteKind.laugh,
      angryEmote: EmoteKind.cry,
    ),
    AiCharacter(
      id: 'toc_dao',
      name: 'Tốc Đạo',
      badge: '💨',
      styleLabel: 'Quay nhanh',
      description: 'Xoay bộ bài giá rẻ cực nhanh, liên tục dồn Hog & Dart Goblin',
      playstyle: AiPlaystyle.hyperCycle,
      color: Color(0xFF0EA5E9),
      signatureCards: [
        'hog_rider',
        'ice_golem',
        'bats',
        'dart_goblin',
        'bomber',
        'skeleton_army',
        'zap',
      ],
      greetingEmote: EmoteKind.fire,
      victoryEmote: EmoteKind.gg,
      angryEmote: EmoteKind.wow,
    ),
    AiCharacter(
      id: 'cuong_no',
      name: 'Cuồng Nộ',
      badge: '💢',
      styleLabel: 'Bộc phá',
      description: 'Dành sẵn bình Rage để bùng nổ khi quân đột kích vừa qua cầu',
      playstyle: AiPlaystyle.rageBlitz,
      color: Color(0xFFD946EF),
      signatureCards: [
        'rage',
        'prince',
        'dark_prince',
        'battle_ram',
        'barbarians',
        'balloon',
        'zap',
      ],
      greetingEmote: EmoteKind.fire,
      victoryEmote: EmoteKind.laugh,
      angryEmote: EmoteKind.angry,
    ),
    AiCharacter(
      id: 'doc_su',
      name: 'Độc Sư',
      badge: '☠',
      styleLabel: 'Bào mòn',
      description: 'Dùng Poison trùm tháp + lính thủ, cầm chân đối thủ bằng băng & khiên',
      playstyle: AiPlaystyle.poisonSiege,
      color: Color(0xFF059669),
      signatureCards: [
        'poison',
        'ice_golem',
        'knight',
        'ice_wizard',
        'baby_dragon',
        'hog_rider',
        'arrows',
      ],
      greetingEmote: EmoteKind.gg,
      victoryEmote: EmoteKind.crown,
      angryEmote: EmoteKind.cry,
    ),
    AiCharacter(
      id: 'hac_long',
      name: 'Hắc Long',
      badge: '🐉',
      styleLabel: 'Bùng nổ x2',
      description: 'Giữ thế chặt nửa đầu trận, sang x2 Elixir & Overtime tổng lực áp đảo',
      playstyle: AiPlaystyle.lateOvertime,
      color: Color(0xFFB91C1C),
      signatureCards: [
        'mini_golem',
        'pekka',
        'baby_dragon',
        'wizard',
        'battle_ram',
        'poison',
        'fireball',
      ],
      greetingEmote: EmoteKind.crown,
      victoryEmote: EmoteKind.fire,
      angryEmote: EmoteKind.angry,
    ),
  ];

  static AiCharacter byId(String id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return all.first;
  }

  static AiCharacter pickRandom(Random rng) => all[rng.nextInt(all.length)];
}
