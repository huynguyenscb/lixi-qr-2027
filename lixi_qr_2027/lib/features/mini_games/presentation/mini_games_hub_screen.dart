import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lixi_qr_2027/features/mini_games/data/game_room_service.dart';
import 'package:share_plus/share_plus.dart';

class MiniGamesHubScreen extends ConsumerStatefulWidget {
  const MiniGamesHubScreen({super.key});

  @override
  ConsumerState<MiniGamesHubScreen> createState() => _MiniGamesHubScreenState();
}

class _MiniGamesHubScreenState extends ConsumerState<MiniGamesHubScreen> {
  final _nameCtrl = TextEditingController(text: 'Huy');
  final _codeCtrl = TextEditingController();
  bool _busy = false;
  bool _onlineMode = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _createOnlineRoom(String game) async {
    final service = ref.read(gameRoomServiceProvider);
    if (!service.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Chưa gắn URL Cloudflare Worker (AI_PROXY_URL). Bạn vẫn chơi chế độ 1 máy Offline bình thường!',
          ),
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final room = await service.createRoom(
        game: game,
        hostName: _nameCtrl.text.trim().isEmpty ? 'Chủ phòng' : _nameCtrl.text.trim(),
      );
      if (!mounted) return;
      if (room != null) {
        ref.read(activeGameRoomProvider.notifier).setRoom(room);
        HapticFeedback.lightImpact();
        context.push(game == 'loto' ? '/games/loto' : '/games/baucua');
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tạo được phòng online. Vui lòng kiểm tra mạng.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _joinOnlineRoom() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập đúng mã phòng 6 ký tự.')),
      );
      return;
    }
    final service = ref.read(gameRoomServiceProvider);
    if (!service.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Chưa gắn URL Cloudflare Worker (AI_PROXY_URL) để vào phòng online.',
          ),
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final room = await service.joinRoom(
        code: code,
        name: _nameCtrl.text.trim().isEmpty ? 'Người chơi' : _nameCtrl.text.trim(),
      );
      if (!mounted) return;
      if (room != null) {
        ref.read(activeGameRoomProvider.notifier).setRoom(room);
        HapticFeedback.lightImpact();
        context.push(room.game == 'loto' ? '/games/loto' : '/games/baucua');
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không vào được phòng $code. Kiểm tra mã hoặc mạng.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeRoom = ref.watch(activeGameRoomProvider);
    final onlineConfigured = ref.read(gameRoomServiceProvider).isConfigured;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Góc Trò Chơi Tết 2027'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Tuyên bố an toàn pháp lý & tách biệt khỏi VietQR
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF0D5A8)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.verified_user_outlined, color: Color(0xFF7B4A00), size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Trò chơi giải trí dân gian ngày Tết — chỉ tính điểm vui xếp hạng, KHÔNG dùng tiền thật, KHÔNG đổi thưởng và tách biệt hoàn toàn khỏi mã VietQR.',
                    style: TextStyle(fontSize: 12, height: 1.4, color: Colors.black87),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Chọn 2 chế độ chơi
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.phone_android),
                label: Text('1 máy (Offline)'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.groups_outlined),
                label: Text('Phòng Online (6 ký tự)'),
              ),
            ],
            selected: {_onlineMode},
            onSelectionChanged: (s) => setState(() => _onlineMode = s.first),
          ),
          const SizedBox(height: 14),

          if (_onlineMode) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Chơi chung online qua mã phòng',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                        ),
                        Chip(
                          label: Text(
                            onlineConfigured ? 'Sẵn sàng' : 'Chưa gắn Worker',
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tên hiển thị của bạn',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _codeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 6,
                            decoration: const InputDecoration(
                              labelText: 'Mã phòng 6 ký tự',
                              hintText: 'VD: TET27A',
                              counterText: '',
                              prefixIcon: Icon(Icons.meeting_room_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: _busy ? null : _joinOnlineRoom,
                          child: const Text('Vào phòng'),
                        ),
                      ],
                    ),
                    if (activeRoom != null) ...[
                      const Divider(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Đang ở phòng: ${activeRoom.code} (${activeRoom.players.length} người)',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Chia sẻ mã phòng',
                            icon: const Icon(Icons.share_outlined),
                            onPressed: () {
                              Share.share(
                                'Vào chơi ${activeRoom.game == 'loto' ? 'Lô Tô Tết' : 'Bầu Cua vui'} cùng mình trên Lì Xì QR 2027! Mã phòng: ${activeRoom.code}',
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Card Game 1: Lô Tô
          _GameCard(
            icon: Icons.grid_on_rounded,
            title: 'Gọi số Lô Tô (1–90) & Vé dò',
            subtitle:
                'Kêu số ngẫu nhiên không trùng, bảng dò 1–90 rõ nét và vé dò tự đánh dấu ngay trên màn hình.',
            primaryLabel: _onlineMode ? 'Tạo phòng Lô Tô' : 'Chơi Lô Tô ngay',
            onPressed: _busy
                ? null
                : () {
                    if (_onlineMode) {
                      _createOnlineRoom('loto');
                    } else {
                      ref.read(activeGameRoomProvider.notifier).clear();
                      context.push('/games/loto');
                    }
                  },
          ),
          const SizedBox(height: 12),

          // Card Game 2: Bầu Cua
          _GameCard(
            icon: Icons.casino_outlined,
            title: 'Lắc Bầu Cua mở bát vui',
            subtitle:
                'Chọn linh vật yêu thích, lắc mở bát rung tay và tính điểm xếp hạng vui cùng bạn bè (0 tiền thật).',
            primaryLabel: _onlineMode ? 'Tạo phòng Bầu Cua' : 'Chơi Bầu Cua ngay',
            onPressed: _busy
                ? null
                : () {
                    if (_onlineMode) {
                      _createOnlineRoom('baucua');
                    } else {
                      ref.read(activeGameRoomProvider.notifier).clear();
                      context.push('/games/baucua');
                    }
                  },
          ),
        ],
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String primaryLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFFFFF0D4),
                  child: Icon(icon, color: const Color(0xFFB71C1C), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.4),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onPressed,
                child: Text(primaryLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
