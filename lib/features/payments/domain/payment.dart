import 'package:friends_game_app/l10n/l10n.dart';

enum PaymentStatus { pending, approved, rejected, paid, unknown }

PaymentStatus paymentStatusFrom(String? value) =>
    switch (value?.toUpperCase()) {
      'PENDING' => PaymentStatus.pending,
      'APPROVED' => PaymentStatus.approved,
      'REJECTED' => PaymentStatus.rejected,
      'PAID' => PaymentStatus.paid,
      _ => PaymentStatus.unknown,
    };

String paymentChannelLabel(String channel) => switch (channel) {
      'TELEBIRR' => appL10n.channelTelebirr,
      'AWASH' => appL10n.channelAwash,
      'BOA' => appL10n.channelBoa,
      'CBE' => appL10n.channelCbe,
      _ => channel,
    };

String depositIssueLabel(String? code) => switch (code) {
      'INVALID_RECEIPT' => appL10n.issueInvalidReceipt,
      'AMOUNT_MISMATCH' => appL10n.issueAmountMismatch,
      'SETTLEMENT_MISMATCH' => appL10n.issueSettlementMismatch,
      'VERIFICATION_PENDING' => appL10n.issueVerificationPending,
      'VERIFICATION_UNAVAILABLE' => appL10n.issueVerificationUnavailable,
      'VERIFICATION_CANCELLED' => appL10n.issueVerificationCancelled,
      'VERIFICATION_EXPIRED' => appL10n.issueVerificationExpired,
      _ => appL10n.issueWaiting,
    };

String? paymentAmountMinor(String? value) {
  final match = RegExp(r'^(\d{1,16})(?:\.(\d{1,2}))?$')
      .firstMatch(value?.trim().replaceAll(',', '') ?? '');
  if (match == null) return null;
  final amount = BigInt.parse(match.group(1)!) * BigInt.from(100) +
      BigInt.parse((match.group(2) ?? '').padRight(2, '0'));
  return amount > BigInt.zero ? amount.toString() : null;
}

class DepositProvider {
  const DepositProvider(
      {required this.channel,
      required this.approvalMode,
      required this.account,
      required this.receiver});

  final String channel;
  final String approvalMode;
  final String account;
  final String receiver;

  factory DepositProvider.fromJson(Map<String, dynamic> json) =>
      DepositProvider(
        channel: json['channel'] as String,
        approvalMode: json['approvalMode'] as String,
        account: json['account'] as String? ?? '',
        receiver: json['receiverName'] as String? ?? '',
      );
}

class PaymentSubmission {
  const PaymentSubmission({
    required this.id,
    required this.status,
    this.amountMinor,
    this.channel,
    this.reference,
    this.verificationStatus,
    this.verificationCode,
    this.rejectionReason,
    this.createdAt,
  });

  final String id;
  final PaymentStatus status;
  final String? amountMinor;
  final String? channel;
  final String? reference;
  final String? verificationStatus;
  final String? verificationCode;
  final String? rejectionReason;
  final DateTime? createdAt;

  bool get canCheck =>
      status == PaymentStatus.pending && verificationStatus != null;

  String statusLabel({required bool withdrawal}) => switch (status) {
        PaymentStatus.pending => canCheck ? appL10n.statusVerifying : appL10n.statusPendingReview,
        PaymentStatus.approved => withdrawal ? appL10n.statusLegacyApproval : appL10n.statusApproved,
        PaymentStatus.rejected => switch (verificationStatus) {
            'CANCELLED' => appL10n.statusCancelled,
            'EXPIRED' => appL10n.statusExpired,
            _ => appL10n.statusRejected,
          },
        PaymentStatus.paid => appL10n.statusPaid,
        PaymentStatus.unknown => appL10n.statusUnavailable,
      };

  factory PaymentSubmission.fromJson(Map<String, dynamic> json) =>
      PaymentSubmission(
        id: json['id']?.toString() ?? '',
        status: paymentStatusFrom(json['status']?.toString()),
        amountMinor: json['amountMinor']?.toString(),
        channel: json['channel']?.toString(),
        reference:
            (json['transactionReference'] ?? json['destination'])?.toString(),
        verificationStatus: json['verificationStatus']?.toString(),
        verificationCode: json['lastVerificationCode']?.toString(),
        rejectionReason: json['rejectionReason']?.toString(),
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      );
}
