import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';
import 'package:friends_game_app/core/l10n/language_sheet.dart';
import 'package:friends_game_app/core/l10n/locale_controller.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_motion.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/theme/theme_controller.dart';
import 'package:friends_game_app/core/widgets/app_button.dart';
import 'package:friends_game_app/core/widgets/app_logo.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_board_geometry.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_board_painter.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_token.dart';
import 'package:friends_game_app/features/match/domain/table_scene.dart';
import 'package:friends_game_app/features/match/presentation/widgets/heritage_backdrop.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/features/welcome/presentation/controllers/setup_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// First open after install: language, look, table and game options, one short
/// step each. Everything starts on the app's defaults, shows at once and is
/// saved at once, so Skip simply keeps what is on the screen. All of it can be
/// changed later in the profile.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  static const _steps = 4;
  int _step = 0;

  /// The language the app opened in (marked "Default").
  late final AppLanguage _firstLanguage = ref.read(localeProvider);

  void _finish() {
    // Keep the language shown, even when it was never tapped.
    unawaited(ref.read(localeProvider.notifier).set(ref.read(localeProvider)));
    // The router leaves for sign in.
    unawaited(ref.read(setupDoneProvider.notifier).finish());
  }

  void _back() => setState(() => _step--);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final last = _step == _steps - 1;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                  child: Row(children: [
                    SizedBox.square(
                      dimension: 48,
                      child: _step == 0
                          ? const Center(child: AppLogoMark(size: 34))
                          : IconButton(tooltip: l.commonBack, onPressed: _back, icon: const Icon(Icons.arrow_back_rounded)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: _Progress(step: _step, steps: _steps)),
                  ]),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: reduceMotion ? Duration.zero : AppMotion.sheet,
                    switchInCurve: AppMotion.curve,
                    // Steps start at the top, not in the middle.
                    layoutBuilder: (child, previous) => Stack(fit: StackFit.expand, children: [...previous, if (child != null) child]),
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: switch (_step) {
                        0 => _LanguageStep(first: _firstLanguage),
                        1 => const _ThemeStep(),
                        2 => const _TableStep(),
                        _ => const _OptionsStep(),
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Row(children: [
                    // Same size as Next; outlined, so Next stays the main one.
                    if (!last) ...[
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed: _finish,
                            child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.welcomeSkip)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: AppButton(
                        label: last ? l.welcomeStart : l.welcomeNext,
                        onPressed: last ? _finish : () => setState(() => _step++),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// How far along: one bar per step.
class _Progress extends StatelessWidget {
  const _Progress({required this.step, required this.steps});
  final int step;
  final int steps;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      label: context.l10n.welcomeStep(step + 1, steps),
      child: Row(children: [
        for (var i = 0; i < steps; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: AppMotion.state,
              height: 5,
              decoration: BoxDecoration(
                color: i <= step ? palette.gold : palette.surfaceAlt,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.title, this.subtitle);
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(header: true, child: Text(title, style: AppType.display(size: 30, color: scheme.onSurface))),
        const SizedBox(height: 6),
        Text(subtitle, style: AppType.ui(size: 15.5, color: scheme.onSurfaceVariant, height: 21)),
      ]),
    );
  }
}

class _LanguageStep extends ConsumerWidget {
  const _LanguageStep({required this.first});
  final AppLanguage first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider);
    final l = context.l10n;
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Title(l.welcomeLanguageTitle, l.languageSubtitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            for (final language in AppLanguage.values)
              LanguageOption(
                language: language,
                selected: language == current,
                tag: language == first ? l.commonDefault : null,
                onTap: () => ref.read(localeProvider.notifier).set(language),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _ThemeStep extends ConsumerWidget {
  const _ThemeStep();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final l = context.l10n;
    Widget card(ThemeMode value, String label, Widget picture, {bool isDefault = false}) => Expanded(
          child: _PickCard(
            label: label,
            tag: isDefault ? l.commonDefault : null,
            selected: mode == value,
            onTap: () => ref.read(themeModeProvider.notifier).setMode(value),
            picture: AspectRatio(aspectRatio: 0.58, child: picture),
          ),
        );
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Title(l.welcomeThemeTitle, l.welcomeThemeSubtitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            card(ThemeMode.light, l.themeLight, const CustomPaint(painter: _MiniAppPainter(dark: false)), isDefault: true),
            const SizedBox(width: 10),
            card(ThemeMode.dark, l.themeDark, const CustomPaint(painter: _MiniAppPainter(dark: true))),
            const SizedBox(width: 10),
            // The phone's choice: half day, half night.
            card(
              ThemeMode.system,
              l.themeSystem,
              const Stack(fit: StackFit.expand, children: [
                CustomPaint(painter: _MiniAppPainter(dark: false)),
                ClipPath(clipper: _HalfClipper(), child: CustomPaint(painter: _MiniAppPainter(dark: true))),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// A picture to pick with its name under it; gold when chosen.
class _PickCard extends StatelessWidget {
  const _PickCard({required this.label, required this.selected, required this.onTap, required this.picture, this.tag});
  final String label;
  final String? tag;
  final bool selected;
  final VoidCallback onTap;
  final Widget picture;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: tag == null ? label : '$label, $tag',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Stack(children: [
            Container(
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: selected ? palette.gold : palette.border, width: selected ? 3 : 1),
              ),
              child: ClipRRect(borderRadius: BorderRadius.circular(14), child: picture),
            ),
            if (selected)
              Positioned(
                right: 7,
                top: 7,
                child: Container(
                  decoration: BoxDecoration(color: palette.gold, shape: BoxShape.circle),
                  padding: const EdgeInsets.all(2),
                  child: const Icon(Icons.check_rounded, size: 15, color: AppColors.onGold),
                ),
              ),
          ]),
          const SizedBox(height: 7),
          Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
          if (tag != null)
            Text(
              tag!,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: palette.money),
            ),
        ]),
      ),
    );
  }
}

/// The app in miniature: a balance card, three game cards and the gold button.
class _MiniAppPainter extends CustomPainter {
  const _MiniAppPainter({required this.dark});
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final page = Paint()..color = dark ? AppColors.night : AppColors.lightBackground;
    final card = Paint()..color = dark ? AppColors.raised : AppColors.lightSurface;
    final text = Paint()..color = dark ? AppColors.ink : AppColors.lightText;
    final soft = Paint()..color = dark ? AppColors.faint : const Color(0xFFBDB8AC);
    final gold = Paint()..color = dark ? AppColors.gold : AppColors.goldOnLight;
    void box(double x, double y, double bw, double bh, double r, Paint paint) =>
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x * w, y * h, bw * w, bh * h), Radius.circular(r * w)), paint);

    canvas.drawRect(Offset.zero & size, page);
    box(.1, .08, .34, .03, .03, text);
    box(.1, .16, .8, .2, .07, card);
    box(.18, .205, .26, .022, .02, soft);
    box(.18, .255, .44, .045, .03, gold);
    const games = [BrandColors.red, BrandColors.green, BrandColors.blue];
    for (var i = 0; i < 3; i++) {
      final y = .41 + i * .135;
      box(.1, y, .8, .11, .06, card);
      canvas.drawCircle(Offset(.23 * w, (y + .055) * h), .06 * w, Paint()..color = games[i]);
      box(.36, y + .028, .36, .02, .02, text);
      box(.36, y + .064, .24, .016, .02, soft);
    }
    box(.1, .85, .8, .085, .07, gold);
  }

  @override
  bool shouldRepaint(covariant _MiniAppPainter old) => old.dark != dark;
}

/// The lower right half, cut corner to corner.
class _HalfClipper extends CustomClipper<Path> {
  const _HalfClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant _HalfClipper old) => false;
}

class _TableStep extends ConsumerWidget {
  const _TableStep();

  static const _night = Color(0xFF0B1120);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(playerPreferencesProvider.select((p) => p.tableScene));
    final l = context.l10n;
    return LayoutBuilder(builder: (context, box) {
      final height = (box.maxHeight * 0.52).clamp(230.0, 440.0).toDouble();
      return SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Title(l.welcomeTableTitle, l.tableBackgroundSubtitle),
          // The real board on the chosen table.
          Center(
            child: ExcludeSemantics(
              child: Container(
                height: height,
                width: math.min(height * 0.66, box.maxWidth - 40),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppPalette.of(context).border, width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(fit: StackFit.expand, children: [
                    AnimatedSwitcher(
                      duration: AppMotion.sheet,
                      layoutBuilder: (child, previous) => Stack(fit: StackFit.expand, children: [...previous, if (child != null) child]),
                      child: HeritageBackdrop(key: ValueKey(chosen), scene: chosen, base: _night),
                    ),
                    const Center(child: FractionallySizedBox(widthFactor: 0.94, child: AspectRatio(aspectRatio: 1, child: _PreviewBoard()))),
                  ]),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // A plain row (not a lazy list): 12 small pictures, any text size.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final scene in TableScene.values)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: SizedBox(
                    width: 84,
                    child: _PickCard(
                      label: scene.nameIn(l),
                      tag: scene == TableScene.fallback ? l.commonDefault : null,
                      selected: scene == chosen,
                      onTap: () => ref.read(playerPreferencesProvider.notifier).setTableScene(scene),
                      picture: SizedBox(height: 92, child: _thumb(scene)),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 8),
        ]),
      );
    });
  }

  /// The scene alone; pictures are decoded small.
  Widget _thumb(TableScene scene) => switch (scene.asset) {
        final asset? => Image.asset(asset, width: double.infinity, fit: BoxFit.cover, cacheWidth: 260, errorBuilder: (_, __, ___) => const ColoredBox(color: _night)),
        // Drawn scenes stand at the bottom of a tall table and are faint: show
        // that part, with more contrast, so each can be told apart this small.
        null => ColorFiltered(
            colorFilter: const ColorFilter.matrix(_clearer),
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.bottomCenter,
                minWidth: 120,
                maxWidth: 120,
                minHeight: 330,
                maxHeight: 330,
                child: HeritageBackdrop(scene: scene, base: _night),
              ),
            ),
          ),
      };

  /// Three times the contrast around the night colour, which stays the same.
  static const _clearer = <double>[
    3, 0, 0, 0, -22, //
    0, 3, 0, 0, -34, //
    0, 0, 3, 0, -64, //
    0, 0, 0, 1, 0,
  ];
}

/// A still Ludo board with a few balls on it.
class _PreviewBoard extends StatelessWidget {
  const _PreviewBoard();

  static const _yard = [0, 1, 2, 3];
  static const _onTrack = {LudoColor.red: 3, LudoColor.green: 21, LudoColor.yellow: 34, LudoColor.blue: 45};

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final cell = box.maxWidth / LudoBoardGeometry.gridSize;
        final size = cell * LudoBoardGeometry.token;
        Widget ball(LudoColor color, int index, Offset center) => Positioned(
              left: center.dx - size / 2,
              top: center.dy - size * 0.72, // the pin's tip
              child: LudoTokenPiece(color: color, size: size, baseIndex: index),
            );
        const corner = {LudoColor.red: Offset(0, 0), LudoColor.green: Offset(9, 0), LudoColor.yellow: Offset(9, 9), LudoColor.blue: Offset(0, 9)};
        return IgnorePointer(
          child: Stack(clipBehavior: Clip.none, children: [
            const Positioned.fill(child: CustomPaint(painter: LudoBoardPainter())),
            for (final color in LudoColor.values) ...[
              for (final i in _yard.skip(1)) ball(color, i, (corner[color]! + LudoBoardGeometry.yardPockets[i]) * cell),
              ball(
                color,
                0,
                Offset(LudoBoardGeometry.track[_onTrack[color]!].column + .5, LudoBoardGeometry.track[_onTrack[color]!].row + .5) * cell,
              ),
            ],
          ]),
        );
      });
}

class _OptionsStep extends ConsumerWidget {
  const _OptionsStep();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(playerPreferencesProvider);
    final set = ref.read(playerPreferencesProvider.notifier);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final l = context.l10n;

    Widget option(IconData icon, String title, String? subtitle, bool value, ValueChanged<bool> onChanged, {bool recommended = true}) => SwitchListTile(
          secondary: Icon(icon),
          title: Text(title),
          subtitle: subtitle == null && !recommended
              ? null
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (subtitle != null) Text(subtitle),
                  if (recommended) Text(l.welcomeRecommended, style: theme.textTheme.bodySmall?.copyWith(color: palette.money, fontWeight: FontWeight.w700)),
                ]),
          value: value,
          onChanged: onChanged,
        );
    final divider = Divider(indent: 56, color: palette.surfaceAlt);

    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Title(l.welcomeOptionsTitle, l.welcomeOptionsSubtitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AppPanel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              option(Icons.volume_up_outlined, l.soundTitle, l.soundSubtitle, prefs.soundEnabled, set.setSound),
              divider,
              option(Icons.vibration_rounded, l.hapticsTitle, null, prefs.hapticsEnabled, set.setHaptics),
              divider,
              option(Icons.bolt_rounded, l.autoMatchTitle, l.autoMatchSubtitle, prefs.autoMatch, set.setAutoMatch),
              divider,
              option(Icons.speed_rounded, l.fastAnimationsTitle, l.fastAnimationsSubtitle, prefs.fastAnimations, set.setFastAnimations, recommended: false),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          child: Text(l.welcomeLater, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        ),
      ]),
    );
  }
}
