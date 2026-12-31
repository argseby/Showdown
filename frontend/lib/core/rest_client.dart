import 'dart:convert';

import 'package:http/http.dart' as http;

import '../protocol/protocol.dart';
import 'config.dart';
import 'voice/voice_engine.dart';

/// Error returned by the API's JSON error envelope.
class ApiException implements Exception {
  const ApiException(
    this.status,
    this.code,
    this.message, {
    this.field,
    this.fields = const [],
  });

  final int status;
  final String code;
  final String message;
  final String? field;
  final List<FieldError> fields;

  @override
  String toString() => 'ApiException($status $code: $message)';
}

class FieldError {
  const FieldError(this.field, this.message);
  final String field;
  final String message;
}

/// Public table info for the join page.
class TableInfoDto {
  const TableInfoDto({
    required this.name,
    required this.state,
    required this.requiresPassword,
    required this.joinPolicy,
    required this.allowSpectators,
    required this.seated,
    required this.maxPlayers,
    required this.smallBlind,
    required this.bigBlind,
    this.takenSeats = const [],
    this.variant = 'holdem',
    this.tournament = false,
  });

  factory TableInfoDto.fromJson(Map<String, dynamic> json) {
    final blinds = json['blinds'] as Map<String, dynamic>;
    final taken = json['taken_seats'] as List<dynamic>? ?? const [];
    return TableInfoDto(
      name: json['name'] as String,
      state: json['state'] as String,
      requiresPassword: json['requires_password'] as bool,
      joinPolicy: json['join_policy'] as String,
      allowSpectators: json['allow_spectators'] as bool,
      seated: json['seated'] as int,
      maxPlayers: json['max_players'] as int,
      smallBlind: blinds['small_blind'] as int,
      bigBlind: blinds['big_blind'] as int,
      takenSeats: [for (final s in taken) s as int],
      variant: json['variant'] as String? ?? 'holdem',
      tournament: json['tournament'] as bool? ?? false,
    );
  }

  final String name;
  final String state;
  final bool requiresPassword;
  final String joinPolicy;
  final bool allowSpectators;
  final int seated;
  final int maxPlayers;
  final int smallBlind;
  final int bigBlind;

  /// Occupied seats, for the seat picker.
  final List<int> takenSeats;

  /// The deck: 'holdem' or 'royal' (Ten to Ace only).
  final String variant;
  final bool tournament;
}

class JoinResultDto {
  const JoinResultDto({
    required this.token,
    required this.playerId,
    required this.seat,
    required this.name,
  });
  final String token;
  final String playerId;
  final int seat;
  final String name;
}

/// Thin JSON client over the REST API.
class RestClient {
  RestClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _base = baseUrl ?? AppConfig.restBase;

  final http.Client _client;
  final String _base;

  Uri _uri(String path) => Uri.parse('$_base$path');

  /// The address of an API route, for the few callers that are handed a
  /// route rather than making the call themselves — the official revoked
  /// button, which talks to `start` and `wait` on its own.
  ///
  /// Same-origin builds get a relative address, which is what the rest of
  /// this client uses too.
  Uri endpoint(String path, [Map<String, String> query = const {}]) {
    final uri = _uri(path);
    return query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  /// The client every call here goes through, so a widget that talks to the
  /// API itself shares it — and, in a test, shares the fake.
  http.Client get httpClient => _client;

  Future<Map<String, dynamic>> getJson(String path, {String? token}) async {
    final resp = await _client.get(_uri(path), headers: _headers(token));
    return _decode(resp);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Object? body, {
    String? token,
  }) async {
    final resp = await _client.post(
      _uri(path),
      headers: {..._headers(token), 'Content-Type': 'application/json'},
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(resp);
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Object? body, {
    String? token,
  }) async {
    final resp = await _client.patch(
      _uri(path),
      headers: {..._headers(token), 'Content-Type': 'application/json'},
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(resp);
  }

  Future<Map<String, dynamic>> delete(String path, {String? token}) async {
    final resp = await _client.delete(_uri(path), headers: _headers(token));
    return _decode(resp);
  }

  Map<String, String> _headers(String? token) =>
      token == null ? const {} : {'Authorization': 'Bearer $token'};

  Map<String, dynamic> _decode(http.Response resp) {
    Map<String, dynamic> json = const {};
    if (resp.body.isNotEmpty) {
      try {
        json = jsonDecode(resp.body) as Map<String, dynamic>;
      } on FormatException {
        throw ApiException(resp.statusCode, 'bad_response', 'invalid response');
      }
    }
    if (resp.statusCode >= 400) {
      final err = json['error'];
      if (err is Map<String, dynamic>) {
        final fields = <FieldError>[];
        final list = err['fields'];
        if (list is List) {
          for (final f in list) {
            if (f is Map<String, dynamic>) {
              fields.add(
                FieldError(
                  f['field'] as String? ?? '',
                  f['message'] as String? ?? '',
                ),
              );
            }
          }
        }
        throw ApiException(
          resp.statusCode,
          err['code'] as String? ?? 'error',
          err['message'] as String? ?? '',
          field: err['field'] as String?,
          fields: fields,
        );
      }
      throw ApiException(
        resp.statusCode,
        'http_${resp.statusCode}',
        'request failed',
      );
    }
    return json;
  }

  // ---- public endpoints -------------------------------------------------------------

  Future<TableInfoDto> tableInfo(String tableId) async =>
      TableInfoDto.fromJson(await getJson('/api/tables/$tableId/info'));

  /// The build the instance runs, shown on the start screen. Null when the
  /// server cannot be reached or reports no version.
  Future<String?> serverVersion() async {
    try {
      final json = await getJson('/api/config');
      final version = json['version'] as String?;
      return (version == null || version.isEmpty) ? null : version;
    } on Object catch (_) {
      return null;
    }
  }

  /// Whether this instance offers player profiles at all. False when the
  /// server cannot be reached, so no sign-in is ever offered in the dark.
  Future<bool> accountsEnabled() async {
    try {
      final json = await getJson('/api/config');
      return json['accounts'] as bool? ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  /// Whether this instance offers "sign in with revoked" next to the
  /// password. False when the server cannot be reached: the button is not
  /// shown on a guess.
  Future<bool> revokedSignInEnabled() async {
    try {
      final json = await getJson('/api/config');
      return json['revoked_sign_in'] as bool? ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  /// Whether that sign-in is the only way to a new profile.
  Future<bool> revokedOnly() async {
    try {
      final json = await getJson('/api/config');
      return json['revoked_only'] as bool? ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  /// Whether this instance offers to keep the table a player is at in
  /// their own revoked vault.
  Future<bool> revokedNowPlayingEnabled() async {
    try {
      final json = await getJson('/api/config');
      return json['revoked_now_playing'] as bool? ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  /// Whether this instance offers to send a player's poker nights to Munkki.
  Future<bool> munkkiEnabled() async {
    try {
      final json = await getJson('/api/config');
      return json['munkki'] as bool? ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  /// Whether this instance lets a player see their profile in Muffin.
  Future<bool> muffinEnabled() async {
    try {
      final json = await getJson('/api/config');
      return json['muffin'] as bool? ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  /// The revoked server the sign-in starts with. Empty when the server cannot
  /// be reached or names none; the sign-in then takes an answer from any.
  Future<String> revokedDefaultServer() async {
    try {
      final json = await getJson('/api/config');
      return json['revoked_default_server'] as String? ?? '';
    } on Object catch (_) {
      return '';
    }
  }

  /// Whether this instance lets a player be told what to do on their turn.
  /// True when the server cannot be reached, which costs nothing: the
  /// advice itself comes from the server, so an instance that refuses it
  /// simply never answers.
  Future<bool> playerAdviceEnabled() async {
    try {
      final json = await getJson('/api/config');
      return json['player_advice'] as bool? ?? true;
    } on Object catch (_) {
      return true;
    }
  }

  /// How the caller's own hand is doing, and the line the house strategy
  /// would take where the table allows it. Null when the server has
  /// nothing to say — between hands, after a fold, or an instance that
  /// serves no player help.
  Future<Map<String, dynamic>?> strength(
    String tableId, {
    required String token,
  }) async {
    try {
      return await getJson('/api/tables/$tableId/strength', token: token);
    } on ApiException catch (e) {
      // "Nothing to read" is an ordinary answer here, not a failure: no
      // hand, folded, or an instance that serves no help.
      if (e.code == 'invalid_state' || e.status == 401) return null;
      rethrow;
    }
  }

  /// The table's whole record: every finished round and the all-time
  /// totals. Needs a session token of that table (or its admin token).
  Future<TableStandings> standings(
    String tableId, {
    required String token,
  }) async => TableStandings.fromJson(
    await getJson('/api/tables/$tableId/standings', token: token),
  );

  /// STUN and TURN servers the instance hands to browsers for voice and
  /// video.
  Future<List<IceServer>> iceServers() async {
    try {
      final json = await getJson('/api/config');
      return [
        for (final e in json['ice_servers'] as List<dynamic>? ?? const [])
          IceServer(
            [for (final u in (e as Map)['urls'] as List<dynamic>) u as String],
            username: e['username'] as String?,
            credential: e['credential'] as String?,
          ),
      ];
    } on Object catch (_) {
      return const [];
    }
  }

  Future<JoinResultDto> join(
    String tableId, {
    required String name,
    String password = '',
    int? seat,
    int? avatar,
    String? hat,
    // Signed in: the seat then belongs to that profile.
    String? accountToken,
  }) async {
    final json = await postJson('/api/tables/$tableId/join', {
      'name': name,
      'password': password,
      'seat': ?seat,
      'avatar': ?avatar,
      'hat': ?hat,
    }, token: accountToken);
    return JoinResultDto(
      token: json['player_token'] as String,
      playerId: json['player_id'] as String,
      seat: json['seat'] as int,
      name: json['name'] as String,
    );
  }

  Future<({String token, String name})> spectate(
    String tableId, {
    required String name,
    String password = '',
  }) async {
    final json = await postJson('/api/tables/$tableId/spectate', {
      'name': name,
      'password': password,
    });
    return (
      token: json['spectator_token'] as String,
      name: json['name'] as String,
    );
  }
}
