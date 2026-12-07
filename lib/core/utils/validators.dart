import 'package:friends_game_app/l10n/l10n.dart';

abstract final class Validators {
  static String? required(String? value, {String? label}) {
    if (value == null || value.trim().isEmpty) return appL10n.validatorRequired(label ?? appL10n.validatorThisField);
    return null;
  }

  static String? phone(String? value) {
    final requiredError = required(value, label: appL10n.authPhoneNumber);
    if (requiredError != null) return requiredError;
    final digits = value!.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.length < 9) return appL10n.validatorPhone;
    return null;
  }

  static String? password(String? value) {
    final requiredError = required(value, label: appL10n.authPassword);
    if (requiredError != null) return requiredError;
    if (value!.length < 8) return appL10n.validatorPasswordShort;
    return null;
  }

  static String? positiveAmount(String? value) {
    final requiredError = required(value, label: appL10n.fieldAmount);
    if (requiredError != null) return requiredError;
    final amount = double.tryParse(value!.replaceAll(',', '').trim());
    if (amount == null || amount <= 0) return appL10n.validatorAmount;
    return null;
  }
}
