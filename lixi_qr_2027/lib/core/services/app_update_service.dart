import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:path_provider/path_provider.dart';

enum InstallApkStatus {
  started,
  permissionRequired,
  failed,
}

class InstallApkResult {
  const InstallApkResult({
    required this.status,
    this.filePath,
    this.message,
  });

  final InstallApkStatus status;
  final String? filePath;
  final String? message;

  bool get isOk => status == InstallApkStatus.started;
}

class AppUpdateResult {
  const AppUpdateResult({
    required this.currentVersion,
    required this.latestVersion,
    required this.hasUpdate,
    required this.downloadUrl,
    this.assetName,
    this.releaseNotes = '',
    this.publishedAt = '',
    this.errorMessage,
  });

  final String currentVersion;
  final String latestVersion;
  final bool hasUpdate;
  final String downloadUrl;
  final String? assetName;
  final String releaseNotes;
  final String publishedAt;
  final String? errorMessage;

  bool get isError => errorMessage != null && errorMessage!.isNotEmpty;
  bool get isApkDirect => downloadUrl.toLowerCase().contains('.apk');
}

class AppUpdateService {
  AppUpdateService()
      : _dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 6),
            receiveTimeout: const Duration(seconds: 8),
            headers: const {
              'Accept': 'application/vnd.github+json',
            },
          ),
        );

  final Dio _dio;
  static const MethodChannel _channel =
      MethodChannel(AppConstants.wallpaperChannel);

  /// Chỉ hỗ trợ kiểm tra/tải cập nhật trực tiếp trên Android.
  bool get isSupported => Platform.isAndroid;

  static int compareVersions(String a, String b) {
    List<int> parse(String v) {
      final clean = v.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
      return clean
          .split('.')
          .map((part) => int.tryParse(part.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
          .toList();
    }

    final pa = parse(a);
    final pb = parse(b);
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  Future<AppUpdateResult> checkLatestRelease() async {
    if (!isSupported) {
      return const AppUpdateResult(
        currentVersion: AppConstants.appVersion,
        latestVersion: AppConstants.appVersion,
        hasUpdate: false,
        downloadUrl: AppConstants.githubReleasesUrl,
      );
    }

    try {
      final res = await _dio.get<Map<String, dynamic>>(
        AppConstants.githubLatestReleaseApi,
      );
      final data = res.data;
      if (data == null) {
        return const AppUpdateResult(
          currentVersion: AppConstants.appVersion,
          latestVersion: AppConstants.appVersion,
          hasUpdate: false,
          downloadUrl: AppConstants.githubReleasesUrl,
          errorMessage: 'Không đọc được thông tin phiên bản từ GitHub.',
        );
      }

      final tagName = (data['tag_name'] as String?) ?? AppConstants.appVersion;
      final latestVersion =
          tagName.trim().replaceFirst(RegExp(r'^[vV]'), '');
      final notes = (data['body'] as String?)?.trim() ?? '';
      final publishedAt = (data['published_at'] as String?) ?? '';
      final htmlUrl =
          (data['html_url'] as String?) ?? AppConstants.githubReleasesUrl;

      String downloadUrl = htmlUrl;
      String? apkName;
      final assets = (data['assets'] as List<dynamic>?) ?? const [];
      for (final rawAsset in assets) {
        if (rawAsset is Map<String, dynamic>) {
          final name = (rawAsset['name'] as String?) ?? '';
          if (name.toLowerCase().endsWith('.apk')) {
            apkName = name;
            downloadUrl = (rawAsset['browser_download_url'] as String?) ?? htmlUrl;
            break;
          }
        }
      }

      final hasUpdate =
          compareVersions(latestVersion, AppConstants.appVersion) > 0;

      return AppUpdateResult(
        currentVersion: AppConstants.appVersion,
        latestVersion: latestVersion,
        hasUpdate: hasUpdate,
        downloadUrl: downloadUrl,
        assetName: apkName,
        releaseNotes: notes,
        publishedAt: publishedAt,
      );
    } on DioException catch (e) {
      return AppUpdateResult(
        currentVersion: AppConstants.appVersion,
        latestVersion: AppConstants.appVersion,
        hasUpdate: false,
        downloadUrl: AppConstants.githubReleasesUrl,
        errorMessage: e.type == DioExceptionType.connectionTimeout ||
                e.type == DioExceptionType.receiveTimeout
            ? 'Kết nối mạng chậm hoặc hết thời gian chờ. Vui lòng thử lại.'
            : 'Không thể kết nối máy chủ kiểm tra cập nhật. Hãy kiểm tra Internet.',
      );
    } catch (_) {
      return const AppUpdateResult(
        currentVersion: AppConstants.appVersion,
        latestVersion: AppConstants.appVersion,
        hasUpdate: false,
        downloadUrl: AppConstants.githubReleasesUrl,
        errorMessage: 'Có lỗi xảy ra khi kiểm tra phiên bản mới.',
      );
    }
  }

  /// Tải APK trực tiếp về thư mục cache tạm và gọi trình cài đặt Android.
  Future<InstallApkResult> downloadAndInstallApk(
    String url, {
    String? assetName,
    void Function(double progress, int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    if (!isSupported) {
      return const InstallApkResult(
        status: InstallApkStatus.failed,
        message: 'Chỉ hỗ trợ tự cài đặt APK trên Android.',
      );
    }

    if (!url.toLowerCase().contains('.apk')) {
      return const InstallApkResult(
        status: InstallApkStatus.failed,
        message: 'Bản phát hành chưa có tệp .apk trực tiếp.',
      );
    }

    File? targetFile;
    try {
      final tempDir = await getTemporaryDirectory();
      final updatesDir = Directory('${tempDir.path}/updates');
      if (!await updatesDir.exists()) {
        await updatesDir.create(recursive: true);
      }

      final safeName = (assetName != null && assetName.trim().isNotEmpty
              ? assetName.trim()
              : 'lixi-qr-update.apk')
          .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      targetFile = File('${updatesDir.path}/$safeName');
      if (await targetFile.exists()) {
        await targetFile.delete();
      }

      final downloadDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(minutes: 5),
          followRedirects: true,
          maxRedirects: 10,
        ),
      );

      await downloadDio.download(
        url,
        targetFile.path,
        cancelToken: cancelToken,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          if (onProgress != null) {
            final progress = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
            onProgress(progress, received, total);
          }
        },
      );

      if (!await targetFile.exists() || await targetFile.length() == 0) {
        return const InstallApkResult(
          status: InstallApkStatus.failed,
          message: 'Tệp APK tải về bị trống hoặc lỗi. Vui lòng thử lại.',
        );
      }

      return installDownloadedApk(targetFile.path);
    } on DioException catch (e) {
      if (targetFile != null && await targetFile.exists()) {
        try {
          await targetFile.delete();
        } catch (_) {}
      }
      if (CancelToken.isCancel(e)) {
        return const InstallApkResult(
          status: InstallApkStatus.failed,
          message: 'Đã hủy tải bản cập nhật.',
        );
      }
      return InstallApkResult(
        status: InstallApkStatus.failed,
        message: e.type == DioExceptionType.connectionTimeout ||
                e.type == DioExceptionType.receiveTimeout
            ? 'Tải APK quá thời gian chờ. Vui lòng kiểm tra mạng và thử lại.'
            : 'Không tải được tệp APK (${e.response?.statusCode ?? 'lỗi mạng'}).',
      );
    } catch (e) {
      if (targetFile != null && await targetFile.exists()) {
        try {
          await targetFile.delete();
        } catch (_) {}
      }
      return InstallApkResult(
        status: InstallApkStatus.failed,
        message: 'Lỗi khi tải bản cập nhật: $e',
      );
    }
  }

  /// Mở trình cài đặt hệ thống cho tệp APK đã tải sẵn.
  Future<InstallApkResult> installDownloadedApk(String filePath) async {
    if (!isSupported) {
      return const InstallApkResult(
        status: InstallApkStatus.failed,
        message: 'Chỉ hỗ trợ cài APK trên Android.',
      );
    }
    try {
      final res = await _channel.invokeMethod<String>(
        'installApk',
        {'filePath': filePath},
      );
      if (res == 'PERMISSION_REQUIRED') {
        return InstallApkResult(
          status: InstallApkStatus.permissionRequired,
          filePath: filePath,
          message:
              'Vui lòng bật quyền "Cho phép từ nguồn này" cho Lì Xì QR 2027, rồi quay lại bấm "Cài đặt lại".',
        );
      }
      if (res == 'OK') {
        return InstallApkResult(
          status: InstallApkStatus.started,
          filePath: filePath,
        );
      }
      return InstallApkResult(
        status: InstallApkStatus.failed,
        filePath: filePath,
        message: 'Không thể khởi chạy trình cài đặt APK.',
      );
    } on MissingPluginException {
      return InstallApkResult(
        status: InstallApkStatus.failed,
        filePath: filePath,
        message:
            'Bản app hiện tại chưa hỗ trợ cài APK trực tiếp. Hãy cập nhật bản này qua trình duyệt 1 lần, các bản sau sẽ tự cài trong app.',
      );
    } on PlatformException catch (e) {
      return InstallApkResult(
        status: InstallApkStatus.failed,
        filePath: filePath,
        message: e.message ?? 'Không mở được trình cài đặt APK.',
      );
    } catch (e) {
      return InstallApkResult(
        status: InstallApkStatus.failed,
        filePath: filePath,
        message: 'Lỗi mở trình cài đặt APK: $e',
      );
    }
  }

  Future<bool> openDownloadUrl(String url) async {
    return (await openDownloadUrlWithError(url)) == null;
  }

  /// Mở trình duyệt ngoài; trả về null nếu thành công, hoặc thông báo lỗi.
  Future<String?> openDownloadUrlWithError(String url) async {
    if (!isSupported) return 'Chỉ hỗ trợ trên Android.';
    try {
      final ok = await _channel.invokeMethod<bool>(
        'openUrl',
        {'url': url},
      );
      return (ok ?? false) ? null : 'Không mở được trình duyệt.';
    } on MissingPluginException {
      return 'Bản app hiện tại chưa có hàm mở trình duyệt (MissingPluginException).';
    } on PlatformException catch (e) {
      return e.message ?? 'Không mở được trình duyệt.';
    } catch (e) {
      return 'Không mở được trình duyệt: $e';
    }
  }
}

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  return AppUpdateService();
});
