import 'package:flutter/material.dart';

/// Lớp phủ mô phỏng vị trí đồng hồ màn hình khóa (iOS/Android) để người dùng tránh đặt QR/ảnh bị che khuất.
class LockScreenSafeZoneOverlay extends StatelessWidget {
  const LockScreenSafeZoneOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: 42,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.65),
                  width: 1.2,
                ),
              ),
              child: const Column(
                children: [
                  Text(
                    'Thứ Bảy, 6 tháng 2 (Mùng 1 Tết)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '09:00',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 48,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Vùng đồng hồ màn hình khóa — nên để thoáng',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 18,
            left: 34,
            right: 34,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _LockIcon(),
                Container(
                  width: 110,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white54,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                _LockIcon(isCamera: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LockIcon extends StatelessWidget {
  const _LockIcon({this.isCamera = false});
  final bool isCamera;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white38),
      ),
      child: Icon(
        isCamera ? Icons.camera_alt_outlined : Icons.flashlight_on_outlined,
        color: Colors.white70,
        size: 16,
      ),
    );
  }
}
