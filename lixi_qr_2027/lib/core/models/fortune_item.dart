class FortuneItem {
  const FortuneItem({
    required this.id,
    required this.topic,
    required this.rank,
    required this.title,
    required this.message,
    required this.luckyAmount,
  });

  final String id;
  final String topic;
  final String rank;
  final String title;
  final String message;
  final int luckyAmount;

  factory FortuneItem.fromJson(Map<String, dynamic> json) => FortuneItem(
        id: (json['id'] as String?) ?? '',
        topic: (json['topic'] as String?) ?? 'tai_loc',
        rank: (json['rank'] as String?) ?? 'Trung Cát',
        title: (json['title'] as String?) ?? 'Lộc Đầu Xuân',
        message: (json['message'] as String?) ?? '',
        luckyAmount: (json['luckyAmount'] as int?) ?? 68000,
      );
}
