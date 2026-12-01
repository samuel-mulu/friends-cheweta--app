import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/features/ludo/application/ludo_scene.dart';
import 'package:friends_game_app/features/ludo/application/ludo_timeline_controller.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_match_models.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_motion.dart';
import 'support/ludo_fixtures.dart';

void main() {
  late ProviderContainer container;
  setUp(() {
    LudoMotion.config = const LudoMotionConfig();
    LudoMotion.fast = false;
    container = ProviderContainer();
  });
  tearDown(() {
    container.dispose();
    LudoMotion.config = const LudoMotionConfig();
  });

  LudoTimelineController timeline() => container.read(ludoTimelineProvider.notifier);
  LudoTimelineState state() => container.read(ludoTimelineProvider);

  test('recommended timings until the admin sets any; bad values keep the recommended one', () {
    expect(LudoMotion.stepDuration, const Duration(milliseconds: 190));
    expect(LudoMotion.captureHit + LudoMotion.captureFlight, const Duration(milliseconds: 1050));
    expect(LudoMotion.notice, const Duration(milliseconds: 1400));

    LudoMotion.config = LudoMotionConfig.fromJson({'stepSeconds': 0.25, 'captureFlightSeconds': 1, 'noticeSeconds': 99, 'turnSeconds': 'x'});
    expect(LudoMotion.stepDuration, const Duration(milliseconds: 250));
    expect(LudoMotion.captureFlight, const Duration(seconds: 1));
    expect(LudoMotion.notice, const Duration(milliseconds: 1400));
    expect(LudoMotion.turn, const Duration(milliseconds: 350));
  });

  test('an opponent turn with a send-back plays at normal speed (it used to play 2.5× faster)', () {
    fakeAsync((async) {
      timeline().seed(snapshotWith(red: [3, -1], yellow: [35, -1], current: 'p2'));
      timeline().enqueue(diceEvent('me', 6, version: 8));
      timeline().enqueue(moveEvent(playerId: 'me', tokenId: 'RED-1', color: 'RED', from: 3, to: 9, dice: 6, captured: ['YELLOW-1'], version: 9));
      timeline().enqueue(ludoEvent('ludo:turn_started', {'playerId': 'p2'}, version: 10));
      expect(state().isCatchingUp, isFalse);
      expect(state().speedFactor, 1.0);
    });
  });

  test('a player out: the message shows for its full time, tokens stay until it ends, never sped up', () {
    fakeAsync((async) {
      timeline().seed(snapshotWith(red: [3, -1], yellow: [10, -1]));
      // A backlog long enough to catch up…
      for (var i = 0; i < 5; i++) {
        timeline().enqueue(moveEvent(playerId: 'me', tokenId: 'RED-1', color: 'RED', from: 3 + i * 6, to: 9 + i * 6, dice: 6, version: 8 + i));
      }
      // …then p2 skips a capture and is out.
      timeline().enqueue(ludoEvent('ludo:capture_missed', {'playerId': 'p2', 'tokenIds': ['YELLOW-1', 'YELLOW-2']}, version: 13));
      expect(state().isCatchingUp, isTrue);
      while (state().current is LudoMoveScene) {
        timeline().completeScene(state().sequence);
      }

      final notice = state().current;
      expect(notice, isA<LudoNoticeScene>().having((s) => s.kind, 'kind', LudoNoticeKind.missedCapture));
      // Their tokens are still on the board while everyone reads why.
      expect(state().presented!.game.tokenById('YELLOW-1')!.progress, 10);
      async.elapse(const Duration(milliseconds: 1700)); // not shortened by the catch-up
      expect(state().current, same(notice));
      async.elapse(const Duration(milliseconds: 200));
      expect(state().idle, isTrue);
      expect(state().presented!.game.tokenById('YELLOW-1')!.state, isNot(LudoTokenState.active));
    });
  });

  test('resigning and skipping a capture become messages', () {
    expect(scenesForEvent(ludoEvent('ludo:player_resigned', {'playerId': 'p2'})).single,
        isA<LudoNoticeScene>().having((s) => s.kind, 'kind', LudoNoticeKind.out));
    expect(scenesForEvent(ludoEvent('ludo:capture_missed', {'playerId': 'p2'})).single,
        isA<LudoNoticeScene>().having((s) => s.kind, 'kind', LudoNoticeKind.missedCapture));
  });
}
