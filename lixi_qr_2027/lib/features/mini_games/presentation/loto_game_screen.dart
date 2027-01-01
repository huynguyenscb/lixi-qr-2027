import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/features/mini_games/data/game_room_service.dart';
import 'package:share_plus/share_plus.dart';

class _LotoTheme {
  const _LotoTheme({
    required this.id,
    required this.name,
    required this.primary,
    required this.dark,
    required this.cellBg,
  });

  final String id;
  final String name;
  final Color primary;
  final Color dark;
  final Color cellBg;
}

class _LotoTicket {
  const _LotoTicket({
    required this.theme,
    required this.grid,
  });

  final _LotoTheme theme;

  /// 9 rows x 9 columns. null = blank colored cell.
  final List<List<int?>> grid;
}

class LotoGameScreen extends ConsumerStatefulWidget {
  const LotoGameScreen({super.key});

  @override
  ConsumerState<LotoGameScreen> createState() => _LotoGameScreenState();
}

class _LotoGameScreenState extends ConsumerState<LotoGameScreen>
    with SingleTickerProviderStateMixin {
  static const List<_LotoTheme> _themes = [
    _LotoTheme(
      id: 'red',
      name: 'Đỏ Son',
      primary: Color(0xFFC62828),
      dark: Color(0xFF7F0000),
      cellBg: Color(0xFFFFF5F5),
    ),
    _LotoTheme(
      id: 'blue',
      name: 'Xanh Dương',
      primary: Color(0xFF0D47A1),
      dark: Color(0xFF072A63),
      cellBg: Color(0xFFF2F6FF),
    ),
    _LotoTheme(
      id: 'teal',
      name: 'Xanh Ngọc',
      primary: Color(0xFF00695C),
      dark: Color(0xFF003D33),
      cellBg: Color(0xFFF0FAF8),
    ),
    _LotoTheme(
      id: 'purple',
      name: 'Tím Huế',
      primary: Color(0xFF6A1B9A),
      dark: Color(0xFF3E0F5C),
      cellBg: Color(0xFFF8F1FC),
    ),
    _LotoTheme(
      id: 'gold',
      name: 'Vàng Kim',
      primary: Color(0xFFBF6E00),
      dark: Color(0xFF7A4400),
      cellBg: Color(0xFFFFF9EE),
    ),
    _LotoTheme(
      id: 'orange',
      name: 'Cam Cháy',
      primary: Color(0xFFD84315),
      dark: Color(0xFF8C2505),
      cellBg: Color(0xFFFFF4EF),
    ),
    _LotoTheme(
      id: 'pink',
      name: 'Hồng Đào',
      primary: Color(0xFFAD1457),
      dark: Color(0xFF6E0A36),
      cellBg: Color(0xFFFFF1F6),
    ),
    _LotoTheme(
      id: 'green',
      name: 'Xanh Lá',
      primary: Color(0xFF2E7D32),
      dark: Color(0xFF1B5E20),
      cellBg: Color(0xFFF2FAF2),
    ),
  ];

  final _random = Random();
  final AudioPlayer _voicePlayer = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();
  final AudioPlayer _whistlePlayer = AudioPlayer();
  late final List<_LotoTicket> _allTickets;
  final List<int> _selectedIndices = [0, 1];
  bool _inPlay = false;

  final PageController _pageController = PageController();
  int _activePage = 0;

  List<int> _drawn = [];
  final Map<int, Set<int>> _markedByTicket = {};

  // Auto-call countdown & settings
  bool _paused = true;
  int _intervalSeconds = 5;
  int _countdown = 5;
  bool _autoMark = true;
  bool _showWaitingKinh = true;
  bool _voiceEnabled = true;
  bool _bgmEnabled = true;
  bool _kinhShown = false;

  Timer? _tickTimer;
  Timer? _pollTimer;
  Timer? _fadeTimer;

  @override
  void initState() {
    super.initState();
    _allTickets = _themes.map(_generateTicket).toList();
    _configureMixedAudio();
    final room = ref.read(activeGameRoomProvider);
    if (room != null && room.lotoNumbers.isNotEmpty) {
      _drawn = List<int>.from(room.lotoNumbers);
    }
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _syncRoom());
  }

  /// Cho phép phát ĐỒNG THỜI cả giọng nữ + tiếng vỗ tay + huýt sáo mà không bị Android ngắt audio focus.
  Future<void> _configureMixedAudio() async {
    final mixContext = AudioContext(
      android: const AudioContextAndroid(
        isSpeakerphoneOn: false,
        stayAwake: false,
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.game,
        audioFocus: AndroidAudioFocus.none,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: {AVAudioSessionOptions.mixWithOthers},
      ),
    );
    try {
      await _voicePlayer.setAudioContext(mixContext);
      await _sfxPlayer.setAudioContext(mixContext);
      await _whistlePlayer.setAudioContext(mixContext);
      await _voicePlayer.setReleaseMode(ReleaseMode.stop);
      await _sfxPlayer.setReleaseMode(ReleaseMode.stop);
      await _whistlePlayer.setReleaseMode(ReleaseMode.stop);
    } catch (_) {}
  }

  /// Phát file MP3 giọng nữ tự nhiên (vi-VN-HoaiMyNeural) đóng gói offline trong app.
  Future<void> _speakNumber(int number) async {
    if (!_voiceEnabled) return;
    try {
      await _voicePlayer.stop();
      await _voicePlayer.play(AssetSource('audio/loto/$number.mp3'));
    } catch (_) {}
  }

  void _fadeOutApplause() {
    _fadeTimer?.cancel();
    var vol = 0.85;
    _fadeTimer = Timer.periodic(const Duration(milliseconds: 90), (t) {
      vol -= 0.06;
      if (vol <= 0.02) {
        t.cancel();
        _sfxPlayer.stop();
        _sfxPlayer.setVolume(0.85);
      } else {
        _sfxPlayer.setVolume(vol);
      }
    });
  }

  void _stopCelebrationAudio() {
    _fadeTimer?.cancel();
    _sfxPlayer.stop();
    _whistlePlayer.stop();
  }

  Future<void> _speakKinh() async {
    _fadeTimer?.cancel();
    try {
      if (_bgmEnabled) {
        await _sfxPlayer.setVolume(0.9);
        unawaited(_sfxPlayer.play(AssetSource('audio/loto/kinh_celebration.mp3')));
        await _whistlePlayer.setVolume(0.75);
        unawaited(_whistlePlayer.play(AssetSource('audio/loto/kinh_whistle.wav')));
      }
      if (_voiceEnabled) {
        await _voicePlayer.stop();
        await _voicePlayer.setVolume(1.0);
        unawaited(_voicePlayer.play(AssetSource('audio/loto/kinh.mp3')));
      }
      // Khi AI nói xong câu chúc mừng (~4.5s), tiếng vỗ tay tự mờ dần trong ~1.3s rồi dừng
      if (_bgmEnabled) {
        _fadeTimer = Timer(const Duration(milliseconds: 4500), _fadeOutApplause);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _pollTimer?.cancel();
    _fadeTimer?.cancel();
    _pageController.dispose();
    _voicePlayer.dispose();
    _sfxPlayer.dispose();
    _whistlePlayer.dispose();
    super.dispose();
  }

  _LotoTicket _generateTicket(_LotoTheme theme) {
    // 9 rows x 9 columns. Each row has exactly 5 numbers matching standard decade columns.
    final colPools = List<List<int>>.generate(9, (c) {
      final start = c == 0 ? 1 : c * 10;
      final end = c == 8 ? 90 : c * 10 + 9;
      return List<int>.generate(end - start + 1, (i) => start + i)..shuffle(_random);
    });

    final grid = List<List<int?>>.generate(
      9,
      (_) => List<int?>.filled(9, null),
    );
    final colCursor = List<int>.filled(9, 0);

    for (var r = 0; r < 9; r++) {
      final cols = List<int>.generate(9, (i) => i)..shuffle(_random);
      final chosen = cols.take(5).toList()..sort();
      for (final c in chosen) {
        final pool = colPools[c];
        final idx = colCursor[c] % pool.length;
        grid[r][c] = pool[idx];
        colCursor[c]++;
      }
    }
    return _LotoTicket(theme: theme, grid: grid);
  }

  void _toggleSelectTicket(int index) {
    HapticFeedback.selectionClick();
    if (_selectedIndices.contains(index)) {
      if (_selectedIndices.length == 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cần giữ ít nhất 1 phiếu dò để chơi!')),
        );
        return;
      }
      setState(() => _selectedIndices.remove(index));
      return;
    }

    if (_selectedIndices.length >= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mỗi người chỉ được chọn tối đa 2 phiếu dò!'),
          backgroundColor: Color(0xFFB71C1C),
        ),
      );
      return;
    }
    setState(() => _selectedIndices.add(index));
  }

  void _startPlaying() {
    HapticFeedback.mediumImpact();
    setState(() {
      _inPlay = true;
      _activePage = 0;
      _countdown = _intervalSeconds;
      _paused = false;
      _kinhShown = false;
    });
    _startCountdownTimer();
  }

  void _startCountdownTimer() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_inPlay || _paused || _kinhShown) return;
      if (_drawn.length >= 90) {
        _tickTimer?.cancel();
        return;
      }
      setState(() {
        if (_countdown <= 1) {
          _countdown = _intervalSeconds;
          _drawNext();
        } else {
          _countdown--;
        }
      });
    });
  }

  Future<void> _syncRoom() async {
    final room = ref.read(activeGameRoomProvider);
    if (room == null) return;
    try {
      final latest = await ref.read(gameRoomServiceProvider).fetchRoom(room.code);
      if (!mounted || latest == null) return;
      ref.read(activeGameRoomProvider.notifier).setRoom(latest);
      if (latest.lotoNumbers.length != _drawn.length) {
        final nextList = List<int>.from(latest.lotoNumbers);
        setState(() {
          _drawn = nextList;
          if (_autoMark) {
            for (final n in nextList) {
              _autoMarkNumber(n);
            }
          }
        });
        _checkKinh();
      }
    } catch (_) {}
  }

  void _autoMarkNumber(int number) {
    for (final tIdx in _selectedIndices) {
      final ticket = _allTickets[tIdx];
      final set = _markedByTicket.putIfAbsent(tIdx, () => <int>{});
      for (final row in ticket.grid) {
        if (row.contains(number)) set.add(number);
      }
    }
  }

  Future<void> _drawNext() async {
    if (_drawn.length >= 90) return;
    HapticFeedback.mediumImpact();
    final remaining = <int>[];
    for (var i = 1; i <= 90; i++) {
      if (!_drawn.contains(i)) remaining.add(i);
    }
    final next = remaining[_random.nextInt(remaining.length)];
    final updated = [..._drawn, next];
    setState(() {
      _drawn = updated;
      _countdown = _intervalSeconds;
      if (_autoMark) _autoMarkNumber(next);
    });

    _speakNumber(next);
    _checkKinh();

    final room = ref.read(activeGameRoomProvider);
    if (room != null) {
      try {
        final synced = await ref.read(gameRoomServiceProvider).pushState(
              code: room.code,
              lotoNumbers: updated,
              lastEvent: 'Vừa gọi số $next!',
            );
        if (synced != null) {
          ref.read(activeGameRoomProvider.notifier).setRoom(synced);
        }
      } catch (_) {}
    }
  }

  void _checkKinh() {
    if (_kinhShown) return;
    for (final tIdx in _selectedIndices) {
      final ticket = _allTickets[tIdx];
      final marked = _markedByTicket[tIdx] ?? const <int>{};
      for (final row in ticket.grid) {
        final nums = row.whereType<int>().toList();
        if (nums.length == 5 && nums.every((n) => marked.contains(n))) {
          _kinhShown = true;
          _paused = true;
          HapticFeedback.heavyImpact();
          _speakKinh();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showKinhDialog(nums);
          });
          return;
        }
      }
    }
  }

  void _showKinhDialog(List<int> winningNums) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.62),
      builder: (ctx) => Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: _FireworksConfettiOverlay()),
          ),
          Dialog(
            backgroundColor: Colors.transparent,
            child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 26),
              padding: const EdgeInsets.fromLTRB(18, 42, 18, 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFF8DC), Color(0xFFFFE59E)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFD49B1A), width: 3.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 24,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Thật tuyệt vời, bạn đã kinh rồi!\nBạn có muốn dò lại số không?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF4A2500),
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: winningNums
                        .map(
                          (n) => Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const RadialGradient(
                                center: Alignment(-0.3, -0.3),
                                colors: [Color(0xFFFFF5C0), Color(0xFFF5A623)],
                              ),
                              border: Border.all(color: const Color(0xFFB87400), width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$n',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Color(0xFF4A1E00),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: const Color(0xFF2B2B2B),
                            foregroundColor: Colors.white,
                            side: BorderSide.none,
                          ),
                          onPressed: () {
                            _stopCelebrationAudio();
                            Navigator.of(ctx).pop();
                            _resetGame();
                          },
                          child: const Text('Chơi lại'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFD98200),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            _stopCelebrationAudio();
                            Navigator.of(ctx).pop();
                          },
                          child: const Text('Dò lại số'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Băng rôn đỏ "BẠN ĐÃ KINH!"
            Positioned(
              top: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFD32F2F), Color(0xFF9A0007)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF8C846), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Text(
                  'BẠN ĐÃ KINH!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ),
            const Positioned(
              top: -16,
              child: Icon(Icons.workspace_premium, size: 34, color: Color(0xFFF8C846)),
            ),
          ],
        ),
      ),
        ],
      ),
    );
  }

  Future<void> _resetGame() async {
    HapticFeedback.lightImpact();
    setState(() {
      _drawn = [];
      _markedByTicket.clear();
      _kinhShown = false;
      _countdown = _intervalSeconds;
      _paused = false;
    });
    final room = ref.read(activeGameRoomProvider);
    if (room != null) {
      try {
        await ref.read(gameRoomServiceProvider).pushState(
              code: room.code,
              lotoNumbers: const [],
              lastEvent: 'Đã làm mới ván Lô Tô mới!',
            );
      } catch (_) {}
    }
  }

  void _showHistorySheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Lịch sử số đã kêu (${_drawn.length}/90)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (_drawn.isEmpty)
              const Text('Chưa gọi số nào.')
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _drawn.reversed
                    .map(
                      (n) => Chip(
                        label: Text('$n', style: const TextStyle(fontWeight: FontWeight.w800)),
                        backgroundColor: n == _drawn.last
                            ? const Color(0xFFF8C846)
                            : const Color(0xFFFFF0D4),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  void _showSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cài đặt phòng Lô Tô',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hiện chờ kinh (hàng 4/5 số)'),
                value: _showWaitingKinh,
                onChanged: (v) {
                  setState(() => _showWaitingKinh = v);
                  setModalState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tự động dò số trên vé'),
                value: _autoMark,
                onChanged: (v) {
                  setState(() => _autoMark = v);
                  setModalState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Đọc số bằng giọng nói'),
                subtitle: const Text('Giọng nữ tự nhiên HoaiMyNeural (100% offline)'),
                value: _voiceEnabled,
                onChanged: (v) {
                  setState(() => _voiceEnabled = v);
                  setModalState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tiếng vỗ tay đông người & huýt sáo khi KINH'),
                value: _bgmEnabled,
                onChanged: (v) {
                  setState(() => _bgmEnabled = v);
                  setModalState(() {});
                },
              ),
              const SizedBox(height: 6),
              const Text('Thời gian đếm ngược qua số mới', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [3, 5, 8].map((sec) {
                  return ChoiceChip(
                    label: Text('${sec}s'),
                    selected: _intervalSeconds == sec,
                    onSelected: (_) {
                      setState(() {
                        _intervalSeconds = sec;
                        _countdown = sec;
                      });
                      setModalState(() {});
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final room = ref.watch(activeGameRoomProvider);

    if (!_inPlay) {
      return Scaffold(
        appBar: AppBar(
          title: Text(room == null ? 'Chọn phiếu dò Lô Tô' : 'Lô Tô • Phòng ${room.code}'),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF0D5A8)),
              ),
              child: Text(
                'Chọn tối đa 2 phiếu dò (${_selectedIndices.length}/2). Có 2 phiếu thì vuốt ngang để dò!',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.05,
                ),
                itemCount: _allTickets.length,
                itemBuilder: (_, idx) {
                  final t = _allTickets[idx];
                  final selected = _selectedIndices.contains(idx);
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _toggleSelectTicket(idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [t.theme.primary, t.theme.dark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected ? const Color(0xFFF8C846) : Colors.transparent,
                          width: selected ? 4 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: t.theme.dark.withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t.theme.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              if (selected)
                                const Icon(Icons.check_circle, color: Color(0xFFF8C846), size: 22),
                            ],
                          ),
                          const Spacer(),
                          // Mini preview lưới 3x5
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: GridView.count(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisCount: 5,
                              mainAxisSpacing: 3,
                              crossAxisSpacing: 3,
                              children: List.generate(15, (i) {
                                final isFilled = (i + idx) % 3 != 0;
                                return Container(
                                  decoration: BoxDecoration(
                                    color: isFilled
                                        ? Colors.white.withValues(alpha: 0.9)
                                        : Colors.black.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _startPlaying,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text('Bắt đầu dò (${_selectedIndices.length} phiếu)'),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final current = _drawn.isEmpty ? null : _drawn.last;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dò Số Lô Tô 2027'),
        actions: [
          if (room != null)
            IconButton(
              tooltip: 'Chia sẻ mã phòng',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => Share.share(
                'Vào dò Lô Tô Tết cùng mình trên Lì Xì QR 2027! Mã phòng: ${room.code}',
              ),
            ),
          Container(
            margin: const EdgeInsets.only(right: 12),
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFF8C846),
            ),
            alignment: Alignment.center,
            child: Text(
              current?.toString() ?? '--',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                color: Color(0xFF6B0E14),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.small(
        onPressed: _showSettingsSheet,
        backgroundColor: const Color(0xFFD98200),
        foregroundColor: Colors.white,
        child: const Icon(Icons.settings),
      ),
      body: Column(
        children: [
          // Thanh điều khiển nổi: Lịch sử • Tạm dừng/Đếm ngược • Qua số ngay
          Container(
            margin: const EdgeInsets.fromLTRB(22, 6, 22, 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFF8C846), width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Lịch sử số',
                  icon: const Icon(Icons.history),
                  onPressed: _showHistorySheet,
                ),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _paused = !_paused);
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFFF8C846), Color(0xFFD98200)],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _paused ? Icons.play_arrow : Icons.pause,
                          color: const Color(0xFF5D1014),
                          size: 22,
                        ),
                        Text(
                          _paused ? 'Dừng' : '${_countdown}s',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF5D1014),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Gọi số kế tiếp ngay',
                  icon: const Icon(Icons.skip_next_rounded, size: 28),
                  onPressed: _drawNext,
                ),
              ],
            ),
          ),

          // Vuốt ngang giữa 1–2 phiếu dò
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _selectedIndices.length,
              onPageChanged: (p) => setState(() => _activePage = p),
              itemBuilder: (_, pageIdx) {
                final tIdx = _selectedIndices[pageIdx];
                final ticket = _allTickets[tIdx];
                final marked = _markedByTicket.putIfAbsent(tIdx, () => <int>{});

                return Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Container(
                    decoration: BoxDecoration(
                      color: ticket.theme.dark,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: ticket.theme.primary, width: 3),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                          color: ticket.theme.primary,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Phiếu ${ticket.theme.name}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                'Đã đánh: ${marked.length}',
                                style: const TextStyle(
                                  color: Color(0xFFFFE082),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: ticket.grid.map((row) {
                              final nums = row.whereType<int>().toList();
                              final hitCount = nums.where((n) => marked.contains(n)).length;
                              final isWaiting = _showWaitingKinh && hitCount == 4;
                              final isKinhRow = hitCount == 5;

                              return Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: isWaiting
                                        ? Border.all(color: const Color(0xFFF8C846), width: 2.2)
                                        : isKinhRow
                                            ? Border.all(color: Colors.greenAccent, width: 2.5)
                                            : null,
                                  ),
                                  child: Row(
                                    children: row.map((val) {
                                      if (val == null) {
                                        return Expanded(
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: ticket.theme.primary.withValues(alpha: 0.72),
                                              border: Border.all(color: Colors.black12, width: 0.5),
                                            ),
                                          ),
                                        );
                                      }
                                      final isMarked = marked.contains(val);
                                      final isDrawn = _drawn.contains(val);
                                      return Expanded(
                                        child: InkWell(
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            setState(() {
                                              if (isMarked) {
                                                marked.remove(val);
                                              } else {
                                                marked.add(val);
                                              }
                                            });
                                            _checkKinh();
                                          },
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: isMarked
                                                  ? const Color(0xFFF8C846)
                                                  : (isDrawn
                                                      ? const Color(0xFFFFF0C2)
                                                      : Colors.white),
                                              border: Border.all(
                                                color: Colors.black26,
                                                width: 0.5,
                                              ),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              '$val',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w900,
                                                color: isMarked
                                                    ? const Color(0xFF6B0E14)
                                                    : Colors.black87,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Chấm chỉ báo khi có 2 phiếu
          if (_selectedIndices.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_selectedIndices.length, (i) {
                  final active = i == _activePage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFFD98200) : Colors.black26,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

class _FireworksConfettiOverlay extends StatefulWidget {
  const _FireworksConfettiOverlay();

  @override
  State<_FireworksConfettiOverlay> createState() =>
      _FireworksConfettiOverlayState();
}

class _FireworksConfettiOverlayState extends State<_FireworksConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_Particle> _confetti;
  late final List<_BurstCenter> _bursts;

  @override
  void initState() {
    super.initState();
    final rng = Random(2027);
    const palette = [
      Color(0xFFF8C846),
      Color(0xFFFF5252),
      Color(0xFF69F0AE),
      Color(0xFFFF80AB),
      Color(0xFF40C4FF),
      Color(0xFFFFFFFF),
    ];
    _confetti = List.generate(70, (_) {
      return _Particle(
        x: rng.nextDouble(),
        y: -rng.nextDouble() * 0.4,
        vx: (rng.nextDouble() - 0.5) * 0.25,
        vy: 0.42 + rng.nextDouble() * 0.45,
        size: 4 + rng.nextDouble() * 6,
        color: palette[rng.nextInt(palette.length)],
        spin: (rng.nextDouble() - 0.5) * 8,
      );
    });
    _bursts = const [
      _BurstCenter(x: 0.22, y: 0.22, delay: 0.0, color: Color(0xFFF8C846)),
      _BurstCenter(x: 0.78, y: 0.20, delay: 0.22, color: Color(0xFFFF5252)),
      _BurstCenter(x: 0.50, y: 0.14, delay: 0.42, color: Color(0xFF69F0AE)),
      _BurstCenter(x: 0.18, y: 0.72, delay: 0.55, color: Color(0xFFFF80AB)),
      _BurstCenter(x: 0.82, y: 0.70, delay: 0.70, color: Color(0xFF40C4FF)),
    ];
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => CustomPaint(
        painter: _FireworksConfettiPainter(
          progress: _ctrl.value,
          confetti: _confetti,
          bursts: _bursts,
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.spin,
  });

  final double x;
  final double y;
  final double vx;
  final double vy;
  final double size;
  final Color color;
  final double spin;
}

class _BurstCenter {
  const _BurstCenter({
    required this.x,
    required this.y,
    required this.delay,
    required this.color,
  });

  final double x;
  final double y;
  final double delay;
  final Color color;
}

class _FireworksConfettiPainter extends CustomPainter {
  _FireworksConfettiPainter({
    required this.progress,
    required this.confetti,
    required this.bursts,
  });

  final double progress;
  final List<_Particle> confetti;
  final List<_BurstCenter> bursts;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Pháo hoa nở rực rỡ nhiều màu
    for (final b in bursts) {
      final local = (progress - b.delay) % 1.0;
      if (local < 0 || local > 0.52) continue;
      final u = local / 0.52;
      final radius = u * 96;
      final alpha = (1 - u).clamp(0.0, 1.0);
      final cx = b.x * size.width;
      final cy = b.y * size.height;
      final paint = Paint()
        ..color = b.color.withValues(alpha: alpha)
        ..strokeWidth = 3.2 * (1 - u * 0.5)
        ..strokeCap = StrokeCap.round;

      const rays = 14;
      for (var i = 0; i < rays; i++) {
        final angle = (i / rays) * pi * 2;
        final inner = radius * 0.38;
        canvas.drawLine(
          Offset(cx + cos(angle) * inner, cy + sin(angle) * inner),
          Offset(cx + cos(angle) * radius, cy + sin(angle) * radius),
          paint,
        );
      }
      canvas.drawCircle(
        Offset(cx, cy),
        4 * (1 - u) + 1,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }

    // 2. Pháo giấy rơi nhẹ nhàng
    for (final p in confetti) {
      final px = ((p.x + p.vx * progress) % 1.0) * size.width;
      final py = ((p.y + p.vy * progress * 1.45) % 1.2) * size.height;
      final paint = Paint()..color = p.color.withValues(alpha: 0.9);
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(progress * p.spin);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _FireworksConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
