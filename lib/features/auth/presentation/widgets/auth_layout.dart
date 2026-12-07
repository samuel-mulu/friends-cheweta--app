import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:friends_game_app/core/l10n/language_sheet.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/widgets/app_logo.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// The sign-in family of screens (sign in, create account, reset password):
/// the brand on a quiet card table of game pieces, then one raised panel
/// holding the form. Flat colours only; the gold main action lives in [child].
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.onBack,
  });

  final String title;
  final String? subtitle;

  /// The form (fields, error, the gold main action).
  final Widget child;

  /// Under the panel (e.g. "New here? Create an account").
  final Widget? footer;

  /// Shows a back arrow (screens reached from sign in).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Scaffold(
      backgroundColor: palette.background,
      body: LayoutBuilder(builder: (context, box) {
        // Short phones (or the keyboard up): a smaller hero, the form first.
        final compact = box.maxHeight < 640;
        final logo = compact ? 52.0 : 72.0;
        return Stack(children: [
          // The table: faint flat game pieces behind the brand.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: compact ? 220 : 300,
            child: const ExcludeSemantics(child: CustomPaint(painter: _TablePiecesPainter())),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, compact ? 12 : 28, 20, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: _Entrance(
                    enabled: !reduceMotion,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      // Back (screens reached from sign in) and the language,
                      // so people who don't read English can switch first.
                      Row(children: [
                        if (onBack != null)
                          IconButton(
                            tooltip: context.l10n.commonBack,
                            onPressed: onBack,
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        const Spacer(),
                        const LanguageButton(),
                      ]),
                      Center(child: AppLogo(size: logo, vertical: true)),
                      SizedBox(height: compact ? 10 : 14),
                      const _GamesLine(),
                      SizedBox(height: compact ? 18 : 28),
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                        decoration: BoxDecoration(
                          color: palette.surfaceAlt,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: palette.border),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Semantics(
                            header: true,
                            child: Text(title, style: AppType.display(size: 28, color: theme.colorScheme.onSurface)),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(subtitle!, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                          ],
                          const SizedBox(height: 20),
                          child,
                        ]),
                      ),
                      if (footer != null) ...[
                        const SizedBox(height: 16),
                        footer!,
                      ],
                      const SizedBox(height: 18),
                      const _ResponsiblePlay(),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

/// A clear error inside the panel: red tint, icon, the message.
class AuthError extends StatelessWidget {
  const AuthError(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.danger.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.danger.withValues(alpha: 0.45)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.error_outline_rounded, size: 20, color: AppColors.dangerSoft),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: AppType.ui(size: 14, weight: FontWeight.w600, color: AppColors.dangerSoft)),
            ),
          ]),
        ),
      );
}

/// "LUDO · DAMA · KARTA" under the brand: what you play here.
class _GamesLine extends StatelessWidget {
  const _GamesLine();

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final style = AppType.display(size: 14, weight: FontWeight.w600, color: muted).copyWith(letterSpacing: 2.4);
    Widget dot(Color color) => Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        );
    return Semantics(
      label: context.l10n.authGamesLine,
      excludeSemantics: true,
      // Large text on a small phone: shrink to fit rather than overflow.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(context.l10n.gameLudo.toUpperCase(), style: style),
          dot(BrandColors.red),
          Text(context.l10n.gameDama.toUpperCase(), style: style),
          dot(BrandColors.green),
          Text(context.l10n.gameKarta.toUpperCase(), style: style),
        ]),
      ),
    );
  }
}

/// The small print every real-money game shows.
class _ResponsiblePlay extends StatelessWidget {
  const _ResponsiblePlay();

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: muted.withValues(alpha: 0.6))),
            child: Text('18+', style: AppType.ui(size: 11, weight: FontWeight.w700, color: muted)),
          ),
          const SizedBox(width: 8),
          Text(context.l10n.authPlayResponsibly, style: AppType.ui(size: 12.5, color: muted)),
        ]));
  }
}

/// The panel rises in once (skipped when the phone asks for less motion).
class _Entrance extends StatelessWidget {
  const _Entrance({required this.enabled, required this.child});
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child),
      ),
    );
  }
}

/// Faint flat pieces scattered on the table: Ludo tokens in the four colours,
/// a die, a Dama piece and a card. Flat shapes, low contrast, no gradients;
/// they stay at the edges so the brand in the middle reads clean.
class _TablePiecesPainter extends CustomPainter {
  const _TablePiecesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final u = math.min(w, 420.0) / 420; // scale with the screen, capped

    void token(double x, double y, double r, Color color) {
      final c = Offset(x * w, y * h);
      canvas.drawCircle(c, r * u, Paint()..color = color.withValues(alpha: 0.16));
      canvas.drawCircle(
        c,
        r * u,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * u
          ..color = Colors.white.withValues(alpha: 0.08),
      );
      canvas.drawCircle(c, r * 0.42 * u, Paint()..color = color.withValues(alpha: 0.18));
    }

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * u
      ..color = Colors.white.withValues(alpha: 0.07);
    final fill = Paint()..color = Colors.white.withValues(alpha: 0.07);

    void die(double x, double y, double s, double angle) {
      canvas.save();
      canvas.translate(x * w, y * h);
      canvas.rotate(angle);
      final side = s * u;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: side, height: side), Radius.circular(side * 0.22)), line);
      for (final pip in const [Offset(-0.25, -0.25), Offset(0, 0), Offset(0.25, 0.25)]) {
        canvas.drawCircle(pip * side, side * 0.07, fill);
      }
      canvas.restore();
    }

    void card(double x, double y, double cw, double angle) {
      canvas.save();
      canvas.translate(x * w, y * h);
      canvas.rotate(angle);
      final width = cw * u;
      final rect = Rect.fromCenter(center: Offset.zero, width: width, height: width * 1.4);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(width * 0.12)), line);
      final d = width * 0.18;
      final diamond = Path()
        ..moveTo(0, -d)
        ..lineTo(d * 0.75, 0)
        ..lineTo(0, d)
        ..lineTo(-d * 0.75, 0)
        ..close();
      canvas.drawPath(diamond, Paint()..color = BrandColors.red.withValues(alpha: 0.16));
      canvas.restore();
    }

    void damaPiece(double x, double y, double r) {
      final c = Offset(x * w, y * h);
      canvas.drawCircle(c, r * u, line);
      canvas.drawCircle(c, r * 0.62 * u, line);
    }

    token(0.10, 0.18, 15, BrandColors.red);
    token(0.88, 0.14, 13, BrandColors.blue);
    token(0.06, 0.74, 11, BrandColors.yellow);
    token(0.94, 0.68, 12, BrandColors.green);
    die(0.30, 0.10, 30, -0.35);
    die(0.94, 0.42, 26, 0.3);
    card(0.06, 0.44, 30, -0.25);
    damaPiece(0.62, 0.08, 14);
  }

  @override
  bool shouldRepaint(covariant _TablePiecesPainter oldDelegate) => false;
}
