import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lixi_qr_2027/core/models/lixi_ledger_entry.dart';
import 'package:lixi_qr_2027/core/services/storage_service.dart';
import 'package:uuid/uuid.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({super.key});

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen> {
  final _currency = NumberFormat('#,###', 'vi_VN');
  String _filter = 'all'; // all | received | given

  Future<void> _showAddDialog() async {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool isGiven = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ghi sổ lì xì mới',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.south_west),
                      label: Text('Đã nhận'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.north_east),
                      label: Text('Đã lì xì đi'),
                    ),
                  ],
                  selected: {isGiven},
                  onSelectionChanged: (s) =>
                      setModalState(() => isGiven = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên người / Bé / Họ hàng',
                    hintText: 'Ví dụ: Cô Lan, Bé Bắp...',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Số tiền (VNĐ)',
                    hintText: 'Ví dụ: 200000',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [50000, 100000, 200000, 500000].map((v) {
                    return ActionChip(
                      label: Text('${v ~/ 1000}k'),
                      onPressed: () {
                        amountCtrl.text = '$v';
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú (tùy chọn)',
                    hintText: 'Ví dụ: Mùng 1 sang chơi nhà',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final amount = int.tryParse(amountCtrl.text.trim()) ?? 0;
                    if (name.isEmpty || amount <= 0) return;
                    Navigator.of(ctx).pop(true);
                  },
                  child: const Text('Lưu vào sổ'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved == true) {
      final entry = LixiLedgerEntry(
        id: const Uuid().v4(),
        personName: nameCtrl.text.trim(),
        amount: int.tryParse(amountCtrl.text.trim()) ?? 0,
        isGiven: isGiven,
        note: noteCtrl.text.trim(),
        createdAtIso: DateTime.now().toIso8601String(),
      );
      await ref.read(storageServiceProvider).addLedgerEntry(entry);
      ref.invalidate(ledgerEntriesProvider);
      HapticFeedback.lightImpact();
    }

    nameCtrl.dispose();
    amountCtrl.dispose();
    noteCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(ledgerEntriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sổ Lì Xì Mini (Offline)'),
        actions: [
          IconButton(
            tooltip: 'Xóa tất cả',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Xóa toàn bộ sổ?'),
                  content: const Text(
                    'Dữ liệu chỉ lưu trên máy bạn và không thể khôi phục sau khi xóa.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Hủy'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Xóa'),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                await ref.read(storageServiceProvider).clearLedger();
                ref.invalidate(ledgerEntriesProvider);
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add),
        label: const Text('Ghi sổ'),
      ),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Lỗi tải sổ: $e')),
        data: (entries) {
          final totalReceived = entries
              .where((e) => !e.isGiven)
              .fold<int>(0, (sum, e) => sum + e.amount);
          final totalGiven = entries
              .where((e) => e.isGiven)
              .fold<int>(0, (sum, e) => sum + e.amount);
          final net = totalReceived - totalGiven;

          final visible = entries.where((e) {
            if (_filter == 'received') return !e.isGiven;
            if (_filter == 'given') return e.isGiven;
            return true;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            children: [
              // Bảng tổng kết
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8E0E17), Color(0xFFC62828)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Cân đối lì xì Tết 2027',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${net >= 0 ? '+' : ''}${_currency.format(net)} đ',
                      style: const TextStyle(
                        color: Color(0xFFF8C846),
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryPill(
                            label: 'Đã nhận',
                            value: '${_currency.format(totalReceived)}đ',
                            color: Colors.greenAccent.shade100,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SummaryPill(
                            label: 'Đã lì xì',
                            value: '${_currency.format(totalGiven)}đ',
                            color: Colors.orangeAccent.shade100,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Bộ lọc
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text('Tất cả (${entries.length})'),
                    selected: _filter == 'all',
                    onSelected: (_) => setState(() => _filter = 'all'),
                  ),
                  ChoiceChip(
                    label: const Text('Đã nhận'),
                    selected: _filter == 'received',
                    onSelected: (_) => setState(() => _filter = 'received'),
                  ),
                  ChoiceChip(
                    label: const Text('Đã lì xì'),
                    selected: _filter == 'given',
                    onSelected: (_) => setState(() => _filter = 'given'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (visible.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Chưa có bản ghi nào. Dữ liệu chỉ lưu offline trên thiết bị của bạn.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
                )
              else
                ...visible.map((e) {
                  final dt = DateTime.tryParse(e.createdAtIso);
                  final timeStr = dt != null
                      ? DateFormat('dd/MM HH:mm').format(dt)
                      : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: e.isGiven
                              ? const Color(0xFFFFEBEE)
                              : const Color(0xFFE8F5E9),
                          child: Icon(
                            e.isGiven ? Icons.north_east : Icons.south_west,
                            color: e.isGiven
                                ? const Color(0xFFC62828)
                                : const Color(0xFF2E7D32),
                          ),
                        ),
                        title: Text(
                          e.personName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            if (e.note.isNotEmpty) e.note,
                            if (timeStr.isNotEmpty) timeStr,
                          ].join(' • '),
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${e.isGiven ? '-' : '+'}${_currency.format(e.amount)}đ',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: e.isGiven
                                    ? const Color(0xFFC62828)
                                    : const Color(0xFF2E7D32),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Xóa',
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: Colors.black38,
                              ),
                              onPressed: () async {
                                await ref
                                    .read(storageServiceProvider)
                                    .deleteLedgerEntry(e.id);
                                ref.invalidate(ledgerEntriesProvider);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
            ),
          ),
        ],
      ),
    );
  }
}
