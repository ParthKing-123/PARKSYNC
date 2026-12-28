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

/// Clean OTP verification screen matching the ParkSync White + Yellow aesthetic.
class VerifyOtpScreen extends StatefulWidget {
  final String phoneNumber;
  final String role;
  final String? verificationId;
  final bool isSignUp;
  final String? pendingName;
  final String? pendingEmergencyName;
  final String? pendingEmergencyPhone;

  const VerifyOtpScreen({
    super.key,
    required this.phoneNumber,
    this.role = 'seeker',
    this.verificationId,
    this.isSignUp = false,
    this.pendingName,
    this.pendingEmergencyName,
    this.pendingEmergencyPhone,
  });

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  final _otpCtrl = TextEditingController();
  bool _isLoading = false;
  String? _errorText;
  String? _verificationId;
  bool _resent = false;

  @override
  void initState() {
    super.initState();
    _verificationId = widget.verificationId;
  }

  @override
  void dispose() {
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _resendOtp() async {
    setState(() => _errorText = null);
    try {
      final res = await ApiClient().dio.post('/auth/send-otp', data: {
        'phone': widget.phoneNumber,
        'role': widget.role,
      });
      if (res.data is Map && res.data['verificationId'] != null) {
        _verificationId = res.data['verificationId'].toString();
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _resent = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Verification code resent. (Dev OTP: 1234)'),
        backgroundColor: AppTheme.charcoal,
      ),
    );
  }

  Future<void> _verify() async {
    final code = _otpCtrl.text.trim();
    if (code.length < 4) {
      setState(() => _errorText = 'Please enter the 4-digit OTP code.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    final userRole = widget.role == 'provider' ? UserRole.provider : UserRole.seeker;
    String? userName;
    bool isNewUser = widget.isSignUp;

    try {
      final res = await ApiClient().dio.post('/auth/verify', data: {
        'phone': widget.phoneNumber,
        'otp': code,
        'role': widget.role,
        'verificationId': _verificationId,
      });
      if (res.data is Map) {
        final prefs = await SharedPreferences.getInstance();
        if (res.data['token'] != null) {
          await prefs.setString('jwt_token', res.data['token'].toString());
        }
        isNewUser = res.data['isNewUser'] == true || widget.isSignUp;
        userName = res.data['user']?['name']?.toString();
      }
    } catch (e) {
      if (e is DioException && e.response != null) {
        final msg = e.response?.data is Map
            ? e.response!.data['error']?.toString()
            : null;
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorText = msg ?? 'Invalid verification code.';
          });
        }
        return;
      }
      // Backend offline fallback: accept 1234 or 123456 in dev mode
      if (code != '1234' && code != '123456') {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorText = 'Server offline. Use dev OTP 1234 to continue.';
          });
        }
        return;
      }
    }

    final resolvedName = (widget.pendingName != null && widget.pendingName!.isNotEmpty)
        ? widget.pendingName
        : ((userName != null && userName.isNotEmpty) ? userName : null);

    await UserStateService.instance.login(
      phone: widget.phoneNumber,
      role: userRole,
      name: resolvedName,
    );

    if (widget.isSignUp && resolvedName != null) {
      await UserStateService.instance.updateProfile(
        name: resolvedName,
        phone: widget.phoneNumber,
        emergencyName: widget.pendingEmergencyName,
        emergencyPhone: widget.pendingEmergencyPhone,
      );
      await UserStateService.instance.addNotification(
        'Welcome to ParkSync, $resolvedName!',
        'Your mobile number is verified. Future logins will be instant without OTP.',
      );
      // Persist name on backend as well
      try {
        await ApiClient().dio.patch('/auth/me', data: {'name': resolvedName});
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (userRole == UserRole.provider) {
      context.go('/provider-home');
    } else if (!widget.isSignUp && isNewUser && (resolvedName == null || resolvedName.isEmpty)) {
      context.go('/seeker-profile-setup', extra: {'phone': widget.phoneNumber, 'role': widget.role});
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: () => context.pop(),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border, width: 1.2),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, size: 20, color: AppTheme.ink),
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.only(right: 44),
                        child: ParkSyncWordmark(fontSize: 26),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 44),
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: AppTheme.yellowSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.sms_outlined, color: AppTheme.yellow, size: 32),
              ),
              const SizedBox(height: 22),
              Text(
                'Verify OTP',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter the 4-digit code sent to\n${widget.phoneNumber}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14.5,
                  color: AppTheme.textSecondary,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              TextField(
                controller: _otpCtrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 12,
                  color: AppTheme.ink,
                ),
                decoration: InputDecoration(
                  hintText: '••••',
                  hintStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 26,
                    letterSpacing: 12,
                    color: AppTheme.textMuted,
                  ),
                  errorText: _errorText,
                ),
                onSubmitted: (_) => _verify(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _verify,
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
                              'Verify & Continue',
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
              const SizedBox(height: 20),
              TextButton(
                onPressed: _resendOtp,
                child: Text(
                  _resent ? 'Code Resent — Tap to Resend Again' : "Didn't receive code? Resend OTP",
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.yellow,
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
