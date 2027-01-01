class LixiLedgerEntry {
  const LixiLedgerEntry({
    required this.id,
    required this.personName,
    required this.amount,
    required this.isGiven,
    required this.createdAtIso,
    this.note = '',
  });

  final String id;
  final String personName;
  final int amount;

  /// true = đã lì xì đi, false = đã nhận mừng tuổi.
  final bool isGiven;
  final String note;
  final String createdAtIso;

  Map<String, dynamic> toJson() => {
        'id': id,
        'personName': personName,
        'amount': amount,
        'isGiven': isGiven,
        'note': note,
        'createdAtIso': createdAtIso,
      };

  factory LixiLedgerEntry.fromJson(Map<String, dynamic> json) => LixiLedgerEntry(
        id: json['id'] as String,
        personName: (json['personName'] as String?) ?? 'Khách',
        amount: (json['amount'] as int?) ?? 0,
        isGiven: (json['isGiven'] as bool?) ?? false,
        note: (json['note'] as String?) ?? '',
        createdAtIso: (json['createdAtIso'] as String?) ??
            DateTime.now().toIso8601String(),
      );
}
