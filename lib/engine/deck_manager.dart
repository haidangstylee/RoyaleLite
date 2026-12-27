import 'dart:math';

import '../models/card_catalog.dart';
import '../models/card_model.dart';

class DeckManager {
  final List<String> _hand = [];
  final List<String> _queue = [];

  DeckManager(List<String> deckIds, Random rng) {
    reset(deckIds, rng);
  }

  List<String> get handIds => List<String>.unmodifiable(_hand);
  String get nextCardId => _queue.first;
  CardModel get nextCard => CardCatalog.byId(_queue.first);

  CardModel cardAt(int handIndex) => CardCatalog.byId(_hand[handIndex]);

  void reset(List<String> deckIds, Random rng) {
    assert(deckIds.length == CardCatalog.deckSize);
    final shuffled = List<String>.from(deckIds)..shuffle(rng);
    _hand
      ..clear()
      ..addAll(shuffled.take(4));
    _queue
      ..clear()
      ..addAll(shuffled.skip(4));
  }

  CardModel playCardAt(int handIndex) {
    final playedId = _hand[handIndex];
    final replacementId = _queue.removeAt(0);
    _hand[handIndex] = replacementId;
    _queue.add(playedId);
    return CardCatalog.byId(playedId);
  }
}
