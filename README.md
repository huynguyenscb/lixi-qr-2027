# Lì Xì QR 2027 — Thiệp Chúc Tết Đinh Mùi (VietQR)

Ứng dụng Flutter tạo thiệp chúc Tết Đinh Mùi 2027 (Mùng 1: **06/02/2027**), tích hợp:
- **Mã VietQR chuẩn EMVCo / NAPAS 247 (100% offline)**: điền ngân hàng (28 ngân hàng VN chuẩn BIN), số tài khoản, số tiền may mắn (`68k`, `88k`, `168k`, tự nhập hoặc để trống), và **lời chúc Tết 2027 hiển thị sẵn trong nội dung chuyển khoản trên app ngân hàng**.
- **Studio Canvas kiểu Canva mini**: 8 mẫu nền Tết vector sắc nét, ghép ảnh gia đình/người thân (4 kiểu khung), 8 sticker SVG Tết Đinh Mùi 2027, thêm chữ (font cổ điển / viết tay / hiện đại), kéo–xoay–zoom mượt, undo/redo, căn giữa tự động, cảnh báo khi QR thu nhỏ quá mức, lớp phủ vùng đồng hồ màn hình khóa.
- **Đặt hình nền điện thoại**:
  - **Android:** 1 nút tự đặt làm hình nền (**Màn hình khóa / Màn hình chính / Cả hai**) qua Kotlin `WallpaperManager` (tự crop vừa khít độ phân giải máy).
  - **iOS:** Lưu ảnh chuẩn tỷ lệ vào Ảnh (Photos) + hướng dẫn 3 bước trực quan.
- **Gợi ý câu chúc Tết & Lời cảm ơn khi nhận lì xì (Hybrid tự nhận biết mạng)**:
  - **Offline:** Kho mẫu JSON biên soạn sẵn (theo vai vế × phong cách).
  - **Online:** Gọi **Cloudflare Worker proxy** tới Gemini API (không nhúng API key cứng trong app, không gửi số tài khoản ngân hàng), tự động fallback về kho Offline khi mất mạng hoặc lỗi.

---

## Cấu trúc thư mục

```text
Lì xì QR 2027/
├── lixi_qr_2027/          # Mã nguồn ứng dụng Flutter (Android & iOS)
├── cloudflare_worker/     # Proxy Cloudflare Worker bảo mật cho AI Online
└── tools/
    └── verify_vietqr.mjs  # Script Node.js kiểm chứng VietQR, CRC16 & dữ liệu JSON
```

---

## 1. Kiểm chứng dữ liệu & thuật toán VietQR ngay trên máy (chỉ cần Node.js)

```powershell
node "C:\Users\HUYNGUYEN\Desktop\Lì xì QR 2027\tools\verify_vietqr.mjs"
```

---

## 2. Triển khai Cloudflare Worker AI (2 phút)

Xem chi tiết tại [`cloudflare_worker/README.md`](./cloudflare_worker/README.md):

```powershell
cd "C:\Users\HUYNGUYEN\Desktop\Lì xì QR 2027\cloudflare_worker"
npm install
npx wrangler login
npx wrangler secret put GEMINI_API_KEY
npx wrangler deploy
```

---

## 3. Chạy & Build ứng dụng Flutter (`lixi_qr_2027`)

> **Lưu ý quan trọng:** Máy hiện tại chưa cài Flutter SDK / Android SDK. Đồng thời, trên Windows không build trực tiếp file `.ipa` iOS được (cần macOS/Xcode hoặc CI như Codemagic / GitHub Actions).
> Đường dẫn ngoài Desktop có dấu tiếng Việt (`Lì xì QR 2027`); nếu Gradle trên Windows báo lỗi ký tự Unicode, bạn có thể tạm chuyển `lixi_qr_2027` sang đường dẫn không dấu (ví dụ `C:\dev\lixi_qr_2027`) khi build APK/AAB.

Sau khi cài Flutter SDK & Android Studio:

```powershell
cd "C:\Users\HUYNGUYEN\Desktop\Lì xì QR 2027\lixi_qr_2027"

# 1. Sinh các tệp cấu hình Gradle/Xcode chuẩn theo phiên bản Flutter cài trên máy
# (nên chạy git init trước để dễ kiểm tra nếu Flutter ghi đè MainActivity.kt / AndroidManifest.xml / Info.plist / lib/main.dart)
flutter create --org com.lixiqr2027 --project-name lixi_qr_2027 .

# 2. Tải packages
flutter pub get

# 3. Chạy unit test VietQR & chuẩn hóa tiếng Việt
flutter test

# 4. Chạy trên máy Android / Emulator (kèm URL Cloudflare Worker AI)
flutter run --dart-define=AI_PROXY_URL=https://<ten-worker>.workers.dev

# 5. Build APK / AAB phát hành Android
flutter build apk --release --dart-define=AI_PROXY_URL=https://<ten-worker>.workers.dev
flutter build appbundle --release --dart-define=AI_PROXY_URL=https://<ten-worker>.workers.dev
```

---

## 4. Checklist trước khi phát hành Tết Đinh Mùi 2027 (06/02/2027)

- [ ] **Quét thử thực tế mã VietQR** tạo từ app trên ít nhất 3–5 app ngân hàng (Vietcombank, MB, Techcombank, BIDV, MoMo) để xác nhận đúng tên, số tài khoản và câu chúc Tết.
- [ ] **Test đặt hình nền thật trên Android** (Màn hình khóa / Chính / Cả hai) xem đồng hồ màn hình khóa có che mã QR không.
- [ ] **Test lưu ảnh + hướng dẫn trên iPhone**, tắt thu phóng để giữ khoảng trắng an toàn quanh mã QR.
- [ ] Kiểm tra tên gói (`applicationId` / `CFBundleIdentifier`) và icon app trước khi nộp Google Play / App Store.
- [ ] Lưu ý: `google_fonts` cần tải font lần đầu khi có mạng rồi mới cache offline — nếu muốn **100% offline từ lần mở đầu tiên**, hãy tải 3 file `.ttf` (`Playfair Display`, `Dancing Script`, `Be Vietnam Pro`) bỏ vào `assets/fonts/` và khai báo trong `pubspec.yaml`.
