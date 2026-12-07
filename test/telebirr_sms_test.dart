import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/features/payments/domain/telebirr_sms.dart';

void main() {
  const sms = 'Dear Customer, You have transferred ETB 1,250.50 to Friends Chewata (2519****3344) on 03/12/2026 10:12:44. '
      'Your transaction number is DJA1B2C3D4. To download your payment information please click this link: '
      'https://transactioninfo.ethiotelecom.et/receipt/DJA1B2C3D4. Thank you for using telebirr Ethio telecom';

  test('the full SMS gives the transaction number and the amount', () {
    final read = TelebirrSms.parse(sms);
    expect(read.ok, isTrue);
    expect(read.reference, 'DJA1B2C3D4');
    expect(read.amountMinor, '125050');
  });

  test('a receipt link or the bare number works; no amount then', () {
    expect(TelebirrSms.parse('https://transactioninfo.ethiotelecom.et/receipt/dja1b2c3d4').reference, 'DJA1B2C3D4');
    final bare = TelebirrSms.parse('  DJA1B2C3D4 ');
    expect(bare.reference, 'DJA1B2C3D4');
    expect(bare.amountMinor, isNull);
  });

  test('"Dear" and words are never read as a number; bank and empty text are refused', () {
    expect(TelebirrSms.parse('Dear Customer, thank you for using telebirr').issue, TelebirrSmsIssue.noReference);
    expect(TelebirrSms.parse('Commercial Bank of Ethiopia: FT26123ABCDE').issue, TelebirrSmsIssue.otherProvider);
    expect(TelebirrSms.parse('   ').issue, TelebirrSmsIssue.empty);
  });
}
