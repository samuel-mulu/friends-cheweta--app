import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/features/karta/domain/karta_models.dart';
import 'package:friends_game_app/features/karta/presentation/widgets/karta_cards.dart';

Widget _table({required GlobalKey deckKey, required Widget thrown, bool reduceMotion = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: const Size(360, 420), disableAnimations: reduceMotion),
        child: Scaffold(
          body: Stack(children: [
            Positioned(left: 30, top: 250, child: KartaCardBack(key: deckKey, width: 70)),
            Positioned(left: 220, top: 40, child: thrown),
          ]),
        ),
      ),
    );

void main() {
  const card = KartaCard('K', KartaSuit.hearts);

  testWidgets('a thrown card leaves the deck face down and lands face up in its place', (tester) async {
    final deckKey = GlobalKey();
    Offset deck() {
      final box = deckKey.currentContext!.findRenderObject() as RenderBox;
      return box.localToGlobal(box.size.center(Offset.zero));
    }

    await tester.pumpWidget(_table(deckKey: deckKey, thrown: KartaThrowIn(card: card, deckCenter: deck)));
    await tester.pump(); // measured: the flight starts at the deck
    await tester.pump(const Duration(milliseconds: 1)); // the first frame of the flight
    final start = tester.getCenter(find.byType(KartaCardBack).last);
    expect((start - deck()).distance, lessThan(30), reason: 'it starts on the deck');
    expect(find.byType(KartaCardFace), findsNothing, reason: 'face down while it leaves the hand');

    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(KartaCardFace), findsOneWidget);
    final landed = tester.getCenter(find.byType(KartaCardFace));
    expect((landed - const Offset(220 + 26, 40 + 36.4)).distance, lessThan(6), reason: 'it lands in its place');
  });

  testWidgets('with less motion (or no deck) the card just lies there face up', (tester) async {
    final deckKey = GlobalKey();
    await tester.pumpWidget(_table(
      deckKey: deckKey,
      reduceMotion: true,
      thrown: KartaThrowIn(card: card, deckCenter: () => Offset.zero),
    ));
    await tester.pump();
    expect(find.byType(KartaCardFace), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
