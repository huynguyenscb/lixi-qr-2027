import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/core/services/storage_service.dart';
import 'package:lixi_qr_2027/features/canvas_editor/application/canvas_controller.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/tet_template.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/template_background.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(savedProjectsProvider);
    final region = ref.watch(tetRegionProvider).valueOrNull ?? 'south';
    final isNorth = region == 'north';
    final daysLeft = AppConstants.tet2027Date.difference(DateTime.now()).inDays;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            // Hero Banner Tết Đinh Mùi 2027
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isNorth
                      ? const [Color(0xFF880E4F), Color(0xFFD81B60)]
                      : const [Color(0xFF8E0E17), Color(0xFFC62828)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: (isNorth
                            ? const Color(0xFF880E4F)
                            : const Color(0xFF8E0E17))
                        .withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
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
                          color: const Color(0xFFF8C846).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFFF8C846),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          daysLeft > 0
                              ? 'CÒN $daysLeft NGÀY TỚI TẾT 2027'
                              : 'XUÂN ĐINH MÙI 2027',
                          style: const TextStyle(
                            color: Color(0xFFFFE082),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          final next = isNorth ? 'south' : 'north';
                          await ref.read(storageServiceProvider).saveRegion(next);
                          ref.invalidate(tetRegionProvider);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isNorth ? 'Hoa Đào' : 'Hoa Mai',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    AppConstants.appName,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tạo mã VietQR kèm lời chúc Tết, quay lì xì gieo quẻ Đinh Mùi, trưng Trạm Lì Xì bàn trà và lưu sổ mừng tuổi offline.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => context.push('/qr-setup'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFF8C846),
                          foregroundColor: const Color(0xFF6B0E14),
                        ),
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('Tạo thiệp lì xì QR'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/kiosk'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        icon: const Icon(Icons.qr_code_2),
                        label: const Text('Trạm Lì Xì'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Lối tắt nhanh
            Row(
              children: [
                Expanded(
                  child: _QuickCard(
                    icon: Icons.casino_outlined,
                    title: 'Quay Lì Xì',
                    subtitle: 'Gieo quẻ + QR động',
                    onTap: () => context.push('/lucky-draw'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickCard(
                    icon: Icons.menu_book_outlined,
                    title: 'Sổ Lì Xì mini',
                    subtitle: 'Ghi nhận offline',
                    onTap: () => context.push('/ledger'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _QuickCard(
                    icon: Icons.auto_awesome,
                    title: 'Lời chúc & Cảm ơn',
                    subtitle: 'Offline + AI Online',
                    onTap: () => context.push('/wishes'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickCard(
                    icon: Icons.palette_outlined,
                    title: 'Mở Studio nhanh',
                    subtitle: '12 sticker • 8 nền',
                    onTap: () => context.push('/editor'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            const Text(
              'Thiệp bạn đã thiết kế',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            projectsAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (e, _) => Text('Không tải được danh sách: $e'),
              data: (projects) {
                if (projects.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.card_giftcard_outlined,
                            size: 42,
                            color: Colors.red.shade300,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Chưa có thiệp nào được lưu',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Bấm "Tạo thiệp lì xì QR" hoặc "Mở Studio nhanh" để thử ngay tấm thiệp đầu tiên cho Tết 2027!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12.5, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  children: projects.map((p) {
                    final tpl = TetTemplate.byId(p.templateId);
                    final updated = DateTime.tryParse(p.updatedAtIso);
                    final dateLabel = updated != null
                        ? DateFormat('dd/MM/yyyy HH:mm').format(updated)
                        : '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 40,
                              height: 60,
                              child: TemplateBackground(template: tpl),
                            ),
                          ),
                          title: Text(
                            p.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${p.qrConfig.bankShortName} • ${p.qrConfig.accountNumber}\n$dateLabel',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            tooltip: 'Xóa thiệp',
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.black45,
                            ),
                            onPressed: () async {
                              await ref
                                  .read(storageServiceProvider)
                                  .deleteProject(p.id);
                              ref.invalidate(savedProjectsProvider);
                            },
                          ),
                          onTap: () {
                            ref
                                .read(canvasEditorProvider.notifier)
                                .loadProject(p);
                            context.push('/editor');
                          },
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFFFFF0D4),
                child: Icon(icon, color: const Color(0xFFB71C1C), size: 20),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11.5, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
