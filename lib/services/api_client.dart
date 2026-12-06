import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class UserSession {
  const UserSession({
    required this.token,
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
  });

  final String token;
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String role;

  factory UserSession.fromJson(Map<String, dynamic> json) {
    final user = Map<String, dynamic>.from(json['user'] as Map);
    final role = user['role'] as String;
    if (role != 'apprenant' && role != 'administrateur') {
      throw const ApiException('Rôle utilisateur invalide reçu du serveur.');
    }
    return UserSession(
      token: json['token'] as String,
      id: int.parse(user['id'].toString()),
      firstName: user['first_name'] as String,
      lastName: user['last_name'] as String,
      email: user['email'] as String,
      role: role,
    );
  }
}

class Formation {
  const Formation({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.level,
    required this.durationHours,
    required this.status,
  });

  final int id;
  final String title;
  final String description;
  final String category;
  final String level;
  final double durationHours;
  final String status;

  factory Formation.fromJson(Map<String, dynamic> json) => Formation(
    id: int.parse(json['id'].toString()),
    title: json['title'] as String,
    description: json['description'] as String,
    category: json['category'] as String,
    level: json['level'] as String,
    durationHours: double.parse(json['duration_hours'].toString()),
    status: json['status'] as String,
  );
}

class Exam {
  const Exam({
    required this.id,
    required this.formationTitle,
    required this.title,
    required this.passingScore,
    required this.durationMinutes,
    required this.maxAttempts,
    required this.questionCount,
    required this.status,
  });

  final int id;
  final String formationTitle;
  final String title;
  final double passingScore;
  final int durationMinutes;
  final int maxAttempts;
  final int questionCount;
  final String status;

  factory Exam.fromJson(Map<String, dynamic> json) => Exam(
    id: int.parse(json['id'].toString()),
    formationTitle: json['formation_title'] as String,
    title: json['title'] as String,
    passingScore: double.parse(json['passing_score'].toString()),
    durationMinutes: int.parse(json['duration_minutes'].toString()),
    maxAttempts: int.parse(json['max_attempts'].toString()),
    questionCount: (json['questions'] as List<Object?>).length,
    status: json['status'] as String,
  );
}

class Course {
  const Course({
    required this.id,
    required this.formationId,
    required this.formationTitle,
    required this.title,
    required this.contentType,
    required this.content,
    required this.durationMinutes,
    required this.position,
    required this.status,
  });

  final int id;
  final int formationId;
  final String formationTitle;
  final String title;
  final String contentType;
  final String content;
  final int durationMinutes;
  final int position;
  final String status;

  factory Course.fromJson(Map<String, dynamic> json) => Course(
    id: int.parse(json['id'].toString()),
    formationId: int.parse(json['formation_id'].toString()),
    formationTitle: json['formation_title'] as String,
    title: json['title'] as String,
    contentType: json['content_type'] as String,
    content: json['content'] as String,
    durationMinutes: int.parse(json['duration_minutes'].toString()),
    position: int.parse(json['position'].toString()),
    status: json['status'] as String,
  );

  Map<String, Object> toJson() => {
    'formation_id': formationId,
    'title': title,
    'content_type': contentType,
    'content': content,
    'duration_minutes': durationMinutes,
    'position': position,
    'status': status,
  };
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(client.close);
  return client;
});

class ApiClient {
  ApiClient({Uri? baseUri, http.Client? client})
    : _baseUri =
          baseUri ??
          Uri.parse(
            const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'http://10.0.2.2:8000/api/',
            ),
          ),
      _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;

  void close() => _client.close();

  Future<UserSession> login(String email, String password) async {
    final response = await _request(
      'POST',
      'auth/login',
      body: {'email': email, 'password': password},
    );
    return UserSession.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<UserSession> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final response = await _request(
      'POST',
      'auth/register',
      body: {
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'password': password,
      },
    );
    return UserSession.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> logout(String token) async {
    await _request('POST', 'auth/logout', token: token);
  }

  Future<List<Formation>> listFormations(String token) async {
    final response = await _request('GET', 'formations', token: token);
    return (response as List<Object?>)
        .map(
          (item) => Formation.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<List<Exam>> listExams(String token) async {
    final response = await _request('GET', 'exams', token: token);
    return (response as List<Object?>)
        .map((item) => Exam.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<int> createFormation(
    String token, {
    required String title,
    required String description,
    required String category,
    required String level,
    required double durationHours,
    required String status,
  }) async {
    final response = await _request(
      'POST',
      'formations',
      token: token,
      body: {
        'title': title,
        'description': description,
        'category': category,
        'level': level,
        'duration_hours': durationHours,
        'status': status,
      },
    );
    return int.parse((response as Map<String, dynamic>)['id'].toString());
  }

  Future<List<Course>> listCourses(String token) async {
    final response = await _request('GET', 'courses', token: token);
    return (response as List<Object?>)
        .map((item) => Course.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<int> createCourse(
    String token, {
    required int formationId,
    required String title,
    required String contentType,
    required String content,
    required int durationMinutes,
    required int position,
    required String status,
  }) async {
    final response = await _request(
      'POST',
      'courses',
      token: token,
      body: {
        'formation_id': formationId,
        'title': title,
        'content_type': contentType,
        'content': content,
        'duration_minutes': durationMinutes,
        'position': position,
        'status': status,
      },
    );
    return int.parse((response as Map<String, dynamic>)['id'].toString());
  }

  Future<void> updateCourse(String token, Course course) async {
    await _request(
      'PUT',
      'courses/${course.id}',
      token: token,
      body: course.toJson(),
    );
  }

  Future<void> deleteCourse(String token, int id) async {
    await _request('DELETE', 'courses/$id', token: token);
  }

  Future<int> createExam(
    String token, {
    required int formationId,
    required String title,
    required double passingScore,
    required int durationMinutes,
    required int maxAttempts,
    required List<Map<String, Object>> questions,
    required String status,
  }) async {
    final response = await _request(
      'POST',
      'exams',
      token: token,
      body: {
        'formation_id': formationId,
        'title': title,
        'passing_score': passingScore,
        'duration_minutes': durationMinutes,
        'max_attempts': maxAttempts,
        'questions': questions,
        'status': status,
      },
    );
    return int.parse((response as Map<String, dynamic>)['id'].toString());
  }

  Future<Object?> _request(
    String method,
    String path, {
    String? token,
    Map<String, Object>? body,
  }) async {
    final request = http.Request(method, _baseUri.resolve(path))
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    late final http.StreamedResponse streamedResponse;
    try {
      streamedResponse = await _client.send(request);
    } on http.ClientException {
      throw const ApiException(
        'Impossible de joindre le serveur local. Vérifiez que PHP et MySQL sont démarrés.',
      );
    }
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 204 || response.body.isEmpty) return null;

    late final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const ApiException('Réponse invalide reçue du serveur.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? decoded['error'] as String? ?? 'La requête a échoué.'
          : 'La requête a échoué.';
      throw ApiException(message);
    }
    return decoded;
  }
}
