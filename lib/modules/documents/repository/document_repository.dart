import 'package:agremate_admin/network_utils/dio_client.dart';
import 'package:agremate_admin/network_utils/app_end_points.dart';
import 'package:agremate_admin/network_utils/media_upload_service.dart';
import 'package:agremate_admin/modules/documents/model/document_model.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import '../model/document_category.dart';

class DocumentRepository {
  Future<List<DocumentModel>> getAllDocuments() async {
    try {
      final response = await DioClient.instance.get(AppEndpoints.allDocuments);

      final List<dynamic> result;
      if (response.data is List) {
        result = response.data as List<dynamic>;
      } else if (response.data is Map && response.data['result'] != null) {
        result = response.data['result'] is List
            ? response.data['result'] as List<dynamic>
            : [response.data['result']];
      } else if (response.data is Map) {
        return [DocumentModel.fromJson(response.data as Map<String, dynamic>)];
      } else {
        result = [];
      }

      return result
          .map((json) => DocumentModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DocumentModel>> getPropertyDocuments(String propertyId) async {
    try {
      final response = await DioClient.instance.get(
        AppEndpoints.getPropertyDocumentByPropertyId,
        queryParameters: {'propertyId': propertyId},
      );
      final result = _documentList(response.data);
      return result
          .whereType<Map>()
          .map((json) => DocumentModel.fromPropertyDocumentApi(
              Map<String, dynamic>.from(json)))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  List<dynamic> _documentList(dynamic data) {
    if (data is List) return data;
    if (data is! Map) return [];
    if (data['result'] != null && !identical(data['result'], data)) {
      final nested = _documentList(data['result']);
      if (nested.isNotEmpty) return nested;
    }
    for (final key in [
      'documents',
      'propertyDocuments',
      'items',
      'data',
      'files',
    ]) {
      if (data[key] is List) return data[key] as List;
    }
    if (data['documentDetail'] is Map ||
        data['fileName'] != null ||
        data['documentName'] != null ||
        data['name'] != null) {
      return [data];
    }
    return [];
  }

  Future<List<DocumentCategory>> getDocumentCategories() async {
    try {
      final response =
      await DioClient.instance.get(AppEndpoints.documentCategories);
      final data = response.data;

      if (data is Map && data['status'] == false) {
        throw Exception(data['message'] ?? 'Failed to load categories');
      }

      final raw = data is Map ? data['result'] : data;
      if (raw is! List) return [];

      return raw
          .whereType<Map>()
          .map((e) => DocumentCategory.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      throw Exception(_dioMessage(e, 'Failed to load categories'));
    }
  }

  Future<List<DocumentEntity>> getEntitiesByCategory(int category) async {
    try {
      final items = <DocumentEntity>[];
      var page = 1;
      const pageSize = 100;
      while (page <= 20) {
        final response = await DioClient.instance.get(
          AppEndpoints.entitiesByCategory,
          queryParameters: {
            'category': category,
            'page': page,
            'pageSize': pageSize,
          },
        );
        final data = response.data;
        if (data is Map && data['status'] == false) {
          throw Exception(data['message'] ?? 'Failed to load entities');
        }
        final raw = data is Map ? data['result'] : data;
        final list = raw is List
            ? raw
            : raw is Map
                ? (raw['items'] ?? raw['data'] ?? raw['entities'] ?? const [])
                : const [];
        if (list is! List) break;
        final pageItems = list
            .whereType<Map>()
            .map((e) => DocumentEntity.fromJson(Map<String, dynamic>.from(e)))
            .where((e) => e.id.isNotEmpty)
            .toList();
        items.addAll(pageItems);
        if (pageItems.length < pageSize) break;
        page++;
      }
      return items;
    } on DioException catch (e) {
      throw Exception(_dioMessage(e, 'Failed to load entities'));
    }
  }

  Future<Map<String, dynamic>?> uploadDocument({
    required String? propertyId,
    required int category,
    required PlatformFile file,
    required String fileName,
    CancelToken? cancelToken,
  }) async {
    final bytes = await _readBytes(file);
    if (bytes == null) throw Exception('Could not read the selected file.');
    final uploaded = await MediaUploadService().uploadOne(
      documentCategory: '$category',
      id: propertyId,
      fileName: fileName,
      bytes: bytes,
      cancelToken: cancelToken,
    );
    final hasFile = (uploaded['id'] ??
            uploaded['documentId'] ??
            uploaded['documentDetailId'] ??
            uploaded['fileName'] ??
            uploaded['originalUrl'] ??
            uploaded['absolutePath'] ??
            '')
        .toString()
        .trim()
        .isNotEmpty;
    if (!hasFile) {
      throw Exception('FAILED:Upload failed');
    }
    return <String, dynamic>{
      ...uploaded,
      'message': (uploaded['message'] ?? 'Document uploaded successfully').toString(),
    };
  }

  String _dioMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    final code = e.response?.statusCode;
    if (code != null) return '$fallback ($code)';
    return fallback;
  }

  Future<List<int>?> _readBytes(PlatformFile file) async {
    final f = file as dynamic;
    try {
      final b = await f.xFile.readAsBytes();
      if (b != null) return List<int>.from(b);
    } catch (_) {}
    try {
      final chunks = <int>[];
      await for (final c in (f.readStream as Stream<List<int>>)) {
        chunks.addAll(c);
      }
      if (chunks.isNotEmpty) return chunks;
    } catch (_) {}
    return null;
  }

  Future<String> softDeleteDocument(List<String> ids) async {
    Object? lastError;
    for (final id in ids) {
      try {
        final response = await DioClient.instance
            .delete(AppEndpoints.deleteDocument(id));
        final data = response.data;
        if (data is Map && data['status'] == true) {
          return (data['message'] ?? 'Document deleted successfully')
              .toString();
        }
        lastError = Exception(
          data is Map ? (data['message'] ?? 'Delete failed') : 'Delete failed',
        );
      } on DioException catch (e) {
        final data = e.response?.data;
        lastError = Exception(
          data is Map && data['message'] != null
              ? data['message'].toString()
              : (e.message ?? 'Delete failed'),
        );
        if (e.response?.statusCode != 404) throw lastError;
      }
    }
    throw lastError ?? Exception('Delete failed');
  }
}
