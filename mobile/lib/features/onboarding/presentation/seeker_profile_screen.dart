import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/api_client.dart';
import '../../../core/user_state_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/parksync_logo.dart';

/// Exact "Personal Details" screen matching attached screenshot:
/// - Rounded square back button + centered ParkSync wordmark
/// - Soft yellow circular person outline icon badge
/// - Bold "Personal Details" heading
/// - Full Name input (yellow focus border)
/// - Phone Number input
/// - Emergency Contact optional card with "+" button
/// - Full-width yellow "Next →" button
/// - "or" divider + "Already have an account? Log In"
class SeekerProfileScreen extends StatefulWidget {
  final String? initialPhone;
  final String role;

  const SeekerProfileScreen({
    super.key,
    this.initialPhone,
    this.role = 'seeker',
  });

  @override
  State<SeekerProfileScreen> createState() => _SeekerProfileScreenState();
}

class _SeekerProfileScreenState extends State<SeekerProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _nameFocus = FocusNode();

  String _emergencyName = '';
  String _emergencyPhone = '';
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final state = UserStateService.instance;
    if (state.rawUserName.isNotEmpty) {
      _nameCtrl.text = state.rawUserName;
    }
    final phone = widget.initialPhone ?? state.phoneNumber;
    if (phone.isNotEmpty) {
      _phoneCtrl.text = phone.replaceAll('+91', '').trim();
    }
    _emergencyName = state.emergencyContactName;
    _emergencyPhone = state.emergencyContactPhone;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _nameFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _openEmergencyContactModal() {
    final nameCtrl = TextEditingController(text: _emergencyName);
    final phoneCtrl = TextEditingController(text: _emergencyPhone);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          20,
          24,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Emergency Contact',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Add a trusted family contact for parking emergencies.',
              style: GoogleFonts.plusJakartaSans(fontSize: 13.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                hintText: 'Contact Name',
                prefixIcon: Icon(Icons.person_outline_rounded, color: AppTheme.textMuted),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: const InputDecoration(
                hintText: '10-digit Mobile Number',
                prefixIcon: Icon(Icons.phone_outlined, color: AppTheme.textMuted),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _emergencyName = nameCtrl.text.trim();
                    _emergencyPhone = phoneCtrl.text.trim();
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('Save Contact'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onNext() async {
    final name = _nameCtrl.text.trim();
    final digits = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');

    if (name.length < 2) {
      setState(() => _errorText = 'Please enter your full name.');
      return;
    }
    if (digits.length < 10) {
      setState(() => _errorText = 'Please enter a valid 10-digit phone number.');
      return;
    }

    setState(() {
      _errorText = null;
      _isSaving = true;
    });

    final fullPhone = '+91$digits';
    String? verificationId;

    // One-time OTP verification during Sign Up only
    try {
      final res = await ApiClient().dio.post('/auth/send-otp', data: {
        'phone': fullPhone,
        'role': widget.role,
      });
      if (res.data is Map && res.data['verificationId'] != null) {
        verificationId = res.data['verificationId'].toString();
      }
    } catch (e) {
      debugPrint('[SeekerProfileScreen] send-otp offline fallback: $e');
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    context.push('/verify-otp', extra: {
      'phone': fullPhone,
      'role': widget.role,
      'verificationId': verificationId,
      'isSignUp': true,
      'name': name,
      'emergencyName': _emergencyName,
      'emergencyPhone': _emergencyPhone,
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasEmergency = _emergencyPhone.isNotEmpty;

    return Scaffold(
      backgroundColor: AppTheme.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Top bar
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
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
                        child: ParkSyncWordmark(fontSize: 28),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 36),

              // Person badge
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: AppTheme.yellowSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person_outline_rounded, color: AppTheme.yellow, size: 32),
              ),

              const SizedBox(height: 20),

              Text(
                'Personal Details',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 28),

              // Full Name input
              TextField(
                controller: _nameCtrl,
                focusNode: _nameFocus,
                textCapitalization: TextCapitalization.words,
                style: GoogleFonts.plusJakartaSans(fontSize: 16, color: AppTheme.ink),
                decoration: const InputDecoration(
                  hintText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline_rounded, color: AppTheme.textMuted, size: 22),
                ),
              ),

              const SizedBox(height: 14),

              // Phone Number input
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                style: GoogleFonts.plusJakartaSans(fontSize: 16, color: AppTheme.ink),
                decoration: const InputDecoration(
                  hintText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone_outlined, color: AppTheme.textMuted, size: 21),
                ),
              ),

              const SizedBox(height: 14),

              // Emergency Contact Optional card
              InkWell(
                onTap: _openEmergencyContactModal,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border, width: 1.2),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppTheme.bgScaffold,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.borderLight),
                        ),
                        child: Icon(
                          hasEmergency ? Icons.verified_user_outlined : Icons.shield_outlined,
                          size: 18,
                          color: hasEmergency ? AppTheme.success : AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Emergency Contact',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.ink,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.bgMuted,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Optional',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hasEmergency
                                  ? '${_emergencyName.isEmpty ? "Saved Contact" : _emergencyName} · $_emergencyPhone'
                                  : 'Add family contact for emergencies',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Icon(
                          hasEmergency ? Icons.edit_outlined : Icons.add_rounded,
                          size: 17,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _errorText!,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppTheme.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 44),

              // Next CTA button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.yellow,
                    foregroundColor: AppTheme.ink,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: AppTheme.ink),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Next',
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

              const SizedBox(height: 36),

              // or divider
              Row(
                children: [
                  const Expanded(child: Divider(color: AppTheme.borderLight, thickness: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'or',
                      style: GoogleFonts.plusJakartaSans(fontSize: 14, color: AppTheme.textMuted),
                    ),
                  ),
                  const Expanded(child: Divider(color: AppTheme.borderLight, thickness: 1)),
                ],
              ),

              const SizedBox(height: 26),

              Text(
                'Already have an account?',
                style: GoogleFonts.plusJakartaSans(fontSize: 15, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => context.push('/login'),
                child: Text(
                  'Log In',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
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
