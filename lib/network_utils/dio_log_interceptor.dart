import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:agremate_admin/core/utils/app_logger.dart';

class DioLogInterceptor extends Interceptor {
  static const _tag = 'HTTP';
  static const _startKey = '_log_start_ms';
  static const _maxBody = 1500;
  static const _secretParts = [
    'authorization',
    'password',
    'token',
    'secret',
    'otp',
    'session',
    'apikey',
    'mapskey',
    'mapbox',
    'signature',
    'credential',
    'signedurl',
    'presigned',
    'accesskey',
    'uploadurl',
  ];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startKey] = DateTime.now().millisecondsSinceEpoch;
    if (kDebugMode) {
      AppLogger.d(
        _tag,
        '--> ${options.method} ${_safeUri(options.uri)}\n'
        'headers: ${_mask(options.headers)}\n'
        'body: ${_body(options.data)}',
      );
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final o = response.requestOptions;
    if (kDebugMode) {
      AppLogger.i(
        _tag,
        '<-- ${response.statusCode} ${o.method} ${_safeUri(o.uri)} '
        '(${_ms(o)} ms)\n'
        'body: ${_body(response.data)}',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final o = err.requestOptions;
    if (!kDebugMode) {
      AppLogger.e(
        _tag,
        'x-- ${err.response?.statusCode ?? err.type.name} '
        '${o.method} ${_safePath(o)}',
      );
    } else {
      AppLogger.e(
        _tag,
        'x-- ${err.response?.statusCode ?? err.type.name} ${o.method} '
        '${_safeUri(o.uri)} (${_ms(o)} ms)\n'
        'message: ${err.message}\n'
        'response: ${_body(err.response?.data)}',
      );
    }
    handler.next(err);
  }

  int _ms(RequestOptions o) {
    final s = o.extra[_startKey];
    return s is int ? DateTime.now().millisecondsSinceEpoch - s : -1;
  }

  String _safePath(RequestOptions o) {
    final path = o.uri.path;
    if (path.contains('amazonaws.com') || path.contains('X-Amz-')) {
      return o.uri.host;
    }
    return path;
  }

  String _safeUri(Uri uri) {
    if (uri.queryParameters.isEmpty) return uri.toString();
    final q = <String, String>{};
    for (final e in uri.queryParameters.entries) {
      q[e.key] = _isSecretKey(e.key) ||
              e.key.toLowerCase().startsWith('x-amz')
          ? '***'
          : _redactString(e.value);
    }
    return uri.replace(queryParameters: q).toString();
  }

  String _body(dynamic data) {
    if (data == null) return '-';
    if (data is FormData) {
      return 'FormData(files: ${data.files.map((f) => f.key).toList()}, '
          'fields: ${data.fields.length})';
    }
    if (data is List<int>) return 'bytes(${data.length})';
    final s = _maskValue(data).toString();
    return s.length > _maxBody ? '${s.substring(0, _maxBody)}… (truncated)' : s;
  }

  dynamic _maskValue(dynamic v) {
    if (v is Map) return _mask(v);
    if (v is List) return v.map(_maskValue).toList();
    if (v is String) return _redactString(v);
    return v;
  }

  Map<String, dynamic> _mask(Map m) => {
        for (final e in m.entries)
          e.key.toString(): _isSecretKey(e.key.toString())
              ? '***'
              : _maskValue(e.value),
      };

  bool _isSecretKey(String key) {
    final k = key.toLowerCase().replaceAll('_', '').replaceAll('-', '');
    for (final p in _secretParts) {
      if (k.contains(p)) return true;
    }
    return false;
  }

  String _redactString(String s) {
    if (s.startsWith('eyJ') ||
        s.startsWith('pk.') ||
        s.startsWith('sk.') ||
        s.contains('mapbox.com')) {
      return '***';
    }
    final lower = s.toLowerCase();
    if (lower.contains('x-amz-') ||
        lower.contains('awsaccesskeyid') ||
        lower.contains('signature=') ||
        (lower.contains('amazonaws.com') && s.contains('?'))) {
      final i = s.indexOf('?');
      if (i > 0) return '${s.substring(0, i)}?***';
      return '***';
    }
    return s;
  }
}
