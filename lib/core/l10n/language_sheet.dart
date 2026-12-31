import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';
import 'package:friends_game_app/core/l10n/locale_controller.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Open the language picker (sidebar, profile, sign-in screens).
Future<void> showLanguageSheet(BuildContext context) => showAppSheet<void>(context, builder: (_) => const LanguageSheet());

/// Every language in its own script, with its English name under it. A tap
/// switches the whole app at once and is saved on this phone.
class LanguageSheet extends ConsumerWidget {
  const LanguageSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHeader(title: context.l10n.languageTitle, subtitle: context.l10n.languageSubtitle),
      for (final language in AppLanguage.values)
        LanguageOption(
          language: language,
          selected: language == current,
          onTap: () async {
            await ref.read(localeProvider.notifier).set(language);
            if (context.mounted) Navigator.of(context).maybePop();
          },
        ),
    ]);
  }
}

/// One language to pick, in its own script (the picker and the first-open setup).
class LanguageOption extends StatelessWidget {
  const LanguageOption({super.key, required this.language, required this.selected, required this.onTap, this.tag});
  final AppLanguage language;
  final bool selected;

  /// A short word on the right, e.g. "Default".
  final String? tag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: selected,
        label: [language.nativeName, language.englishName, if (tag != null) tag].join(', '),
        excludeSemantics: true,
        child: Material(
          color: selected ? palette.gold.withValues(alpha: 0.12) : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: selected ? palette.gold : palette.border, width: selected ? 1.6 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      language.nativeName,
                      style: language.isEthiopic
                          ? AppType.amharic(size: 17, color: theme.colorScheme.onSurface)
                          : AppType.ui(size: 17, weight: FontWeight.w700, color: theme.colorScheme.onSurface),
                    ),
                    if (language.englishName != language.nativeName) Text(language.englishName, style: theme.textTheme.bodySmall),
                  ]),
                ),
                if (tag != null) Text(tag!, style: theme.textTheme.bodySmall?.copyWith(color: palette.money)),
                if (tag != null && selected) const SizedBox(width: 10),
                if (selected) Icon(Icons.check_circle_rounded, color: palette.gold),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// A compact globe button showing the current language, for screens before
/// sign-in (people who don't read English can switch first).
class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(localeProvider);
    return TextButton.icon(
      onPressed: () => showLanguageSheet(context),
      icon: const Icon(Icons.language_rounded, size: 20),
      label: Text(language.nativeName),
    );
  }
}
