import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:agremate_admin/core/utils/app_logger.dart';
import 'package:agremate_admin/network_utils/app_end_points.dart';
import 'package:agremate_admin/network_utils/dio_client.dart';

class MediaUploadFile {
  final String fileName;
  final List<int> bytes;

  MediaUploadFile({required this.fileName, required this.bytes});
}

class MediaUploadService {
  static final Map<String, int> _categoryNumbers = {};

  Future<Map<String, dynamic>> uploadOne({
    required String documentCategory,
    String? id,
    String? folderId,
    required String fileName,
    required List<int> bytes,
    void Function(double fraction)? onSend,
    CancelToken? cancelToken,
  }) async {
    final docs = await upload(
      documentCategory: documentCategory,
      id: id,
      folderId: folderId,
      files: [MediaUploadFile(fileName: fileName, bytes: bytes)],
      onSend: onSend,
      cancelToken: cancelToken,
    );
    if (docs.isEmpty) {
      throw Exception('Still processing, check again shortly');
    }
    return docs.first;
  }

  Future<List<Map<String, dynamic>>> upload({
    required String documentCategory,
    String? id,
    String? folderId,
    required List<MediaUploadFile> files,
    void Function(double fraction)? onSend,
    CancelToken? cancelToken,
  }) async {
    final ready = <Map<String, dynamic>>[];
    for (var start = 0; start < files.length; start += 20) {
      var end = start + 20;
      if (end > files.length) end = files.length;
      final chunk = files.sublist(start, end);
      ready.addAll(await _uploadChunk(
        documentCategory: documentCategory,
        id: id,
        folderId: folderId,
        files: chunk,
        onSend: onSend,
        cancelToken: cancelToken,
      ));
    }
    return ready;
  }

  Future<List<Map<String, dynamic>>> _uploadChunk({
    required String documentCategory,
    String? id,
    String? folderId,
    required List<MediaUploadFile> files,
    void Function(double fraction)? onSend,
    CancelToken? cancelToken,
  }) async {
    _throwIfCancelled(cancelToken);
    List<Map<String, dynamic>> started;
    try {
      started = await _init(
        documentCategory: documentCategory,
        id: id,
        folderId: folderId,
        files: files,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw Exception('Upload cancelled');
      }
      final code = e.response?.statusCode;
      final message = _serverMessage(e, '');
      if (code == 404 || code == 405 || code == 501) {
        AppLogger.w('MediaUpload', 'init unavailable ($code), using UploadFiles');
        return _legacyUpload(
          documentCategory: documentCategory,
          id: id,
          files: files,
          onSend: onSend,
          cancelToken: cancelToken,
        );
      }
      throw Exception(
        'FAILED:${message.isEmpty ? 'Upload failed' : message}',
      );
    }

    final uploadedIds = <String>[];
    for (var i = 0; i < files.length; i++) {
      _throwIfCancelled(cancelToken);
      final file = files[i];
      var slot = i < started.length ? started[i] : <String, dynamic>{};
      var code = await _putFile(file, slot, onSend, cancelToken);
      if (code == 403) {
        final again = await _init(
          documentCategory: documentCategory,
          id: id,
          folderId: folderId,
          files: [file],
          cancelToken: cancelToken,
        );
        if (again.isNotEmpty) {
          slot = again.first;
          code = await _putFile(file, slot, onSend, cancelToken);
        }
      }
      if (code != 200 && code != 204) {
        AppLogger.w(
          'MediaUpload',
          'S3 PUT status=$code, using UploadFiles for this file',
        );
        return _legacyUpload(
          documentCategory: documentCategory,
          id: id,
          files: files,
          onSend: onSend,
          cancelToken: cancelToken,
        );
      }
      final uploadId = (slot['uploadId'] ?? '').toString();
      if (uploadId.isNotEmpty) {
        uploadedIds.add(uploadId);
      }
    }
    if (uploadedIds.isEmpty) {
      throw Exception('FAILED:Upload failed');
    }

    final completeError = await _complete(uploadedIds, cancelToken);
    return _waitUntilReady(uploadedIds, files, completeError, cancelToken);
  }

  Future<Map<String, String>> documentIdsByUploadId(List<String> uploadIds) async {
    final ids = uploadIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return {};
    try {
      final response = await _postIds(
        AppEndpoints.mediaUploadStatus,
        ids,
        null,
      );
      final data = response.data;
      final result = data is Map ? data['result'] : data;
      final items = result is List ? result.whereType<Map>() : const <Map>[];
      final out = <String, String>{};
      for (final raw in items) {
        final item = Map<String, dynamic>.from(raw);
        final uploadId = (item['uploadId'] ?? '').toString().trim();
        final doc = item['document'] ?? item['documentDetail'] ?? item['file'];
        var docId = '';
        if (doc is Map) {
          docId = (doc['id'] ?? doc['documentId'] ?? doc['documentDetailId'] ?? '')
              .toString()
              .trim();
        }
        if (docId.isEmpty) {
          docId = (item['documentId'] ?? item['documentDetailId'] ?? '')
              .toString()
              .trim();
        }
        if (uploadId.isEmpty || docId.isEmpty) continue;
        if (docId.toLowerCase() == uploadId.toLowerCase()) continue;
        out[uploadId.toLowerCase()] = docId;
      }
      return out;
    } catch (e) {
      AppLogger.w('MediaUpload', 'Temp image document lookup failed: $e');
      return {};
    }
  }

  Future<List<Map<String, dynamic>>> _init({
    required String documentCategory,
    String? id,
    String? folderId,
    required List<MediaUploadFile> files,
    CancelToken? cancelToken,
  }) async {
    final body = <String, dynamic>{
      'documentCategory': await _categoryForApi(documentCategory, cancelToken),
      'files': files
          .map((f) => {
                'fileName': f.fileName,
                'contentType': _contentType(f.fileName),
                'sizeBytes': f.bytes.length,
              })
          .toList(),
    };
    if (id != null && id.isNotEmpty) body['id'] = id;
    if (folderId != null && folderId.isNotEmpty) body['folderId'] = folderId;
    try {
      final response = await DioClient.instance.post(
        AppEndpoints.mediaUploadInit,
        data: body,
        cancelToken: cancelToken,
      );
      AppLogger.d('MediaUpload', 'init ok');
      return _resultList(response.data);
    } on DioException {
      rethrow;
    }
  }

  Future<int> _putFile(
    MediaUploadFile file,
    Map<String, dynamic> slot,
    void Function(double fraction)? onSend,
    CancelToken? cancelToken,
  ) async {
    final uploadUrl = (slot['uploadUrl'] ?? '').toString();
    final contentType =
        (slot['contentType'] ?? _contentType(file.fileName)).toString();
    if (uploadUrl.isEmpty) return 0;
    AppLogger.d('MediaUpload', 'PUT Content-Type: $contentType');
    _throwIfCancelled(cancelToken);
    final bytes = Uint8List.fromList(file.bytes);
    if (kIsWeb) {
      final code = await _putFileBrowser(
        uploadUrl,
        bytes,
        contentType,
        cancelToken,
      );
      AppLogger.d('MediaUpload', 'S3 PUT status=$code');
      if (code == 200 || code == 204) onSend?.call(1);
      return code;
    }
    final plain = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(minutes: 2),
      receiveTimeout: const Duration(seconds: 60),
    ));
    try {
      final response = await plain.put(
        uploadUrl,
        data: bytes,
        cancelToken: cancelToken,
        options: Options(
          headers: {'Content-Type': contentType},
          contentType: contentType,
          followRedirects: false,
          validateStatus: (code) => code != null && code < 500,
        ),
        onSendProgress: (sent, total) {
          if (onSend == null || total <= 0) return;
          onSend(sent / total);
        },
      );
      final code = response.statusCode ?? 0;
      AppLogger.d('MediaUpload', 'S3 PUT status=$code');
      if (code == 200 || code == 204) onSend?.call(1);
      return code;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) rethrow;
      AppLogger.w('MediaUpload', 'S3 PUT error: ${e.message}');
      return e.response?.statusCode ?? 0;
    }
  }

  Future<int> _putFileBrowser(
    String uploadUrl,
    Uint8List bytes,
    String contentType,
    CancelToken? cancelToken,
  ) async {
    final request = html.HttpRequest();
    final done = Completer<int>();
    void finish(int code) {
      if (!done.isCompleted) done.complete(code);
    }

    request
      ..open('PUT', uploadUrl)
      ..responseType = 'text';
    request.setRequestHeader('Content-Type', contentType);
    request.onLoadEnd.listen((_) => finish(request.status ?? 0));
    request.onError.listen((_) => finish(request.status ?? 0));
    request.onAbort.listen((_) => finish(0));

    StreamSubscription<DioException>? cancelSub;
    if (cancelToken != null) {
      cancelSub = cancelToken.whenCancel.asStream().listen((_) {
        request.abort();
      });
    }
    try {
      request.send(bytes);
      final code = await done.future;
      _throwIfCancelled(cancelToken);
      return code;
    } finally {
      await cancelSub?.cancel();
    }
  }

  void _throwIfCancelled(CancelToken? token) {
    if (token != null && token.isCancelled) {
      throw Exception('Upload cancelled');
    }
  }

  Future<Response<dynamic>> _postIds(
    String path,
    List<String> uploadIds,
    CancelToken? cancelToken,
  ) {
    return DioClient.instance.post(
      path,
      data: uploadIds,
      cancelToken: cancelToken,
      options: Options(
        contentType: Headers.jsonContentType,
        headers: {'Content-Type': 'application/json'},
      ),
    );
  }

  Future<String?> _complete(List<String> uploadIds, CancelToken? cancelToken) async {
    try {
      final response = await _postIds(
        AppEndpoints.mediaUploadComplete,
        uploadIds,
        cancelToken,
      );
      final data = response.data;
      if (data is Map && data['status'] == false) {
        final message = (data['message'] ?? '').toString();
        if (_notReadyYet(message)) return null;
        return message.isEmpty ? 'Upload failed' : message;
      }
      return null;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw Exception('Upload cancelled');
      }
      final message = _serverMessage(e, '');
      if (_notReadyYet(message)) return null;
      final code = e.response?.statusCode;
      if (code == 400 || code == 413) {
        return message.isEmpty ? 'Upload failed' : message;
      }
      return null;
    }
  }

  bool _notReadyYet(String message) {
    final text = message.toLowerCase();
    return text.contains('not found in storage') ||
        text.contains('still processing') ||
        text.contains('processing');
  }

  Future<List<Map<String, dynamic>>> _waitUntilReady(
    List<String> uploadIds,
    List<MediaUploadFile> files,
    String? completeError,
    CancelToken? cancelToken,
  ) async {
    final deadline = DateTime.now().add(const Duration(minutes: 3));
    final missingDeadline = DateTime.now().add(const Duration(seconds: 20));
    var retriedComplete = false;
    while (true) {
      _throwIfCancelled(cancelToken);
      Response<dynamic>? response;
      try {
        response = await _postIds(
          AppEndpoints.mediaUploadStatus,
          uploadIds,
          cancelToken,
        );
      } on DioException catch (e) {
        if (e.type == DioExceptionType.cancel) {
          throw Exception('Upload cancelled');
        }
        final code = e.response?.statusCode ?? 0;
        final message = _serverMessage(e, 'Upload failed');
        if (code == 415 || code == 400 || code == 413) {
          throw Exception('FAILED:${message.isEmpty ? 'Upload failed' : message}');
        }
        if (DateTime.now().isAfter(deadline)) {
          throw Exception('FAILED:Upload failed');
        }
        await Future.delayed(const Duration(seconds: 2));
        continue;
      }
      final data = response.data;
      final result = data is Map ? data['result'] : data;
      final items = result is List
          ? result.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : <Map<String, dynamic>>[];

      var waiting = false;
      var missingInStorage = false;
      var failedNow = false;
      final ready = <Map<String, dynamic>>[];
      final failed = <String>[];
      for (var i = 0; i < uploadIds.length; i++) {
        Map<String, dynamic>? item;
        for (final row in items) {
          if ((row['uploadId'] ?? '').toString() == uploadIds[i]) {
            item = row;
            break;
          }
        }
        item ??= i < items.length ? items[i] : null;
        final status = (item?['status'] ?? '').toString().toLowerCase();
        if (status == 'ready' || status == 'completed' || status == 'success') {
          final doc = item?['document'] ?? item?['documentDetail'] ?? item?['file'];
          if (doc is Map) {
            ready.add(Map<String, dynamic>.from(doc));
          } else if (item != null &&
              (item['id'] != null || item['fileName'] != null)) {
            ready.add(item);
          } else {
            waiting = true;
          }
        } else if (status == 'failed') {
          final error = (item?['error'] ?? item?['message'] ?? completeError ?? 'Upload failed')
              .toString()
              .trim();
          if (_notReadyYet(error)) {
            waiting = true;
            missingInStorage = true;
          } else {
            failedNow = true;
            failed.add(error.isEmpty ? 'Upload failed' : error);
          }
        } else {
          waiting = true;
          final error = (item?['error'] ?? item?['message'] ?? '').toString();
          if (_notReadyYet(error)) missingInStorage = true;
        }
      }

      if (items.isEmpty && data is Map && data['status'] == false) {
        final message = (data['message'] ?? '').toString();
        if (_notReadyYet(message)) {
          waiting = true;
          missingInStorage = true;
        } else if (message.isNotEmpty && completeError == null) {
          waiting = true;
        }
      }

      if (!waiting && failedNow) {
        throw Exception('FAILED:${failed.join('\n')}');
      }

      if (!waiting) {
        return ready;
      }

      if (missingInStorage && DateTime.now().isAfter(missingDeadline)) {
        throw Exception('FAILED:File not found in storage yet.');
      }
      if (DateTime.now().isAfter(deadline)) {
        throw Exception('FAILED:Still processing, check again shortly');
      }
      if (missingInStorage && !retriedComplete) {
        retriedComplete = true;
        await _complete(uploadIds, cancelToken);
      }
      await Future.delayed(const Duration(seconds: 2));
      _throwIfCancelled(cancelToken);
    }
  }

  Future<List<Map<String, dynamic>>> _legacyUpload({
    required String documentCategory,
    String? id,
    required List<MediaUploadFile> files,
    void Function(double fraction)? onSend,
    CancelToken? cancelToken,
  }) async {
    try {
      final form = FormData();
      final enumValue = await _categoryForApi(documentCategory, cancelToken);
      form.fields.add(MapEntry('documentCategory', '$enumValue'));
      form.fields.add(MapEntry('DocumentCategoryName', documentCategory));
      if (id != null && id.isNotEmpty) {
        form.fields.add(MapEntry('id', id));
      }
      for (final file in files) {
        form.files.add(MapEntry(
          'files',
          MultipartFile.fromBytes(file.bytes, filename: file.fileName),
        ));
      }
      final response = await DioClient.instance.post(
        AppEndpoints.uploadDoc,
        data: form,
        cancelToken: cancelToken,
        onSendProgress: (sent, total) {
          if (onSend == null || total <= 0) return;
          onSend(sent / total);
        },
      );
      final data = response.data;
      if (data is Map && data['status'] == false) {
        throw Exception('FAILED:${(data['message'] ?? 'Upload failed').toString()}');
      }
      dynamic result = data;
      var message = 'Document uploaded successfully';
      if (data is Map) {
        message = (data['message'] ?? message).toString();
        if (data['result'] != null) result = data['result'];
      }
      final list = _asUploadList(result);
      return list.map((map) {
        map['message'] = message;
        return map;
      }).toList();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw Exception('Upload cancelled');
      }
      final message = _serverMessage(e, 'Could not upload the file. Please try again.');
      throw Exception('FAILED:$message');
    }
  }

  List<Map<String, dynamic>> _resultList(dynamic data) {
    if (data is Map && data['status'] == false) {
      final message = (data['message'] ?? '').toString();
      if (!_notReadyYet(message) && message.isNotEmpty) {
        return [];
      }
    }
    final result = data is Map && data.containsKey('result') ? data['result'] : data;
    return _asUploadList(result);
  }

  List<Map<String, dynamic>> _asUploadList(dynamic result) {
    if (result is List) {
      return result
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (result is Map) {
      final map = Map<String, dynamic>.from(result);
      for (final key in ['uploads', 'files', 'items', 'data', 'documents']) {
        if (map[key] is List) return _asUploadList(map[key]);
      }
      if (map['uploadId'] != null ||
          map['uploadUrl'] != null ||
          map['id'] != null ||
          map['fileName'] != null) {
        return [map];
      }
    }
    return [];
  }

  Future<int> _categoryForApi(String value, CancelToken? cancelToken) async {
    final n = int.tryParse(value.trim());
    if (n != null) return n;
    await _loadCategoryNumbers(cancelToken);
    final direct = _categoryNumbers[value];
    if (direct != null) return direct;
    const fallbacks = {
      'PropertyImages': 2,
      'PropertyDocuments': 3,
      'PGRoomImages': 16,
      'TempPropertyUploads': 4,
    };
    final fallback = fallbacks[value];
    if (fallback != null) return fallback;
    throw Exception('FAILED:Unknown document category');
  }

  Future<void> _loadCategoryNumbers(CancelToken? cancelToken) async {
    if (_categoryNumbers.isNotEmpty) return;
    try {
      final response = await DioClient.instance.get(
        AppEndpoints.documentCategories,
        cancelToken: cancelToken,
      );
      final data = response.data;
      final raw = data is Map ? data['result'] : data;
      if (raw is! List) return;
      for (final item in raw) {
        if (item is! Map) continue;
        final key = (item['value'] ?? '').toString();
        final number = item['enumValue'];
        if (key.isEmpty || number is! num) continue;
        _categoryNumbers[key] = number.toInt();
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw Exception('Upload cancelled');
      }
    }
  }

  String _serverMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map) {
      if (data['message'] != null) {
        final message = data['message'].toString().trim();
        if (message.isNotEmpty) return message;
      }
      final errors = data['errors'];
      if (errors is Map) {
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }
          if (value != null && value.toString().trim().isNotEmpty) {
            return value.toString();
          }
        }
      }
      final title = (data['title'] ?? '').toString().trim();
      if (title.isNotEmpty) return title;
    }
    if (data is String && data.trim().isNotEmpty) return data.trim();
    return fallback;
  }

  String _contentType(String fileName) {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'pdf':
        return 'application/pdf';
      default:
        return 'application/octet-stream';
    }
  }
}
