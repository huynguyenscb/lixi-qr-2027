import 'package:flutter/material.dart';

enum TetPatternStyle {
  lanterns,
  maiBlossom,
  daoBlossom,
  royalGold,
  fireworks,
  minimalist,
  artwork,
}

enum TetTemplateCategory {
  basic,
  formal,
  witty,
  youthTrend;

  String get label {
    switch (this) {
      case TetTemplateCategory.basic:
        return 'Cơ bản';
      case TetTemplateCategory.formal:
        return 'Lịch sự';
      case TetTemplateCategory.witty:
        return 'Hóm hỉnh';
      case TetTemplateCategory.youthTrend:
        return 'Trend giới trẻ';
    }
  }

  String get shortLabel {
    switch (this) {
      case TetTemplateCategory.basic:
        return 'Cơ bản';
      case TetTemplateCategory.formal:
        return 'Lịch sự';
      case TetTemplateCategory.witty:
        return 'Hóm hỉnh';
      case TetTemplateCategory.youthTrend:
        return 'Trend';
    }
  }

  bool get isVipGroup => this != TetTemplateCategory.basic;
}

class TetTemplate {
  const TetTemplate({
    required this.id,
    required this.name,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.patternStyle,
    required this.textColor,
    this.category = TetTemplateCategory.basic,
    this.isVip = false,
    this.imageAsset,
    this.suggestedTitle,
    this.suggestedWish,
    this.hasBottomMascot = false,
  });

  final String id;
  final String name;
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final TetPatternStyle patternStyle;
  final Color textColor;
  final TetTemplateCategory category;
  final bool isVip;
  final String? imageAsset;
  final String? suggestedTitle;
  final String? suggestedWish;
  final bool hasBottomMascot;

  bool get isIllustrated => imageAsset != null && imageAsset!.isNotEmpty;

  static const List<TetTemplate> builtIns = [
    // =========================================================================
    // 8 MẪU CƠ BẢN (MIỄN PHÍ — GIỮ NGUYÊN TƯƠNG THÍCH CÁC THIỆP CŨ)
    // =========================================================================
    TetTemplate(
      id: 'red_royal',
      name: 'Đỏ Hoàng Kim',
      primaryColor: Color(0xFF8E0E17),
      secondaryColor: Color(0xFFC62828),
      accentColor: Color(0xFFF8C846),
      patternStyle: TetPatternStyle.royalGold,
      textColor: Color(0xFFFFE082),
      category: TetTemplateCategory.basic,
    ),
    TetTemplate(
      id: 'mai_vang',
      name: 'Mai Vàng Miền Nam',
      primaryColor: Color(0xFFB71C1C),
      secondaryColor: Color(0xFF7F0000),
      accentColor: Color(0xFFFFD54F),
      patternStyle: TetPatternStyle.maiBlossom,
      textColor: Color(0xFFFFF8E1),
      category: TetTemplateCategory.basic,
    ),
    TetTemplate(
      id: 'dao_hong',
      name: 'Đào Hồng Miền Bắc',
      primaryColor: Color(0xFF880E4F),
      secondaryColor: Color(0xFFD81B60),
      accentColor: Color(0xFFF8BBD0),
      patternStyle: TetPatternStyle.daoBlossom,
      textColor: Color(0xFFFFF3E0),
      category: TetTemplateCategory.basic,
    ),
    TetTemplate(
      id: 'lantern_night',
      name: 'Đêm Hội Lồng Đèn',
      primaryColor: Color(0xFF3E0E14),
      secondaryColor: Color(0xFF9A1B23),
      accentColor: Color(0xFFFFB74D),
      patternStyle: TetPatternStyle.lanterns,
      textColor: Color(0xFFFFE0B2),
      category: TetTemplateCategory.basic,
    ),
    TetTemplate(
      id: 'fireworks_2027',
      name: 'Giao Thừa 2027',
      primaryColor: Color(0xFF1A0E2E),
      secondaryColor: Color(0xFF6A1B4D),
      accentColor: Color(0xFFFFD54F),
      patternStyle: TetPatternStyle.fireworks,
      textColor: Color(0xFFFFF59D),
      category: TetTemplateCategory.basic,
    ),
    TetTemplate(
      id: 'cream_minimal',
      name: 'Kem Tối Giản',
      primaryColor: Color(0xFFFFF8E7),
      secondaryColor: Color(0xFFF5E6C8),
      accentColor: Color(0xFFC62828),
      patternStyle: TetPatternStyle.minimalist,
      textColor: Color(0xFF8E0E17),
      category: TetTemplateCategory.basic,
    ),
    TetTemplate(
      id: 'emerald_jade',
      name: 'Ngọc Lục Bảo',
      primaryColor: Color(0xFF0A3D2E),
      secondaryColor: Color(0xFF146B4F),
      accentColor: Color(0xFFF8C846),
      patternStyle: TetPatternStyle.royalGold,
      textColor: Color(0xFFFFE082),
      category: TetTemplateCategory.basic,
    ),
    TetTemplate(
      id: 'gold_fortune',
      name: 'Vàng Tài Lộc',
      primaryColor: Color(0xFF7B4A00),
      secondaryColor: Color(0xFFC78612),
      accentColor: Color(0xFFFFF3B0),
      patternStyle: TetPatternStyle.maiBlossom,
      textColor: Color(0xFFFFFFFF),
      category: TetTemplateCategory.basic,
    ),

    // =========================================================================
    // NHÓM 1 (VIP): LỊCH SỰ — SANG TRỌNG & TRUYỀN THỐNG (10 MẪU)
    // =========================================================================
    TetTemplate(
      id: 'vip_ls_01',
      name: 'Đỏ Nhung Hoàng Kim',
      primaryColor: Color(0xFF730A12),
      secondaryColor: Color(0xFF9F131E),
      accentColor: Color(0xFFF8C846),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFE8A3),
      category: TetTemplateCategory.formal,
      isVip: true,
      imageAsset: 'assets/templates/ls_01.jpg',
      suggestedTitle: 'XUÂN ĐINH MÙI 2027',
      suggestedWish: 'Kính Chúc An Khang Thịnh Vượng\nVạn Sự Như Ý — Tấn Tài Tấn Lộc',
    ),
    TetTemplate(
      id: 'vip_ls_02',
      name: 'Mai Vàng Phương Nam',
      primaryColor: Color(0xFFB3291A),
      secondaryColor: Color(0xFF831114),
      accentColor: Color(0xFFFFD54F),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFF6D6),
      category: TetTemplateCategory.formal,
      isVip: true,
      imageAsset: 'assets/templates/ls_02.jpg',
      suggestedTitle: 'MAI VÀNG KHAI XUÂN',
      suggestedWish: 'Chúc Mừng Năm Mới 2027\nTài Lộc Đầy Nhà — Hạnh Phúc Sum Vầy',
    ),
    TetTemplate(
      id: 'vip_ls_03',
      name: 'Đào Phai Kinh Bắc',
      primaryColor: Color(0xFF7A223A),
      secondaryColor: Color(0xFFA93C56),
      accentColor: Color(0xFFF8BBD0),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFF3E0),
      category: TetTemplateCategory.formal,
      isVip: true,
      imageAsset: 'assets/templates/ls_03.jpg',
      suggestedTitle: 'XUÂN AN KHANG 2027',
      suggestedWish: 'Hoa Đào Nở Rộ — Én Lượn Đón Xuân\nBình An May Mắn Trọn Năm',
    ),
    TetTemplate(
      id: 'vip_ls_04',
      name: 'Ngọc Lục Bảo Ép Kim',
      primaryColor: Color(0xFF0A3D2E),
      secondaryColor: Color(0xFF0D4E3B),
      accentColor: Color(0xFFEBC35E),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFE7A3),
      category: TetTemplateCategory.formal,
      isVip: true,
      imageAsset: 'assets/templates/ls_04.jpg',
      suggestedTitle: 'TẤN TÀI TẤN LỘC',
      suggestedWish: 'Kính Chúc Quý Đối Tác & Gia Đình\nNăm Mới Thành Công Rực Rỡ',
    ),
    TetTemplate(
      id: 'vip_ls_05',
      name: 'Lụa Kem Tối Giản',
      primaryColor: Color(0xFFF7F0E2),
      secondaryColor: Color(0xFFEDE2CC),
      accentColor: Color(0xFFC62828),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF7C161D),
      category: TetTemplateCategory.formal,
      isVip: true,
      imageAsset: 'assets/templates/ls_05.jpg',
      suggestedTitle: 'BÌNH AN HẠNH PHÚC',
      suggestedWish: 'Xuân Đinh Mùi 2027\nAn Yên Tự Tại — Vạn Điều Tốt Lành',
    ),
    TetTemplate(
      id: 'vip_ls_06',
      name: 'Gốm Sứ Thanh Hoa',
      primaryColor: Color(0xFF0C2356),
      secondaryColor: Color(0xFF143578),
      accentColor: Color(0xFFF2C96B),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFE7A8),
      category: TetTemplateCategory.formal,
      isVip: true,
      imageAsset: 'assets/templates/ls_06.jpg',
      suggestedTitle: 'PHÚC LỘC THỌ TOÀN',
      suggestedWish: 'Kính Chúc Năm Mới 2027\nGia Đạo Bình An — Phúc Đức Tràn Đầy',
    ),
    TetTemplate(
      id: 'vip_ls_07',
      name: 'Sơn Mài Đen Vàng',
      primaryColor: Color(0xFF141416),
      secondaryColor: Color(0xFF232220),
      accentColor: Color(0xFFE9C15A),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFF8D878),
      category: TetTemplateCategory.formal,
      isVip: true,
      imageAsset: 'assets/templates/ls_07.jpg',
      suggestedTitle: 'KHAI XUÂN ĐẠI CÁT',
      suggestedWish: 'Đinh Mùi 2027 Thịnh Vượng\nSự Nghiệp Thăng Hoa — Mã Đáo Thành Công',
    ),
    TetTemplate(
      id: 'vip_ls_08',
      name: 'Đêm Hội Phố Cổ',
      primaryColor: Color(0xFF4F1722),
      secondaryColor: Color(0xFF7D252C),
      accentColor: Color(0xFFFFCA68),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFE6AE),
      category: TetTemplateCategory.formal,
      isVip: true,
      imageAsset: 'assets/templates/ls_08.jpg',
      suggestedTitle: 'ĐOÀN VIÊN ẤM ÁP',
      suggestedWish: 'Chúc Mừng Năm Mới 2027\nĐêm Xuân Lung Linh — Hạnh Phúc Trọn Vẹn',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_ls_09',
      name: 'Thủy Mặc Đinh Mùi',
      primaryColor: Color(0xFFF5ECD7),
      secondaryColor: Color(0xFFE9DBC0),
      accentColor: Color(0xFFA82020),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF6E1A18),
      category: TetTemplateCategory.formal,
      isVip: true,
      imageAsset: 'assets/templates/ls_09.jpg',
      suggestedTitle: 'ĐINH MÙI CÁT TƯỜNG',
      suggestedWish: 'Xuân Về Sơn Thủy Hữu Tình\nAn Khang Phú Quý — Vạn Sự Thuận Lợi',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_ls_10',
      name: 'Song Hạc Nghênh Xuân',
      primaryColor: Color(0xFF8C2017),
      secondaryColor: Color(0xFF68140E),
      accentColor: Color(0xFFE9BF60),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFE6A3),
      category: TetTemplateCategory.formal,
      isVip: true,
      imageAsset: 'assets/templates/ls_10.jpg',
      suggestedTitle: 'TRƯỜNG THỌ AN KHANG',
      suggestedWish: 'Kính Chúc Ông Bà & Cha Mẹ\nSống Lâu Trăm Tuổi — Vui Khỏe Bên Con Cháu',
      hasBottomMascot: true,
    ),

    // =========================================================================
    // NHÓM 2 (VIP): HÓM HỈNH — DỄ THƯƠNG & DUYÊN DÁNG (10 MẪU)
    // =========================================================================
    TetTemplate(
      id: 'vip_hh_01',
      name: 'Cừu Bông Thỏi Vàng',
      primaryColor: Color(0xFFFFF4D9),
      secondaryColor: Color(0xFFFCE6B8),
      accentColor: Color(0xFFD98218),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF8D2218),
      category: TetTemplateCategory.witty,
      isVip: true,
      imageAsset: 'assets/templates/hh_01.jpg',
      suggestedTitle: 'TIỀN VỀ NHƯ NƯỚC',
      suggestedWish: 'Cừu Bông Đinh Mùi 2027 Mang Lộc Tới Nhà!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_hh_02',
      name: 'Cừu Hồng Cỏ 4 Lá',
      primaryColor: Color(0xFFFCDCE2),
      secondaryColor: Color(0xFFF7C3CE),
      accentColor: Color(0xFFD81B60),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF8E1B3E),
      category: TetTemplateCategory.witty,
      isVip: true,
      imageAsset: 'assets/templates/hh_02.jpg',
      suggestedTitle: 'SỨC KHỎE DỒI DÀO',
      suggestedWish: 'Cỏ 4 Lá May Mắn — Cả Năm Tươi Như Hoa!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_hh_03',
      name: 'Cừu Xanh Đào Tiên',
      primaryColor: Color(0xFFDCF0DE),
      secondaryColor: Color(0xFFC5E5C9),
      accentColor: Color(0xFF2E7D32),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF1F5D2B),
      category: TetTemplateCategory.witty,
      isVip: true,
      imageAsset: 'assets/templates/hh_03.jpg',
      suggestedTitle: 'HẠNH PHÚC ĐỦ ĐẦY',
      suggestedWish: 'Tết Đinh Mùi 2027 Ngọt Ngào & Bình An Nhé!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_hh_04',
      name: 'Cừu Biển Tắm Vàng',
      primaryColor: Color(0xFF9FD6FA),
      secondaryColor: Color(0xFF7EC5F5),
      accentColor: Color(0xFF1565C0),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF0E4184),
      category: TetTemplateCategory.witty,
      isVip: true,
      imageAsset: 'assets/templates/hh_04.jpg',
      suggestedTitle: 'CÀNG LỚN CÀNG GIÀU',
      suggestedWish: 'Vàng Đầy Túi — Niềm Vui Đầy Tim 2027!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_hh_05',
      name: 'Cừu Nhí Bánh Chưng',
      primaryColor: Color(0xFFDF5C45),
      secondaryColor: Color(0xFFC83E2B),
      accentColor: Color(0xFFFFD54F),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFF5D0),
      category: TetTemplateCategory.witty,
      isVip: true,
      imageAsset: 'assets/templates/hh_05.jpg',
      suggestedTitle: 'TẾT ẤM NO ĐỦ ĐẦY',
      suggestedWish: 'Bánh Chưng Xanh — Dưa Hấu Đỏ — Lì Xì To!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_hh_06',
      name: 'Chàng Trai Tết Ngầu',
      primaryColor: Color(0xFFC82420),
      secondaryColor: Color(0xFF9E1515),
      accentColor: Color(0xFFFFD54F),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFEE99),
      category: TetTemplateCategory.witty,
      isVip: true,
      imageAsset: 'assets/templates/hh_06.jpg',
      suggestedTitle: 'CHÚC MỪNG NĂM MỚI',
      suggestedWish: 'Quét Lì Xì Liền Tay — Năm Mới Đẹp Trai & May Mắn!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_hh_07',
      name: 'Cô Gái Áo Dài Xuân',
      primaryColor: Color(0xFFFAC8B8),
      secondaryColor: Color(0xFFF6B19D),
      accentColor: Color(0xFFC62828),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF8B1D24),
      category: TetTemplateCategory.witty,
      isVip: true,
      imageAsset: 'assets/templates/hh_07.jpg',
      suggestedTitle: 'MỌI ĐIỀU TỐT ĐẸP',
      suggestedWish: 'Chúc Em Xuân 2027 Xinh Tươi & Nhận Lì Xì Mỏi Tay!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_hh_08',
      name: 'Mèo Thần Tài Lộc',
      primaryColor: Color(0xFFF8BC8E),
      secondaryColor: Color(0xFFF5D4B2),
      accentColor: Color(0xFFC62828),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF8E1C16),
      category: TetTemplateCategory.witty,
      isVip: true,
      imageAsset: 'assets/templates/hh_08.jpg',
      suggestedTitle: 'ĐẾM TIỀN MỎI TAY',
      suggestedWish: 'Mèo Thần Tài Vẫy Gọi — Lộc Vào Không Ngớt 2027!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_hh_09',
      name: 'Thần Tài Chibi',
      primaryColor: Color(0xFFCB2B1E),
      secondaryColor: Color(0xFFA01712),
      accentColor: Color(0xFFFFD54F),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFF0A6),
      category: TetTemplateCategory.witty,
      isVip: true,
      imageAsset: 'assets/templates/hh_09.jpg',
      suggestedTitle: 'LỘC RƠI TRÚNG ĐẦU',
      suggestedWish: 'Ông Thần Tài Gõ Cửa — Phát Tài Phát Lộc 2027!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_hh_10',
      name: 'Đôi Dê Đón Xuân',
      primaryColor: Color(0xFFFBD580),
      secondaryColor: Color(0xFFF4AD62),
      accentColor: Color(0xFFB71C1C),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF851C14),
      category: TetTemplateCategory.witty,
      isVip: true,
      imageAsset: 'assets/templates/hh_10.jpg',
      suggestedTitle: 'NĂM MỚI RỘN RÀNG',
      suggestedWish: 'Đôi Dê Đinh Mùi Chúc Cả Nhà Vui Tết Tưng Bừng!',
      hasBottomMascot: true,
    ),

    // =========================================================================
    // NHÓM 3 (VIP): TREND GIỚI TRẺ — HOTTREND GEN Z 2027 (10 MẪU)
    // =========================================================================
    TetTemplate(
      id: 'vip_tr_01',
      name: 'Dê Chủ Tịch',
      primaryColor: Color(0xFFF56A14),
      secondaryColor: Color(0xFFD94A08),
      accentColor: Color(0xFFFFEB3B),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFFFFF),
      category: TetTemplateCategory.youthTrend,
      isVip: true,
      imageAsset: 'assets/templates/tr_01.jpg',
      suggestedTitle: 'TẤN TÀI TẤN LỘC',
      suggestedWish: 'Quét Nhanh Kẻo Hết Lộc — Đinh Mùi 2027 Đỉnh Nóc!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_tr_02',
      name: 'Dê Đại Gia',
      primaryColor: Color(0xFFD12420),
      secondaryColor: Color(0xFFA81414),
      accentColor: Color(0xFF69F0AE),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFFFFF),
      category: TetTemplateCategory.youthTrend,
      isVip: true,
      imageAsset: 'assets/templates/tr_02.jpg',
      suggestedTitle: 'TIỀN VÔ NHƯ NƯỚC',
      suggestedWish: 'Số Dư Tăng Vọt — Quét QR Nhận Vía Đại Gia 2027!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_tr_03',
      name: 'Dê Bốc Sít Rịt',
      primaryColor: Color(0xFFFFC800),
      secondaryColor: Color(0xFFF5A900),
      accentColor: Color(0xFFD50000),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF6B100E),
      category: TetTemplateCategory.youthTrend,
      isVip: true,
      imageAsset: 'assets/templates/tr_03.jpg',
      suggestedTitle: 'BỐC TRÚNG SÍT RỊT',
      suggestedWish: 'Nhân Phẩm Bùng Nổ — Mở Bao Lì Xì Trúng Độc Đắc!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_tr_04',
      name: 'Đôi Bạn Dê Quẩy',
      primaryColor: Color(0xFFDF7212),
      secondaryColor: Color(0xFFC2570B),
      accentColor: Color(0xFFFFE57F),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFFFFF),
      category: TetTemplateCategory.youthTrend,
      isVip: true,
      imageAsset: 'assets/templates/tr_04.jpg',
      suggestedTitle: 'ANH EM CỨ THẾ THÔI',
      suggestedWish: 'Hẹ Hẹ Hẹ • Quét Lì Xì Đi Chờ Chi!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_tr_05',
      name: 'Dê Gen Z Trà Sữa',
      primaryColor: Color(0xFF6CB516),
      secondaryColor: Color(0xFF4F8E0C),
      accentColor: Color(0xFFFFF176),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFFFFF),
      category: TetTemplateCategory.youthTrend,
      isVip: true,
      imageAsset: 'assets/templates/tr_05.jpg',
      suggestedTitle: 'NHÀ XE ĐỦ CẢ',
      suggestedWish: 'Full Topping Trà Sữa — Tay Cầm Chìa Khóa Nhà 2027!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_tr_06',
      name: 'Dê Lực Sĩ 6 Múi',
      primaryColor: Color(0xFFFFCE10),
      secondaryColor: Color(0xFFF3A700),
      accentColor: Color(0xFFC62828),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF6F140E),
      category: TetTemplateCategory.youthTrend,
      isVip: true,
      imageAsset: 'assets/templates/tr_06.jpg',
      suggestedTitle: 'SỨC KHỎE VÔ BIÊN',
      suggestedWish: 'Ăn Bánh Chưng Không Béo — Cả Năm 6 Múi Khỏe Re!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_tr_07',
      name: 'Cyber Tết Neon',
      primaryColor: Color(0xFF1A103D),
      secondaryColor: Color(0xFF2D1964),
      accentColor: Color(0xFF40F5FF),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF8BF7FF),
      category: TetTemplateCategory.youthTrend,
      isVip: true,
      imageAsset: 'assets/templates/tr_07.jpg',
      suggestedTitle: 'BẬT MODE GIÀU 2027',
      suggestedWish: 'Cyber Đinh Mùi • Slay Hết Nấc Cả Năm Mới!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_tr_08',
      name: 'Y2K Chrome',
      primaryColor: Color(0xFFF2E2F5),
      secondaryColor: Color(0xFFDDF3F2),
      accentColor: Color(0xFF7B1FA2),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF5A1C75),
      category: TetTemplateCategory.youthTrend,
      isVip: true,
      imageAsset: 'assets/templates/tr_08.jpg',
      suggestedTitle: 'SLAY CẢ NĂM 2027',
      suggestedWish: 'Tỏa Sáng Lấp Lánh — Vạn Sự Như Ý Nhé Bestie!',
    ),
    TetTemplate(
      id: 'vip_tr_09',
      name: 'Dê Trượt Ván',
      primaryColor: Color(0xFF0E63C4),
      secondaryColor: Color(0xFF0B4894),
      accentColor: Color(0xFFFFD54F),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFFFFFFFF),
      category: TetTemplateCategory.youthTrend,
      isVip: true,
      imageAsset: 'assets/templates/tr_09.jpg',
      suggestedTitle: 'CHÁY HẾT MÌNH 2027',
      suggestedWish: 'Lướt Nhanh Tới Thành Công — Lì Xì Ting Ting!',
      hasBottomMascot: true,
    ),
    TetTemplate(
      id: 'vip_tr_10',
      name: 'Cừu Kính Râm',
      primaryColor: Color(0xFFFFF6DB),
      secondaryColor: Color(0xFFFBE9BC),
      accentColor: Color(0xFFC62828),
      patternStyle: TetPatternStyle.artwork,
      textColor: Color(0xFF8B1D18),
      category: TetTemplateCategory.youthTrend,
      isVip: true,
      imageAsset: 'assets/templates/tr_10.jpg',
      suggestedTitle: 'LÀM ÍT GIÀU NHIỀU',
      suggestedWish: 'Chúc Bạn Năm Mới 2027 Thảnh Thơi Mà Ví Luôn Dày!',
      hasBottomMascot: true,
    ),
  ];

  static List<TetTemplate> byCategory(TetTemplateCategory category) {
    return builtIns.where((t) => t.category == category).toList(growable: false);
  }

  static List<TetTemplate> get freeTemplates =>
      builtIns.where((t) => !t.isVip).toList(growable: false);

  static List<TetTemplate> get vipTemplates =>
      builtIns.where((t) => t.isVip).toList(growable: false);

  static TetTemplate byId(String id) {
    return builtIns.firstWhere(
      (t) => t.id == id,
      orElse: () => builtIns.first,
    );
  }
}
