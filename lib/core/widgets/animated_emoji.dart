import 'package:flutter/material.dart';

/// The emojis the app can play as moving pictures (Google's animated Noto
/// Emoji, CC BY 4.0: see assets/emoji/LICENSE.txt), in picker order.
abstract final class AnimatedEmojis {
  static const _files = {
    '😂': '1f602',
    '🤗': '1f917',
    '🫡': '1fae1',
    '😑': '1f611',
    '🫣': '1fae3',
    '🤔': '1f914',
    '🤭': '1f92d',
    '🫨': '1fae8',
    '😡': '1f621',
    '😧': '1f627',
    '🥹': '1f979',
    '🤕': '1f915',
    '👍': '1f44d',
    '😮': '1f62e',
    '🎉': '1f389',
    '🙏': '1f64f',
  };

  static List<String> get all => _files.keys.toList(growable: false);

  /// The picture of [text] when it is exactly one of these emojis.
  static String? assetOf(String text) {
    final file = _files[text.trim().replaceAll('\uFE0F', '')];
    return file == null ? null : 'assets/emoji/$file.webp';
  }
}

/// [emoji] moving, [size] square. The plain emoji when there is no picture for
/// it, or when the phone asks for less motion.
class AnimatedEmoji extends StatelessWidget {
  const AnimatedEmoji(this.emoji, {super.key, required this.size});
  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = AnimatedEmojis.assetOf(emoji);
    final plain = SizedBox.square(
      dimension: size,
      child: FittedBox(child: Text(emoji.trim(), textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 28, height: 1.15))),
    );
    if (asset == null || MediaQuery.disableAnimationsOf(context)) return plain;
    return Image.asset(
      asset,
      width: size,
      height: size,
      gaplessPlayback: true,
      semanticLabel: emoji.trim(),
      errorBuilder: (_, __, ___) => plain,
    );
  }
}

/// The emojis as tiles, [columns] to a row. Tapping one reports it.
class AnimatedEmojiGrid extends StatelessWidget {
  const AnimatedEmojiGrid({super.key, required this.onPick, this.columns = 4, this.gap = 8, this.maxTile = 76});
  final ValueChanged<String> onPick;
  final int columns;
  final double gap;
  final double maxTile;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final tile = ((box.maxWidth - gap * (columns - 1)) / columns).clamp(0.0, maxTile);
        return Center(
          heightFactor: 1,
          child: SizedBox(
            width: tile * columns + gap * (columns - 1) + 0.01,
            child: Wrap(spacing: gap, runSpacing: gap, children: [
              for (final emoji in AnimatedEmojis.all) _Tile(emoji: emoji, size: tile, onTap: () => onPick(emoji)),
            ]),
          ),
        );
      });
}

/// One emoji: a square tile that shrinks while pressed.
class _Tile extends StatefulWidget {
  const _Tile({required this.emoji, required this.size, required this.onTap});
  final String emoji;
  final double size;
  final VoidCallback onTap;

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.emoji,
        excludeSemantics: true,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) => setState(() => _down = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _down ? 0.85 : 1,
            duration: const Duration(milliseconds: 120),
            child: Container(
              width: widget.size,
              height: widget.size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(widget.size * 0.22),
              ),
              child: AnimatedEmoji(widget.emoji, size: widget.size * 0.8),
            ),
          ),
        ),
      );
}
