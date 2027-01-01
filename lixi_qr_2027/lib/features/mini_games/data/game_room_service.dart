import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/app/constants.dart';

class RoomPlayer {
  const RoomPlayer({
    required this.id,
    required this.name,
    required this.score,
  });

  final String id;
  final String name;
  final int score;

  RoomPlayer copyWith({int? score}) =>
      RoomPlayer(id: id, name: name, score: score ?? this.score);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'score': score,
      };

  factory RoomPlayer.fromJson(Map<String, dynamic> json) => RoomPlayer(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? 'Người chơi',
        score: (json['score'] as int?) ?? 0,
      );
}

class GameRoomState {
  const GameRoomState({
    required this.code,
    required this.game,
    required this.hostName,
    required this.players,
    this.lotoNumbers = const [],
    this.bauCuaDice = const [],
    this.lastEvent = '',
  });

  final String code;
  final String game; // 'loto' | 'baucua'
  final String hostName;
  final List<RoomPlayer> players;
  final List<int> lotoNumbers;
  final List<String> bauCuaDice;
  final String lastEvent;

  factory GameRoomState.fromJson(Map<String, dynamic> json) => GameRoomState(
        code: (json['code'] as String?) ?? '',
        game: (json['game'] as String?) ?? 'baucua',
        hostName: (json['hostName'] as String?) ?? 'Chủ phòng',
        players: ((json['players'] as List<dynamic>?) ?? const [])
            .map((e) => RoomPlayer.fromJson(e as Map<String, dynamic>))
            .toList(),
        lotoNumbers: ((json['lotoNumbers'] as List<dynamic>?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        bauCuaDice: ((json['bauCuaDice'] as List<dynamic>?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        lastEvent: (json['lastEvent'] as String?) ?? '',
      );
}

class GameRoomService {
  GameRoomService()
      : _dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 7),
          ),
        );

  final Dio _dio;

  bool get isConfigured => AppConstants.aiProxyUrl.trim().isNotEmpty;

  String get _baseUrl =>
      AppConstants.aiProxyUrl.trim().replaceAll(RegExp(r'/+$'), '');

  Future<GameRoomState?> createRoom({
    required String game,
    required String hostName,
  }) async {
    if (!isConfigured) return null;
    final res = await _dio.post<Map<String, dynamic>>(
      '$_baseUrl/api/rooms',
      data: {'game': game, 'hostName': hostName.trim()},
    );
    final raw = res.data?['room'] as Map<String, dynamic>?;
    return raw == null ? null : GameRoomState.fromJson(raw);
  }

  Future<GameRoomState?> joinRoom({
    required String code,
    required String name,
  }) async {
    if (!isConfigured) return null;
    final clean = code.trim().toUpperCase();
    final res = await _dio.post<Map<String, dynamic>>(
      '$_baseUrl/api/rooms/$clean/join',
      data: {'name': name.trim()},
    );
    final raw = res.data?['room'] as Map<String, dynamic>?;
    return raw == null ? null : GameRoomState.fromJson(raw);
  }

  Future<GameRoomState?> fetchRoom(String code) async {
    if (!isConfigured) return null;
    final clean = code.trim().toUpperCase();
    final res = await _dio.get<Map<String, dynamic>>('$_baseUrl/api/rooms/$clean');
    final raw = res.data?['room'] as Map<String, dynamic>?;
    return raw == null ? null : GameRoomState.fromJson(raw);
  }

  Future<GameRoomState?> pushState({
    required String code,
    List<int>? lotoNumbers,
    List<String>? bauCuaDice,
    List<RoomPlayer>? players,
    String? lastEvent,
  }) async {
    if (!isConfigured) return null;
    final clean = code.trim().toUpperCase();
    final res = await _dio.post<Map<String, dynamic>>(
      '$_baseUrl/api/rooms/$clean/state',
      data: {
        if (lotoNumbers != null) 'lotoNumbers': lotoNumbers,
        if (bauCuaDice != null) 'bauCuaDice': bauCuaDice,
        if (players != null) 'players': players.map((p) => p.toJson()).toList(),
        if (lastEvent != null) 'lastEvent': lastEvent,
      },
    );
    final raw = res.data?['room'] as Map<String, dynamic>?;
    return raw == null ? null : GameRoomState.fromJson(raw);
  }
}

final gameRoomServiceProvider = Provider<GameRoomService>((ref) {
  return GameRoomService();
});

class ActiveGameRoomNotifier extends StateNotifier<GameRoomState?> {
  ActiveGameRoomNotifier() : super(null);
  void setRoom(GameRoomState? room) => state = room;
  void clear() => state = null;
}

final activeGameRoomProvider =
    StateNotifierProvider<ActiveGameRoomNotifier, GameRoomState?>((ref) {
  return ActiveGameRoomNotifier();
});
