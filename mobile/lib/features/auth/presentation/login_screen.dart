import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/api_client.dart';
import '../../../core/user_state_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/parksync_logo.dart';

/// "Welcome back" direct phone login screen:
/// - Registered accounts log in DIRECTLY with zero OTP required!
/// - Unregistered numbers show "Account does not exist. Please sign up to create a new account."
/// - One-time OTP verification happens only during Sign Up.
class LoginScreen extends StatefulWidget {
  final String initialRole;
  const LoginScreen({super.key, this.initialRole = 'seeker'});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  String? _errorText;
  bool _accountNotFound = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _directLogin() async {
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      setState(() {
        _accountNotFound = false;
        _errorText = 'Please enter a valid 10-digit mobile number.';
      });
      return;
    }

    setState(() {
      _errorText = null;
      _accountNotFound = false;
      _isLoading = true;
    });

    final fullPhone = '+91$digits';
    final userRole = widget.initialRole == 'provider' ? UserRole.provider : UserRole.seeker;

    try {
      final res = await ApiClient().dio.post('/auth/login-phone', data: {
        'phone': fullPhone,
        'role': widget.initialRole,
      });

      if (res.data is Map && res.data['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        if (res.data['token'] != null) {
          await prefs.setString('jwt_token', res.data['token'].toString());
        }
        final user = res.data['user'] as Map?;
        await UserStateService.instance.login(
          phone: user?['phone']?.toString() ?? fullPhone,
          role: userRole,
          name: user?['name']?.toString(),
          email: user?['email']?.toString(),
        );
        if (!mounted) return;
        setState(() => _isLoading = false);
        context.go(userRole == UserRole.provider ? '/provider-home' : '/home');
        return;
      }
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) {
        // Check local verified cache too in case account was created while DB was offline
        if (UserStateService.instance.isPhoneRegisteredLocally(fullPhone)) {
          await UserStateService.instance.login(phone: fullPhone, role: userRole);
          if (!mounted) return;
          setState(() => _isLoading = false);
          context.go(userRole == UserRole.provider ? '/provider-home' : '/home');
          return;
        }
        if (mounted) {
          setState(() {
            _isLoading = false;
            _accountNotFound = true;
            _errorText = 'Account does not exist. Please sign up to create a new account.';
          });
        }
        return;
      }

      // If network/timeout/server error, fall back to local cache ONLY if verified before
      if (UserStateService.instance.isPhoneRegisteredLocally(fullPhone)) {
        await UserStateService.instance.login(phone: fullPhone, role: userRole);
        if (!mounted) return;
        setState(() => _isLoading = false);
        context.go(userRole == UserRole.provider ? '/provider-home' : '/home');
        return;
      }

      String serverMsg = 'Unable to connect to server. Please check your internet and try again.';
      if (e is DioException && e.response?.data is Map && e.response?.data['error'] != null) {
        serverMsg = e.response!.data['error'].toString();
      }
      debugPrint('[LoginScreen] login-phone error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _accountNotFound = false;
          _errorText = serverMsg;
        });
      }
      return;
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffold(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 54),

              // ParkSync logo mark
              const ParkSyncLogoMark(size: 86),
              const SizedBox(height: 20),
              const ParkSyncWordmark(fontSize: 32),

              const SizedBox(height: 44),

              // Heading
              Text(
                'Welcome back',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.inkText(context),
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Enter your registered mobile number to log in',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  color: AppTheme.subText(context),
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 36),

              // Phone input container matching screenshot
              Container(
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.surface(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _errorText != null ? AppTheme.error : AppTheme.hairline(context),
                    width: 1.3,
                  ),
                ),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '+91',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkText(context),
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 24,
                      color: AppTheme.hairline(context),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        onChanged: (_) {
                          if (_errorText != null || _accountNotFound) {
                            setState(() {
                              _errorText = null;
                              _accountNotFound = false;
                            });
                          }
                        },
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.inkText(context),
                        ),
                        decoration: InputDecoration(
                          hintText: 'Enter mobile number',
                          hintStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 15.5,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w400,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                          filled: false,
                        ),
                        onSubmitted: (_) => _directLogin(),
                      ),
                    ),
                  ],
                ),
              ),

              if (_errorText != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: AppTheme.errorSoft.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.error.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 18, color: AppTheme.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorText!,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            color: AppTheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Direct Login CTA (No OTP for existing users!)
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _directLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.yellow,
                    foregroundColor: AppTheme.ink,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: AppTheme.ink),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Log In',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.ink,
                              ),
                            ),
                            const Icon(Icons.arrow_forward_rounded, size: 20, color: AppTheme.ink),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 40),

              // or divider
              Row(
                children: [
                  const Expanded(child: Divider(color: AppTheme.borderLight, thickness: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'or',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider(color: AppTheme.borderLight, thickness: 1)),
                ],
              ),

              const SizedBox(height: 32),

              // Don't have an account? Create Account ->
              Text(
                _accountNotFound ? 'New to ParkSync?' : "Don't have an account?",
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => context.push('/role-selection'),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Create Account',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.yellow,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded, size: 17, color: AppTheme.yellow),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
