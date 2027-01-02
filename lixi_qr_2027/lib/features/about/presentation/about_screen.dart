import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/core/services/app_update_service.dart';
import 'package:lixi_qr_2027/core/services/connectivity_service.dart';
import 'package:lixi_qr_2027/core/services/vip_purchase_service.dart';
import 'package:lixi_qr_2027/features/vip/presentation/vip_paywall_sheet.dart';

class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key});

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  bool _checking = false;
  bool _downloading = false;
  double _downloadProgress = 0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedApkPath;
  String? _installNotice;
  bool _installNoticeIsError = false;
  AppUpdateResult? _lastResult;
  String? _lastCheckedLabel;

  String _formatMb(int bytes) =>
      (bytes / (1024 * 1024)).toStringAsFixed(1);

  Future<void> _checkUpdate() async {
    if (!Platform.isAndroid || _checking || _downloading) return;
    HapticFeedback.selectionClick();
    setState(() {
      _checking = true;
      _installNotice = null;
      _installNoticeIsError = false;
    });

    final result = await ref.read(appUpdateServiceProvider).checkLatestRelease();
    if (!mounted) return;

    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    setState(() {
      _checking = false;
      _lastResult = result;
      _lastCheckedLabel = '$hh:$mm hôm nay';
    });
  }

  Future<void> _downloadAndInstall(AppUpdateResult update) async {
    if (!Platform.isAndroid || _downloading) return;
    HapticFeedback.selectionClick();
    final service = ref.read(appUpdateServiceProvider);

    setState(() {
      _downloading = true;
      _downloadProgress = 0;
      _receivedBytes = 0;
      _totalBytes = 0;
      _installNotice = null;
      _installNoticeIsError = false;
    });

    final res = await service.downloadAndInstallApk(
      update.downloadUrl,
      assetName: update.assetName,
      onProgress: (progress, received, total) {
        if (!mounted) return;
        setState(() {
          _downloadProgress = progress;
          _receivedBytes = received;
          _totalBytes = total;
        });
      },
    );

    if (!mounted) return;
    setState(() {
      _downloading = false;
      _downloadedApkPath = res.filePath ?? _downloadedApkPath;
      if (res.status == InstallApkStatus.started) {
        _installNotice =
            'Đã tải xong APK và mở trình cài đặt hệ thống. Hãy bấm "Cập nhật" để hoàn tất.';
        _installNoticeIsError = false;
      } else if (res.status == InstallApkStatus.permissionRequired) {
        _installNotice = res.message;
        _installNoticeIsError = false;
      } else {
        _installNotice = res.message ?? 'Không thể tải hoặc cài đặt APK.';
        _installNoticeIsError = true;
      }
    });
  }

  Future<void> _retryInstallDownloaded() async {
    final path = _downloadedApkPath;
    if (path == null || !Platform.isAndroid || _downloading) return;
    final res =
        await ref.read(appUpdateServiceProvider).installDownloadedApk(path);
    if (!mounted) return;
    setState(() {
      if (res.status == InstallApkStatus.started) {
        _installNotice =
            'Đã mở trình cài đặt hệ thống. Hãy bấm "Cập nhật" để hoàn tất.';
        _installNoticeIsError = false;
      } else {
        _installNotice = res.message ?? 'Không mở được trình cài đặt APK.';
        _installNoticeIsError = res.status == InstallApkStatus.failed;
      }
    });
  }

  Future<void> _openInBrowser(String url) async {
    final err =
        await ref.read(appUpdateServiceProvider).openDownloadUrlWithError(url);
    if (!mounted) return;
    if (err != null) {
      await Clipboard.setData(ClipboardData(text: url));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$err — đã sao chép link tải APK!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAndroid = Platform.isAndroid;
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? false;
    final vipState = ref.watch(vipPurchaseProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tác giả & Phiên bản'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          // Thẻ Quyền tác giả (đồng bộ phong cách vKara)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8E0E17), Color(0xFFC62828)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFF8C846),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '©',
                      style: TextStyle(
                        color: Color(0xFFFFE082),
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'QUYỀN TÁC GIẢ',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: Color(0xFFB71C1C),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          AppConstants.authorName,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tạo vào ${AppConstants.createdDateLabel} • Phiên bản ứng dụng v${AppConstants.appVersion} (Build ${AppConstants.appBuildNumber})',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.black54,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Ứng dụng Lì Xì QR 2027 được xây dựng để tạo thiệp chúc Tết Đinh Mùi tích hợp mã VietQR chuẩn EMVCo / NAPAS 247, vòng quay lì xì gieo quẻ, chế độ Trạm Lì Xì bàn trà và sổ mừng tuổi offline.',
                          style: TextStyle(fontSize: 13.5, height: 1.45),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _InfoPill(label: 'v${AppConstants.appVersion}'),
                            const _InfoPill(label: 'Tết Đinh Mùi 2027'),
                            _InfoPill(
                              label: isAndroid ? 'Android' : 'iOS',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Thẻ Gói VIP 30 Mẫu Thiệp (App Store / Google Play IAP + Khôi phục giao dịch)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium,
                        color: Color(0xFFC78612),
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Gói VIP 30 Mẫu Thiệp Tết 2027',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: vipState.isVipUnlocked
                              ? Colors.green.shade50
                              : Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          vipState.isVipUnlocked ? 'Đã mở khóa' : 'Chưa mở',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: vipState.isVipUnlocked
                                ? Colors.green.shade800
                                : Colors.brown.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    vipState.isVipUnlocked
                        ? 'Bạn đã sở hữu vĩnh viễn toàn bộ 30 mẫu thiệp VIP (Lịch sự, Hóm hỉnh, Trend giới trẻ) cùng 8 mẫu cơ bản miễn phí.'
                        : '8 mẫu cơ bản luôn miễn phí. Nâng cấp VIP 1 lần (${vipState.displayPrice}) qua ${isAndroid ? 'Google Play' : 'App Store'} để mở khóa trọn bộ 30 mẫu thiết kế riêng cho Tết Đinh Mùi 2027.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black87,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (!vipState.isVipUnlocked)
                        FilledButton.icon(
                          onPressed: () => showVipPaywallSheet(context),
                          icon: const Icon(
                            Icons.workspace_premium,
                            size: 18,
                            color: Color(0xFFFFE082),
                          ),
                          label: Text('Mở khóa VIP (${vipState.displayPrice})'),
                        ),
                      OutlinedButton.icon(
                        onPressed: vipState.isPurchasing
                            ? null
                            : () async {
                                await ref
                                    .read(vipPurchaseProvider.notifier)
                                    .restorePurchases();
                                if (!context.mounted) return;
                                final latest = ref.read(vipPurchaseProvider);
                                final msg = latest.errorMessage ??
                                    latest.statusMessage;
                                if (msg != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(msg)),
                                  );
                                }
                              },
                        icon: const Icon(Icons.restore, size: 18),
                        label: const Text('Khôi phục giao dịch'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Thẻ Cập nhật phiên bản mới — CHỈ hiển thị trên Android
          if (isAndroid) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ĐỒNG BỘ TRỰC TIẾP TRÊN ỨNG DỤNG',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: Color(0xFFB71C1C),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Kiểm tra & tải phiên bản mới',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isOnline
                                ? Colors.green.shade50
                                : Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isOnline ? 'Có mạng' : 'Offline',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isOnline
                                  ? Colors.green.shade800
                                  : Colors.orange.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Ứng dụng sẽ kết nối ngầm tới GitHub Releases để kiểm tra bản APK mới nhất. Yêu cầu thiết bị có kết nối Internet.',
                      style: TextStyle(fontSize: 13, color: Colors.black87, height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: (_checking || _downloading) ? null : _checkUpdate,
                          icon: _checking
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.system_update_outlined),
                          label: Text(
                            _checking ? 'Đang kiểm tra...' : 'Cập nhật phiên bản mới',
                          ),
                        ),
                        if (_lastResult != null &&
                            _lastResult!.hasUpdate &&
                            _downloadedApkPath != null &&
                            !_downloading)
                          FilledButton.tonalIcon(
                            onPressed: _retryInstallDownloaded,
                            icon: const Icon(Icons.install_mobile_outlined),
                            label: const Text('Cài đặt lại'),
                          ),
                        if (_lastResult != null && _lastResult!.hasUpdate)
                          OutlinedButton.icon(
                            onPressed: _downloading
                                ? null
                                : () => _downloadAndInstall(_lastResult!),
                            icon: _downloading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.download_outlined),
                            label: Text(
                              _downloading
                                  ? 'Đang tải...'
                                  : 'Tải & cài v${_lastResult!.latestVersion}',
                            ),
                          ),
                        if (_lastResult != null && _lastResult!.hasUpdate)
                          TextButton.icon(
                            onPressed: _downloading
                                ? null
                                : () => _openInBrowser(_lastResult!.downloadUrl),
                            icon: const Icon(Icons.open_in_browser, size: 18),
                            label: const Text('Mở trình duyệt'),
                          ),
                      ],
                    ),
                    if (_downloading) ...[
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: _totalBytes > 0 ? _downloadProgress : null,
                        borderRadius: BorderRadius.circular(8),
                        minHeight: 7,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _totalBytes > 0
                            ? 'Đang tải APK: ${(_downloadProgress * 100).round()}% (${_formatMb(_receivedBytes)} / ${_formatMb(_totalBytes)} MB)'
                            : 'Đang tải APK: ${_formatMb(_receivedBytes)} MB...',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                    if (_installNotice != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _installNoticeIsError
                              ? Colors.red.shade50
                              : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _installNoticeIsError
                                ? Colors.red.shade200
                                : Colors.blue.shade200,
                          ),
                        ),
                        child: Text(
                          _installNotice!,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: _installNoticeIsError
                                ? Colors.red.shade900
                                : Colors.blue.shade900,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _lastResult == null
                            ? const Color(0xFFFFF8EE)
                            : _lastResult!.isError
                                ? Colors.red.shade50
                                : _lastResult!.hasUpdate
                                    ? const Color(0xFFFFF3E0)
                                    : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _lastResult == null
                              ? const Color(0xFFE5D2B8)
                              : _lastResult!.isError
                                  ? Colors.red.shade200
                                  : _lastResult!.hasUpdate
                                      ? const Color(0xFFF8C846)
                                      : Colors.green.shade200,
                        ),
                      ),
                      child: Text(
                        _statusMessage(),
                        style: const TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                    if (_lastResult != null &&
                        _lastResult!.releaseNotes.isNotEmpty &&
                        _lastResult!.hasUpdate) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Có gì mới:',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _lastResult!.releaseNotes,
                        style: const TextStyle(fontSize: 12, color: Colors.black54, height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Lưu ý bản quyền & riêng tư (đồng bộ phong cách vKara)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5D2B8)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lưu ý bản quyền & quyền riêng tư',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: Color(0xFF7B4A00),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '• Toàn bộ số tài khoản ngân hàng, ảnh gia đình và sổ lì xì chỉ lưu cục bộ trên thiết bị của bạn (không gửi lên máy chủ).\n'
                  '• Mã nguồn & bản phát hành thuộc quyền tác giả Huy Nguyễn — nghiêm cấm sao chép thương mại khi chưa được phép.',
                  style: TextStyle(fontSize: 12, height: 1.45, color: Colors.black87),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _statusMessage() {
    final res = _lastResult;
    if (res == null) {
      return 'Chưa kiểm tra cập nhật trong phiên này. Bấm nút "Cập nhật phiên bản mới" để kiểm tra phiên bản mới nhất trên GitHub.';
    }
    if (res.isError) return res.errorMessage!;
    if (res.hasUpdate) {
      final apk = res.assetName != null ? ' (${res.assetName})' : '';
      return 'Đã có phiên bản mới v${res.latestVersion}$apk. Bấm nút "Tải v${res.latestVersion}" ở trên để tải APK mới.';
    }
    return 'Bạn đang dùng phiên bản mới nhất (v${res.currentVersion}).'
        '${_lastCheckedLabel != null ? ' Kiểm tra lúc $_lastCheckedLabel.' : ''}';
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0D4),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF8E0E17),
        ),
      ),
    );
  }
}
