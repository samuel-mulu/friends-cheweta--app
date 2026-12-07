import 'package:friends_game_app/l10n/l10n.dart';

class ChatSender {
  const ChatSender({required this.userId, required this.displayName});

  final String userId;
  final String displayName;

  factory ChatSender.fromJson(Map<String, dynamic> json) => ChatSender(
        userId: json['userId']?.toString() ?? '',
        displayName: json['displayName']?.toString() ?? appL10n.commonPlayer,
      );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.scope,
    required this.scopeId,
    required this.sender,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String scope;
  final String scopeId;
  final ChatSender sender;
  final String text;
  final DateTime createdAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawSender = json['sender'];
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      scope: json['scope']?.toString() ?? '',
      scopeId: json['scopeId']?.toString() ?? '',
      sender: rawSender is Map ? ChatSender.fromJson(Map<String, dynamic>.from(rawSender)) : ChatSender(userId: '', displayName: appL10n.commonPlayer),
      text: json['text']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now().toUtc(),
    );
  }
}
