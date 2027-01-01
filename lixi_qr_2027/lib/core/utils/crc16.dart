/// Tính checksum CRC-16/CCITT-FALSE theo chuẩn EMVCo QR (poly 0x1021, init 0xFFFF).
String calculateCrc16Ccitt(String input) {
  int crc = 0xFFFF;
  for (final unit in input.codeUnits) {
    crc ^= (unit & 0xFF) << 8;
    for (int i = 0; i < 8; i++) {
      if ((crc & 0x8000) != 0) {
        crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
      } else {
        crc = (crc << 1) & 0xFFFF;
      }
    }
  }
  return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
}
