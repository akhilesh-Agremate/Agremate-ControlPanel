import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:agremate_admin/routes/app_routes.dart';
import 'package:agremate_admin/core/utils/app_logger.dart';
import 'package:get_storage/get_storage.dart';
import '../../../core/constants/app_strings.dart';
import '../model/model.dart';
import 'auth_service.dart';

class AuthController extends GetxController {
  final AuthService _service = AuthService();
  final GetStorage _box = GetStorage();

  static const _kTokenType = 'auth.tokenType';
  static const _kAccess = 'auth.accessToken';
  static const _kId = 'auth.idToken';
  static const _kRefresh = 'auth.refreshToken';
  static const _kUserId = 'auth.userId';
  static const _kAltUserIds = 'auth.altUserIds';
  static const _kUserName = 'auth.userName';
  static const _kUserEmail = 'auth.userEmail';
  static const _kUserPhone = 'auth.userPhone';
  static const _kRole = 'auth.role';
  static const _kPermissions = 'auth.permissions';

  static const int phoneLength = 10;
  static const int otpLength = 4;
  static const int otpTimeoutSeconds = 120;
  static const String countryCode = '+91';

  final accessToken = ''.obs;
  final idToken = ''.obs;
  final refreshToken = ''.obs;
  final userId = ''.obs;
  final alternateUserIds = <String>[].obs;
  final userName = ''.obs;
  final userEmail = ''.obs;
  final userPhone = ''.obs;
  final role = ''.obs;
  final permissions = <String>[].obs;

  Set<String> get identityIds {
    final ids = <String>{};
    void add(String? v) {
      final s = (v ?? '').trim();
      if (s.isNotEmpty) ids.add(s);
    }

    add(userId.value);
    for (final id in alternateUserIds) {
      add(id);
    }
    for (final claim in _jwtClaimIds(accessToken.value)) {
      add(claim);
    }
    for (final claim in _jwtClaimIds(idToken.value)) {
      add(claim);
    }
    return ids;
  }

  List<String> _jwtClaimIds(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return const [];
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final map = jsonDecode(payload);
      if (map is! Map) return const [];
      final out = <String>[];
      for (final key in [
        'sub',
        'username',
        'cognito:username',
        'userId',
        'userid',
        'user_id',
      ]) {
        final v = map[key]?.toString().trim() ?? '';
        if (v.isNotEmpty) out.add(v);
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  void _rememberUserId(String? id) {
    final s = (id ?? '').trim();
    if (s.isEmpty) return;
    if (userId.value.trim().isEmpty) userId.value = s;
    final exists = alternateUserIds.any(
      (e) => e.toLowerCase() == s.toLowerCase(),
    );
    if (!exists) alternateUserIds.add(s);
  }

  void rememberIdentityId(String? id) => _rememberUserId(id);

  void persistIdentity() {
    _box.write(_kUserId, userId.value);
    _box.write(_kAltUserIds, alternateUserIds.toList());
    _box.write(_kUserName, userName.value);
    _box.write(_kUserEmail, userEmail.value);
    _box.write(_kUserPhone, userPhone.value);
    _box.write(_kRole, role.value);
    _box.write(_kPermissions, permissions.toList());
  }

  String get _normalizedRole =>
      role.value.replaceAll(' ', '').replaceAll('-', '').replaceAll('_', '').toLowerCase();

  bool get isSuperAdmin =>
      _normalizedRole == 'superadmin' || _normalizedRole.contains('superadmin');
  bool get isAdmin =>
      !isSuperAdmin &&
      (_normalizedRole == 'admin' || _normalizedRole.contains('admin'));
  bool get isSales =>
      _normalizedRole == 'sales' || _normalizedRole.contains('sales');
  bool get canSetHotDeal => isSuperAdmin || isSales;
  bool get isLandlord =>
      _normalizedRole == 'landlord' || _normalizedRole.contains('landlord');
  bool get isTenant =>
      _normalizedRole == 'tenant' || _normalizedRole.contains('tenant');
  bool get isRestrictedRole => isLandlord || isTenant;

  bool hasPermission(String key) {
    if (!isLoggedIn.value) return false;
    final list = permissions.toList();
    if (list.contains('*') || list.contains(key)) return true;
    if (key == 'admin_control:view' && isSuperAdmin) return true;
    if (list.isNotEmpty) return false;
    switch (key) {
      case 'admin_control:view':
        return isSuperAdmin;
      case 'properties:create':
        return isLandlord || !isRestrictedRole;
      case 'properties:edit':
        return isSuperAdmin || isLandlord;
      case 'properties:delete':
        return !isTenant;
      default:
        return true;
    }
  }

  bool get canViewHome => hasPermission('home:view');
  bool get canViewProperties => hasPermission('properties:view');
  bool get canCreateProperties => hasPermission('properties:create');
  bool get canEditProperties => hasPermission('properties:edit');
  bool get canDeleteProperties => isSuperAdmin || isLandlord;
  bool get canViewServices => hasPermission('services:view');
  bool get canViewFinance => hasPermission('finance:view');
  bool get canViewDocuments => hasPermission('documents:view');
  bool get canViewUsers => hasPermission('users:view');
  bool get canViewAdminControl =>
      isSuperAdmin || hasPermission('admin_control:view');

  int get firstAllowedNavIndex {
    const pages = <(int, String)>[
      (0, 'home:view'),
      (1, 'properties:view'),
      (2, 'services:view'),
      (3, 'finance:view'),
      (4, 'documents:view'),
      (6, 'users:view'),
    ];
    for (final page in pages) {
      if (hasPermission(page.$2)) return page.$1;
    }
    if (canViewAdminControl) return 9;
    return 7;
  }

  bool canOpenNavIndex(int index) {
    switch (index) {
      case 0:
        return canViewHome;
      case 1:
      case 8:
        return canViewProperties;
      case 2:
        return canViewServices;
      case 3:
        return canViewFinance;
      case 4:
        return canViewDocuments;
      case 6:
        return canViewUsers;
      case 9:
        return canViewAdminControl;
      case 5:
      case 7:
        return true;
      default:
        return true;
    }
  }

  String get roleLabel {
    if (isSuperAdmin) return AppStrings.superAdmin;
    if (isLandlord) return AppStrings.landlord;
    if (isTenant) return AppStrings.tenant;
    return role.value.isNotEmpty ? role.value : AppStrings.notAvailable;
  }

  final phoneNumber = ''.obs;
  final session = ''.obs;
  final isOtpSent = false.obs;
  final isLoading = false.obs;
  final isLoggedIn = false.obs;
  final errorMessage = ''.obs;
  final phoneError = ''.obs;
  final otpError = ''.obs;
  final secondsRemaining = 0.obs;

  Timer? _timer;
  String get headingText =>
      isOtpSent.value ? AppStrings.verifyOtp : AppStrings.login;

  String get subtitleText => isOtpSent.value
      ? AppStrings.otpSentTo(otpLength, phoneNumber.value)
      : AppStrings.loginSubtitle;

  String get otpHint => AppStrings.enterOtpHint(otpLength);

  String get resendLabel => secondsRemaining.value > 0
      ? AppStrings.resendOtpIn(formatTime(secondsRemaining.value))
      : AppStrings.resendOtp;

  bool get canResend => !isLoading.value && secondsRemaining.value == 0;

  String? get phoneErrorText =>
      phoneError.value.isEmpty ? null : phoneError.value;

  String? get otpErrorText => otpError.value.isEmpty ? null : otpError.value;

  @override
  void onInit() {
    super.onInit();
    _restoreSession();
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  void _restoreSession() {
    final access = _box.read<String>(_kAccess) ?? '';
    if (access.isEmpty) return;

    if (_isExpired(access)) {
      AppLogger.w('AuthController', 'Stored token expired, clearing');
      _box.erase();
      return;
    }

    accessToken.value = access;
    idToken.value = _box.read<String>(_kId) ?? '';
    refreshToken.value = _box.read<String>(_kRefresh) ?? '';
    userId.value = _box.read<String>(_kUserId) ?? '';
    final savedAlt = _box.read(_kAltUserIds);
    if (savedAlt is List) {
      alternateUserIds.assignAll(
        savedAlt.map((e) => e.toString()).where((e) => e.trim().isNotEmpty),
      );
    }
    _rememberUserId(userId.value);
    userName.value = _box.read<String>(_kUserName) ?? '';
    userEmail.value = _box.read<String>(_kUserEmail) ?? '';
    userPhone.value = _box.read<String>(_kUserPhone) ?? '';
    role.value = _box.read<String>(_kRole) ?? '';
    final savedPerms = _box.read(_kPermissions);
    if (savedPerms is List) {
      permissions.assignAll(
        savedPerms.map((e) => e.toString().trim()).where((e) => e.isNotEmpty),
      );
    }

    _service.setAuthToken(_box.read<String>(_kTokenType) ?? 'Bearer', access);
    isLoggedIn.value = true;
    AppLogger.i(
      'AuthController',
      'Session restored role=${role.value} ids=${identityIds.length}',
    );
  }

  bool _isExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final exp = (jsonDecode(payload) as Map)['exp'];
      if (exp is! num) return false;
      return DateTime.now().millisecondsSinceEpoch >= exp.toInt() * 1000;
    } catch (_) {
      return false;
    }
  }

  void _persistSession(AuthSession s) {
    _box.write(_kTokenType, s.tokenType);
    _box.write(_kAccess, accessToken.value);
    _box.write(_kId, idToken.value);
    _box.write(_kRefresh, refreshToken.value);
    _box.write(_kUserId, userId.value);
    _box.write(_kAltUserIds, alternateUserIds.toList());
    _box.write(_kUserName, userName.value);
    _box.write(_kUserEmail, userEmail.value);
    _box.write(_kUserPhone, userPhone.value);
    _box.write(_kRole, role.value);
    _box.write(_kPermissions, permissions.toList());
  }


  void onPhoneChanged(String _) {
    if (phoneError.value.isNotEmpty) phoneError.value = '';
  }

  void onOtpChanged(String _) {
    if (otpError.value.isNotEmpty) otpError.value = '';
  }

  void _startTimer() {
    _timer?.cancel();
    secondsRemaining.value = otpTimeoutSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (secondsRemaining.value > 0) {
        secondsRemaining.value--;
      } else {
        t.cancel();
      }
    });
  }

  String formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> onSendOtpPressed(String phone) async {
    phoneError.value = '';
    errorMessage.value = '';

    phone = phone.trim();
    if (phone.isEmpty) {
      phoneError.value =AppStrings.phoneRequired;
      return;
    }
    if (phone.length != phoneLength) {
      phoneError.value = AppStrings.phoneLengthError(phoneLength);
      return;
    }

    isLoading.value = true;
    try {
      final fullPhone = '$countryCode$phone';
      AppLogger.i('AuthController', 'Send OTP pressed');
      await _sendOtp(fullPhone);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> onResendOtpPressed() async {
    errorMessage.value = '';
    isLoading.value = true;
    try {
      await _sendOtp(phoneNumber.value);
    } finally {
      isLoading.value = false;
    }
  }

  void onChangeNumberPressed() {
    isOtpSent.value = false;
    phoneError.value = '';
    otpError.value = '';
    errorMessage.value = '';
    _timer?.cancel();
    secondsRemaining.value = 0;
    session.value = '';
  }

  Future<void> onVerifyOtpPressed(String otp) async {
    otpError.value = '';
    errorMessage.value = '';

    otp = otp.trim();
    if (otp.isEmpty) {
      otpError.value = AppStrings.otpRequired;
      return;
    }
    if (otp.length != otpLength) {
      otpError.value = AppStrings.otpLengthError(otpLength);
      return;
    }
    if (secondsRemaining.value <= 0) {
      otpError.value = AppStrings.otpExpired;
      return;
    }

    isLoading.value = true;
    try {
      final res =
      await _service.confirmOtp(phoneNumber.value, otp, session.value);
      final authSession = res.data;
      if (!res.status || authSession == null || !authSession.isSuccess) {
        AppLogger.w('AuthController', 'OTP verification failed');
        errorMessage.value =
        res.message.isNotEmpty ? res.message : AppStrings.otpVerificationFailed;
        return;
      }

      _clearIdentity();
      _applySession(authSession);
      if (userPhone.value.trim().isEmpty && phoneNumber.value.trim().isNotEmpty) {
        userPhone.value = phoneNumber.value.trim();
      }

      final access = await _service.checkAccess(phoneNumber.value);
      final accessResult = access.data;
      if (!access.status ||
          accessResult == null ||
          accessResult.canAccess != true ||
          !_isAllowedDashboardRole(
            accessResult.role,
            accessResult.permissions,
          )) {
        AppLogger.w(
          'AuthController',
          'Access denied after OTP role=${accessResult?.role ?? ''}',
        );
        _clearSession();
        errorMessage.value = access.message.isNotEmpty
            ? access.message
            : AppStrings.notAuthorized;
        return;
      }

      _applyAccess(accessResult);
      _persistSession(authSession);
      isLoggedIn.value = true;
      AppLogger.i('AuthController', 'Login success role=${role.value}');
      Get.offAllNamed(AppRoutes.dashboard);
    } finally {
      isLoading.value = false;
    }
  }

  void logout() {
    AppLogger.i('AuthController', 'Logout');
    _clearSession();
    Get.offAllNamed(AppRoutes.login);
  }

  Future<void> _sendOtp(String fullPhone) async {
    final res = await _service.sendOtp(fullPhone);
    if (res.status) {
      phoneNumber.value = fullPhone;
      session.value = res.data ?? '';
      isOtpSent.value = true;
      _startTimer();
      AppLogger.i('AuthController', 'OTP sent');
    } else {
      AppLogger.w('AuthController', 'Failed to send OTP');
      errorMessage.value =
      res.message.isNotEmpty ? res.message : AppStrings.failedToSendOtp;
    }
  }

  bool _isAllowedDashboardRole(String role, [List<String> perms = const []]) {
    final normalized = role
        .replaceAll(' ', '')
        .replaceAll('-', '')
        .replaceAll('_', '')
        .toLowerCase();
    if (normalized == 'superadmin' ||
        normalized.contains('superadmin') ||
        normalized == 'landlord' ||
        normalized == 'tenant' ||
        normalized == 'sales' ||
        normalized == 'admin') {
      return true;
    }
    return perms.contains('*') || perms.isNotEmpty;
  }

  void _applySession(AuthSession authSession) {
    accessToken.value = authSession.accessToken;
    idToken.value = authSession.idToken;
    refreshToken.value = authSession.refreshToken;
    _service.setAuthToken(authSession.tokenType, authSession.accessToken);

    final user = authSession.userInfo;
    if (user != null) {
      _rememberUserId(user.id);
      if (user.fullName.isNotEmpty) userName.value = user.fullName;
      if (user.email.isNotEmpty) userEmail.value = user.email;
      if (user.phoneNumber.isNotEmpty) userPhone.value = user.phoneNumber;
      if (user.role.isNotEmpty) role.value = user.role;
    }
    for (final claim in _jwtClaimIds(authSession.accessToken)) {
      _rememberUserId(claim);
    }
    for (final claim in _jwtClaimIds(authSession.idToken)) {
      _rememberUserId(claim);
    }
  }

  void _applyAccess(AccessCheckResult access) {
    if (access.role.isNotEmpty) role.value = access.role;
    if (access.userId.isNotEmpty) {
      _rememberUserId(access.userId);
      userId.value = access.userId;
    }
    if (access.fullName.isNotEmpty) userName.value = access.fullName;
    if (access.email.isNotEmpty) userEmail.value = access.email;
    if (access.phoneNumber.isNotEmpty) userPhone.value = access.phoneNumber;
    permissions.assignAll(access.permissions);
  }

  void _clearIdentity() {
    userId.value = '';
    alternateUserIds.clear();
    userName.value = '';
    userEmail.value = '';
    userPhone.value = '';
    role.value = '';
    permissions.clear();
  }

  void _clearSession() {
    _timer?.cancel();
    secondsRemaining.value = 0;
    isLoggedIn.value = false;
    isOtpSent.value = false;
    session.value = '';
    phoneNumber.value = '';
    accessToken.value = '';
    idToken.value = '';
    refreshToken.value = '';
    userId.value = '';
    alternateUserIds.clear();
    userName.value = '';
    userEmail.value = '';
    userPhone.value = '';
    role.value = '';
    permissions.clear();
    _service.clearAuthToken();
    _box.erase();
  }
}
