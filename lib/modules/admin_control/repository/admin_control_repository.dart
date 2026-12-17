import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:agremate_admin/network_utils/dio_client.dart';
import 'package:agremate_admin/network_utils/app_end_points.dart';
import 'package:agremate_admin/core/utils/app_logger.dart';

class AdminControlRepository {
  Future<bool> getLandlordContactAccess() async {
    AppLogger.i('AdminControlRepository', 'getLandlordContactAccess');
    try {
      final response = await DioClient.instance.get(
        AppEndpoints.landlordContactAccessStatus,
      );
      final data = response.data;
      if (data is Map && data['status'] == false) {
        throw Exception(
          data['message'] ?? 'Failed to load landlord contact access',
        );
      }
      final result = data is Map ? data['result'] : null;
      if (result is Map && result['isActive'] is bool) {
        return result['isActive'] as bool;
      }
      return false;
    } on DioException catch (e) {
      final body = e.response?.data;
      throw Exception(body is Map && body['message'] != null
          ? body['message'].toString()
          : 'Failed to load landlord contact access');
    }
  }

  Future<Map<String, dynamic>> setLandlordContactAccess(bool isActive) async {
    AppLogger.i('AdminControlRepository', 'setLandlordContactAccess isActive=$isActive');
    try {
      final response = await DioClient.instance.patch(
        AppEndpoints.landlordContactAccessStatus,
        data: {'isActive': isActive},
      );
      final data = response.data;
      if (data is Map && data['status'] == false) {
        throw Exception(data['message'] ?? 'Failed to update landlord contact access');
      }
      if (data is Map) return Map<String, dynamic>.from(data);
      return {'status': true, 'result': {'isActive': isActive}};
    } on DioException catch (e) {
      final body = e.response?.data;
      throw Exception(body is Map && body['message'] != null
          ? body['message'].toString()
          : 'Failed to update landlord contact access');
    }
  }

  Future<Map<String, dynamic>> createArticle({
    required String title,
    required String description,
    String? category,
    String? tags,
    String? sourceName,
    String? sourceLogoUrl,
    bool isTrending = false,
    bool isSourceVerified = false,
    Uint8List? imageBytes,
    String? imageName,
    String? publishedAt,
  }) async {
    AppLogger.i('AdminControlRepository', 'createArticle started');
    try {
      final formData = FormData();
      formData.fields.addAll([
        MapEntry('Title', title),
        MapEntry('Description', description),
        MapEntry('Category', category ?? ''),
        MapEntry('Tags', tags ?? ''),
        MapEntry('SourceName', sourceName ?? ''),
        MapEntry('SourceLogoUrl', sourceLogoUrl ?? ''),
        MapEntry('IsTrending', isTrending.toString()),
        MapEntry('IsSourceVerified', isSourceVerified.toString()),
        MapEntry('PublishedAt', publishedAt ?? DateTime.now().toUtc().toIso8601String()),
      ]);

      if (imageBytes != null && imageBytes.isNotEmpty) {
        final fileName = imageName ?? 'image.jpg';
        formData.files.add(MapEntry(
          'heroImage',
          MultipartFile.fromBytes(imageBytes, filename: fileName),
        ));
        formData.files.add(MapEntry(
          'thumbnailImage',
          MultipartFile.fromBytes(imageBytes, filename: fileName),
        ));
      }

      final response = await DioClient.instance.post(
        AppEndpoints.createArticle,
        data: formData,
      );

      final data = response.data;
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (data is Map && data['status'] == false) {
          throw Exception(data['message'] ?? 'Failed to create article');
        }
        return data is Map ? Map<String, dynamic>.from(data) : {};
      }
      throw Exception(data is Map
          ? (data['message'] ?? 'Failed to create article')
          : 'Status code: ${response.statusCode}');
    } catch (e, stack) {
      AppLogger.e('AdminControlRepository', 'createArticle failed', e, stack);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> grantArticleAccess({
    required String phoneNumber,
    String? userId,
    bool grant = true,
  }) async {
    AppLogger.i('AdminControlRepository', 'grantArticleAccess started for $phoneNumber');
    try {
      final body = <String, dynamic>{
        'phoneNumber': phoneNumber,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        'grant': grant,
      };

      final response = await DioClient.instance.post(
        AppEndpoints.articleGrantAccess,
        data: body,
      );

      final data = response.data;
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (data is Map && data['status'] == false) {
          throw Exception(data['message'] ?? 'Failed to grant access');
        }
        return data is Map ? Map<String, dynamic>.from(data) : {};
      }
      throw Exception(data is Map
          ? (data['message'] ?? 'Failed to grant access')
          : 'Status code: ${response.statusCode}');
    } catch (e, stack) {
      AppLogger.e('AdminControlRepository', 'grantArticleAccess failed', e, stack);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getArticleAccessUsers() async {
    AppLogger.i('AdminControlRepository', 'getArticleAccessUsers');
    try {
      final response = await DioClient.instance.get(
        AppEndpoints.articleAccessUsers,
      );
      final data = response.data;
      if (data is Map && data['status'] == false) {
        throw Exception(data['message'] ?? 'Failed to load article access users');
      }
      final result = data is Map ? data['result'] : null;
      final users = result is Map ? result['users'] : null;
      if (users is! List) return [];
      return users
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } on DioException catch (e) {
      final body = e.response?.data;
      throw Exception(body is Map && body['message'] != null
          ? body['message'].toString()
          : 'Failed to load article access users');
    }
  }

  String _apiMessage(dynamic body, String fallback) {
    if (body is Map && body['message'] != null) {
      return body['message'].toString();
    }
    return fallback;
  }

  dynamic _apiData(dynamic body) {
    if (body is Map && body['data'] != null) return body['data'];
    if (body is Map && body['result'] != null) return body['result'];
    return body;
  }

  void _throwIfFailed(dynamic body, String fallback) {
    if (body is Map && (body['success'] == false || body['status'] == false)) {
      throw Exception(_apiMessage(body, fallback));
    }
  }

  Future<Map<String, dynamic>> sendBroadcast({
    required String title,
    required String body,
    String type = 'BROADCAST',
    int audience = 0,
    int platform = 0,
    bool saveInApp = true,
    String? actionUrl,
    Map<String, String>? extraData,
  }) async {
    AppLogger.i('AdminControlRepository', 'sendBroadcast');
    final payload = <String, dynamic>{
      'title': title,
      'body': body,
      'type': type.isEmpty ? 'BROADCAST' : type,
      'audience': audience,
      'platform': platform,
      'saveInApp': saveInApp,
    };
    if (actionUrl != null && actionUrl.trim().isNotEmpty) {
      payload['actionUrl'] = actionUrl.trim();
    }
    if (extraData != null && extraData.isNotEmpty) {
      payload['extraData'] = extraData;
    }
    try {
      final response = await DioClient.instance.post(
        AppEndpoints.broadcast,
        data: payload,
      );
      final data = response.data;
      final code = response.statusCode ?? 0;
      if (code != 200 && code != 202) {
        throw Exception(_apiMessage(data, 'Failed to send broadcast'));
      }
      _throwIfFailed(data, 'Failed to send broadcast');
      final result = _apiData(data);
      return result is Map ? Map<String, dynamic>.from(result) : {};
    } on DioException catch (e) {
      throw Exception(_broadcastError(e, 'Failed to send broadcast'));
    }
  }

  Future<Map<String, dynamic>> getBroadcasts({
    int pageNumber = 1,
    int pageSize = 10,
  }) async {
    AppLogger.i('AdminControlRepository', 'getBroadcasts page=$pageNumber');
    try {
      final response = await DioClient.instance.get(
        AppEndpoints.broadcast,
        queryParameters: {
          'pageNumber': pageNumber,
          'pageSize': pageSize,
        },
      );
      final data = response.data;
      _throwIfFailed(data, 'Failed to load broadcasts');
      final result = _apiData(data);
      final items = result is Map ? result['items'] : null;
      final list = <Map<String, dynamic>>[];
      if (items is List) {
        for (final item in items) {
          if (item is Map) list.add(Map<String, dynamic>.from(item));
        }
      }
      final total = result is Map ? result['totalCount'] : list.length;
      final page = result is Map ? result['pageNumber'] : pageNumber;
      return {
        'items': list,
        'totalCount': total is int ? total : int.tryParse('$total') ?? list.length,
        'pageNumber': page is int ? page : int.tryParse('$page') ?? pageNumber,
      };
    } on DioException catch (e) {
      throw Exception(_broadcastError(e, 'Failed to load broadcasts'));
    }
  }

  Future<Map<String, dynamic>> getBroadcast(String id) async {
    AppLogger.i('AdminControlRepository', 'getBroadcast $id');
    try {
      final response = await DioClient.instance.get(
        AppEndpoints.broadcastById(id),
      );
      final data = response.data;
      _throwIfFailed(data, 'Failed to load broadcast');
      final result = _apiData(data);
      if (result is Map) return Map<String, dynamic>.from(result);
      return {};
    } on DioException catch (e) {
      throw Exception(_broadcastError(e, 'Failed to load broadcast'));
    }
  }

  Future<List<Map<String, dynamic>>> getRolePermissions() async {
    AppLogger.i('AdminControlRepository', 'getRolePermissions');
    try {
      final response = await DioClient.instance.get(
        AppEndpoints.rolePermissions,
      );
      final data = response.data;
      _throwIfFailed(data, 'Failed to load role permissions');
      return _parseRolePermissions(_apiData(data));
    } on DioException catch (e) {
      throw Exception(
        _apiMessage(e.response?.data, 'Failed to load role permissions'),
      );
    }
  }

  Future<void> updateRolePermissions({
    required String roleName,
    required String permissionKey,
    required bool isAllowed,
  }) async {
    AppLogger.i(
      'AdminControlRepository',
      'updateRolePermissions role=$roleName key=$permissionKey allowed=$isAllowed',
    );
    try {
      final response = await DioClient.instance.patch(
        AppEndpoints.rolePermissions,
        data: {
          'roleName': roleName,
          'permissions': [
            {'permissionKey': permissionKey, 'isAllowed': isAllowed},
          ],
        },
      );
      _throwIfFailed(response.data, 'Failed to update role permissions');
    } on DioException catch (e) {
      throw Exception(
        _apiMessage(e.response?.data, 'Failed to update role permissions'),
      );
    }
  }

  List<Map<String, dynamic>> _parseRolePermissions(dynamic raw) {
    List list = const [];
    if (raw is List) {
      list = raw;
    } else if (raw is Map) {
      for (final key in ['roles', 'items', 'data', 'result']) {
        final v = raw[key];
        if (v is List) {
          list = v;
          break;
        }
      }
    }
    final out = <Map<String, dynamic>>[];
    for (final item in list) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final name = (map['roleName'] ??
              map['role'] ??
              map['name'] ??
              '')
          .toString()
          .trim();
      if (name.isEmpty) continue;
      final permsRaw = map['permissions'] ?? map['items'] ?? const [];
      final permissions = <Map<String, dynamic>>[];
      if (permsRaw is List) {
        for (final p in permsRaw) {
          if (p is! Map) continue;
          final pm = Map<String, dynamic>.from(p);
          final key = (pm['permissionKey'] ?? pm['key'] ?? '').toString().trim();
          if (key.isEmpty) continue;
          permissions.add({
            'permissionKey': key,
            'module': (pm['module'] ?? '').toString(),
            'action': (pm['action'] ?? '').toString(),
            'description': (pm['description'] ?? '').toString(),
            'isAllowed': pm['isAllowed'] == true,
          });
        }
      }
      out.add({
        'roleName': name,
        'isRoot': map['isRoot'] == true,
        'permissions': permissions,
      });
    }
    return out;
  }

  String _broadcastError(DioException e, String fallback) {
    if (e.response?.statusCode == 404) {
      return 'Broadcast is not available on this server yet.';
    }
    return _apiMessage(e.response?.data, fallback);
  }
}
