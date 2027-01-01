class QrConfig {
  const QrConfig({
    required this.bankCode,
    required this.bankShortName,
    required this.bankBin,
    required this.accountNumber,
    required this.accountName,
    this.amount = 0,
    this.greetingMemo = 'Chúc mừng năm mới 2027 an khang thịnh vượng',
  });

  final String bankCode;
  final String bankShortName;
  final String bankBin;
  final String accountNumber;
  final String accountName;
  final int amount;
  final String greetingMemo;

  QrConfig copyWith({
    String? bankCode,
    String? bankShortName,
    String? bankBin,
    String? accountNumber,
    String? accountName,
    int? amount,
    String? greetingMemo,
  }) {
    return QrConfig(
      bankCode: bankCode ?? this.bankCode,
      bankShortName: bankShortName ?? this.bankShortName,
      bankBin: bankBin ?? this.bankBin,
      accountNumber: accountNumber ?? this.accountNumber,
      accountName: accountName ?? this.accountName,
      amount: amount ?? this.amount,
      greetingMemo: greetingMemo ?? this.greetingMemo,
    );
  }

  Map<String, dynamic> toJson() => {
        'bankCode': bankCode,
        'bankShortName': bankShortName,
        'bankBin': bankBin,
        'accountNumber': accountNumber,
        'accountName': accountName,
        'amount': amount,
        'greetingMemo': greetingMemo,
      };

  factory QrConfig.fromJson(Map<String, dynamic> json) => QrConfig(
        bankCode: (json['bankCode'] as String?) ?? 'VCB',
        bankShortName: (json['bankShortName'] as String?) ?? 'Vietcombank',
        bankBin: (json['bankBin'] as String?) ?? '970436',
        accountNumber: (json['accountNumber'] as String?) ?? '',
        accountName: (json['accountName'] as String?) ?? '',
        amount: (json['amount'] as int?) ?? 0,
        greetingMemo: (json['greetingMemo'] as String?) ??
            'Chúc mừng năm mới 2027 an khang thịnh vượng',
      );
}
