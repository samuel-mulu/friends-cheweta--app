import 'package:flutter/material.dart';
import 'package:friends_game_app/core/widgets/animated_emoji.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// What one bubble shows; every chat (lobby, match, private) maps to this.
class ChatLine {
  const ChatLine({
    required this.id,
    required this.text,
    required this.senderName,
    required this.mine,
    required this.createdAt,
  });

  final String id;
  final String text;
  final String senderName;
  final bool mine;
  final DateTime createdAt;
}

/// Shared chat view: bubbles (mine on the right), newest always visible at the
/// bottom, and a composer. Group chats show sender names; private chats don't.
class ChatThread extends StatefulWidget {
  const ChatThread({
    super.key,
    required this.lines,
    required this.onSend,
    this.sending = false,
    this.showSenderNames = true,
    this.emptyText,
    this.error,
    this.onLoadOlder,
  });

  final List<ChatLine> lines;

  /// Returns true when the server accepted the message; on false the text is
  /// put back in the composer so nothing typed is lost.
  final Future<bool> Function(String text) onSend;
  final bool sending;
  final bool showSenderNames;
  final String? emptyText;
  final String? error;

  /// Called when the user scrolls to the oldest loaded message.
  final VoidCallback? onLoadOlder;

  @override
  State<ChatThread> createState() => _ChatThreadState();
}

class _ChatThreadState extends State<ChatThread> {
  static const maxLength = 160;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  bool _hasText = false;

  /// The emoji panel takes the keyboard's place.
  bool _emojis = false;

  @override
  void initState() {
    super.initState();
    _input.addListener(() {
      final hasText = _input.text.trim().isNotEmpty;
      if (hasText != _hasText) setState(() => _hasText = hasText);
    });
    _focus.addListener(() {
      if (_focus.hasFocus && _emojis) setState(() => _emojis = false);
    });
    _scroll.addListener(() {
      // List is reversed: maxScrollExtent is the oldest end.
      if (widget.onLoadOlder != null && _scroll.position.pixels >= _scroll.position.maxScrollExtent - 40) {
        widget.onLoadOlder!();
      }
    });
  }

  @override
  void didUpdateWidget(covariant ChatThread oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new message at the bottom: snap to it (reversed list, so offset 0).
    final newest = widget.lines.isEmpty ? null : widget.lines.last.id;
    final previousNewest = oldWidget.lines.isEmpty ? null : oldWidget.lines.last.id;
    if (newest != previousNewest && _scroll.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || widget.sending) return;
    _input.clear();
    await _deliver(text);
  }

  void _toggleEmojis() {
    if (_emojis) {
      setState(() => _emojis = false);
      _focus.requestFocus();
    } else {
      _focus.unfocus();
      setState(() => _emojis = true);
    }
  }

  /// With nothing typed an emoji is a message of its own (shown large and
  /// moving); otherwise it joins the text at the cursor.
  void _pickEmoji(String emoji) {
    if (_input.text.trim().isEmpty) {
      if (!widget.sending) _deliver(emoji);
      return;
    }
    final text = _input.text;
    if (text.characters.length >= maxLength) return;
    final at = _input.selection.isValid ? _input.selection : TextSelection.collapsed(offset: text.length);
    _input.value = TextEditingValue(
      text: text.replaceRange(at.start, at.end, emoji),
      selection: TextSelection.collapsed(offset: at.start + emoji.length),
    );
  }

  Future<void> _deliver(String text) async {
    final ok = await widget.onSend(text);
    if (!ok && mounted && _input.text.isEmpty) {
      _input.text = text;
      _input.selection = TextSelection.collapsed(offset: text.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Expanded(
          child: lines.isEmpty
              ? Center(child: Text(widget.emptyText ?? context.l10n.chatEmptyHi, style: TextStyle(color: scheme.onSurfaceVariant)))
              : ListView.builder(
                  controller: _scroll,
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  itemCount: lines.length,
                  itemBuilder: (context, index) {
                    final i = lines.length - 1 - index; // reversed
                    final line = lines[i];
                    final previous = i > 0 ? lines[i - 1] : null;
                    final firstOfGroup = previous == null || previous.mine != line.mine || previous.senderName != line.senderName;
                    return _Bubble(
                      line: line,
                      showName: widget.showSenderNames && !line.mine && firstOfGroup,
                      tight: !firstOfGroup,
                    );
                  },
                ),
        ),
        if (widget.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(widget.error!, style: TextStyle(color: scheme.error, fontSize: 12)),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 12, 10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: context.l10n.chatEmojis,
                    onPressed: _toggleEmojis,
                    icon: Icon(_emojis ? Icons.keyboard_rounded : Icons.emoji_emotions_outlined),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      focusNode: _focus,
                      maxLength: maxLength,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      decoration: InputDecoration(
                        hintText: context.l10n.messageHint,
                        counterText: '',
                        isDense: true,
                        filled: true,
                        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: context.l10n.send,
                    onPressed: _hasText && !widget.sending ? _send : null,
                    icon: widget.sending
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
              if (_emojis)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 0, 0),
                  child: AnimatedEmojiGrid(columns: 8, gap: 6, maxTile: 52, onPick: _pickEmoji),
                ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.line, required this.showName, required this.tight});
  final ChatLine line;
  final bool showName;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mine = line.mine;
    final emoji = AnimatedEmojis.assetOf(line.text) != null;
    final local = line.createdAt.toLocal();
    final time = '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: EdgeInsets.only(top: tight ? 2 : 10),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
          child: Column(
            crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (showName)
                Padding(
                  padding: const EdgeInsets.only(left: 10, bottom: 2),
                  child: Text(line.senderName, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: scheme.primary)),
                ),
              Container(
                padding: emoji ? const EdgeInsets.symmetric(horizontal: 4) : const EdgeInsets.fromLTRB(12, 8, 12, 6),
                // One emoji alone: large, moving, no bubble.
                decoration: emoji ? null : BoxDecoration(
                  color: mine ? scheme.primary : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(mine ? 16 : 4),
                    bottomRight: Radius.circular(mine ? 4 : 16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (emoji) AnimatedEmoji(line.text, size: 72) else Text(line.text, style: TextStyle(color: mine ? scheme.onPrimary : scheme.onSurface, fontSize: 14.5)),
                    const SizedBox(height: 2),
                    Text(
                      time,
                      style: TextStyle(
                        color: (mine && !emoji ? scheme.onPrimary : scheme.onSurfaceVariant).withValues(alpha: 0.75),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
