import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/app/constants.dart';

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

  Future<bool> openDownloadUrl(String url) async {
    if (!isSupported) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'openUrl',
        {'url': url},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  return AppUpdateService();
});
