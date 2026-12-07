import 'package:friends_game_app/features/payments/domain/payment.dart';

/// Why a pasted telebirr SMS could not be read.
enum TelebirrSmsIssue {
  /// Nothing pasted yet.
  empty,

  /// A bank (CBE) message pasted into telebirr.
  otherProvider,

  /// No transaction number in the text.
  noReference,
}

/// What the app reads from a pasted telebirr SMS: the transaction number and,
/// when the SMS says it, the amount sent. The server still checks the receipt
/// with telebirr before crediting; this only saves typing.
class TelebirrSms {
  const TelebirrSms._({this.reference, this.amountMinor, this.issue});

  /// The transaction number (e.g. DJA1B2C3D4), upper case.
  final String? reference;

  /// "You have transferred ETB 1,250.00" as minor units; null when missing.
  final String? amountMinor;
  final TelebirrSmsIssue? issue;

  bool get ok => reference != null;

  /// Reads the full SMS, the official receipt link, or a bare transaction number.
  static TelebirrSms parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return const TelebirrSms._(issue: TelebirrSmsIssue.empty);
    if (_looksLikeBank(text)) return const TelebirrSms._(issue: TelebirrSmsIssue.otherProvider);

    final amount = _amount(text);
    final reference = _reference(text);
    if (reference != null) return TelebirrSms._(reference: reference, amountMinor: amount);
    return const TelebirrSms._(issue: TelebirrSmsIssue.noReference);
  }

  static final _transferred = RegExp(r'transferred\s+ETB\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false);
  static final _receiptLink = RegExp(r'transactioninfo\.ethiotelecom\.et/receipt/([A-Za-z0-9]{6,20})', caseSensitive: false);

  /// "D" + a capital + capitals/digits; case-sensitive so words like "Dear"
  /// never match, and it must hold a digit.
  static final _smsCode = RegExp(r'\b(D[A-Z][A-Z0-9]{6,18})\b');
  static final _bareCode = RegExp(r'^[A-Za-z0-9]{6,20}$');
  static final _digit = RegExp(r'\d');

  static String? _reference(String text) {
    final fromLink = _receiptLink.firstMatch(text)?.group(1);
    if (fromLink != null) return fromLink.toUpperCase();
    for (final match in _smsCode.allMatches(text)) {
      final code = match.group(1)!;
      if (_digit.hasMatch(code)) return code;
    }
    // Just the number, copied on its own.
    if (_bareCode.hasMatch(text) && _digit.hasMatch(text)) return text.toUpperCase();
    return null;
  }

  static String? _amount(String text) => paymentAmountMinor(_transferred.firstMatch(text)?.group(1));

  static bool _looksLikeBank(String text) {
    final lower = text.toLowerCase();
    return lower.contains('cbe.com.et') || lower.contains('commercial bank of ethiopia');
  }
}
