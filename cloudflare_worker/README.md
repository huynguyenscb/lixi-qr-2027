# Cloudflare Worker AI Proxy — Lì Xì QR 2027

Proxy siêu nhẹ giúp gọi **Gemini API** an toàn mà **không nhúng cứng API key** trong app Flutter.
App chỉ gửi `vai vế`, `phong cách`, `xưng hô` và `ghi chú` — **tuyệt đối không gửi số tài khoản ngân hàng hay ảnh cá nhân**.

## Cách triển khai nhanh (2 phút)

```powershell
cd "C:\Users\HUYNGUYEN\Desktop\Lì xì QR 2027\cloudflare_worker"
npm install
npx wrangler login
npx wrangler secret put GEMINI_API_KEY
npx wrangler deploy
```

Sau khi deploy, copy URL Worker (ví dụ `https://lixi-qr-2027-ai-proxy.<subdomain>.workers.dev`) rồi truyền vào Flutter khi chạy/build:

```powershell
flutter run --dart-define=AI_PROXY_URL=https://lixi-qr-2027-ai-proxy.<subdomain>.workers.dev
```

## Endpoints
- `GET /health` → Kiểm tra server hoạt động (`{"ok":true}`)
- `POST /api/wish` → Tạo câu chúc / lời cảm ơn bằng Gemini
  ```json
  {
    "kind": "thank_you",
    "role": "ong_ba",
    "style": "am_ap",
    "recipientName": "Ông Nội",
    "note": "chúc khỏe mạnh"
  }
  ```
