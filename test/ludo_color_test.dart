import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_color_picker.dart';

void main() {
  test('colours: the corner across, and the server names both ways', () {
    expect(LudoColor.red.opposite, LudoColor.yellow);
    expect(LudoColor.green.opposite, LudoColor.blue);
    expect(LudoColor.blue.wire, 'BLUE');
    expect(ludoColorFromWire('YELLOW'), LudoColor.yellow);
    expect(ludoColorFromWire(null), isNull);
    expect(ludoColorFromWire('PURPLE'), isNull);
  });

  for (final width in [320.0, 412.0]) {
    testWidgets('the picker fits ${width.toInt()} px; a taken colour cannot be picked', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 400);
      addTearDown(tester.view.resetPhysicalSize);
      LudoColor? picked = LudoColor.blue;
      var calls = 0;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) => Column(children: [
                LudoColorPicker(
                  selected: picked,
                  taken: const {LudoColor.red: 'Sami'},
                  onChanged: (next) => setState(() {
                    calls++;
                    picked = next;
                  }),
                ),
                LudoColorDeal(selected: picked, room: true),
              ]),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsLabel('Red, Sami has it'));
      await tester.pump();
      expect(calls, 0);

      await tester.tap(find.bySemanticsLabel('Random colour'));
      await tester.pump();
      expect(picked, isNull);
      expect(find.text('Random: you get a colour that is free when the game starts.'), findsOneWidget);
    });
  }
}
