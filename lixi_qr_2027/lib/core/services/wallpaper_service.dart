import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:path_provider/path_provider.dart';

enum WallpaperTarget { lock, home, both }

class WallpaperService {
  static const MethodChannel _channel =
      MethodChannel(AppConstants.wallpaperChannel);

  Future<File> saveBytesToTempPng(Uint8List pngBytes, {String name = 'lixi_2027'}) async {
    final dir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/${name}_$ts.png');
    await file.writeAsBytes(pngBytes, flush: true);
    return file;
  }

  /// Lưu ảnh vào thư viện ảnh (dùng cho iOS & Android).
  Future<void> saveToGallery(Uint8List pngBytes) async {
    final hasAccess = await Gal.hasAccess(toAlbum: false);
    if (!hasAccess) {
      final granted = await Gal.requestAccess(toAlbum: false);
      if (!granted) {
        throw Exception('Chưa được cấp quyền lưu ảnh vào Thư viện.');
      }
    }
    await Gal.putImageBytes(
      pngBytes,
      name: 'LiXiQR2027_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  /// Đặt trực tiếp hình nền trên Android qua `WallpaperManager`.
  Future<void> setAndroidWallpaper(
    Uint8List pngBytes, {
    required WallpaperTarget target,
  }) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Tính năng tự đặt hình nền chỉ hỗ trợ Android.');
    }
    final file = await saveBytesToTempPng(pngBytes, name: 'wallpaper_2027');
    await _channel.invokeMethod<bool>('setWallpaper', {
      'filePath': file.path,
      'target': target.name,
    });
  }
}
