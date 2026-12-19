import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:agremate_admin/modules/auth/controller/auth_controller.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

TextStyle _p(double size, {FontWeight w = FontWeight.w400, Color? color, double? height}) =>
    TextStyle(fontFamily: 'Poppins', fontSize: size, fontWeight: w, color: color, height: height);

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final AuthController auth = Get.find<AuthController>();
  final _phoneController = TextEditingController();

  late final List<TextEditingController> _otpControllers;
  late final List<FocusNode> _otpNodes;
  Worker? _otpSentWorker;

  String get _otpValue => _otpControllers.map((c) => c.text).join();

  @override
  void initState() {
    super.initState();
    _otpControllers =
        List.generate(AuthController.otpLength, (_) => TextEditingController());
    _otpNodes = List.generate(AuthController.otpLength, (_) => FocusNode());

    _otpSentWorker = ever<bool>(auth.isOtpSent, (sent) {
      if (sent) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _otpNodes.first.requestFocus();
        });
      }
    });
  }

  @override
  void dispose() {
    _otpSentWorker?.dispose();
    _phoneController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final n in _otpNodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _clearOtpBoxes() {
    for (final c in _otpControllers) {
      c.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBlue,
      body: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 900;
          if (wide) {
            final formWidth = (c.maxWidth * 0.44).clamp(460.0, 620.0);
            return SizedBox(
              width: c.maxWidth,
              height: c.maxHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const _LoginBackdrop(),
                  const _BrandPanelWide(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: SizedBox(
                      width: formWidth,
                      height: c.maxHeight,
                      child: _formsPanel(wide: true),
                    ),
                  ),
                ],
              ),
            );
          }
          return _buildMobileView(context);
        },
      ),
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const _LoginBackdrop(),
        SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMobileHeader(),
              _buildMobileTitles(),
              _buildMobileFeatures(),
              _buildMobileFormCard(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      ],
    );
  }

  Widget _buildMobileHeader() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: _Logo(compact: true),
    );
  }

  Widget _buildMobileTitles() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                text: 'Smarter Property ',
                children: [
                  TextSpan(
                    text: 'Management',
                    style: _p(28, w: FontWeight.w700, color: AppColors.royalBlue, height: 1.16),
                  ),
                ],
              ),
              maxLines: 1,
              softWrap: false,
              style: _p(28, w: FontWeight.w700, color: AppColors.navy, height: 1.16),
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Find, Rent and Manage Properties with Ease',
              maxLines: 1,
              softWrap: false,
              style: _p(
                15,
                w: FontWeight.w400,
                color: AppColors.navy.withValues(alpha: 0.9),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileFeatures() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 22, 20, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _MobileFeatureItem(
              icon: Icons.home_rounded,
              label: 'Manage\nProperties',
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: _MobileFeatureItem(
              icon: Icons.groups_rounded,
              label: 'Connect\nTenants',
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: _MobileFeatureItem(
              icon: Icons.trending_up_rounded,
              label: 'Grow Your\nBusiness',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileFormCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: Obx(() {
          final isOtpSent = auth.isOtpSent.value;
          final loading = auth.isLoading.value;
          final errMsg = auth.errorMessage.value;
          final phoneErr =
              auth.phoneError.value.isNotEmpty ? auth.phoneError.value : null;
          final otpErr =
              auth.otpError.value.isNotEmpty ? auth.otpError.value : null;
          final secondsRemaining = auth.secondsRemaining.value;

          return Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E50AA).withValues(alpha: 0.12),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(22, isOtpSent ? 26 : 22, 22, 8),
                  child: isOtpSent
                      ? _buildMobileVerifyContent(
                          loading: loading,
                          otpErr: otpErr,
                          secondsRemaining: secondsRemaining,
                          errMsg: errMsg,
                        )
                      : _buildMobileLoginContent(
                          loading: loading,
                          phoneErr: phoneErr,
                          errMsg: errMsg,
                        ),
                ),
                if (!isOtpSent) const _CardSkyline(),
              ],
            ),
          );
        }),
    );
  }

  Widget _buildMobileLoginContent({
    required bool loading,
    required String? phoneErr,
    required String errMsg,
  }) {
    return Column(
      children: [
        const _LoginCardLogo(size: 52),
        const SizedBox(height: 14),
        Text.rich(
          TextSpan(
            text: 'Welcome ',
            children: [
              TextSpan(
                text: 'Back!',
                style: _p(26, w: FontWeight.w700, color: AppColors.royalBlue),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: _p(26, w: FontWeight.w700, color:AppColors.navy),
        ),
        const SizedBox(height: 6),
        Text(
          'Login to your Agremate account',
          textAlign: TextAlign.center,
          style: _p(14, color: const Color(0xFF6B7A99)),
        ),
        const SizedBox(height: 22),
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          style: _p(15, w: FontWeight.w500, color: AppColors.textDark),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            hoverColor: Colors.transparent,
            hintText: 'Enter 10 digit mobile number',
            hintStyle: _p(14, color: const Color(0xFF8C9BAE)),
            errorText: phoneErr,
            errorStyle: _p(11, color: AppColors.error),
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            prefixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 16),
                const Icon(Icons.call, color:AppColors.navy, size: 18),
                const SizedBox(width: 8),
                Text(
                  AppStrings.countryCode,
                  style: _p(15, w: FontWeight.w600, color:AppColors.navy),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 1,
                  height: 20,
                  color: const Color(0xFFCBD5E1),
                ),
                const SizedBox(width: 10),
              ],
            ),
            enabledBorder: _pill(const Color(0xFF2E80E5), 1.5),
            border: _pill(const Color(0xFF2E80E5), 1.5),
            focusedBorder: _pill(AppColors.sky, 2.2),
            errorBorder: _pill(AppColors.error, 1.5),
            focusedErrorBorder: _pill(AppColors.error, 2.2),
          ),
          onChanged: (val) => auth.onPhoneChanged(val),
        ),
        const SizedBox(height: 18),
        _GradientButton(
          label: AppStrings.sendOtp,
          icon: Icons.arrow_forward,
          loading: loading,
          disabled: loading,
          onTap: () => auth.onSendOtpPressed(_phoneController.text.trim()),
        ),
        if (errMsg.isNotEmpty) _errorRow(errMsg),
      ],
    );
  }

  Widget _buildMobileVerifyContent({
    required bool loading,
    required String? otpErr,
    required int secondsRemaining,
    required String errMsg,
  }) {
    return Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFE8F2FF),
          ),
          child: const Icon(Icons.verified_user_rounded, size: 26, color: Color(0xFF0B4FD0)),
        ),
        const SizedBox(height: 12),
        Text(
          AppStrings.verifyOtp,
          textAlign: TextAlign.center,
          style: _p(24, w: FontWeight.w700, color:AppColors.navy),
        ),
        const SizedBox(height: 6),
        Text(
          auth.isOtpSent.value
              ? AppStrings.otpSentTo(
                  AuthController.otpLength,
                  auth.phoneNumber.value,
                )
              : 'Enter the ${AuthController.otpLength} digit code sent to your mobile number',
          textAlign: TextAlign.center,
          style: _p(13.5, color: const Color(0xFF6B7A99)),
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, c) {
            const gap = 12.0;
            final n = AuthController.otpLength;
            final box = math.min(56.0, (c.maxWidth - gap * (n - 1)) / n);
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < n; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  SizedBox(
                    width: box,
                    height: box,
                    child: _otpBox(i, otpErr != null),
                  ),
                ],
              ],
            );
          },
        ),
        if (otpErr != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              otpErr,
              textAlign: TextAlign.center,
              style: _p(12, color: AppColors.error),
            ),
          ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  overlayColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                onPressed: loading || secondsRemaining > 0
                    ? null
                    : () => auth.onResendOtpPressed(),
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 16,
                  color: secondsRemaining > 0 ? AppColors.hintGrey : AppColors.royalBlue,
                ),
                label: Text(
                  secondsRemaining > 0
                      ? AppStrings.resendOtpIn(
                          auth.formatTime(secondsRemaining),
                        )
                      : AppStrings.resendOtp,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _p(
                    12.5,
                    w: FontWeight.w600,
                    color: secondsRemaining > 0 ? AppColors.hintGrey : AppColors.royalBlue,
                  ),
                ),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(overlayColor: Colors.transparent),
              onPressed: loading
                  ? null
                  : () {
                      auth.onChangeNumberPressed();
                      _clearOtpBoxes();
                    },
              child: Text(
                AppStrings.changeNumber,
                style: _p(12.5, w: FontWeight.w600, color: AppColors.textGrey),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _GradientButton(
          label: 'Verify & Login',
          loading: loading,
          disabled: loading,
          onTap: () => auth.onVerifyOtpPressed(_otpValue.trim()),
        ),
        if (errMsg.isNotEmpty) _errorRow(errMsg),
      ],
    );
  }

  Widget _formsPanel({required bool wide}) {
    final content = Obx(() {
      final isOtpSent = auth.isOtpSent.value;
      final loading = auth.isLoading.value;
      final errMsg = auth.errorMessage.value;
      final phoneErr =
      auth.phoneError.value.isNotEmpty ? auth.phoneError.value : null;
      final otpErr = auth.otpError.value.isNotEmpty ? auth.otpError.value : null;
      final secondsRemaining = auth.secondsRemaining.value;

      return isOtpSent
          ? _verifyCard(
              isOtpSent: isOtpSent,
              loading: loading,
              otpErr: otpErr,
              secondsRemaining: secondsRemaining,
              errMsg: errMsg,
            )
          : _loginCard(
              isOtpSent: isOtpSent,
              loading: loading,
              phoneErr: phoneErr,
              errMsg: errMsg,
            );
    });

    return Padding(
      padding: EdgeInsets.fromLTRB(wide ? 12 : 20, 24, wide ? 48 : 20, 24),
      child: Center(
        child: wide
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(width: 480, child: content),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: content,
              ),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(32, 34, 32, 32),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF1E50AA).withValues(alpha: 0.10),
          blurRadius: 36,
          offset: const Offset(0, 16),
        ),
      ],
    ),
    child: child,
  );

  Widget _loginCard({
    required bool isOtpSent,
    required bool loading,
    required String? phoneErr,
    required String errMsg,
  }) {
    return _card(
      child: Column(
        children: [
          _loginFields(
            loading: loading,
            isOtpSent: isOtpSent,
            phoneErr: phoneErr,
            errMsg: errMsg,
          ),
          if (errMsg.isNotEmpty) _errorRow(errMsg),
          const SizedBox(height: 8),
          const _CardSkyline(),
        ],
      ),
    );
  }

  Widget _loginFields({
    required bool loading,
    required bool isOtpSent,
    required String? phoneErr,
    required String errMsg,
  }) {
    return Column(
      children: [
          const _LoginCardLogo(),
          const SizedBox(height: 16),
          Text.rich(
            TextSpan(
              text: 'Welcome ',
              children: [TextSpan(text: 'Back!', style: _p(28, w: FontWeight.w700, color: AppColors.royalBlue))],
            ),
            textAlign: TextAlign.center,
            style: _p(28, w: FontWeight.w700, color:AppColors.navy),
          ),
          const SizedBox(height: 8),
          Text('Login to your Agremate account',
              textAlign: TextAlign.center,
              style: _p(14, color: const Color(0xFF5C6B82))),
          const SizedBox(height: 22),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            style: _p(17, w: FontWeight.w500, color: AppColors.textDark),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              hoverColor: Colors.transparent,
              hintText: 'Enter 10 digit mobile number',
              hintStyle: _p(15, color: const Color(0xFF6B7A99)),
              errorText: phoneErr,
              errorStyle: _p(11, color: AppColors.error),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
              prefixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(width: 16),
                  const Icon(Icons.phone_outlined, color: AppColors.royalBlue, size: 20),
                  const SizedBox(width: 8),
                  Text(AppStrings.countryCode,
                      style: _p(16, w: FontWeight.w600, color: AppColors.textDark)),
                  const SizedBox(width: 10),
                  Container(width: 1, height: 18, color: const Color(0xFFD5DEEA)),
                  const SizedBox(width: 10),
                ],
              ),
              enabledBorder: _pill(const Color(0xFF2E80E5), 1.6),
              border: _pill(const Color(0xFF2E80E5), 1.6),
              focusedBorder: _pill(AppColors.sky, 2),
              errorBorder: _pill(AppColors.error, 1.6),
              focusedErrorBorder: _pill(AppColors.error, 2),
            ),
            onChanged: (val) => auth.onPhoneChanged(val),
          ),
          const SizedBox(height: 18),
          _GradientButton(
            label: AppStrings.sendOtp,
            icon: Icons.arrow_forward,
            loading: loading && !isOtpSent,
            disabled: loading,
            onTap: () => auth.onSendOtpPressed(_phoneController.text.trim()),
          ),
        ],
    );
  }

  OutlineInputBorder _pill(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(999),
    borderSide: BorderSide(color: color, width: width),
  );


  Widget _verifyCard({
    required bool isOtpSent,
    required bool loading,
    required String? otpErr,
    required int secondsRemaining,
    required String errMsg,
  }) {
    return _card(
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFE8F2FF),
            ),
            child: const Icon(Icons.verified_user_rounded, size: 28, color: Color(0xFF0B4FD0)),
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.verifyOtp,
            textAlign: TextAlign.center,
            style: _p(26, w: FontWeight.w700, color: AppColors.navy),
          ),
          const SizedBox(height: 6),
          Text(
            isOtpSent
                ? AppStrings.otpSentTo(AuthController.otpLength, auth.phoneNumber.value)
                : 'Enter the ${AuthController.otpLength} digit code sent to your mobile number',
            textAlign: TextAlign.center,
            style: _p(14, color: const Color(0xFF5C6B82)),
          ),
          const SizedBox(height: 26),
          LayoutBuilder(builder: (context, c) {
            const gap = 14.0;
            final n = AuthController.otpLength;
            final box = math.min(64.0, (c.maxWidth - gap * (n - 1)) / n);
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < n; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  SizedBox(width: box, height: box, child: _otpBox(i, otpErr != null)),
                ],
              ],
            );
          }),
          if (otpErr != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                otpErr,
                textAlign: TextAlign.center,
                style: _p(13, color: AppColors.error),
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    overlayColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  onPressed: loading || secondsRemaining > 0
                      ? null
                      : () => auth.onResendOtpPressed(),
                  icon: Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: secondsRemaining > 0 ? AppColors.hintGrey : AppColors.royalBlue,
                  ),
                  label: Text(
                    secondsRemaining > 0
                        ? AppStrings.resendOtpIn(auth.formatTime(secondsRemaining))
                        : AppStrings.resendOtp,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _p(
                      13.5,
                      w: FontWeight.w600,
                      color: secondsRemaining > 0 ? AppColors.hintGrey : AppColors.royalBlue,
                    ),
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(overlayColor: Colors.transparent),
                onPressed: loading
                    ? null
                    : () {
                        auth.onChangeNumberPressed();
                        _clearOtpBoxes();
                      },
                child: Text(
                  AppStrings.changeNumber,
                  style: _p(13.5, w: FontWeight.w600, color: AppColors.textGrey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _GradientButton(
            label: 'Verify & Login',
            loading: loading && isOtpSent,
            disabled: loading,
            onTap: () => auth.onVerifyOtpPressed(_otpValue.trim()),
          ),
          if (errMsg.isNotEmpty) _errorRow(errMsg),
        ],
      ),
    );
  }

  Widget _otpBox(int i, bool hasError) {
    return Focus(
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace &&
            _otpControllers[i].text.isEmpty &&
            i > 0) {
          _otpControllers[i - 1].clear();
          _otpNodes[i - 1].requestFocus();
          auth.onOtpChanged(_otpValue);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: TextField(
        controller: _otpControllers[i],
        focusNode: _otpNodes[i],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: _p(22, w: FontWeight.w700, color:AppColors.navy),
        decoration: InputDecoration(
          filled: true,
          fillColor: const Color(0xFFF7FAFF),
          hoverColor: Colors.transparent,
          counterText: '',
          isDense: true,
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: hasError ? AppColors.error: const Color(0xFFD6E4F5), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: hasError ? AppColors.error: AppColors.royalBlue, width: 2),
          ),
        ),
        onChanged: (v) {
          if (v.isNotEmpty && i < AuthController.otpLength - 1) {
            _otpNodes[i + 1].requestFocus();
          }
          auth.onOtpChanged(_otpValue);
        },
      ),
    );
  }

  Widget _errorRow(String message) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Row(
      children: [
        const Icon(Icons.info_outline, color: AppColors.error, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(message, style: _p(13, color: AppColors.error))),
      ],
    ),
  );
}

class _GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool loading;
  final bool disabled;
  final VoidCallback onTap;

  const _GradientButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.loading = false,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(999));
    return Opacity(
      opacity: (loading || disabled) ? 0.65 : 1,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: const LinearGradient(colors: [Color(0xFF0B4FD0), AppColors.sky]),
          boxShadow: [
            BoxShadow(
              color: AppColors.royalBlue.withValues(alpha: 0.3),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: (loading || disabled) ? null : onTap,
            child: Center(
              child: loading
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
                  : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label,
                      style: _p(16, w: FontWeight.w600, color: Colors.white)),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Icon(icon, color: Colors.white, size: 18),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _panelGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF5EA8FF), Color(0xFF9CCBFF), Color(0xFFE3EFFF)],
);

class _BrandPanelWide extends StatelessWidget {
  const _BrandPanelWide();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final textWidth = math.min(620.0, c.maxWidth * 0.46);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(56, 40, 24, 0),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: c.maxHeight * 0.58,
                  maxWidth: textWidth,
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: _BrandText(wide: true),
                ),
              ),
            ),
            const Expanded(child: _HouseScene()),
          ],
        );
      },
    );
  }
}

class _LoginBackdrop extends StatelessWidget {
  const _LoginBackdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/house.jpg',
          fit: BoxFit.cover,
          alignment: Alignment.center,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x66EAF6FF),
                Color(0x220B4FD0),
                Color(0x660B3F86),
              ],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        ),
      ],
    );
  }
}

class _BrandPanelNarrow extends StatelessWidget {
  const _BrandPanelNarrow();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: _panelGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(70)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(24, 40, 24, 0),
            child: _BrandText(wide: false),
          ),
          SizedBox(height: 230, child: _HouseScene()),
        ],
      ),
    );
  }
}

class _BrandText extends StatelessWidget {
  final bool wide;
  const _BrandText({required this.wide});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Logo(),
        const SizedBox(height: 28),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              text: 'Smarter Property ',
              children: [
                TextSpan(
                  text: 'Management',
                  style: _p(wide ? 42 : 32, w: FontWeight.w700, color: AppColors.royalBlue, height: 1.08),
                ),
              ],
            ),
            maxLines: 1,
            softWrap: false,
            style: _p(wide ? 42 : 32, w: FontWeight.w700, color: AppColors.navy, height: 1.08),
          ),
        ),
        const SizedBox(height: 12),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Find, Rent and Manage Properties with Ease',
            maxLines: 1,
            softWrap: false,
            style: _p(wide ? 18 : 16, color: const Color(0xFF163A66), height: 1.4),
          ),
        ),
        const SizedBox(height: 28),
        const Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Feature(icon: Icons.home_rounded, label: 'Manage\nProperties'),
            SizedBox(width: 48),
            _Feature(icon: Icons.groups_rounded, label: 'Connect\nTenants'),
            SizedBox(width: 48),
            _Feature(icon: Icons.trending_up_rounded, label: 'Grow Your\nBusiness'),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _HouseScene extends StatelessWidget {
  const _HouseScene();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}


class _Logo extends StatelessWidget {
  final bool compact;
  const _Logo({this.compact = false});

  @override
  Widget build(BuildContext context) {
    final box = compact ? 52.0 : 64.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: box,
          height: box,
          child: Image.asset(
            'assets/images/agremate_logo_1.png',
            fit: BoxFit.contain,
          ),
        ),
        SizedBox(width: compact ? 10 : 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Agremate',
              style: _p(compact ? 22 : 30, w: FontWeight.w700, color: AppColors.navy, height: 1),
            ),
            const SizedBox(height: 4),
            Text(
              'Rent • Manage • Grow',
              style: _p(compact ? 12 : 13, w: FontWeight.w500, color: AppColors.navy),
            ),
          ],
        ),
      ],
    );
  }
}

class _HousePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final roof = Paint()
      ..color = AppColors.royalBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(s.width * .06, s.height * .55)
      ..lineTo(s.width * .48, s.height * .10)
      ..lineTo(s.width * .90, s.height * .55);
    canvas.drawPath(path, roof);

    final win = Paint()..color =AppColors.navy;
    final w = s.width * .12;
    for (final dx in [.30, .45]) {
      for (final dy in [.48, .70]) {
        canvas.drawRect(Rect.fromLTWH(s.width * dx, s.height * dy, w, w), win);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _Feature extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Feature({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 110,
      child: Column(
        children: [
          Container(
            width: 72,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.royalBlue.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, size: 34, color: AppColors.royalBlue),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            textAlign: TextAlign.center,
            style: _p(13, w: FontWeight.w500, color: AppColors.navy, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _MobileFeatureItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MobileFeatureItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.royalBlue.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(icon, size: 32, color: AppColors.royalBlue),
        ),
        const SizedBox(height: 12),
        Text(
          label,
          textAlign: TextAlign.center,
          style: _p(12, w: FontWeight.w600, color:AppColors.navy, height: 1.25),
        ),
      ],
    );
  }
}


class _LoginCardLogo extends StatelessWidget {
  final double size;
  const _LoginCardLogo({this.size = 58});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/images/agremate_logo_1.png',
        fit: BoxFit.contain,
      ),
    );
  }
}

class _CardSkyline extends StatelessWidget {
  const _CardSkyline();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 42,
      width: double.infinity,
      child: CustomPaint(painter: _CardSkylinePainter()),
    );
  }
}

class _CardSkylinePainter extends CustomPainter {
  const _CardSkylinePainter();

  @override
  void paint(Canvas canvas, Size s) {
    final fill = Paint()..color = const Color(0xFFD7E8FA);
    final bars = [
      [0.02, 0.08, 0.45],
      [0.11, 0.06, 0.7],
      [0.18, 0.09, 0.4],
      [0.28, 0.07, 0.85],
      [0.36, 0.08, 0.55],
      [0.45, 0.1, 0.95],
      [0.56, 0.07, 0.5],
      [0.64, 0.09, 0.75],
      [0.74, 0.06, 0.42],
      [0.81, 0.08, 0.68],
      [0.90, 0.07, 0.5],
    ];
    for (final b in bars) {
      final bh = s.height * b[2];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(s.width * b[0], s.height - bh, s.width * b[1], bh),
          const Radius.circular(2),
        ),
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

