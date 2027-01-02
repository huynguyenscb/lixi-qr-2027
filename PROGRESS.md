# Trạng thái Lì Xì QR 2027 — Lưu tiến độ

- **Cập nhật lần cuối:** 2027-01-02 (14:47 +07:00)
- **Thư mục local duy nhất:** `C:\Users\HUYNGUYEN\Desktop\lixi-qr-2027` (đã gộp `Lì xì QR 2027` vào đây và giữ lại `TODO_NEXT.md`)
- **Repo GitHub:** `huynguyenscb/lixi-qr-2027` (nhánh `main`)
- **Commit code mới nhất trên `main`:** `14153af8c6e1868475445667e8421a0c9f1a1642` (`v1.2.5+9`)

## Trạng thái bản phát hành `v1.2.5+9`
- **Release mới nhất:** https://github.com/huynguyenscb/lixi-qr-2027/releases/tag/v1.2.5 (đã phát hành `2027-01-02T07:09:00Z`)
- **Build Android APK:** **SUCCESS** — https://github.com/huynguyenscb/lixi-qr-2027/actions/runs/53263703102
- **Build iOS IPA (Unsigned):** **SUCCESS** — https://github.com/huynguyenscb/lixi-qr-2027/actions/runs/53263703115

## Nội dung đã hoàn tất trong `v1.2.5+9`
- Giữ nguyên toàn bộ tính năng `v1.2.4+8` trên `main` (30 mẫu thiệp VIP 3 nhóm + Store In-App Purchase).
- Thêm **tự tải & cài đặt APK trực tiếp trong app Android** (không còn phải copy link ra ngoài):
  - `AndroidManifest.xml`: thêm `REQUEST_INSTALL_PACKAGES`, query `http`, và `androidx.core.content.FileProvider`.
  - `android/app/src/main/res/xml/file_paths.xml`: cấu hình cache cho `FileProvider` (đã thêm backup/restore trong `.github/workflows/build-android-apk.yml` & `codemagic.yaml`).
  - `MainActivity.kt`: thêm method `installApk` (tự xin quyền `canRequestPackageInstalls()` trên Android 8+ và mở trình cài đặt hệ thống).
  - `app_update_service.dart`, `about_screen.dart`, `home_screen.dart`: tải APK qua Dio có thanh tiến trình `%` + MB, nút **Cài đặt lại**, nút dự phòng **Mở trình duyệt / Mở web**, và hiện rõ lỗi gốc nếu có.

## Việc tiếp theo khi quay lại
1. Cài bản **`v1.2.5`** lên điện thoại Android qua trình duyệt **1 lần cuối** (bản cũ chưa có `installApk`); từ **`v1.2.6+`** trở đi app sẽ tự tải & cài trực tiếp trong app.
2. Lưu ý đồng bộ thư mục local (không có `.git`, đang lệch so với `main` ở các file `v1.2.4` VIP/Store & bản sửa `loto_game_screen.dart` cũ). Khi làm tiếp nên clone/pull bản mới nhất từ `main` để tránh ghi đè.
3. Kiểm tra lại Lô Tô / Bầu Cua 3D và xem có cần bật phòng chơi Online 6 ký tự / AI lời chúc online (`cloudflare_worker/` + `AI_PROXY_URL`) hay thêm keystore Android cố định hay không.
