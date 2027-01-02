class AppConstants {
  AppConstants._();

  static const String appName = 'Lì Xì QR 2027';
  static const String appVersion = '1.2.5';
  static const String appBuildNumber = '9';
  static const String authorName = 'Huy Nguyễn';
  static const String createdDateLabel = 'Tháng 01/2027';
  static const String githubRepo = 'huynguyenscb/lixi-qr-2027';
  static const String githubLatestReleaseApi =
      'https://api.github.com/repos/huynguyenscb/lixi-qr-2027/releases/latest';
  static const String githubReleasesUrl =
      'https://github.com/huynguyenscb/lixi-qr-2027/releases';
  static const String subtitle = 'Thiệp Tết Đinh Mùi • VietQR';
  static const String wallpaperChannel = 'com.lixiqr2027/wallpaper';

  /// Mùng 1 Tết Đinh Mùi 2027 (06/02/2027).
  static final DateTime tet2027Date = DateTime(2027, 2, 6, 0, 0, 0);

  /// URL Cloudflare Worker proxy cho tính năng tạo câu chúc bằng AI (tùy chọn).
  /// Truyền qua: --dart-define=AI_PROXY_URL=https://xxx.workers.dev
  static const String aiProxyUrl = String.fromEnvironment(
    'AI_PROXY_URL',
    defaultValue: '',
  );

  /// Mã sản phẩm In-App Purchase (Non-Consumable: mua 1 lần mở khóa trọn đời)
  /// dùng đồng nhất trên App Store Connect và Google Play Console.
  static const String vipTemplatesProductId = 'vip_templates_2027';

  /// Giá hiển thị dự phòng khi chưa kết nối được kho Store / đang offline.
  static const String vipTemplatesFallbackPrice = '29.000đ';

  /// Kích thước logic chuẩn của canvas (tỷ lệ 9:19.5 gần với đa số điện thoại hiện đại).
  static const double canvasWidth = 360.0;
  static const double canvasHeight = 780.0;

  /// Độ dài tối đa khuyến nghị cho nội dung lời chúc trong mã VietQR (an toàn trên mọi app ngân hàng).
  static const int maxQrMemoLength = 50;

  /// Ngưỡng kích thước tối thiểu của khối QR trên canvas logic để đảm bảo quét nhạy.
  static const double minSafeQrSize = 148.0;

  /// Các con số lì xì may mắn gợi ý nhanh (0 = để trống cho khách tự nhập).
  static const List<({int amount, String label})> luckyAmounts = [
    (amount: 0, label: 'Khách tự nhập'),
    (amount: 68000, label: '68k • Lộc phát'),
    (amount: 88000, label: '88k • Phát tài'),
    (amount: 168000, label: '168k • Nhất lộc phát'),
    (amount: 200000, label: '200k'),
    (amount: 500000, label: '500k'),
  ];

  static const List<({String id, String label})> roles = [
    (id: 'khach_den_nha', label: 'Khách đến nhà'),
    (id: 'ong_ba', label: 'Ông Bà'),
    (id: 'ba_me', label: 'Ba Mẹ'),
    (id: 'co_chu', label: 'Cô/Chú/Bác'),
    (id: 'anh_chi', label: 'Anh/Chị'),
    (id: 'sep', label: 'Sếp'),
    (id: 'dong_nghiep', label: 'Đồng nghiệp'),
    (id: 'ban_be', label: 'Bạn bè'),
    (id: 'nguoi_yeu', label: 'Người yêu'),
    (id: 'tre_em', label: 'Trẻ em'),
  ];

  static const List<({String id, String label})> wishStyles = [
    (id: 'am_ap', label: 'Ấm áp'),
    (id: 'trang_trong', label: 'Trang trọng'),
    (id: 'hai_huoc', label: 'Hài hước'),
    (id: 'ngan_gon', label: 'Ngắn gọn'),
  ];

  static const List<({String path, String label})> stickers = [
    (path: 'assets/stickers/dinh_mui_2027.svg', label: 'Đinh Mùi 2027'),
    (path: 'assets/stickers/de_dinh_mui.svg', label: 'Linh vật Dê'),
    (path: 'assets/stickers/cau_doi_an_khang.svg', label: 'Câu đối đỏ'),
    (path: 'assets/stickers/con_dau_2027.svg', label: 'Con dấu 2027'),
    (path: 'assets/stickers/quat_giay.svg', label: 'Quạt giấy'),
    (path: 'assets/stickers/lixi.svg', label: 'Bao lì xì'),
    (path: 'assets/stickers/hoa_mai.svg', label: 'Hoa mai'),
    (path: 'assets/stickers/hoa_dao.svg', label: 'Hoa đào'),
    (path: 'assets/stickers/long_den.svg', label: 'Lồng đèn'),
    (path: 'assets/stickers/dong_xu.svg', label: 'Đồng xu 2027'),
    (path: 'assets/stickers/phao_hoa.svg', label: 'Pháo hoa'),
    (path: 'assets/stickers/chu_phuc.svg', label: 'Chữ Phúc'),
  ];

  static const List<({String id, String label})> fortuneTopics = [
    (id: 'all', label: 'Tất cả'),
    (id: 'tai_loc', label: 'Tài lộc'),
    (id: 'cong_viec', label: 'Công việc'),
    (id: 'tinh_duyen', label: 'Tình duyên'),
    (id: 'suc_khoe', label: 'Sức khỏe'),
  ];
}
