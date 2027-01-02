import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/core/services/app_update_service.dart';
import 'package:lixi_qr_2027/core/services/storage_service.dart';
import 'package:lixi_qr_2027/features/canvas_editor/application/canvas_controller.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/tet_template.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/widgets/template_background.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _checkingUpdate = false;

  Future<void> _checkAndroidUpdate() async {
    if (!Platform.isAndroid || _checkingUpdate) return;
    HapticFeedback.selectionClick();
    setState(() => _checkingUpdate = true);

    final service = ref.read(appUpdateServiceProvider);
    final result = await service.checkLatestRelease();
    if (!mounted) return;
    setState(() => _checkingUpdate = false);

    if (result.isError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage!)),
      );
      return;
    }

    if (!result.hasUpdate) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bạn đang dùng phiên bản mới nhất (v${result.currentVersion}).',
          ),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        var downloading = false;
        var progress = 0.0;
        var received = 0;
        var total = 0;
        String? statusText;
        String? downloadedPath;

        String formatMb(int bytes) =>
            (bytes / (1024 * 1024)).toStringAsFixed(1);

        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: Text('Có phiên bản mới v${result.latestVersion}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Phiên bản hiện tại: v${result.currentVersion}\n'
                    'Bản mới nhất: v${result.latestVersion}'
                    '${result.assetName != null ? '\nTệp: ${result.assetName}' : ''}',
                    style: const TextStyle(fontSize: 13.5, height: 1.45),
                  ),
                  if (result.releaseNotes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Nội dung cập nhật:',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.releaseNotes,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.black54,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (downloading) ...[
                    const SizedBox(height: 14),
                    LinearProgressIndicator(
                      value: total > 0 ? progress : null,
                      borderRadius: BorderRadius.circular(8),
                      minHeight: 7,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      total > 0
                          ? 'Đang tải: ${(progress * 100).round()}% (${formatMb(received)} / ${formatMb(total)} MB)'
                          : 'Đang tải: ${formatMb(received)} MB...',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                  if (statusText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      statusText!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: Color(0xFF8E0E17),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: downloading ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Để sau'),
              ),
              TextButton(
                onPressed: downloading
                    ? null
                    : () async {
                        final err = await service
                            .openDownloadUrlWithError(result.downloadUrl);
                        if (!mounted) return;
                        if (err != null) {
                          await Clipboard.setData(
                            ClipboardData(text: result.downloadUrl),
                          );
                          if (!ctx.mounted) return;
                          setDialogState(() {
                            statusText =
                                '$err — đã sao chép link tải APK!';
                          });
                        }
                      },
                child: const Text('Mở web'),
              ),
              if (downloadedPath != null && !downloading)
                FilledButton.icon(
                  onPressed: () async {
                    final installRes =
                        await service.installDownloadedApk(downloadedPath!);
                    if (!ctx.mounted) return;
                    if (installRes.isOk) {
                      Navigator.of(ctx).pop();
                    } else {
                      setDialogState(() {
                        statusText = installRes.message ??
                            'Không mở được trình cài đặt APK.';
                      });
                    }
                  },
                  icon: const Icon(Icons.install_mobile_outlined, size: 18),
                  label: const Text('Cài đặt lại'),
                )
              else
                FilledButton.icon(
                  onPressed: downloading
                      ? null
                      : () async {
                          setDialogState(() {
                            downloading = true;
                            progress = 0;
                            received = 0;
                            total = 0;
                            statusText = null;
                          });
                          final installRes =
                              await service.downloadAndInstallApk(
                            result.downloadUrl,
                            assetName: result.assetName,
                            onProgress: (p, r, t) {
                              if (!ctx.mounted) return;
                              setDialogState(() {
                                progress = p;
                                received = r;
                                total = t;
                              });
                            },
                          );
                          if (!ctx.mounted) return;
                          setDialogState(() {
                            downloading = false;
                            downloadedPath = installRes.filePath;
                            if (installRes.isOk) {
                              statusText =
                                  'Đã mở trình cài đặt hệ thống. Hãy bấm "Cập nhật" để hoàn tất.';
                            } else {
                              statusText = installRes.message ??
                                  'Không thể tải hoặc cài đặt APK.';
                            }
                          });
                        },
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: Text(
                    downloading
                        ? 'Đang tải...'
                        : 'Tải & cài v${result.latestVersion}',
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(savedProjectsProvider);
    final region = ref.watch(tetRegionProvider).valueOrNull ?? 'south';
    final isNorth = region == 'north';
    final daysLeft = AppConstants.tet2027Date.difference(DateTime.now()).inDays;
    final isAndroid = Platform.isAndroid;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
                    subtitle: '8 nền Free • 30 mẫu VIP',
                    onTap: () => context.push('/editor'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  radius: 20,
                  backgroundColor: Color(0xFFFFF0D4),
                  child: Icon(
                    Icons.sports_esports_outlined,
                    color: Color(0xFFB71C1C),
                  ),
                ),
                title: const Text(
                  'Trò chơi Tết 2027 (Vui tính điểm)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                subtitle: const Text(
                  'Lô Tô 1–90 & Bầu Cua • Chơi 1 máy hoặc phòng Online 6 ký tự',
                  style: TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/games'),
              ),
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
      // Thanh chân trang cố định góc dưới cùng: Tác giả & Cập nhật (chỉ Android)
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: const BoxDecoration(
            color: Color(0xFFFFF8EE),
            border: Border(top: BorderSide(color: Color(0xFFEBD9C3))),
          ),
          child: Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => context.push('/about'),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.copyright_outlined,
                        size: 16,
                        color: Color(0xFF8E0E17),
                      ),
                      SizedBox(width: 5),
                      Text(
                        '${AppConstants.authorName} • v${AppConstants.appVersion}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF5D261F),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              if (isAndroid)
                TextButton.icon(
                  onPressed: _checkingUpdate ? null : _checkAndroidUpdate,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFB71C1C),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: _checkingUpdate
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.system_update_outlined, size: 17),
                  label: Text(
                    _checkingUpdate ? 'Đang kiểm tra...' : 'Cập nhật mới',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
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
