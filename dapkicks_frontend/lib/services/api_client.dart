import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

import '../config/api_config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client})
    : _client = client ?? http.Client(),
      _storage = const FlutterSecureStorage();

  static const _tokenKey = 'dapkicks.jwt';
  final http.Client _client;
  final FlutterSecureStorage _storage;
  String? _token;
  VoidCallback? onUnauthorized;

  Future<String?> readToken() async {
    _token ??= await _storage.read(key: _tokenKey);
    return _token;
  }

  Future<void> saveToken(String token) async {
    _token = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clearToken() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = ApiConfig.baseUrl.replaceFirst(RegExp(r'/$'), '');
    return Uri.parse('$base$path').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  Future<JsonMap> request(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool authorized = true,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (authorized) {
      final token = await readToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    http.Response response;
    try {
      final request = http.Request(method, _uri(path, query))
        ..headers.addAll(headers);
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 25));
      response = await http.Response.fromStream(streamed);
    } on SocketException {
      throw const ApiException(
        'Backend tidak dapat dihubungi. Periksa server dan alamat API.',
      );
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const ApiException('Koneksi ke backend gagal.');
    }

    return _decodeResponse(response, clearExpiredToken: authorized);
  }

  Future<JsonMap> uploadProduct({
    required String method,
    required int? productId,
    required Map<String, String> fields,
    XFile? image,
  }) async {
    Uint8List? imageBytes;
    if (image != null) {
      imageBytes = await image.readAsBytes();
      if (imageBytes.length > ApiConfig.maxImageBytes) {
        throw const ApiException('Ukuran gambar maksimal 5 MB.');
      }
    }
    final token = await readToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('Silakan login kembali.', statusCode: 401);
    }

    final path = productId == null ? '/products' : '/products/$productId';
    final request = http.MultipartRequest(method, _uri(path))
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Bearer $token'
      ..fields.addAll(fields);

    if (image != null && imageBytes != null) {
      final mediaType = _detectImageMediaType(image, imageBytes);
      final filename = image.name.trim().isNotEmpty
          ? image.name.trim()
          : 'product.${mediaType?.subtype ?? 'jpg'}';
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: filename,
          contentType: mediaType,
        ),
      );
    }

    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 90));
      final response = await http.Response.fromStream(streamed);
      return _decodeResponse(response, clearExpiredToken: true);
    } on SocketException {
      throw const ApiException(
        'Backend tidak dapat dihubungi. Periksa server dan alamat API.',
      );
    } on TimeoutException {
      throw const ApiException('Upload terlalu lama. Periksa koneksi lalu coba lagi.');
    } on http.ClientException {
      throw const ApiException('Upload gambar gagal terhubung ke backend.');
    }
  }

  MediaType? _detectImageMediaType(XFile image, Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return MediaType('image', 'jpeg');
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return MediaType('image', 'png');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return MediaType('image', 'webp');
    }

    final declaredMime = image.mimeType?.trim();
    if (declaredMime != null && declaredMime.contains('/')) {
      try {
        return MediaType.parse(declaredMime);
      } on FormatException {
        // Fall back to filename extension when browser/platform mimeType is malformed.
      }
    }

    final lowerName = image.name.toLowerCase();
    if (lowerName.endsWith('.jpg') || lowerName.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    }
    if (lowerName.endsWith('.png')) {
      return MediaType('image', 'png');
    }
    if (lowerName.endsWith('.webp')) {
      return MediaType('image', 'webp');
    }
    return null;
  }

  Future<JsonMap> _decodeResponse(
    http.Response response, {
    required bool clearExpiredToken,
  }) async {
    JsonMap envelope;
    try {
      envelope = jsonMap(jsonDecode(response.body));
    } on FormatException {
      throw const ApiException('Response backend tidak valid.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 && clearExpiredToken) {
        await clearToken();
        onUnauthorized?.call();
      }
      final message = envelope['message'] as String?;
      throw ApiException(
        message?.isNotEmpty == true ? message! : _statusMessage(response.statusCode),
        statusCode: response.statusCode,
      );
    }

    if (envelope['success'] != true) {
      throw const ApiException('Backend tidak dapat memproses permintaan.');
    }
    return jsonMap(envelope['data']);
  }

  String _statusMessage(int statusCode) {
    return switch (statusCode) {
      400 => 'Data yang dikirim tidak valid.',
      401 => 'Sesi login berakhir. Silakan login kembali.',
      403 => 'Akun ini tidak memiliki akses ke fitur tersebut.',
      404 => 'Data yang diminta tidak ditemukan.',
      409 => 'Permintaan bertentangan dengan data saat ini.',
      413 => 'Ukuran gambar melebihi batas.',
      422 => 'Periksa kembali data yang dimasukkan.',
      >= 500 => 'Terjadi gangguan pada server.',
      _ => 'Permintaan gagal (HTTP $statusCode).',
    };
  }

  void close() => _client.close();
}
