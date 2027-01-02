import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/core/services/vip_purchase_service.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/tet_template.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/template_background.dart';

/// Hiển thị hộp thoại nâng cấp Gói VIP 30 mẫu thiệp chuẩn In-App Purchase (App Store & Google Play).
Future<bool> showVipPaywallSheet(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: const Color(0xFFFFFBF3),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _VipPaywallSheet(),
  );
  return result ?? false;
}

class _VipPaywallSheet extends ConsumerWidget {
  const _VipPaywallSheet();

  static const _featuredIds = [
    'vip_ls_01',
    'vip_ls_07',
    'vip_hh_01',
    'vip_hh_06',
    'vip_tr_01',
    'vip_tr_07',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vipState = ref.watch(vipPurchaseProvider);
    final controller = ref.read(vipPurchaseProvider.notifier);
    final storeName = Platform.isIOS ? 'App Store' : 'Google Play';

    ref.listen<VipPurchaseState>(vipPurchaseProvider, (prev, next) {
      if (prev != null && !prev.isVipUnlocked && next.isVipUnlocked) {
        if (context.mounted) {
          Navigator.of(context).pop(true);
        }
      }
    });

    final featuredTemplates =
        _featuredIds.map(TetTemplate.byId).toList(growable: false);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header huy hiệu VIP
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7D0E16), Color(0xFFC62828)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFF8C846),
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8C846),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.workspace_premium,
                              size: 14,
                              color: Color(0xFF5D1014),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'GÓI VIP TẾT ĐINH MÙI 2027',
                              style: TextStyle(
                                color: Color(0xFF5D1014),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        vipState.displayPrice,
                        style: const TextStyle(
                          color: Color(0xFFFFE082),
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Mở khóa trọn bộ 30 mẫu thiệp VIP',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '10 Lịch sự • 10 Hóm hỉnh • 10 Trend giới trẻ — Mua 1 lần dùng vĩnh viễn.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Dải ảnh xem trước 6 mẫu VIP tiêu biểu
            SizedBox(
              height: 122,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: featuredTemplates.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final tpl = featuredTemplates[i];
                  return AspectRatio(
                    aspectRatio: 9 / 16,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFE5C170),
                          width: 1.2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: TemplateBackground(template: tpl),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            // Quyền lợi gói VIP
            const _BenefitRow(
              icon: Icons.auto_awesome,
              text: '30 mẫu thiệp thiết kế riêng cho Tết Đinh Mùi 2027 (3 phong cách).',
            ),
            const SizedBox(height: 8),
            const _BenefitRow(
              icon: Icons.hd_outlined,
              text: 'Xuất ảnh chất lượng cao không watermark, đặt hình nền & chia sẻ tự do.',
            ),
            const SizedBox(height: 8),
            const _BenefitRow(
              icon: Icons.verified_outlined,
              text: 'Thanh toán một lần duy nhất — không tự động gia hạn, khôi phục khi đổi máy.',
            ),

            if (vipState.errorMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  vipState.errorMessage!,
                  style: TextStyle(
                    color: Colors.red.shade900,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],

            if (vipState.statusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Text(
                  vipState.statusMessage!,
                  style: TextStyle(
                    color: Colors.brown.shade900,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Nút mua VIP chính thức qua App Store / Google Play
            FilledButton.icon(
              onPressed: vipState.isPurchasing
                  ? null
                  : () => controller.buyVipTemplates(),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB71C1C),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: vipState.isPurchasing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.workspace_premium, color: Color(0xFFFFE082)),
              label: Text(
                vipState.isPurchasing
                    ? 'Đang xử lý giao dịch...'
                    : 'Mở khóa VIP ngay — ${vipState.displayPrice}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Nút Khôi phục giao dịch (bắt buộc cho App Store Review)
            OutlinedButton.icon(
              onPressed: vipState.isPurchasing
                  ? null
                  : () => controller.restorePurchases(),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF7D0E16),
                side: const BorderSide(color: Color(0xFFD4B58D)),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.restore, size: 18),
              label: const Text(
                'Đã mua trước đó? Khôi phục giao dịch',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),

            // Nút kiểm thử chỉ hiển thị ở bản Debug (tự động bị loại bỏ hoàn toàn ở bản Release Store)
            if (kDebugMode) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => controller.debugToggleVipForTesting(),
                icon: const Icon(Icons.bug_report_outlined, size: 16),
                label: Text(
                  vipState.isVipUnlocked
                      ? '[Debug] Tắt VIP để test bản Free'
                      : '[Debug] Bật thử VIP (chỉ có ở bản Debug)',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],

            const SizedBox(height: 10),
            Text(
              'Giao dịch được xử lý trực tiếp và bảo mật qua tài khoản $storeName của bạn. Đây là gói mua một lần (Non-Consumable), không tự động gia hạn.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black54,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFFB71C1C)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF3E221D),
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
