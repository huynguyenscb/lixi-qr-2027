class BankInfo {
  const BankInfo({
    required this.code,
    required this.shortName,
    required this.name,
    required this.bin,
    this.popular = false,
  });

  final String code;
  final String shortName;
  final String name;
  final String bin;
  final bool popular;

  factory BankInfo.fromJson(Map<String, dynamic> json) => BankInfo(
        code: json['code'] as String,
        shortName: json['shortName'] as String,
        name: json['name'] as String,
        bin: json['bin'] as String,
        popular: (json['popular'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'code': code,
        'shortName': shortName,
        'name': name,
        'bin': bin,
        'popular': popular,
      };
}
