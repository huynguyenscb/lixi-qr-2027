export interface Env {
  GEMINI_API_KEY: string;
  GEMINI_MODEL?: string;
  ALLOWED_ORIGIN?: string;
}

interface WishRequest {
  kind: 'greeting' | 'thank_you' | 'qr_greeting';
  role: string;
  style: string;
  recipientName?: string;
  note?: string;
}

const ROLE_LABELS: Record<string, string> = {
  ong_ba: 'Ông Bà',
  ba_me: 'Ba Mẹ',
  co_chu: 'Cô/Chú/Bác',
  anh_chi: 'Anh/Chị',
  sep: 'Sếp / Cấp trên',
  dong_nghiep: 'Đồng nghiệp',
  ban_be: 'Bạn bè',
  nguoi_yeu: 'Người yêu',
  tre_em: 'Trẻ em',
  khach_den_nha: 'Khách đến nhà chúc Tết',
  all: 'Mọi người',
};

const STYLE_LABELS: Record<string, string> = {
  trang_trong: 'Trang trọng, lịch sự',
  am_ap: 'Ấm áp, tình cảm',
  hai_huoc: 'Hài hước, trẻ trung',
  ngan_gon: 'Ngắn gọn, súc tích',
};

// Simple in-memory rate limiter per worker isolate (use Cloudflare Rate Limiting rule in production).
const rateMap = new Map<string, { count: number; resetAt: number }>();

function checkRateLimit(ip: string, limit = 20, windowMs = 60_000): boolean {
  const now = Date.now();
  const entry = rateMap.get(ip);
  if (!entry || now > entry.resetAt) {
    rateMap.set(ip, { count: 1, resetAt: now + windowMs });
    return true;
  }
  if (entry.count >= limit) return false;
  entry.count += 1;
  return true;
}

function corsHeaders(env: Env): Record<string, string> {
  return {
    'Access-Control-Allow-Origin': env.ALLOWED_ORIGIN || '*',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
    'Content-Type': 'application/json; charset=utf-8',
  };
}

function sanitizeText(input: unknown, maxLen: number): string {
  if (typeof input !== 'string') return '';
  return input.replace(/[\r\n\t]+/g, ' ').trim().slice(0, maxLen);
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const headers = corsHeaders(env);

    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers });
    }

    const url = new URL(request.url);
    if (request.method === 'GET' && url.pathname === '/health') {
      return new Response(JSON.stringify({ ok: true, service: 'lixi-qr-2027-ai-proxy' }), {
        status: 200,
        headers,
      });
    }

    if (request.method !== 'POST' || url.pathname !== '/api/wish') {
      return new Response(JSON.stringify({ error: 'Not Found' }), { status: 404, headers });
    }

    if (!env.GEMINI_API_KEY) {
      return new Response(
        JSON.stringify({ error: 'Chưa cấu hình GEMINI_API_KEY trên Cloudflare Worker.' }),
        { status: 500, headers }
      );
    }

    const ip = request.headers.get('CF-Connecting-IP') || 'unknown';
    if (!checkRateLimit(ip)) {
      return new Response(
        JSON.stringify({ error: 'Bạn thao tác hơi nhanh, vui lòng thử lại sau ít giây.' }),
        { status: 429, headers }
      );
    }

    let body: WishRequest;
    try {
      body = (await request.json()) as WishRequest;
    } catch {
      return new Response(JSON.stringify({ error: 'Payload JSON không hợp lệ.' }), {
        status: 400,
        headers,
      });
    }

    const kind = body.kind === 'greeting' || body.kind === 'qr_greeting' ? body.kind : 'thank_you';
    const roleLabel = ROLE_LABELS[body.role] ?? 'Khách đến nhà chúc Tết';
    const styleLabel = STYLE_LABELS[body.style] ?? 'Ấm áp, tự nhiên';
    const recipientName = sanitizeText(body.recipientName, 40);
    const note = sanitizeText(body.note, 100);

    const taskDesc =
      kind === 'qr_greeting'
        ? 'Viết ĐÚNG 1 câu chúc Tết Đinh Mùi 2027 ngắn gọn dưới 50 ký tự để đặt vào nội dung chuyển khoản ngân hàng (không emoji, không xuống dòng).'
        : kind === 'greeting'
          ? 'Viết ĐÚNG 1 lời chúc Tết Đinh Mùi 2027 (2 dòng ngắn gọn, không dùng dấu ngoặc kép bao ngoài) để in lên thiệp.'
          : 'Viết ĐÚNG 1 câu cảm ơn khi vừa nhận được lì xì kèm lời chúc Tết Đinh Mùi 2027 tự nhiên, ấm áp (2-3 câu ngắn, không dùng dấu ngoặc kép).';

    const prompt = [
      'Bạn là chuyên gia biên soạn lời chúc Tết Việt Nam tinh tế, đúng vai vế.',
      taskDesc,
      `Đối tượng: ${roleLabel}.`,
      `Phong cách: ${styleLabel}.`,
      recipientName ? `Tên/xưng hô thân mật: ${recipientName}.` : '',
      note ? `Ghi chú thêm: ${note}.` : '',
      'Chỉ trả về duy nhất nội dung câu chúc bằng tiếng Việt, không giải thích thêm.',
    ]
      .filter(Boolean)
      .join('\n');

    const model = env.GEMINI_MODEL || 'gemini-2.0-flash';
    const geminiUrl = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent?key=${encodeURIComponent(env.GEMINI_API_KEY)}`;

    try {
      const apiRes = await fetch(geminiUrl, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: {
            temperature: 0.9,
            maxOutputTokens: 160,
          },
        }),
      });

      if (!apiRes.ok) {
        return new Response(
          JSON.stringify({ error: `Gemini API trả lỗi (${apiRes.status})` }),
          { status: 502, headers }
        );
      }

      const data = (await apiRes.json()) as {
        candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
      };

      const text = data.candidates?.[0]?.content?.parts?.[0]?.text?.trim() ?? '';
      if (!text) {
        return new Response(JSON.stringify({ error: 'Không nhận được nội dung từ AI.' }), {
          status: 502,
          headers,
        });
      }

      return new Response(JSON.stringify({ text, source: 'ai' }), { status: 200, headers });
    } catch {
      return new Response(JSON.stringify({ error: 'Không thể kết nối dịch vụ AI.' }), {
        status: 502,
        headers,
      });
    }
  },
};
