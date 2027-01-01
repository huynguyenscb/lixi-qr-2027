import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';

const root = path.resolve(import.meta.dirname, '..');
const banksPath = path.join(root, 'lixi_qr_2027', 'assets', 'data', 'banks.json');
const wishesPath = path.join(root, 'lixi_qr_2027', 'assets', 'data', 'wishes_2027.json');
const fortunesPath = path.join(root, 'lixi_qr_2027', 'assets', 'data', 'fortunes_2027.json');
const stickersDir = path.join(root, 'lixi_qr_2027', 'assets', 'stickers');

function crc16Ccitt(input) {
  let crc = 0xffff;
  for (let i = 0; i < input.length; i++) {
    crc ^= (input.charCodeAt(i) & 0xff) << 8;
    for (let j = 0; j < 8; j++) {
      crc = (crc & 0x8000) !== 0 ? ((crc << 1) ^ 0x1021) & 0xffff : (crc << 1) & 0xffff;
    }
  }
  return crc.toString(16).toUpperCase().padStart(4, '0');
}

function tlv(id, val) {
  return `${id}${String(val.length).padStart(2, '0')}${val}`;
}

function toQrMemo(raw, maxLen = 50) {
  const noMarks = raw
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/đ/g, 'd')
    .replace(/Đ/g, 'D')
    .replace(/[^A-Za-z0-9 ,.-]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .toUpperCase();
  if (noMarks.length <= maxLen) return noMarks;
  const cut = noMarks.slice(0, maxLen);
  const lastSpace = cut.lastIndexOf(' ');
  return (lastSpace >= maxLen - 12 && lastSpace > 0 ? cut.slice(0, lastSpace) : cut).trim();
}

function buildVietQr({ bin, account, amount = 0, memo = '' }) {
  const isDynamic = amount > 0;
  const mai = tlv('00', 'A000000727') + tlv('01', tlv('00', bin) + tlv('01', account)) + tlv('02', 'QRIBFTTA');
  let body = tlv('00', '01') + tlv('01', isDynamic ? '12' : '11') + tlv('38', mai) + tlv('53', '704');
  if (isDynamic) body += tlv('54', String(amount));
  body += tlv('58', 'VN');
  const cleanMemo = toQrMemo(memo);
  if (cleanMemo) body += tlv('62', tlv('08', cleanMemo));
  body += '6304';
  return body + crc16Ccitt(body);
}

// 1. Verify banks.json
const banks = JSON.parse(fs.readFileSync(banksPath, 'utf8'));
assert.ok(banks.length >= 25, `Expected >= 25 banks, got ${banks.length}`);
const bins = new Set();
for (const b of banks) {
  assert.match(b.bin, /^\d{6}$/, `Invalid BIN for ${b.shortName}: ${b.bin}`);
  assert.ok(!bins.has(b.bin), `Duplicate BIN: ${b.bin}`);
  bins.add(b.bin);
}
console.log(`✓ banks.json valid (${banks.length} ngân hàng, không trùng BIN)`);

// 2. Verify wishes_2027.json
const wishes = JSON.parse(fs.readFileSync(wishesPath, 'utf8'));
assert.ok(wishes.qr_greetings.length >= 10);
assert.ok(wishes.card_greetings.length >= 8);
assert.ok(wishes.thank_you_replies.length >= 25);
for (const q of wishes.qr_greetings) {
  const normalized = toQrMemo(q.text);
  assert.ok(normalized.length <= 50, `QR greeting too long (${normalized.length}): ${normalized}`);
}
console.log(
  `✓ wishes_2027.json valid (${wishes.qr_greetings.length} lời chúc QR, ${wishes.card_greetings.length} lời chúc thiệp, ${wishes.thank_you_replies.length} câu cảm ơn)`
);

// 3. Verify fortunes_2027.json
const fortunes = JSON.parse(fs.readFileSync(fortunesPath, 'utf8'));
assert.ok(fortunes.length >= 30, `Expected >= 30 fortunes, got ${fortunes.length}`);
const fortuneIds = new Set();
for (const f of fortunes) {
  assert.ok(f.id && !fortuneIds.has(f.id), `Invalid/duplicate fortune id: ${f.id}`);
  assert.ok(f.title && f.message && f.rank && f.luckyAmount >= 10000, `Invalid fortune entry: ${f.id}`);
  fortuneIds.add(f.id);
}
console.log(`✓ fortunes_2027.json valid (${fortunes.length} quẻ đầu năm Đinh Mùi 2027)`);

// 4. Verify stickers
const stickers = fs.readdirSync(stickersDir).filter((f) => f.endsWith('.svg'));
assert.ok(stickers.length >= 12, `Expected >= 12 SVG stickers, got ${stickers.length}`);
for (const f of stickers) {
  const content = fs.readFileSync(path.join(stickersDir, f), 'utf8');
  assert.ok(content.includes('<svg') && content.includes('</svg>'), `Invalid SVG: ${f}`);
}
console.log(`✓ assets/stickers valid (${stickers.length} sticker SVG)`);

// 4. Verify VietQR builder outputs
const staticQr = buildVietQr({
  bin: '970422',
  account: '0123456789',
  amount: 0,
  memo: 'Chúc mừng năm mới 2027 an khang thịnh vượng',
});
assert.ok(staticQr.startsWith('000201010211'));
assert.ok(staticQr.includes('A000000727'));
assert.ok(staticQr.includes('QRIBFTTA'));
assert.equal(staticQr.slice(-4), crc16Ccitt(staticQr.slice(0, -4)));

const dynamicQr = buildVietQr({
  bin: '970436',
  account: '0987654321',
  amount: 68000,
  memo: 'Lì xì đầu xuân Đinh Mùi 2027',
});
assert.ok(dynamicQr.startsWith('000201010212'));
assert.ok(dynamicQr.includes('53037045405680005802VN'));
assert.equal(dynamicQr.slice(-4), crc16Ccitt(dynamicQr.slice(0, -4)));

// 5. Verify standard EMVCo CRC-16/CCITT-FALSE check vector ("123456789" -> 0x29B1)
assert.equal(crc16Ccitt('123456789'), '29B1');
console.log('✓ CRC-16/CCITT-FALSE check vector ("123456789" -> 29B1) PASSED');
console.log(`  Static QR mẫu:  ${staticQr}`);
console.log(`  Dynamic QR mẫu: ${dynamicQr}`);
console.log('✓ ALL CHECKS PASSED!');
