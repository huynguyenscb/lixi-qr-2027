import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/features/mini_games/data/game_room_service.dart';
import 'package:share_plus/share_plus.dart';

class BauCuaGameScreen extends ConsumerStatefulWidget {
  const BauCuaGameScreen({super.key});

  @override
  ConsumerState<BauCuaGameScreen> createState() => _BauCuaGameScreenState();
}

class _BauCuaGameScreenState extends ConsumerState<BauCuaGameScreen>
    with SingleTickerProviderStateMixin {
  static const List<({String id, String label, String asset})> _faces = [
    (id: 'nai', label: 'Nai', asset: 'assets/baucua/nai.png'),
    (id: 'bau', label: 'Bầu', asset: 'assets/baucua/bau.png'),
    (id: 'ga', label: 'Gà', asset: 'assets/baucua/ga.png'),
    (id: 'ca', label: 'Cá', asset: 'assets/baucua/ca.png'),
    (id: 'cua', label: 'Cua', asset: 'assets/baucua/cua.png'),
    (id: 'tom', label: 'Tôm', asset: 'assets/baucua/tom.png'),
  ];

  final _random = Random();
  late final AnimationController _shakeCtrl;
  List<String> _dice = ['bau', 'cua', 'tom'];
  List<String> _pendingDice = ['bau', 'cua', 'tom'];
  bool _bowlClosed = false;
  bool _shaking = false;
  bool _hasPendingResult = false;
  Timer? _pollTimer;

  List<RoomPlayer> _players = [
    const RoomPlayer(id: 'p1', name: 'Người chơi 1', score: 0),
    const RoomPlayer(id: 'p2', name: 'Người chơi 2', score: 0),
  ];
  final Map<String, String> _picks = {};
  String _lastResultNote = 'Chọn linh vật rồi bấm "Đậy bát & Xóc", sau đó bấm vào bát để mở!';

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
    final room = ref.read(activeGameRoomProvider);
    if (room != null) {
      if (room.players.isNotEmpty) _players = List<RoomPlayer>.from(room.players);
      if (room.bauCuaDice.length == 3) _dice = List<String>.from(room.bauCuaDice);
      if (room.lastEvent.isNotEmpty) _lastResultNote = room.lastEvent;
      _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _syncRoom());
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _shakeCtrl.dispose();
    super.dispose();
  }

  Future<void> _syncRoom() async {
    final room = ref.read(activeGameRoomProvider);
    if (room == null || _bowlClosed) return;
    try {
      final latest = await ref.read(gameRoomServiceProvider).fetchRoom(room.code);
      if (!mounted || latest == null) return;
      ref.read(activeGameRoomProvider.notifier).setRoom(latest);
      setState(() {
        if (latest.players.isNotEmpty) _players = List<RoomPlayer>.from(latest.players);
        if (latest.bauCuaDice.length == 3) _dice = List<String>.from(latest.bauCuaDice);
        if (latest.lastEvent.isNotEmpty) _lastResultNote = latest.lastEvent;
      });
    } catch (_) {}
  }

  ({String id, String label, String asset}) _faceById(String id) {
    return _faces.firstWhere((f) => f.id == id, orElse: () => _faces.first);
  }

  Future<void> _addLocalPlayer() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm người chơi vui'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'VD: Minh, Lan, Tí...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty || _players.length >= 10) return;
    setState(() {
      _players = [
        ..._players,
        RoomPlayer(id: 'p${DateTime.now().millisecondsSinceEpoch}', name: name, score: 0),
      ];
    });
  }

  Future<void> _shakeBowl() async {
    if (_shaking) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _bowlClosed = true;
      _shaking = true;
      _lastResultNote = 'Đang xóc... Bấm "Mở bát" hoặc chạm vào bát để xem kết quả!';
    });
    _shakeCtrl.forward(from: 0);

    final rolled = List<String>.generate(
      3,
      (_) => _faces[_random.nextInt(_faces.length)].id,
    );
    await Future<void>.delayed(const Duration(milliseconds: 620));
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _pendingDice = rolled;
      _hasPendingResult = true;
      _shaking = false;
    });
  }

  Future<void> _openBowl() async {
    if (_shaking || !_bowlClosed) return;
    HapticFeedback.lightImpact();

    final rolled = _hasPendingResult ? _pendingDice : _dice;
    final winners = <String>[];
    final nextPlayers = _hasPendingResult
        ? _players.map((p) {
            final pick = _picks[p.id];
            if (pick == null) return p;
            final hits = rolled.where((d) => d == pick).length;
            if (hits > 0) {
              winners.add('${p.name} +$hits');
              return p.copyWith(score: p.score + hits);
            }
            return p;
          }).toList()
        : _players;

    final diceLabel = rolled.map((id) => _faceById(id).label).join(' - ');
    final event = winners.isEmpty
        ? 'Mở bát: $diceLabel'
        : 'Mở bát: $diceLabel • Điểm vui: ${winners.join(', ')}';

    setState(() {
      _dice = rolled;
      _players = nextPlayers;
      _bowlClosed = false;
      _hasPendingResult = false;
      _lastResultNote = event;
    });

    final room = ref.read(activeGameRoomProvider);
    if (room != null) {
      try {
        final synced = await ref.read(gameRoomServiceProvider).pushState(
              code: room.code,
              bauCuaDice: rolled,
              players: nextPlayers,
              lastEvent: event,
            );
        if (synced != null) {
          ref.read(activeGameRoomProvider.notifier).setRoom(synced);
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = ref.watch(activeGameRoomProvider);
    final sorted = [..._players]..sort((a, b) => b.score.compareTo(a.score));

    return Scaffold(
      appBar: AppBar(
        title: Text(room == null ? 'Bầu Cua 3D Mở Bát' : 'Bầu Cua • ${room.code}'),
        actions: [
          if (room == null)
            IconButton(
              tooltip: 'Thêm người chơi',
              icon: const Icon(Icons.person_add_alt_1_outlined),
              onPressed: _addLocalPlayer,
            ),
          IconButton(
            tooltip: 'Chia sẻ bảng điểm',
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              final lines = sorted
                  .asMap()
                  .entries
                  .map((e) => '${e.key + 1}. ${e.value.name}: ${e.value.score} điểm')
                  .join('\n');
              Share.share(
                'Bảng điểm vui Bầu Cua Tết Đinh Mùi 2027 (không tiền thật)${room != null ? ' • Phòng ${room.code}' : ''}:\n$lines',
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Sân khấu 3D: Đĩa sứ + 3 xúc xắc ảnh gốc + Bát úp 3D
          Container(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6B0E14), Color(0xFFA81920), Color(0xFF6B0E14)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFF8C846), width: 1.5),
            ),
            child: Column(
              children: [
                const Text(
                  'CHỈ TÍNH ĐIỂM VUI • KHÔNG TIỀN THẬT',
                  style: TextStyle(
                    color: Color(0xFFFFE082),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _bowlClosed ? _openBowl : _shakeBowl,
                  child: SizedBox(
                    height: 226,
                    width: double.infinity,
                    child: AnimatedBuilder(
                      animation: _shakeCtrl,
                      builder: (_, __) {
                        final shakeX = _shaking
                            ? sin(_shakeCtrl.value * pi * 10) * 14
                            : 0.0;
                        final shakeY = _shaking
                            ? cos(_shakeCtrl.value * pi * 8) * 5
                            : 0.0;
                        final shakeTilt = _shaking
                            ? sin(_shakeCtrl.value * pi * 10) * 0.08
                            : 0.0;

                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            // Đĩa sứ 3D nghiêng nhẹ
                            Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.0018)
                                ..rotateX(0.45),
                              child: Container(
                                width: 256,
                                height: 220,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const RadialGradient(
                                    center: Alignment(-0.2, -0.25),
                                    radius: 0.9,
                                    colors: [
                                      Color(0xFFFFFFFF),
                                      Color(0xFFF5ECE0),
                                      Color(0xFFD8C6AE),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: const Color(0xFFF8C846),
                                    width: 5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.48),
                                      blurRadius: 24,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // 3 viên xúc xắc 3D với ảnh gốc
                            Transform.translate(
                              offset: const Offset(-54, -22),
                              child: _Die3D(face: _faceById(_dice[0]), tilt: -0.14),
                            ),
                            Transform.translate(
                              offset: const Offset(54, -20),
                              child: _Die3D(face: _faceById(_dice[1]), tilt: 0.16),
                            ),
                            Transform.translate(
                              offset: const Offset(0, 34),
                              child: _Die3D(face: _faceById(_dice[2]), tilt: -0.05),
                            ),

                            // Bát úp 3D sơn mài đỏ–vàng
                            AnimatedPositioned(
                              duration: const Duration(milliseconds: 420),
                              curve: Curves.easeOutCubic,
                              top: _bowlClosed ? 10 : -180,
                              left: _bowlClosed ? null : null,
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 300),
                                opacity: _bowlClosed ? 1.0 : 0.0,
                                child: Transform.translate(
                                  offset: Offset(shakeX, shakeY),
                                  child: Transform.rotate(
                                    angle: shakeTilt,
                                    child: _PorcelainBowl3D(
                                      label: _shaking ? 'Đang xóc...' : 'Chạm mở bát',
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                Text(
                  _lastResultNote,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.35),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _shaking ? null : _shakeBowl,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFF8C846),
                          foregroundColor: const Color(0xFF6B0E14),
                        ),
                        icon: const Icon(Icons.vibration),
                        label: Text(_shaking ? 'Đang xóc...' : 'Đậy bát & Xóc'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: (_shaking || !_bowlClosed) ? null : _openBowl,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: _bowlClosed ? const Color(0xFFF8C846) : Colors.white24,
                          ),
                        ),
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('Mở bát'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Chọn linh vật dự đoán bằng ảnh gốc
          const Text(
            'Chọn linh vật yêu thích (ảnh gốc • +1 điểm / lần trúng)',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const SizedBox(height: 8),
          ..._players.map((p) {
            final selectedId = _picks[p.id];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                          const Spacer(),
                          Text(
                            '${p.score} điểm',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFB71C1C),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _faces.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.0,
                        ),
                        itemBuilder: (_, i) {
                          final f = _faces[i];
                          final isSelected = selectedId == f.id;
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _picks[p.id] = f.id);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFFF8C846)
                                      : Colors.black12,
                                  width: isSelected ? 3.5 : 1,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFFF8C846).withValues(alpha: 0.45),
                                          blurRadius: 10,
                                        ),
                                      ]
                                    : null,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(f.asset, fit: BoxFit.cover),
                                  if (isSelected)
                                    Positioned(
                                      right: 4,
                                      top: 4,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFF8C846),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.check,
                                          size: 14,
                                          color: Color(0xFF6B0E14),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 10),

          // Bảng xếp hạng vui
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bảng xếp hạng vui',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  ...sorted.asMap().entries.map(
                        (e) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 13,
                            backgroundColor: e.key == 0
                                ? const Color(0xFFF8C846)
                                : const Color(0xFFFFF0D4),
                            child: Text(
                              '${e.key + 1}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF6B0E14),
                              ),
                            ),
                          ),
                          title: Text(e.value.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          trailing: Text(
                            '${e.value.score} đ',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Die3D extends StatelessWidget {
  const _Die3D({required this.face, required this.tilt});

  final ({String id, String label, String asset}) face;
  final double tilt;

  @override
  Widget build(BuildContext context) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.002)
        ..rotateX(-0.18)
        ..rotateZ(tilt),
      child: Container(
        width: 74,
        height: 74,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBF2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF8C846), width: 2.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(face.asset, fit: BoxFit.cover),
      ),
    );
  }
}

class _PorcelainBowl3D extends StatelessWidget {
  const _PorcelainBowl3D({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: 185,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.32, -0.35),
          radius: 0.92,
          colors: [
            Color(0xFFFF6E6E),
            Color(0xFFC62828),
            Color(0xFF7B0E14),
            Color(0xFF3E070A),
          ],
        ),
        border: Border.all(color: const Color(0xFFF8C846), width: 5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Vòng vàng trang trí
          Container(
            width: 158,
            height: 158,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFFFE082).withValues(alpha: 0.6),
                width: 2,
              ),
            ),
          ),
          // Đáy bát 3D
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                center: Alignment(-0.3, -0.3),
                colors: [Color(0xFFFFE082), Color(0xFFD49B1A)],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const Text(
              '2027',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: Color(0xFF6B0E14),
              ),
            ),
          ),
          Positioned(
            bottom: 24,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFFFE082),
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
