import 'package:lixi_qr_2027/core/models/qr_config.dart';

class BankAccountProfile {
  const BankAccountProfile({
    required this.id,
    required this.label,
    required this.bankCode,
    required this.bankShortName,
    required this.bankBin,
    required this.accountNumber,
    required this.accountName,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String bankCode;
  final String bankShortName;
  final String bankBin;
  final String accountNumber;
  final String accountName;
  final bool isDefault;

  QrConfig toQrConfig({
    int amount = 0,
    String greetingMemo = 'Chúc mừng năm mới 2027 an khang thịnh vượng',
  }) {
    return QrConfig(
      bankCode: bankCode,
      bankShortName: bankShortName,
      bankBin: bankBin,
      accountNumber: accountNumber,
      accountName: accountName,
      amount: amount,
      greetingMemo: greetingMemo,
    );
  }

  String get maskedAccountNumber {
    final cleaned = accountNumber.trim();
    if (cleaned.length <= 4) return cleaned;
    return '**** ${cleaned.substring(cleaned.length - 4)}';
  }

  BankAccountProfile copyWith({
    String? label,
    String? bankCode,
    String? bankShortName,
    String? bankBin,
    String? accountNumber,
    String? accountName,
    bool? isDefault,
  }) {
    return BankAccountProfile(
      id: id,
      label: label ?? this.label,
      bankCode: bankCode ?? this.bankCode,
      bankShortName: bankShortName ?? this.bankShortName,
      bankBin: bankBin ?? this.bankBin,
      accountNumber: accountNumber ?? this.accountNumber,
      accountName: accountName ?? this.accountName,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'bankCode': bankCode,
        'bankShortName': bankShortName,
        'bankBin': bankBin,
        'accountNumber': accountNumber,
        'accountName': accountName,
        'isDefault': isDefault,
      };

  factory BankAccountProfile.fromJson(Map<String, dynamic> json) =>
      BankAccountProfile(
        id: json['id'] as String,
        label: (json['label'] as String?) ?? 'Tài khoản chính',
        bankCode: (json['bankCode'] as String?) ?? 'VCB',
        bankShortName: (json['bankShortName'] as String?) ?? 'Vietcombank',
        bankBin: (json['bankBin'] as String?) ?? '970436',
        accountNumber: (json['accountNumber'] as String?) ?? '',
        accountName: (json['accountName'] as String?) ?? '',
        isDefault: (json['isDefault'] as bool?) ?? false,
      );
}
