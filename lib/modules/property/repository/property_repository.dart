import 'dart:convert';
import 'package:get/get.dart';
import 'package:agremate_admin/network_utils/dio_client.dart';
import 'package:agremate_admin/network_utils/app_end_points.dart';
import 'package:agremate_admin/network_utils/media_upload_service.dart';
import 'package:agremate_admin/modules/auth/controller/auth_controller.dart';
import 'package:agremate_admin/modules/property/model/property_model.dart';
import 'package:agremate_admin/modules/property/model/property_stats_model.dart';
import 'package:agremate_admin/modules/property/model/landlord_model.dart';
import 'package:agremate_admin/modules/tenant/model/tenant_model.dart';
import 'package:agremate_admin/modules/tenant/model/tenant_details_model.dart';
import 'package:dio/dio.dart' as dio;
import 'package:agremate_admin/modules/property/view/components/add_property_panel.dart'
    show PickedFile;
import '../model/amenity_model.dart';
import 'package:agremate_admin/core/enums/property_kind.dart';
import 'package:agremate_admin/core/utils/app_logger.dart';
import 'package:agremate_admin/core/utils/identity_ids.dart';
import 'package:agremate_admin/core/widgets/app_toast.dart';
import 'package:get_storage/get_storage.dart';

class PropertyRepository {
  static const _imageDocKey = 'agremate_temp_image_doc_ids';
  static final Map<String, String> _imageDocIds = {};
  static var _imageDocIdsLoaded = false;
  Future<List<PropertyModel>> getAllProperties({String? category}) async {
    try {
      if (category != null && category.isNotEmpty) {
        final endpoint =
            '${AppEndpoints.adminDashboardProperties}?category=$category';
        final properties = await _fetchPropertyList(endpoint);
        return _scopeForCurrentUser(properties);
      }

      try {
        final properties =
            await _fetchPropertyList(AppEndpoints.adminDashboardProperties);
        if (properties.isNotEmpty) {
          final scoped = await _scopeForCurrentUser(properties);
          _applyLoggedInLandlordName(scoped);
          return scoped;
        }
      } catch (e) {
        AppLogger.w('PropertyRepository',
            'Fetch without category failed, falling back to category queries: $e');
      }

      final residentialList = await _fetchPropertyListSafely(
          '${AppEndpoints.adminDashboardProperties}?category=Residential');
      final pgList = await _fetchPropertyListSafely(
          '${AppEndpoints.adminDashboardProperties}?category=PG');

      final combinedMap = <String, PropertyModel>{};
      for (final p in [...residentialList, ...pgList]) {
        combinedMap[p.id] = p;
      }
      final scoped = await _scopeForCurrentUser(combinedMap.values.toList());
      _applyLoggedInLandlordName(scoped);
      return scoped;
    } catch (e, stack) {
      AppLogger.e('PropertyRepository', 'getAllProperties failed', e, stack);
      rethrow;
    }
  }

  Future<void> _hydrateIdentity(AuthController auth) async {
    if (auth.userPhone.value.trim().isEmpty &&
        auth.phoneNumber.value.trim().isNotEmpty) {
      auth.userPhone.value = auth.phoneNumber.value.trim();
    }
    auth.persistIdentity();
  }

  Future<void> _hydrateIdentityFromUserApis(AuthController auth) async {
    void absorb(dynamic node, [int depth = 0]) {
      if (node is! Map || depth > 3) return;
      for (final key in ['id', 'userId', 'landlordId', 'tenantId', 'agremateId']) {
        auth.rememberIdentityId(node[key]?.toString());
      }
      final phone = (node['phoneNumber'] ?? node['phone'] ?? node['mobile'])
          ?.toString()
          .trim();
      if ((phone ?? '').isNotEmpty && auth.userPhone.value.trim().isEmpty) {
        auth.userPhone.value = phone!;
      }
      final name = (node['fullName'] ?? node['name'])?.toString().trim();
      if ((name ?? '').isNotEmpty && auth.userName.value.trim().isEmpty) {
        auth.userName.value = name!;
      }
      final email = node['email']?.toString().trim();
      if ((email ?? '').isNotEmpty && auth.userEmail.value.trim().isEmpty) {
        auth.userEmail.value = email!;
      }
      absorb(node['user'], depth + 1);
      absorb(node['users'], depth + 1);
      absorb(node['userInfo'], depth + 1);
      absorb(node['userRole'], depth + 1);
      absorb(node['role'], depth + 1);
    }

    Future<void> absorbEndpoint(String endpoint) async {
      try {
        final response = await DioClient.instance.get(endpoint);
        dynamic data = response.data;
        if (data is Map && data['result'] != null) data = data['result'];
        absorb(data);
      } catch (e) {
        AppLogger.w(
          'PropertyRepository',
          'Identity hydrate failed for $endpoint: $e',
        );
      }
    }

    await absorbEndpoint(AppEndpoints.currentUserDetails);
    await absorbEndpoint(AppEndpoints.userBootstrap);
    auth.persistIdentity();
  }

  Future<List<PropertyModel>> _fetchTokenScopedProperties() async {
    final combined = <String, PropertyModel>{};
    var fallbackIndex = 0;
    void addAll(List<PropertyModel> list) {
      for (final p in list) {
        if (p.id.isNotEmpty) {
          combined[p.id] = p;
        } else {
          combined['anon-$fallbackIndex'] = p;
          fallbackIndex++;
        }
      }
    }

    addAll(await _fetchPropertyListSafely(AppEndpoints.getMyPropertyList));
    addAll(await _fetchPropertyListSafely(AppEndpoints.currentUserDetails));
    addAll(await _fetchPropertyListSafely(AppEndpoints.landlordDetails));
    return combined.values.toList();
  }

  Future<List<PropertyModel>> _scopeForCurrentUser(
    List<PropertyModel> properties,
  ) async {
    if (!Get.isRegistered<AuthController>()) return properties;
    final auth = Get.find<AuthController>();
    if (!auth.isRestrictedRole) return properties;

    await _hydrateIdentity(auth);
    var filtered = _filterForCurrentUser(properties, auth);
    AppLogger.i(
      'PropertyRepository',
      'Role filter role=${auth.role.value} in=${properties.length} out=${filtered.length} ids=${auth.identityIds.length}',
    );
    if (filtered.isNotEmpty) {
      _applyLoggedInLandlordName(filtered);
      return filtered;
    }

    await _hydrateIdentityFromUserApis(auth);
    filtered = _filterForCurrentUser(properties, auth);
    if (filtered.isNotEmpty) {
      _applyLoggedInLandlordName(filtered);
      return filtered;
    }

    if (auth.isLandlord) {
      try {
        final response =
            await DioClient.instance.get(AppEndpoints.allLandlordDetails);
        final raw = _extractList(response.data);
        final linkedIds = <String>{};
        for (final row in raw.whereType<Map>()) {
          final map = Map<String, dynamic>.from(row);
          final landlord = LandlordModel.fromJson(map);
          final userId = (map['userId'] ?? map['id'] ?? landlord.id).toString();
          if (_matchesLoggedInUser(
            auth,
            [userId, landlord.id, landlord.userId],
            landlord.phone,
          )) {
            for (final p in landlord.properties) {
              if (p.id.isNotEmpty) linkedIds.add(p.id);
            }
          }
        }
        if (linkedIds.isNotEmpty) {
          final matched =
              properties.where((p) => linkedIds.contains(p.id)).toList();
          if (matched.isNotEmpty) {
            AppLogger.i(
              'PropertyRepository',
              'Landlord fallback via landlord.properties count=${matched.length}',
            );
            _applyLoggedInLandlordName(matched);
            return matched;
          }
        }
      } catch (e) {
        AppLogger.w(
          'PropertyRepository',
          'Landlord fallback via landlords failed: $e',
        );
      }
    }

    if (auth.isTenant) {
      try {
        final response = await DioClient.instance.get(AppEndpoints.allTenants);
        final raw = _extractList(response.data);
        final linkedIds = <String>{};
        for (final row in raw.whereType<Map>()) {
          final map = Map<String, dynamic>.from(row);
          final tenant = TenantModel.fromJson(map);
          if (_matchesLoggedInUser(
            auth,
            [tenant.id, tenant.userId],
            tenant.phone,
          )) {
            for (final p in tenant.properties) {
              if (p.id.isNotEmpty) linkedIds.add(p.id);
            }
            final pid = (map['propertyId'] ?? '').toString().trim();
            if (pid.isNotEmpty) linkedIds.add(pid);
          }
        }
        if (linkedIds.isNotEmpty) {
          final matched =
              properties.where((p) => linkedIds.contains(p.id)).toList();
          if (matched.isNotEmpty) {
            return matched;
          }
        }
      } catch (e) {
        AppLogger.w(
          'PropertyRepository',
          'Tenant fallback via tenants failed: $e',
        );
      }
    }

    final mine = await _fetchTokenScopedProperties();
    if (mine.isNotEmpty) {
      AppLogger.i(
        'PropertyRepository',
        'Restricted-role token-scoped fallback count=${mine.length}',
      );
      _applyLoggedInLandlordName(mine);
      return mine;
    }

    if (properties.isNotEmpty) {
      final hasLandlordMeta = properties.any((p) {
        final phone = (p.landlordPhone ?? '').trim();
        final name = p.landlordName.trim().toLowerCase();
        final email = (p.landlordEmail ?? '').trim();
        return p.landlordId.isNotEmpty ||
            phone.isNotEmpty ||
            email.isNotEmpty ||
            (name.isNotEmpty && name != 'n/a');
      });
      if (!hasLandlordMeta) {
        AppLogger.i(
          'PropertyRepository',
          'Restricted role using token-scoped list count=${properties.length}',
        );
        _applyLoggedInLandlordName(properties);
        return properties;
      }
    }

    return filtered;
  }

  void _applyLoggedInLandlordName(List<PropertyModel> properties) {
    if (!Get.isRegistered<AuthController>()) return;
    final auth = Get.find<AuthController>();
    if (!auth.isLandlord) return;
    final name = auth.userName.value.trim();
    if (name.isEmpty) return;
    for (final property in properties) {
      final current = property.landlordName.trim().toLowerCase();
      if (current.isEmpty || current == 'n/a') {
        property.landlordName = name;
      }
    }
  }

  Future<List<PropertyModel>> _fetchPropertyListSafely(String endpoint) async {
    try {
      return await _fetchPropertyList(endpoint);
    } catch (e) {
      AppLogger.w('PropertyRepository', 'Safe fetch failed for $endpoint: $e');
      return [];
    }
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is! Map) return const [];

    const keys = [
      'items',
      'data',
      'properties',
      'socialProperties',
      'ownedProperties',
      'rentedProperties',
      'records',
      'result',
      'list',
      'owned',
    ];

    final found = <dynamic>[];
    void collect(dynamic node, int depth) {
      if (node is List) {
        if (node.isNotEmpty) found.addAll(node);
        return;
      }
      if (node is! Map || depth > 3) return;
      for (final key in keys) {
        final v = node[key];
        if (v is List && v.isNotEmpty) {
          found.addAll(v);
        } else if (v is Map) {
          collect(v, depth + 1);
        }
      }
    }

    collect(data, 0);
    if (found.isNotEmpty) return found;
    return const [];
  }

  Future<List<PropertyModel>> _fetchPropertyList(String endpoint) async {
    final response = await DioClient.instance.get(endpoint);
    AppLogger.d(
      'PropertyRepository',
      'getAllProperties Response status=${response.statusCode} endpoint=$endpoint',
    );

    final result = _extractList(response.data);
    AppLogger.i('PropertyRepository', 'getAllProperties count=${result.length}');
      return result
        .whereType<Map>()
        .map((json) => PropertyModel.fromJson(Map<String, dynamic>.from(json)))
          .toList();
  }

  Future<List<Map<String, dynamic>>> getPropertyRequests(String propertyId) async {
    final response = await DioClient.instance.get(
      '${AppEndpoints.adminDashboardProperties}/$propertyId/requests',
    );
    final body = response.data;
    final result = body is Map ? body['result'] : null;
    if (result is! List) return [];
    return result
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String _phoneDigits(String? value) {
    final d = (value ?? '').replaceAll(RegExp(r'[^\d]'), '');
    if (d.length > 10) return d.substring(d.length - 10);
    return d;
  }

  bool _samePhone(String? a, String? b) {
    final x = _phoneDigits(a);
    final y = _phoneDigits(b);
    if (x.isEmpty || y.isEmpty) return false;
    return x == y;
  }

  List<PropertyModel> _filterForCurrentUser(
      List<PropertyModel> properties,
      AuthController auth,
      ) {
    final ids = auth.identityIds;
    final phone = auth.userPhone.value.isNotEmpty
        ? auth.userPhone.value
        : auth.phoneNumber.value;
    final email = auth.userEmail.value.trim().toLowerCase();

    bool matchesId(String? value) => IdentityIds.anyMatch(ids, [value]);

    bool matchesEmail(String? value) {
      if (value == null || value.isEmpty || email.isEmpty) return false;
      return value.trim().toLowerCase() == email;
    }

    return properties.where((p) {
      final landlordObj =
          p.rawJson['landlord'] is Map ? p.rawJson['landlord'] as Map : {};
      final isLandlordProperty = IdentityIds.anyMatch(ids, p.landlordIdentityIds) ||
          matchesId(landlordObj['userId']?.toString()) ||
          matchesId(landlordObj['id']?.toString()) ||
          matchesId(landlordObj['landlordId']?.toString()) ||
          matchesId(p.rawJson['landlordUserId']?.toString()) ||
          matchesId(p.rawJson['ownerId']?.toString()) ||
          _samePhone(p.landlordPhone, phone) ||
          _samePhone(landlordObj['phone']?.toString(), phone) ||
          _samePhone(landlordObj['phoneNumber']?.toString(), phone) ||
          matchesEmail(p.landlordEmail) ||
          matchesEmail(landlordObj['email']?.toString());
      final isTenantProperty = IdentityIds.anyMatch(ids, p.tenantIds) ||
          _samePhone(p.primaryTenantPhone, phone);

      if (auth.isLandlord) return isLandlordProperty;
      if (auth.isTenant) return isTenantProperty;
      return isLandlordProperty || isTenantProperty;
    }).toList();
  }

  static const int _statusAvailable = 0;
  static const int _statusBooked = 2;
  static const String _uploadCategory = 'TempPropertyUploads';
  static const String _propertyImages = 'PropertyImages';
  static const String _propertyDocuments = 'PropertyDocuments';

  String _errorText(dio.DioException e) {
    final d = e.response?.data;
    if (d is String && d.trim().isNotEmpty) return d.trim();
    if (d is Map) {
      final m = (d['message'] ?? d['title'] ?? d['error'] ?? '').toString();
      if (m.isNotEmpty) return m;
    }
    return e.message ?? 'Network error';
  }

  void _report(Map data, String message, double progress) {
    final cb = data['onUploadProgress'];
    if (cb != null) cb(message, progress);
  }

  void _refreshUpload(Map data) {
    final cb = data['onUploadUi'];
    if (cb != null) cb();
  }

  Future<Map<String, dynamic>> uploadPropertyFile(
    PickedFile f, {
    String? category,
    String? entityId,
  }) async {
    if (f.uploadCancelled) {
      throw Exception('Upload cancelled');
    }
    if (f.uploaded != null) {
      return Map<String, dynamic>.from(f.uploaded!);
    }
    try {
      return await _uploadFile(
        f,
        category: category ?? _uploadCategory,
        entityId: entityId,
      );
    } on dio.DioException catch (e) {
      throw Exception(_errorText(e));
    }
  }

  Future<bool> _askRetry(Map data, String name, String error) async {
    final cb = data['onUploadRetry'];
    if (cb == null) return false;
    final result = await cb(name, error);
    return result == true;
  }

  Future<List<Map<String, dynamic>>> _uploadFiles(
    List<PickedFile> files,
    Map data, {
    required String kind,
    required int doneBefore,
    required int total,
  }) async {
    final out = <Map<String, dynamic>>[];
    final pending = <int>[];
    for (var i = 0; i < files.length; i++) {
      final file = files[i];
      if (file.uploadCancelled) {
        file.uploading = false;
        _refreshUpload(data);
        continue;
      }
      while (file.uploading && file.uploaded == null) {
        if (file.uploadCancelled) break;
        await Future.delayed(const Duration(milliseconds: 200));
      }
      if (file.uploadCancelled) {
        file.uploading = false;
        _refreshUpload(data);
        continue;
      }
      if (file.uploaded != null) {
        file.uploading = false;
        _refreshUpload(data);
        out.add(Map<String, dynamic>.from(file.uploaded!));
        continue;
      }
      pending.add(i);
    }

    var round = List<int>.from(pending);
    while (round.isNotEmpty) {
      final failed = <int>[];
      final errors = <int, String>{};
      for (final i in round) {
        final file = files[i];
        if (file.uploadCancelled) continue;
        final place = doneBefore + i + 1;
        try {
          file.uploading = true;
          _refreshUpload(data);
          _report(
            data,
            'Uploading $kind $place of $total\n${file.name}',
            total == 0 ? 0 : (doneBefore + i) / total,
          );
          final uploaded = await _uploadFile(
            file,
            category: kind == 'image'
                ? (data['imageCategory'] as String? ?? _uploadCategory)
                : (data['documentCategory'] as String? ?? _propertyDocuments),
            entityId: (data['uploadEntityId'] as String?),
            onSend: (fraction) {
              _report(
                data,
                'Uploading $kind $place of $total\n${file.name}',
                total == 0 ? 0 : (doneBefore + i + fraction) / total,
              );
            },
          );
          file.uploaded = uploaded;
          file.uploading = false;
          _refreshUpload(data);
          out.add(uploaded);
        } catch (e) {
          final message = e is dio.DioException
              ? _errorText(e)
              : '$e'.replaceFirst('Exception: ', '');
          file.uploading = false;
          _refreshUpload(data);
          if (message.toLowerCase().contains('still processing')) continue;
          if (!message.startsWith('FAILED:')) continue;
          failed.add(i);
          errors[i] = message.replaceFirst('FAILED:', '').trim();
        }
      }
      if (failed.isEmpty) break;
      final retryIndexes = <int>[];
      for (final i in failed) {
        final file = files[i];
        if (file.uploaded != null || file.uploadCancelled) continue;
        final retry = await _askRetry(data, file.name, errors[i] ?? '');
        if (!retry) {
          file.uploadCancelled = true;
          file.uploading = false;
          file.uploaded = null;
          continue;
        }
        retryIndexes.add(i);
      }
      _refreshUpload(data);
      if (retryIndexes.isEmpty) break;
      round = retryIndexes;
    }
    return out;
  }

  Future<Map<String, dynamic>> _uploadFile(
      PickedFile f, {
        String category = _uploadCategory,
        String? entityId,
        void Function(double fraction)? onSend,
      }) async {
    final m = await MediaUploadService().uploadOne(
      documentCategory: category,
      id: entityId,
      fileName: f.name,
      bytes: f.bytes,
      onSend: onSend,
    );
    AppLogger.d('PropertyRepository', '_uploadFile success');

    final id = m['id'] ?? m['documentId'] ?? m['documentDetailId'];
    final absolutePath = _firstUploadText(m, const ['absolutePath']);
    if (absolutePath.isEmpty) {
      final uploaded = {
        'id': id,
        'fileName': m['fileName'] ?? f.name,
        'isDeletable': true,
        'isCover': m['isCover'] == true,
      };
      _rememberUploadedImage(uploaded);
      return uploaded;
    }

    final thumb = _firstUploadText(m, const [
      'thumbnailUrl',
      'absolutePath',
    ]);
    final uploaded = {
      'id': id,
      'fileName': m['fileName'] ?? f.name,
      'absolutePath': absolutePath,
      'url': absolutePath,
      'relativePath': _firstUploadText(m, const ['relativePath']),
      'thumbnailUrl': thumb,
      'originalUrl': absolutePath,
      'uploadedTime':
      m['uploadedTime'] ?? DateTime.now().toUtc().toIso8601String(),
      'isDeletable': true,
      'isCover': m['isCover'] == true,
    };
    _rememberUploadedImage(uploaded);
    return uploaded;
  }

  void _rememberUploadedImage(Map<String, dynamic> image) {
    final docId = (image['id'] ?? '').toString().trim();
    if (docId.isEmpty) return;
    final uploadId = _tempUploadId(_firstUploadText(image, const [
      'originalUrl',
      'absolutePath',
      'thumbnailUrl',
      'relativePath',
      'fileUrl',
      'url',
    ]));
    if (uploadId == null || uploadId.toLowerCase() == docId.toLowerCase()) return;
    _rememberImageDocId(uploadId, docId);
  }

  String _firstUploadText(Map m, List<String> keys) {
    for (final key in keys) {
      final value = m[key]?.toString().trim() ?? '';
      if (value.isNotEmpty && value.toLowerCase() != 'null') return value;
    }
    return '';
  }

  List<Map<String, dynamic>> _imagesForRequest(
    List<Map<String, dynamic>> images,
  ) {
    return [
      for (final img in images)
        if ((img['id'] ?? '').toString().trim().isNotEmpty ||
            _firstUploadText(img, const [
              'originalUrl',
              'absolutePath',
              'thumbnailUrl',
              'fileUrl',
              'url',
            ]).isNotEmpty)
          img,
    ];
  }

  String? _applyCover(List<Map<String, dynamic>> images, dynamic coverIndex) {
    if (images.isEmpty) return null;
    var index = coverIndex is int ? coverIndex : int.tryParse('$coverIndex') ?? 0;
    if (index < 0 || index >= images.length) index = 0;
    for (var i = 0; i < images.length; i++) {
      images[i]['isCover'] = i == index;
    }
    final id = images[index]['id']?.toString() ?? '';
    return id.isEmpty ? null : id;
  }

  Future<void> setCoverImage(String propertyId, String documentDetailId) async {
    try {
      final response = await DioClient.instance.patch(
        '/Property/$propertyId/cover-image/$documentDetailId',
      );
      final d = response.data;
      if (d is Map && d['status'] == false) {
        throw Exception(d['message'] ?? 'Failed to update cover image');
      }
    } on dio.DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw Exception(
          "You don't have permission to modify this property's cover image.",
        );
      }
      if (e.response?.statusCode == 404) {
        throw Exception('Selected image not found. Please refresh.');
      }
      throw Exception(_errorText(e));
    }
  }

  Future<List<AmenityModel>> _fetchAmenityList({int? type}) async {
    final url = type == null
        ? AppEndpoints.amenitiesList
        : '${AppEndpoints.amenitiesList}?amenitiesType=$type';
    final response = await DioClient.instance.get(url);
    final d = response.data;
    final List list =
    d is List ? d : (d is Map && d['result'] is List ? d['result'] : []);
    return list
        .whereType<Map>()
        .map((e) => AmenityModel.fromJson(Map<String, dynamic>.from(e)))
        .where((a) => a.id.isNotEmpty)
        .toList();
  }

  Future<List<AmenityModel>> getAmenities() => _fetchAmenityList(type: 1);
  Future<List<AmenityModel>> getFeatures() => _fetchAmenityList(type: 3);

  String? _withCountryCode(dynamic p) {
    final s = p?.toString().trim() ?? '';
    if (s.isEmpty) return null;
    return s.startsWith('+') ? s : '+91$s';
  }

  Future<void> createProperty(Map<String, dynamic> data) async {
    try {
      AppLogger.i('PropertyRepository', 'Create property API started');
      data['imageCategory'] ??= _uploadCategory;
      data['documentCategory'] ??= _uploadCategory;
      final photos = (data['photos'] as List<PickedFile>? ?? []);
      final docs = (data['documents'] as List<PickedFile>? ?? []);
      final uploadTotal = photos.length + docs.length;
      final images = await _uploadFiles(
        photos,
        data,
        kind: 'image',
        doneBefore: 0,
        total: uploadTotal,
      );
      final documents = await _uploadFiles(
        docs,
        data,
        kind: 'document',
        doneBefore: photos.length,
        total: uploadTotal,
      );
      _report(data, 'Saving property...', -1);

      final selected = (data['amenities'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final amenityIds = <String>[];
      final amenitiesDetails = <Map<String, dynamic>>[];

      String timing(Map t) =>
          '${t['from']} - ${t['to']}${(t['comment'] ?? '').toString().isNotEmpty ? '. ${t['comment']}' : ''}';

      for (final a in selected) {
        final id = a['id'].toString();
        final name = a['name'].toString().toLowerCase();
        amenityIds.add(id);
        if (name.contains('pool') && data['pool'] is Map) {
          amenitiesDetails.add({'id': id, 'details': timing(data['pool'])});
        } else if (name.contains('gym') && data['gym'] is Map) {
          amenitiesDetails.add({'id': id, 'details': timing(data['gym'])});
        }
      }

      final features = Map<String, dynamic>.from(data['features'] ?? {});
      final tenant = data['tenant'] as Map<String, dynamic>?;
      final landlord = data['landlord'] as Map<String, dynamic>?;

      final linkedImages = _imagesForRequest(images);
      final coverId = _applyCover(linkedImages, data['coverIndex']);
      final body = <String, dynamic>{
        'name': data['name'],
        'description': data['description'],
        'placeDetails': {
          'address': data['address'],
          'latitude': data['latitude'] ?? 0,
          'longitude': data['longitude'] ?? 0,
          'floor': data['floorNumber'],
          'doorNumber': data['doorNumber'],
        },
        'status': tenant != null ? _statusBooked : _statusAvailable,
        'amenityIds': amenityIds,
        'amenitiesDetails': amenitiesDetails,
        'documents': documents,
        'images': linkedImages,
        if (coverId != null) 'coverImageDocumentDetailId': coverId,
        'isSelfOwned': true,
        if (landlord != null) ...{
          'landlordName': landlord['name'],
          'landlordPhoneNumber': _withCountryCode(landlord['phone']),
          if ((landlord['email'] ?? '').toString().isNotEmpty)
            'landlordEmail': landlord['email'],
        },
        'advance': data['advance'],
        'deposit': 0,
        'rent': data['rent'],
        'rentPaymentDate': data['rentPaymentDate'] ?? 0,
        'bedrooms': features['bedrooms'] ?? 0,
        'bathrooms': features['bathrooms'] ?? 0,
        'kitchen': features['kitchens'] ?? 0,
        'builtYear': features['builtYear'] ?? 0,
        'propertyType': PropertyKind.individual.value,
        'isHotDeal': data['isHotDeal'] == true,
        if (data['bhkType'] != null) 'bhkType': data['bhkType'],
        if (data['carpetArea'] != null) 'carpetArea': data['carpetArea'],
        if (data['squareFeetArea'] != null) 'squareFeetArea': data['squareFeetArea'],
        if (tenant != null) ...{
          'tenantName': tenant['name'],
          'tenantPhoneNumber': _withCountryCode(tenant['phone']),
          'tenantEmail': tenant['email'],
          if (tenant['startDate'] != null)
            'tenancyStartDate': tenant['startDate'],
        },
      };

      final response = await DioClient.instance.post(
        AppEndpoints.adminDashboardProperties,
        data: body,
      );
      AppLogger.i('PropertyRepository', 'Create property API success');

      final d = response.data;
      if (d is Map && d['status'] == false) {
        AppLogger.w(
          'PropertyRepository',
          'Create property rejected: ${d['message']}',
        );
        throw Exception(d['message'] ?? 'Failed to create property');
      }
    } on dio.DioException catch (e) {
      final msg = _errorText(e);
      AppLogger.e('PropertyRepository', 'Create property Dio error: $msg', e);
      throw Exception(msg);
    } catch (e, stack) {
      AppLogger.e('PropertyRepository', 'Create property error', e, stack);
      rethrow;
    }
  }

  Future<void> createPgProperty(Map<String, dynamic> data) async {
    try {
      AppLogger.i('PropertyRepository', 'Create PG property API started');
      data['imageCategory'] ??= _uploadCategory;
      data['documentCategory'] ??= _uploadCategory;
      final photos = (data['photos'] as List<PickedFile>? ?? []);
      final docs = (data['documents'] as List<PickedFile>? ?? []);
      final uploadTotal = photos.length + docs.length;
      final images = await _uploadFiles(
        photos,
        data,
        kind: 'image',
        doneBefore: 0,
        total: uploadTotal,
      );
      final documents = await _uploadFiles(
        docs,
        data,
        kind: 'document',
        doneBefore: photos.length,
        total: uploadTotal,
      );
      _report(data, 'Saving property...', -1);

      final selected = (data['amenities'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final amenityIds = <String>[];

      for (final a in selected) {
        final id = a['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        amenityIds.add(id);
      }

      final body = <String, dynamic>{
        'name': data['name'],
        'description': data['description'] ?? '',
        'category': 'PG',
        'propertyType': PropertyKind.pg.value,
        'status': 0,
        'pgType': data['pgType'] ?? 1,
        'genderAllowed': data['genderAllowed'] ?? 1,
        'city': data['city'] ?? 'Bengaluru',
        'pincode': data['pincode'] ?? '560001',
        'rentPaymentDate': data['rentPaymentDate'] ?? 5,
        'zone': data['zone'] ?? 1,
        if (data['landlord'] is Map) ...{
          'landlordName': (data['landlord'] as Map)['name'],
          'landlordPhoneNumber':
          _withCountryCode((data['landlord'] as Map)['phone']),
          if (((data['landlord'] as Map)['email'] ?? '').toString().isNotEmpty)
            'landlordEmail': (data['landlord'] as Map)['email'],
        },
        'placeDetails': {
          'address': data['address'] ?? '',
          'latitude': data['latitude'] ?? 0.0,
          'longitude': data['longitude'] ?? 0.0,
          'floor': (data['floor'] ?? 'Ground Floor').toString(),
          'doorNumber': (data['doorNumber'] ?? '').toString(),
        },
        'houseRules': data['houseRules'] ?? <String>[],
        'amenityIds': amenityIds,
        'floors': data['floors'] ?? <Map<String, dynamic>>[],
        if (_imagesForRequest(images).isNotEmpty)
          'images': _imagesForRequest(images),
        if (_applyCover(_imagesForRequest(images), data['coverIndex']) != null)
          'coverImageDocumentDetailId':
              _applyCover(_imagesForRequest(images), data['coverIndex']),
        if (documents.isNotEmpty) 'documents': documents,
        'isHotDeal': data['isHotDeal'] == true,
      };

      AppLogger.i('PropertyRepository', 'Creating PG property');

      final response = await DioClient.instance.post(
        '${AppEndpoints.adminDashboardProperties}?category=PG',
        data: body,
      );

      AppLogger.i('PropertyRepository', 'Create PG property API success: ${response.statusCode}');

      final d = response.data;
      if (d is Map && d['status'] == false) {
        throw Exception(d['message'] ?? 'Failed to create PG property');
      }
    } on dio.DioException catch (e) {
      final msg = _errorText(e);
      AppLogger.e('PropertyRepository', 'Create PG property Dio error: $msg', e);
      throw Exception(msg);
    } catch (e, stack) {
      AppLogger.e('PropertyRepository', 'Create PG property error', e, stack);
      rethrow;
    }
  }

  Future<void> updatePgProperty(String propertyId, Map<String, dynamic> data) async {
    try {
      AppLogger.i('PropertyRepository', 'Update PG property API started id=$propertyId');
      data['imageCategory'] ??= _propertyImages;
      data['documentCategory'] ??= _propertyDocuments;
      data['uploadEntityId'] ??= propertyId;

      final existingPg = await getPropertyById(propertyId);
      final rawPgImages = existingPg.rawJson['images'] is List
          ? existingPg.rawJson['images'] as List
          : const [];
      final images = <Map<String, dynamic>>[
        for (final u in (data['existingImages'] as List? ?? []))
          _imageObject(u.toString(), rawPgImages),
      ];
      final documents = <Map<String, dynamic>>[
        for (final d in (data['existingDocuments'] as List? ?? []))
          if (d is Map) _documentObject(d),
      ];
      final newPhotos = (data['photos'] as List<PickedFile>? ?? []);
      final newDocs = (data['documents'] as List<PickedFile>? ?? []);
      final uploadTotal = newPhotos.length + newDocs.length;
      images.addAll(await _uploadFiles(
        newPhotos,
        data,
        kind: 'image',
        doneBefore: 0,
        total: uploadTotal,
      ));
      documents.addAll(await _uploadFiles(
        newDocs,
        data,
        kind: 'document',
        doneBefore: newPhotos.length,
        total: uploadTotal,
      ));
      _report(data, 'Saving property...', -1);

      final selected = (data['amenities'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final amenityIds = selected.map((a) => a['id'].toString()).toList();

      await _resolveTempImageIds(images);
      final rentAmt = (data['rent'] as num?)?.toInt() ?? 0;
      var advAmt = (data['advance'] as num?)?.toInt() ?? 0;
      if (advAmt < rentAmt) advAmt = rentAmt;

      final body = <String, dynamic>{
        'name': data['name'],
        'description': data['description'] ?? '',
        'category': 'PG',
        'propertyType': PropertyKind.pg.value,
        'status': data['status'] ?? 0,
        'pgType': data['pgType'] ?? 1,
        'genderAllowed': data['genderAllowed'] ?? 1,
        'city': data['city'] ?? '',
        'pincode': data['pincode'] ?? '',
        'rent': rentAmt,
        'advance': advAmt,
        'rentPaymentDate': data['rentPaymentDate'] ?? 5,
        'bedrooms': data['bedrooms'] ?? 0,
        'bathrooms': data['bathrooms'] ?? 0,
        'kitchen': data['kitchen'] ?? 1,
        'builtYear': data['builtYear'] ?? DateTime.now().year,
        'zone': data['zone'] ?? 1,
        'contractReference': data['contractReference'] ?? '',
        'placeDetails': {
          'address': data['address'] ?? '',
          'latitude': data['latitude'] ?? 0.0,
          'longitude': data['longitude'] ?? 0.0,
          'floor': (data['floor'] ?? 'Ground Floor').toString(),
          'doorNumber': (data['doorNumber'] ?? '').toString(),
        },
        'houseRules': data['houseRules'] ?? <String>[],
        'amenityIds': amenityIds,
        'amenitiesDetails': <Map<String, dynamic>>[],
        'documents': documents,
        if (_applyCover(_imagesForRequest(images), data['coverIndex']) != null)
          'coverImageDocumentDetailId':
              _applyCover(_imagesForRequest(images), data['coverIndex']),
        'images': _imagesForRequest(images),
        'isSelfOwned': data['isSelfOwned'] ?? true,
        'extraProperties': data['extraProperties'],
        if (data['floors'] != null) 'floors': data['floors'],
        'isHotDeal': data['isHotDeal'] == true,
      };

      AppLogger.i('PropertyRepository', 'Update PG property id=$propertyId');

      final response = await DioClient.instance.put(
        '${AppEndpoints.adminDashboardProperties}/$propertyId',
        data: body,
      );

      AppLogger.i('PropertyRepository', 'Update PG property API success: ${response.statusCode}');

      final d = response.data;
      if (d is Map && d['status'] == false) {
        throw Exception(d['message'] ?? 'Failed to update PG property');
      }
    } on dio.DioException catch (e) {
      final msg = _errorText(e);
      AppLogger.e('PropertyRepository', 'Update PG property Dio error: $msg', e);
      throw Exception(msg);
    } catch (e, stack) {
      AppLogger.e('PropertyRepository', 'Update PG property error', e, stack);
      rethrow;
    }
  }

  List<Map<String, dynamic>> _keptImages(Map data, List rawImages) {
    final urls = data['existingImages'] as List? ?? [];
    final ids = data['existingImageIds'] as List? ?? [];
    final images = <Map<String, dynamic>>[];
    for (var i = 0; i < urls.length; i++) {
      final obj = _imageObject(urls[i].toString(), rawImages);
      final id = i < ids.length ? ids[i]?.toString() ?? '' : '';
      if ((obj['id']?.toString() ?? '').isEmpty && id.isNotEmpty) {
        obj['id'] = id;
      }
      images.add(obj);
    }
    return images;
  }

  Map<String, dynamic> _imageObject(String url, [List rawImages = const []]) {
    for (final e in rawImages) {
      if (e is String) {
        final s = e.trim();
        if (s.isNotEmpty && (s == url || url.endsWith(s) || s.endsWith(url))) {
          return _imageObject(s);
        }
        continue;
      }
      if (e is! Map) continue;
      final candidates = [
        e['absolutePath'],
        e['originalUrl'],
        e['thumbnailUrl'],
        e['fileUrl'],
        e['url'],
        e['relativePath'],
      ].map((v) => v?.toString().trim() ?? '').where((v) => v.isNotEmpty);
      if (candidates.any((c) => c == url || url.endsWith(c) || c.endsWith(url))) {
        return _documentObject(e);
      }
    }
    final i = url.indexOf('.amazonaws.com/');
    final rel = i == -1 ? url : url.substring(i + '.amazonaws.com/'.length);
    final id = _idFromMediaUrl(url);
    return {
      if (id != null) 'id': id,
      'fileName': rel.split('/').last,
      'absolutePath': url,
      'relativePath': rel,
      'thumbnailUrl': url,
      'originalUrl': url,
      'uploadedTime': DateTime.now().toUtc().toIso8601String(),
      'isDeletable': true,
    };
  }

  String? _tempUploadId(String url) {
    if (!url.toLowerCase().contains('/properties/temp/')) return null;
    return _idFromMediaUrl(url);
  }

  void _loadImageDocIds() {
    if (_imageDocIdsLoaded) return;
    _imageDocIdsLoaded = true;
    final raw = GetStorage().read(_imageDocKey);
    if (raw is! Map) return;
    raw.forEach((key, value) {
      final uploadId = key.toString().trim().toLowerCase();
      final docId = value?.toString().trim() ?? '';
      if (uploadId.isEmpty || docId.isEmpty) return;
      _imageDocIds[uploadId] = docId;
    });
  }

  void _rememberImageDocId(String uploadId, String docId) {
    _loadImageDocIds();
    final key = uploadId.trim().toLowerCase();
    final value = docId.trim();
    if (key.isEmpty || value.isEmpty || key == value.toLowerCase()) return;
    if (_imageDocIds[key] == value) return;
    _imageDocIds[key] = value;
    try {
      GetStorage().write(_imageDocKey, Map<String, String>.from(_imageDocIds));
    } catch (e) {
      AppLogger.w('PropertyRepository', 'Could not store image document id: $e');
    }
  }

  Future<void> _resolveTempImageIds(List<Map<String, dynamic>> images) async {
    _loadImageDocIds();
    final pending = <String>[];
    var resolved = 0;
    for (final img in images) {
      final uploadId = _tempUploadId(_firstUploadText(img, const [
        'originalUrl',
        'absolutePath',
        'thumbnailUrl',
        'fileUrl',
        'url',
        'relativePath',
      ]));
      if (uploadId == null) continue;
      final known = _imageDocIds[uploadId.toLowerCase()];
      if (known != null && known.isNotEmpty) {
        img['id'] = known;
        resolved++;
        continue;
      }
      pending.add(uploadId);
    }
    if (pending.isNotEmpty) {
      final found = await MediaUploadService().documentIdsByUploadId(pending);
      for (final img in images) {
        final uploadId = _tempUploadId(_firstUploadText(img, const [
          'originalUrl',
          'absolutePath',
          'thumbnailUrl',
          'fileUrl',
          'url',
          'relativePath',
        ]));
        if (uploadId == null) continue;
        final docId = found[uploadId.toLowerCase()];
        if (docId == null || docId.isEmpty) continue;
        img['id'] = docId;
        _rememberImageDocId(uploadId, docId);
        resolved++;
      }
    }
    if (resolved > 0) {
      AppLogger.i(
        'PropertyRepository',
        'Resolved temporary image document ids count=$resolved',
      );
    }
  }

  String? _idFromMediaUrl(String url, {String? propertyId}) {
    final matches = RegExp(
      r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}',
    ).allMatches(url).toList();
    for (final match in matches.reversed) {
      final id = match.group(0) ?? '';
      if (id.isEmpty) continue;
      if (propertyId != null &&
          id.toLowerCase() == propertyId.toLowerCase()) {
        continue;
      }
      return id;
    }
    return null;
  }

  void _ensureImageIds(List<Map<String, dynamic>> images, String propertyId) {
    for (final img in images) {
      if ((img['id'] ?? '').toString().trim().isNotEmpty) continue;
      final fromUrl = _idFromMediaUrl(
        _firstUploadText(img, const [
          'originalUrl',
          'absolutePath',
          'thumbnailUrl',
          'fileUrl',
          'url',
        ]),
        propertyId: propertyId,
      );
      if (fromUrl != null) img['id'] = fromUrl;
    }
  }

  dynamic _imagesFieldForUpdate(
    List<Map<String, dynamic>> images,
    Map data,
    List rawImages,
  ) {
    final linked = _imagesForRequest(images);
    if (linked.isNotEmpty) return linked;
    final existingUrls = data['existingImages'] as List? ?? [];
    if (existingUrls.isNotEmpty) {
      return [
        for (final u in existingUrls) _imageObject(u.toString(), rawImages),
      ];
    }
    if (rawImages.isNotEmpty) return [];
    return null;
  }

  Future<void> updateProperty(PropertyModel existing, Map<String, dynamic> data) async {
    try {
      data['imageCategory'] ??= _propertyImages;
      data['documentCategory'] ??= _propertyDocuments;
      data['uploadEntityId'] ??= existing.id;
      if (existing.status == PropertyStatus.pendingDeletion) {
        throw Exception(
          'Editing "${existing.statusLabel}" properties is not supported yet.',
        );
      }
      final latest = await getPropertyById(existing.id);
      final raw =
          latest.rawJson.isNotEmpty ? latest.rawJson : existing.rawJson;

      final rawImages = raw['images'] is List ? raw['images'] as List : const [];
      final images = _keptImages(data, rawImages);
      _ensureImageIds(images, existing.id);
      final documents = <Map<String, dynamic>>[
        for (final d in (data['existingDocuments'] as List? ?? []))
          if (d is Map) _documentObject(d),
      ];

      final newPhotos = (data['photos'] as List<PickedFile>? ?? []);
      final newDocs = (data['documents'] as List<PickedFile>? ?? []);
      final uploadTotal = newPhotos.length + newDocs.length;
      images.addAll(await _uploadFiles(
        newPhotos,
        data,
        kind: 'image',
        doneBefore: 0,
        total: uploadTotal,
      ));
      documents.addAll(await _uploadFiles(
        newDocs,
        data,
        kind: 'document',
        doneBefore: newPhotos.length,
        total: uploadTotal,
      ));
      _report(data, 'Saving property...', -1);

      final selected = (data['amenities'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final amenityIds = <String>[];
      final amenitiesDetails = <Map<String, dynamic>>[];
      String timing(Map t) =>
          '${t['from']} - ${t['to']}${(t['comment'] ?? '').toString().isNotEmpty ? '. ${t['comment']}' : ''}';
      for (final a in selected) {
        final id = a['id'].toString();
        final name = a['name'].toString().toLowerCase();
        amenityIds.add(id);
        if (name.contains('pool') && data['pool'] is Map) {
          amenitiesDetails.add({'id': id, 'details': timing(data['pool'])});
        } else if (name.contains('gym') && data['gym'] is Map) {
          amenitiesDetails.add({'id': id, 'details': timing(data['gym'])});
        }
      }

      final features = Map<String, dynamic>.from(data['features'] ?? {});
      final tenant = data['tenant'] as Map<String, dynamic>?;
      final landlord = data['landlord'] as Map<String, dynamic>?;
      final oldTenant = raw['tenant'] is Map
          ? Map<String, dynamic>.from(raw['tenant'])
          : <String, dynamic>{};

      final linkedImages = _imagesFieldForUpdate(images, data, rawImages);
      final linkedImageMaps = <Map<String, dynamic>>[
        if (linkedImages is List)
          for (final item in linkedImages)
            if (item is Map) Map<String, dynamic>.from(item),
      ];
      _ensureImageIds(linkedImageMaps, existing.id);
      await _resolveTempImageIds(linkedImageMaps);
      final coverId = _applyCover(linkedImageMaps, data['coverIndex']);

      final body = <String, dynamic>{
        'name': data['name'],
        'description': data['description'],
        'placeDetails': {
          'address': data['address'],
          'latitude': data['latitude'] ?? 0,
          'longitude': data['longitude'] ?? 0,
          'floor': data['floorNumber'],
          'doorNumber': data['doorNumber'],
        },
        if (!_hasTenantDetails(tenant)) 'status': existing.statusIndex,
        'amenityIds': amenityIds,
        'amenitiesDetails': amenitiesDetails,
        'documents': documents,
        if (linkedImages != null) 'images': linkedImageMaps,
        if (coverId != null) 'coverImageDocumentDetailId': coverId,
        'isSelfOwned': raw['isSelfOwned'] ?? true,
        if (landlord != null) ...{
          'landlordId': (raw['landlord'] is Map ? raw['landlord']['id'] : null) ??
              existing.landlordId,
          'landlordName': landlord['name'],
          'landlordPhoneNumber': _withCountryCode(landlord['phone']),
          if ((landlord['email'] ?? '').toString().isNotEmpty)
            'landlordEmail': landlord['email'],
        },
        if (tenant != null) ...{
          'tenant': {
            'id': oldTenant['id'],
            'name': tenant['name'],
            'phoneNumber': _withCountryCode(tenant['phone']),
            'email': tenant['email'],
            'panNumber': oldTenant['panNumber'],
            'fatherName': oldTenant['fatherName'],
          },
          if (tenant['startDate'] != null) 'tenancyStartDate': tenant['startDate'],
        },
        'extraProperties': raw['extraProperties']?.toString() ?? '',
        'advance': data['advance'],
        'rent': data['rent'],
        'rentPaymentDate': data['rentPaymentDate'] ?? 0,
        'bedrooms': features['bedrooms'] ?? 0,
        'bathrooms': features['bathrooms'] ?? 0,
        'kitchen': features['kitchens'] ?? 0,
        'builtYear': features['builtYear'] ?? 0,
        if (_intOrNull(raw['zone']) != null) 'zone': _intOrNull(raw['zone']),
        if (data['bhkType'] != null) 'bhkType': data['bhkType'],
        if (data['carpetArea'] != null) 'carpetArea': data['carpetArea'],
        if (data['squareFeetArea'] != null) 'squareFeetArea': data['squareFeetArea'],
        'propertyType': PropertyKind.individual.value,
        'isHotDeal': data['isHotDeal'] == true,
        'contractReference': raw['contractReference']?.toString() ?? '',
      };
      AppLogger.i(
        'PropertyRepository',
        'Update docs count=${documents.length} images count=${linkedImageMaps.length}',
      );

      final response = await DioClient.instance.put(
        '${AppEndpoints.adminDashboardProperties}/${existing.id}',
        data: body,
      );
      final d = response.data;
      if (d is Map && d['status'] == false) {
        throw Exception(d['message'] ?? 'Failed to update property');
      }
    } on dio.DioException catch (e) {
      throw Exception(_errorText(e));
    }
  }

  Future<Map<String, dynamic>> deleteProperty(String id) async {
    try {
      final response = await DioClient.instance.delete(
        '${AppEndpoints.adminDashboardProperties}/$id',
      );
      AppLogger.i('PropertyRepository', 'deleteProperty status=${response.statusCode}');
      final d = response.data;
      if (d is Map && d['status'] == false) {
        throw Exception(d['message'] ?? 'Failed to delete property');
      }
      var deleted = false;
      var requiresConfirmation = false;
      var message = 'Property soft-deleted successfully.';
      if (d is Map) {
        final msg = (d['message'] ?? '').toString().trim();
        if (msg.isNotEmpty && msg.toLowerCase() != 'null') message = msg;
        final result = d['result'];
        if (result is Map) {
          deleted = result['deleted'] == true;
          requiresConfirmation = result['requiresConfirmation'] == true;
          final resultMsg = (result['message'] ?? '').toString().trim();
          if (resultMsg.isNotEmpty && resultMsg.toLowerCase() != 'null') {
            message = resultMsg;
          }
        } else if (result is String && result.trim().isNotEmpty) {
          message = result.trim();
          deleted = true;
        } else {
          deleted = true;
        }
      } else {
        deleted = true;
      }
      return {
        'deleted': deleted,
        'requiresConfirmation': requiresConfirmation,
        'message': message,
      };
    } on dio.DioException catch (e) {
      final msg = _errorText(e);
      AppLogger.e('PropertyRepository', 'deleteProperty Dio error: $msg', e);
      throw Exception(msg);
    } catch (e, stack) {
      AppLogger.e('PropertyRepository', 'deleteProperty error', e, stack);
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getDeleteRequestStatus(String id) async {
    try {
      final response = await DioClient.instance.get(
        AppEndpoints.adminDashboardPropertyDeleteRequestStatus(id),
      );
      final d = response.data;
      if (d is Map && d['result'] is Map) {
        return Map<String, dynamic>.from(d['result']);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  bool _hasTenantDetails(Map<String, dynamic>? tenant) {
    if (tenant == null) return false;
    final name =
        (tenant['name'] ?? tenant['fullName'] ?? '').toString().trim();
    final phone =
        (tenant['phone'] ?? tenant['phoneNumber'] ?? '').toString().trim();
    return name.isNotEmpty || phone.isNotEmpty;
  }

  int? _intOrNull(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString().trim() ?? '');
  }

  Future<PropertyStatsModel> getPropertyStats() async {
    try {
      final response = await DioClient.instance.get(
        AppEndpoints.adminDashboardPropertyStats,
      );
      AppLogger.d('PropertyRepository', 'getPropertyStats success');

      final data = response.data;
      if (data is Map && data['result'] is Map) {
        return PropertyStatsModel.fromJson(
          Map<String, dynamic>.from(data['result']),
        );
      }
      return PropertyStatsModel.empty();
    } catch (e, stack) {
      AppLogger.e('PropertyRepository', 'getPropertyStats error', e, stack);
      rethrow;
    }
  }

  Map<String, dynamic> _documentObject(Map d) {
    String s(List<String> keys) {
      for (final k in keys) {
        final v = d[k]?.toString().trim() ?? '';
        if (v.isNotEmpty && v != 'null') return v;
      }
      return '';
    }

    final abs = s(['absolutePath', 'fileUrl', 'url']);
    final i = abs.indexOf('.amazonaws.com/');
    final rel = s(['relativePath']).isNotEmpty
        ? s(['relativePath'])
        : (i == -1 ? abs : abs.substring(i + '.amazonaws.com/'.length));
    final uploaded = s(['uploadedTime', 'uploadedDate']);

    return {
      if ((d['id']?.toString() ?? '').isNotEmpty) 'id': d['id'],
      'fileName': s(['fileName', 'documentName', 'name']),
      'absolutePath': abs,
      'relativePath': rel,
      'thumbnailUrl': s(['thumbnailUrl']),
      'originalUrl': s(['originalUrl']).isNotEmpty ? s(['originalUrl']) : abs,
      'uploadedTime':
      uploaded.isNotEmpty ? uploaded : DateTime.now().toUtc().toIso8601String(),
      'isDeletable': d['isDeletable'] ?? true,
    };
  }

  Future<List<PropertyModel>> getDeletedProperties() async {
    final properties = await _fetchPropertyList(
      '${AppEndpoints.adminDashboardProperties}?status=deleted',
    );
    final scoped = await _scopeForCurrentUser(properties);
    _applyLoggedInLandlordName(scoped);
    return scoped;
  }

  Future<String> restoreProperty(String id) async {
    try {
      final response = await DioClient.instance.post(
        '${AppEndpoints.adminDashboardProperties}/$id/restore',
      );
      final d = response.data;
      if (d is Map && d['status'] == false) {
        throw Exception(d['message'] ?? 'Failed to restore property');
      }
      final message = d is Map ? (d['message'] ?? '').toString() : '';
      if (message.isNotEmpty) return message;
      return 'Property restored successfully.';
    } on dio.DioException catch (e) {
      throw Exception(_errorText(e));
    }
  }

  Future<void> updateHotDeal(String id, bool isHotDeal) async {
    try {
      final response = await DioClient.instance.patch(
        AppEndpoints.adminDashboardPropertyHotDeal(id),
        data: {'isHotDeal': isHotDeal},
        options: dio.Options(contentType: 'application/json'),
      );
      final d = response.data;
      if (d is Map && d['status'] == false) {
        throw Exception(d['message'] ?? 'Failed to update hot deal');
      }
    } on dio.DioException catch (e) {
      throw Exception(_errorText(e));
    }
  }

  Future<void> updatePropertyStatus(String id, String status) async {
    try {
      final response = await DioClient.instance.patch(
        '${AppEndpoints.adminDashboardProperties}/$id/status',
        data: {'status': status},
      );
      final d = response.data;
      if (d is Map && d['status'] == false) {
        throw Exception(d['message'] ?? 'Failed to update status');
      }
    } on dio.DioException catch (e) {
      throw Exception(_errorText(e));
    }
  }

  Future<PropertyModel> getPropertyById(String id) async {
    try {
      final response = await DioClient.instance.get(
        '${AppEndpoints.adminDashboardProperties}/$id',
      );
      AppLogger.d('PropertyRepository', 'getPropertyById success id=$id');

      final data = response.data;
      if (data is Map && data['result'] is Map) {
        final property = PropertyModel.fromJson(
          Map<String, dynamic>.from(data['result']),
        );
        _applyLoggedInLandlordName([property]);
        return property;
      }
      throw Exception('Unexpected property details response');
    } catch (e, stack) {
      AppLogger.e('PropertyRepository', 'getPropertyById error', e, stack);
      rethrow;
    }
  }

  Future<List<TenantModel>> getAllTenants() async {
    try {
      const pageSize = 50;
      const maxPages = 1000;
      final all = <TenantModel>[];
      final seen = <String>{};

      for (var page = 1; page <= maxPages; page++) {
        final response = await DioClient.instance.get(
          AppEndpoints.allTenants,
          queryParameters: {'page': page, 'pageSize': pageSize},
        );
        final items = _extractList(response.data)
            .whereType<Map>()
            .map((json) => TenantModel.fromJson(Map<String, dynamic>.from(json)))
            .toList();

        var added = 0;
        for (final t in items) {
          final key = '${t.id}|${_phoneDigits(t.phone)}|${t.propertyName}|${t.name}';
          if (seen.add(key)) {
            all.add(t);
            added++;
          }
        }
        AppLogger.i('PropertyRepository',
            'getAllTenants page=$page got=${items.length} added=$added total=${all.length}');
        if (items.isEmpty || added == 0) break;
      }
      return _filterTenantsForCurrentUser(all);
    } catch (e) {
      rethrow;
    }
  }

  Future<List<LandlordModel>> getAllLandlords() async {
    try {
      const pageSize = 50;
      const maxPages = 1000;
      final all = <LandlordModel>[];
      final seen = <String>{};

      for (var page = 1; page <= maxPages; page++) {
        final response = await DioClient.instance.get(
          AppEndpoints.allLandlordDetails,
          queryParameters: {'page': page, 'pageSize': pageSize},
        );
        final items = _extractList(response.data)
            .whereType<Map>()
            .map((json) => LandlordModel.fromJson(Map<String, dynamic>.from(json)))
            .toList();

        var added = 0;
        for (final l in items) {
          final key = '${l.id}|${_phoneDigits(l.phone)}|${l.name.trim().toLowerCase()}';
          if (seen.add(key)) {
            all.add(l);
            added++;
          }
        }
        AppLogger.i('PropertyRepository',
            'getAllLandlords page=$page got=${items.length} added=$added total=${all.length}');

        if (items.isEmpty || added == 0) break;
      }
      return _filterLandlordsForCurrentUser(all);
    } catch (e) {
      rethrow;
    }
  }

  Future<List<LandlordModel>> getLandlordsPage({int page = 1, int pageSize = 50}) async {
    final response = await DioClient.instance.get(
      AppEndpoints.allLandlordDetails,
      queryParameters: {'page': page, 'pageSize': pageSize},
    );
    return _extractList(response.data)
        .whereType<Map>()
        .map((j) => LandlordModel.fromJson(Map<String, dynamic>.from(j)))
        .toList();
  }

  Future<List<TenantModel>> getTenantsPage({int page = 1, int pageSize = 50}) async {
    final response = await DioClient.instance.get(
      AppEndpoints.allTenants,
      queryParameters: {'page': page, 'pageSize': pageSize},
    );
    return _extractList(response.data)
        .whereType<Map>()
        .map((j) => TenantModel.fromJson(Map<String, dynamic>.from(j)))
        .toList();
  }

  List<LandlordModel> filterLandlords(List<LandlordModel> l) =>
      _filterLandlordsForCurrentUser(l);
  List<TenantModel> filterTenants(List<TenantModel> t) =>
      _filterTenantsForCurrentUser(t);

  bool _matchesLoggedInUser(
      AuthController auth,
      Iterable<String?> ids,
      String phone,
      ) {
    if (IdentityIds.anyMatch(auth.identityIds, ids)) return true;
    final userPhone = auth.userPhone.value.isNotEmpty
        ? auth.userPhone.value
        : auth.phoneNumber.value;
    if (_samePhone(phone, userPhone)) return true;
    return false;
  }

  List<LandlordModel> _filterLandlordsForCurrentUser(
      List<LandlordModel> landlords,
      ) {
    if (!Get.isRegistered<AuthController>()) return landlords;
    final auth = Get.find<AuthController>();
    if (!auth.isRestrictedRole) return landlords;
    if (auth.isLandlord) {
      return landlords
          .where((l) => _matchesLoggedInUser(auth, [l.id, l.userId], l.phone))
          .toList();
    }
    return landlords;
  }

  List<TenantModel> _filterTenantsForCurrentUser(List<TenantModel> tenants) {
    if (!Get.isRegistered<AuthController>()) return tenants;
    final auth = Get.find<AuthController>();
    if (!auth.isRestrictedRole) return tenants;
    if (auth.isTenant) {
      return tenants
          .where((t) => _matchesLoggedInUser(auth, [t.id, t.userId], t.phone))
          .toList();
    }
    return tenants;
  }

  Future<List<Map<String, String>>> searchRegisteredLandlords(
    String search,
  ) async {
    try {
      final response = await DioClient.instance.get(
        AppEndpoints.superAdminPeople,
        queryParameters: {
          'tab': 'landlords',
          'search': search,
          'page': 1,
          'pageSize': 20,
        },
      );
      final data = response.data;
      if (data is Map && data['status'] == false) {
        throw Exception(
          (data['message'] ?? 'Failed to search landlords').toString(),
        );
      }
      final out = <Map<String, String>>[];
      final seen = <String>{};
      for (final item in _peopleItems(data)) {
        if (item is! Map) continue;
        final hit = _landlordHitFromPeople(Map<String, dynamic>.from(item));
        if (hit == null) continue;
        final key =
            '${hit['userId']}|${_phoneDigits(hit['phone'])}|${hit['name']}';
        if (!seen.add(key)) continue;
        out.add(hit);
      }
      AppLogger.i(
        'PropertyRepository',
        'searchRegisteredLandlords q=$search count=${out.length}',
      );
      return out;
    } on dio.DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw Exception(
          'You do not have permission to search registered landlords.',
        );
      }
      throw Exception(_errorText(e));
    }
  }

  Map<String, String>? _landlordHitFromPeople(Map<String, dynamic> item) {
    Map<String, dynamic> asMap(dynamic value) =>
        value is Map ? Map<String, dynamic>.from(value) : const {};
    final user = asMap(item['user'] ?? item['landlord'] ?? item['profile']);
    String pick(List<String> keys) {
      for (final key in keys) {
        final v = (item[key] ?? user[key])?.toString().trim() ?? '';
        if (v.isNotEmpty && v.toLowerCase() != 'null') return v;
      }
      return '';
    }

    final name = pick(['name', 'fullName', 'landlordName', 'displayName']);
    final phone = pick(['phone', 'phoneNumber', 'mobile', 'mobileNumber']);
    final email = pick(['email', 'emailId']);
    final userId = pick(['userId', 'id', 'landlordId']);
    if (name.isEmpty && phone.isEmpty) return null;
    return {
      'userId': userId,
      'name': name,
      'phone': phone,
      'email': email,
    };
  }

  List<dynamic> _peopleItems(dynamic data) {
    if (data is List) return data;
    final extracted = _extractList(data);
    if (extracted.isNotEmpty) return extracted;
    if (data is! Map) return const [];
    final nested = data['result'] ?? data['data'] ?? data;
    if (nested is List) return nested;
    if (nested is Map) {
      for (final key in [
        'items',
        'data',
        'people',
        'users',
        'landlords',
        'records',
      ]) {
        final v = nested[key];
        if (v is List) return v;
      }
    }
    return const [];
  }

  Future<TenantDetailsModel> getTenantDetails(String userId) async {
    try {
      final response =
      await DioClient.instance.get(AppEndpoints.currentUserDetails);
      if (response.data['status'] == true) {
        return TenantDetailsModel.fromJson(response.data['result']);
      } else {
        throw Exception(
            response.data['message'] ?? 'Failed to fetch tenant details');
      }
    } catch (e) {
      rethrow;
    }
  }
}