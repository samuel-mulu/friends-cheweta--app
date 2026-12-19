import 'package:dio/dio.dart';
import 'package:friends_game_app/core/errors/app_failure.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';
import 'package:friends_game_app/l10n/l10n.dart';

AppFailure mapDioException(DioException error) {
  final response = error.response;
  final data = response?.data;
  final code = data is Map<String, dynamic> ? data['code']?.toString() : null;
  final serverMessage = data is Map<String, dynamic> ? data['message']?.toString() : null;

  if (error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.sendTimeout) {
    return AppFailure(kind: FailureKind.network, message: appL10n.errorNetwork);
  }

  // Server texts are English: other languages show our own message for the status.
  final server = AppLanguage.current == AppLanguage.en ? serverMessage : null;
  final l10n = appL10n;
  switch (response?.statusCode) {
    case 400:
      return AppFailure(kind: FailureKind.validation, code: code, message: server ?? l10n.errorValidation);
    case 401:
      return AppFailure(kind: FailureKind.unauthorized, code: code, message: server ?? l10n.errorSessionExpired);
    case 403:
      return AppFailure(
          kind: FailureKind.forbidden, code: code, message: code == 'ACCOUNT_BLOCKED' ? l10n.errorAccountBlocked : (server ?? l10n.errorForbidden));
    case 409:
      return AppFailure(kind: FailureKind.business, code: code, message: server ?? l10n.errorConflict);
    default:
      if (response != null && response.statusCode != null && response.statusCode! >= 500) {
        return AppFailure(kind: FailureKind.server, message: l10n.errorServerDown);
      }
      return AppFailure(kind: FailureKind.unknown, code: code, message: server ?? l10n.errorUnknown);
  }
}
