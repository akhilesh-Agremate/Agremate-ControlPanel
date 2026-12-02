import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:get/get.dart';
import 'package:agremate_admin/network_utils/app_end_points.dart';
import 'package:agremate_admin/routes/app_routes.dart';
import '../config.dart';
import '../modules/auth/controller/auth_controller.dart';
import 'dio_log_interceptor.dart';
import 'internet_check_interceptor.dart';
import 'network_info.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';

class DioClient {
  static Dio? _dio;
  static String? authHeader;

  static Dio get instance {
    if (_dio == null) {
      final env = ConfigEnvironments.getEnvironments();

      _dio = Dio(
        BaseOptions(
          baseUrl: '${env['baseUrl']}${AppEndpoints.api}',
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          headers: {'accept': '*/*'},
        ),
      );

      if (!kIsWeb) {
        _dio!.interceptors.add(
          InternetCheckInterceptor(
            networkInfo: NetworkInfoImpl(InternetConnectionChecker.instance),
          ),
        );
      }

      _dio!.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (authHeader != null && authHeader!.isNotEmpty) {
              options.headers['Authorization'] = authHeader;
            }
            handler.next(options);
          },
          onError: (e, handler) {
            final isAuthCall =
                e.requestOptions.path.contains('/User/phone-number-otp') ||
                    e.requestOptions.path.contains('/User/confirm-signup');
            if (e.response?.statusCode == 401 &&
                !isAuthCall &&
                authHeader != null) {
              authHeader = null;
              if (Get.isRegistered<AuthController>()) {
                Get.find<AuthController>().logout();
              } else if (Get.currentRoute != AppRoutes.login) {
                Get.offAllNamed(AppRoutes.login);
              }
            }
            final code = e.response?.statusCode ?? 0;
            if (code >= 500) {
              const message =
                  'Something went wrong. Please try again later.';
              e.response?.data = {'message': message, 'status': false};
              handler.next(
                DioException(
                  requestOptions: e.requestOptions,
                  response: e.response,
                  type: DioExceptionType.badResponse,
                  message: message,
                ),
              );
              return;
            }
            handler.next(e);
          },
        ),
      );
      _dio!.interceptors.add(DioLogInterceptor()
      );
    }
    return _dio!;
  }
}
