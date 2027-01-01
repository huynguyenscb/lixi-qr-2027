class WishItem {
  const WishItem({
    required this.id,
    required this.role,
    required this.style,
    required this.text,
  });

  final String id;
  final String role;
  final String style;
  final String text;

  factory WishItem.fromJson(Map<String, dynamic> json) => WishItem(
        id: json['id'] as String,
        role: json['role'] as String,
        style: json['style'] as String,
        text: json['text'] as String,
      );
}
