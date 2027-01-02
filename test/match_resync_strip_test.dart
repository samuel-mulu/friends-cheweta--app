import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/device/app_return.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/features/match/presentation/widgets/match_chrome.dart';

void main() {
  test('a screenshot is not a return to the app; coming from the background is', () {
    final back = AppReturn();
    expect(back.update(AppLifecycleState.inactive), isFalse);
    expect(back.update(AppLifecycleState.resumed), isFalse);
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive]) {
      expect(back.update(state), isFalse);
    }
    expect(back.update(AppLifecycleState.resumed), isTrue);
    expect(back.update(AppLifecycleState.resumed), isFalse, reason: 'once per return');
  });

  testWidgets('the resync strip shows only when it lasts', (tester) async {
    Widget strip(bool recovering) => MaterialApp(
          home: Scaffold(body: MatchConnectionBanner(status: GameSocketStatus.connected, recovering: recovering)),
        );
    await tester.pumpWidget(strip(true));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Text), findsNothing);
    await tester.pumpWidget(strip(false));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(Text), findsNothing);
    await tester.pumpWidget(strip(true));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(Text), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
