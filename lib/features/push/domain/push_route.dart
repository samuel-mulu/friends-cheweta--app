/// Where a tapped push opens, from its kind and ids. Only these screens, and
/// only ids that look like ids: a push never names a path itself.
String? pushRoute(Map<String, String> data) {
  String? id(String key) {
    final value = data[key];
    return value != null && _id.hasMatch(value) ? value : null;
  }

  switch (data['kind']) {
    case 'DEPOSIT_APPROVED':
    case 'DEPOSIT_REJECTED':
      return '/deposit-history';
    case 'WITHDRAWAL_PAID':
    case 'WITHDRAWAL_REJECTED':
      return '/withdrawal-history';
    case 'MATCH_RESULT':
      final match = id('matchId');
      return match == null ? '/history' : '/history/$match';
    case 'CHAT_MESSAGE':
      final sender = id('senderId');
      return sender == null ? '/chats' : '/chats/$sender';
    case 'BROADCAST':
    case 'SUPPORT_REPLY':
      return '/messages';
    default:
      return null;
  }
}

/// Server ids: UUIDs and similar (letters, digits, dashes).
final _id = RegExp(r'^[A-Za-z0-9-]{1,64}$');

/// Pushes about money or a result: the in-app list refreshes when one arrives.
bool pushUpdatesNotifications(Map<String, String> data) => switch (data['kind']) {
      'DEPOSIT_APPROVED' || 'DEPOSIT_REJECTED' || 'WITHDRAWAL_PAID' || 'WITHDRAWAL_REJECTED' || 'MATCH_RESULT' => true,
      _ => false,
    };
