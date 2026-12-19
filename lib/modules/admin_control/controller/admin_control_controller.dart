import 'dart:typed_data';
import 'package:get/get.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_toast.dart';
import '../repository/admin_control_repository.dart';

class AdminControlController extends GetxController {
  final AdminControlRepository _repository;

  AdminControlController([AdminControlRepository? repository])
      : _repository = repository ??
            (Get.isRegistered<AdminControlRepository>()
                ? Get.find<AdminControlRepository>()
                : AdminControlRepository());

  final isContactMaskEnabled = false.obs;
  final isUpdating = false.obs;
  final isCreatingArticle = false.obs;
  final isGrantingAccess = false.obs;
  final articleAccessUsers = <Map<String, dynamic>>[].obs;
  final isArticleAccessLoading = false.obs;
  final errorMessage = ''.obs;
  final broadcasts = <Map<String, dynamic>>[].obs;
  final isBroadcastLoading = false.obs;
  final isSendingBroadcast = false.obs;
  final broadcastPage = 1.obs;
  final broadcastTotal = 0.obs;
  bool _loadingContact = false;
  int _broadcastRequest = 0;
  bool _loadingArticleAccess = false;
  bool _articleAccessLoaded = false;
  final rolePermissionRoles = <Map<String, dynamic>>[].obs;
  final selectedRoleName = ''.obs;
  final isRolePermissionsLoading = false.obs;
  final updatingPermissionKey = ''.obs;
  bool _loadingRolePermissions = false;

  Future<void> loadRolePermissions({bool force = false}) async {
    if (_loadingRolePermissions) return;
    if (rolePermissionRoles.isNotEmpty && !force) return;
    _loadingRolePermissions = true;
    try {
      isRolePermissionsLoading.value = true;
      final roles = await _repository.getRolePermissions();
      rolePermissionRoles.assignAll(roles);
      if (selectedRoleName.value.isEmpty && roles.isNotEmpty) {
        Map<String, dynamic> first = roles.first;
        for (final role in roles) {
          if (role['isRoot'] != true) {
            first = role;
            break;
          }
        }
        selectedRoleName.value = (first['roleName'] ?? '').toString();
      }
    } catch (e) {
      final err = e.toString().replaceFirst('Exception: ', '');
      AppToast.error(err.isNotEmpty ? err : 'Failed to load role permissions');
    } finally {
      _loadingRolePermissions = false;
      isRolePermissionsLoading.value = false;
    }
  }

  Future<void> setRolePermission({
    required String roleName,
    required String permissionKey,
    required bool isAllowed,
  }) async {
    if (updatingPermissionKey.value.isNotEmpty) return;
    Map<String, dynamic>? targetPerm;
    for (final role in rolePermissionRoles) {
      if (role['roleName'] != roleName) continue;
      if (role['isRoot'] == true) return;
      final perms = role['permissions'];
      if (perms is! List) continue;
      for (final item in perms) {
        if (item is Map && item['permissionKey'] == permissionKey) {
          targetPerm = Map<String, dynamic>.from(item);
          item['isAllowed'] = isAllowed;
          break;
        }
      }
    }
    rolePermissionRoles.refresh();
    updatingPermissionKey.value = permissionKey;
    try {
      await _repository.updateRolePermissions(
        roleName: roleName,
        permissionKey: permissionKey,
        isAllowed: isAllowed,
      );
    } catch (e) {
      if (targetPerm != null) {
        for (final role in rolePermissionRoles) {
          if (role['roleName'] != roleName) continue;
          final perms = role['permissions'];
          if (perms is! List) continue;
          for (final item in perms) {
            if (item is Map && item['permissionKey'] == permissionKey) {
              item['isAllowed'] = targetPerm['isAllowed'];
            }
          }
        }
        rolePermissionRoles.refresh();
      }
      final err = e.toString().replaceFirst('Exception: ', '');
      AppToast.error(err.isNotEmpty ? err : 'Failed to update permission');
    } finally {
      updatingPermissionKey.value = '';
    }
  }

  Future<void> loadLandlordContactAccess() async {
    if (_loadingContact || isUpdating.value) return;
    _loadingContact = true;
    try {
      isContactMaskEnabled.value =
          await _repository.getLandlordContactAccess();
    } catch (e) {
      final err = e.toString().replaceFirst('Exception: ', '');
      AppToast.error(
        err.isNotEmpty ? err : 'Failed to load landlord contact access',
      );
    } finally {
      _loadingContact = false;
    }
  }

  Future<bool> grantArticleAccess({
    required String phoneNumber,
    String? userId,
    bool grant = true,
  }) async {
    try {
      isGrantingAccess.value = true;
      final response = await _repository.grantArticleAccess(
        phoneNumber: phoneNumber,
        userId: userId,
        grant: grant,
      );
      final message = response['message']?.toString() ??
          'Dashboard access granted successfully for $phoneNumber.';
      AppToast.success(message);
      await loadArticleAccessUsers(force: true);
      return true;
    } catch (e) {
      final err = e.toString().replaceFirst('Exception: ', '');
      AppToast.error(err.isNotEmpty ? err : 'Failed to grant access');
      return false;
    } finally {
      isGrantingAccess.value = false;
    }
  }

  Future<bool> createArticle({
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
  }) async {
    try {
      isCreatingArticle.value = true;
      final response = await _repository.createArticle(
        title: title,
        description: description,
        category: category,
        tags: tags,
        sourceName: sourceName,
        sourceLogoUrl: sourceLogoUrl,
        isTrending: isTrending,
        isSourceVerified: isSourceVerified,
        imageBytes: imageBytes,
        imageName: imageName,
      );
      final message = response['message']?.toString() ?? 'Article created successfully';
      AppToast.success(message);
      return true;
    } catch (e) {
      final err = e.toString().replaceFirst('Exception: ', '');
      AppToast.error(err.isNotEmpty ? err : 'Failed to create article');
      return false;
    } finally {
      isCreatingArticle.value = false;
    }
  }

  Future<void> loadArticleAccessUsers({bool force = false}) async {
    if (_loadingArticleAccess) return;
    if (_articleAccessLoaded && !force) return;
    _loadingArticleAccess = true;
    try {
      isArticleAccessLoading.value = true;
      articleAccessUsers.assignAll(await _repository.getArticleAccessUsers());
    } catch (e) {
      articleAccessUsers.clear();
      final err = e.toString().replaceFirst('Exception: ', '');
      AppToast.error(err.isNotEmpty ? err : 'Failed to load article access users');
    } finally {
      _articleAccessLoaded = true;
      _loadingArticleAccess = false;
      isArticleAccessLoading.value = false;
    }
  }

  Future<void> loadBroadcasts({int page = 1}) async {
    final request = ++_broadcastRequest;
    isBroadcastLoading.value = true;
    try {
      final result = await _repository.getBroadcasts(pageNumber: page);
      if (request != _broadcastRequest) return;
      final items = result['items'];
      broadcasts.assignAll(
        items is List
            ? items.whereType<Map>().map((e) => Map<String, dynamic>.from(e))
            : <Map<String, dynamic>>[],
      );
      broadcastPage.value = result['pageNumber'] is int
          ? result['pageNumber'] as int
          : page;
      broadcastTotal.value = result['totalCount'] is int
          ? result['totalCount'] as int
          : broadcasts.length;
    } catch (e) {
      if (request != _broadcastRequest) return;
      final err = e.toString().replaceFirst('Exception: ', '');
      AppToast.error(err.isNotEmpty ? err : 'Failed to load broadcasts');
    } finally {
      if (request == _broadcastRequest) isBroadcastLoading.value = false;
    }
  }

  Future<bool> sendBroadcast({
    required String title,
    required String body,
    String type = 'BROADCAST',
    int audience = 0,
    int platform = 0,
    bool saveInApp = true,
    String? actionUrl,
    Map<String, String>? extraData,
  }) async {
    if (isSendingBroadcast.value) return false;
    try {
      isSendingBroadcast.value = true;
      final response = await _repository.sendBroadcast(
        title: title,
        body: body,
        type: type,
        audience: audience,
        platform: platform,
        saveInApp: saveInApp,
        actionUrl: actionUrl,
        extraData: extraData,
      );
      final message = response['message']?.toString();
      AppToast.success(
        message != null && message.isNotEmpty
            ? message
            : 'Broadcast accepted for processing',
      );
      await loadBroadcasts(page: 1);
      return true;
    } catch (e) {
      final err = e.toString().replaceFirst('Exception: ', '');
      AppToast.error(err.isNotEmpty ? err : 'Failed to send broadcast');
      return false;
    } finally {
      isSendingBroadcast.value = false;
    }
  }

  Future<Map<String, dynamic>?> getBroadcast(String id, {bool notify = true}) async {
    try {
      final item = await _repository.getBroadcast(id);
      final index = broadcasts.indexWhere((e) => '${e['id']}' == id);
      if (index >= 0) broadcasts[index] = item;
      return item;
    } catch (e) {
      if (notify) {
        final err = e.toString().replaceFirst('Exception: ', '');
        AppToast.error(err.isNotEmpty ? err : 'Failed to load broadcast');
      }
      return null;
    }
  }

  Future<void> toggleContactMask(bool value) async {
    if (isUpdating.value) return;
    final prevValue = isContactMaskEnabled.value;
    isContactMaskEnabled.value = value;
    isUpdating.value = true;

    try {
      final response = await _repository.setLandlordContactAccess(value);
      final dynamic resResult = response['result'];
      if (resResult is Map && resResult['isActive'] is bool) {
        isContactMaskEnabled.value = resResult['isActive'] as bool;
      }

      final message = response['message']?.toString() ??
          (value
              ? AppStrings.contactMaskEnabledMessage
              : AppStrings.contactMaskDisabledMessage);

      AppToast.success(message);
    } catch (e) {
      isContactMaskEnabled.value = prevValue;
      final err = e.toString().replaceFirst('Exception: ', '');
      AppToast.error(
        err.isNotEmpty ? err : AppStrings.updateSettingFailed,
      );
    } finally {
      isUpdating.value = false;
    }
  }
}
