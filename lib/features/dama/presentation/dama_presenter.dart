import 'package:friends_game_app/features/dama/application/dama_match_controller.dart';
import 'package:friends_game_app/features/dama/domain/dama_models.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Pure view model for the Dama screen: who moves, what can be tapped, and
/// the words on the banner. No widgets, so it is unit tested directly.
class DamaPresenter {
  DamaPresenter({required this.match, required this.me, this.connected = true});
  final DamaMatchViewState match;
  final String? me;
  final bool connected;

  DamaGame get game => match.game!;
  DamaColor get myColor => game.colorOf(me) ?? DamaColor.light;

  /// Dark sees the board turned so their own pieces are at the bottom.
  bool get flipped => myColor == DamaColor.dark;

  String? get opponentId => game.playerOf(myColor.opponent);
  String opponentName() => match.participant(opponentId)?.shortName ?? appL10n.opponent;

  bool get isMyTurn => !game.finished && game.currentPlayerId == me;

  /// Tappable only when it is my move, connected and nothing is in flight.
  bool get canAct => isMyTurn && connected && match.pendingCommandId == null && !match.recovering;

  List<DamaMove> get legal => canAct ? match.legalMoves : const [];

  /// This match's capture rule: free (መብላት በምርጫ) or compulsory.
  bool get freeCapture => game.variant.freeCapture;
  bool get _hasCapture => isMyTurn && match.legalMoves.any((move) => move.isCapture);
  bool get mustCapture => !freeCapture && _hasCapture;

  /// Not told in a game with claims (የረሳ ይበላል): seeing it is the game.
  bool get mayCapture => freeCapture && !claims && _hasCapture;

  bool get claims => game.variant.claims;

  /// I may claim a missed capture now. Same whether or not one was missed.
  bool get canClaim => claims && canAct && game.claimOpen;

  /// Most pieces the compulsory capture takes (shown as "Capture 2!").
  int get captureCount => match.legalMoves.fold(0, (most, move) => move.captured.length > most ? move.captured.length : most);

  bool get iWon => game.finished && game.winnerId == me;

  String get banner {
    if (game.finished) {
      if (game.isDraw) return appL10n.bannerDraw;
      return iWon ? appL10n.bannerYouWon : appL10n.bannerNameWon(opponentName().toUpperCase());
    }
    if (mayCapture) return appL10n.bannerMayCapture;
    if (isMyTurn) return mustCapture ? (captureCount > 1 ? appL10n.bannerCaptureCount(captureCount) : appL10n.bannerCapture) : appL10n.bannerYourMove;
    return appL10n.bannerNameMove(opponentName().toUpperCase());
  }

  String get hint {
    if (game.finished) {
      return switch (game.finishReason) {
        'NO_PIECES' => iWon ? appL10n.damaYouTookAll : appL10n.damaAllTaken,
        'NO_MOVES' => iWon ? appL10n.damaNoMoveThem(opponentName()) : appL10n.damaNoMoveYou,
        'RESIGN' => iWon ? appL10n.damaResignedThem(opponentName()) : appL10n.damaResignedYou,
        'DRAW_AGREED' => appL10n.damaDrawAgreed,
        'DRAW_RULE' => appL10n.damaDrawRule,
        _ => appL10n.matchFinished,
      };
    }
    if (!connected) return appL10n.reconnecting;
    if (match.recovering) return appL10n.syncingBoard;
    if (!isMyTurn) return appL10n.waitingForName(opponentName());
    if (match.pendingCommandId != null) return appL10n.sendingMove;
    if (mustCapture) {
      return captureCount > 1 ? appL10n.damaCaptureMost : appL10n.damaCaptureCompulsory;
    }
    if (mayCapture) return appL10n.damaCaptureOptional;
    // The same whether or not something was missed.
    if (canClaim) return appL10n.damaClaimHint;
    return appL10n.damaTapPiece;
  }

  /// Why a tap did nothing (never fail silently). The board shows no move
  /// hints, so this names the rule, not the square.
  String? get tapExplanation {
    if (game.finished) return null;
    if (!connected) return appL10n.damaReconnectTry;
    if (!isMyTurn) return appL10n.damaWaitTurn;
    if (mustCapture) return appL10n.damaMustCapture;
    return appL10n.damaPieceCantMove;
  }

  /// Draw rule: moves left without a capture or a man moving.
  int get pliesBeforeDraw => game.drawLimit - game.pliesSinceProgress;

  /// Moves left for each player before the draw, as the badge counts them.
  int get movesEachBeforeDraw => (pliesBeforeDraw + 1) ~/ 2;

  /// 6 pieces or less in all and a king on both sides: a draw can be offered at
  /// once (the server's rule).
  bool get _smallEnding =>
      game.drawByAgreement &&
      game.countPieces(DamaColor.light) + game.countPieces(DamaColor.dark) <= 6 &&
      game.board.contains('L') &&
      game.board.contains('D');

  /// The countdown is shown for the last 10 moves each, and in a small ending. At 0 the game only goes on
  /// because the player to move has a capture, so there is nothing to count.
  bool get showDrawCountdown => !game.finished && pliesBeforeDraw > 0 && (pliesBeforeDraw <= 20 || _smallEnding);

  DamaDrawOffer? get _openOffer => switch (game.drawOffer) {
        final offer? when !game.finished && DateTime.now().isBefore(offer.expiresAt) => offer,
        _ => null,
      };

  /// The opponent's draw offer, waiting for my answer.
  DamaDrawOffer? get drawOfferToMe => _openOffer?.by == me ? null : _openOffer;

  /// My own offer is waiting for theirs.
  bool get drawOffered => _openOffer?.by == me && me != null;

  /// I may offer a draw: while the countdown shows, 3 times a game at most and
  /// 3 of my moves apart (the server's rule). On either turn.
  bool get canOfferDraw {
    if (!game.drawByAgreement || !showDrawCountdown || _openOffer != null) return false;
    final made = game.drawOffers[me];
    return made == null || (made.count < 3 && game.plyCount - made.ply >= 6);
  }
}
