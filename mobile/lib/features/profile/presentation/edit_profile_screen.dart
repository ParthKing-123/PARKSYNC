import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/api_client.dart';
import '../../../core/user_state_service.dart';
import '../../../shared/theme/app_theme.dart';

/// Exact "Edit profile" screen matching attached screenshot:
/// - Dark header (#141414) with white "←" arrow and centered "Edit profile"
/// - Overlapping rounded white sheet with circular avatar + yellow camera badge
/// - Full name, Email address, read-only OTP-verified Phone number
/// - Amber shield + "Emergency Contact (Nominee)" + Nominee Name & Phone
/// - Bottom full-width yellow "Save Profile →" button with realtime local + backend sync
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _nomineeNameCtrl = TextEditingController();
  final _nomineePhoneCtrl = TextEditingController();

  String _avatarBase64 = '';
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final state = UserStateService.instance;
    _nameCtrl.text = state.rawUserName.isNotEmpty ? state.rawUserName : state.userName;
    _emailCtrl.text = state.userEmail;
    _phoneCtrl.text = state.phoneNumber.replaceFirst('+91', '').trim();
    _nomineeNameCtrl.text = state.emergencyContactName;
    _nomineePhoneCtrl.text = state.emergencyContactPhone;
    _avatarBase64 = state.avatarBase64;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _nomineeNameCtrl.dispose();
    _nomineePhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      if (files.isNotEmpty) {
        final file = files.first;
        final bytes = await file.readAsBytes();
        if (bytes.length > 2 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please pick an image smaller than 2 MB.')),
            );
          }
          return;
        }
        setState(() => _avatarBase64 = base64Encode(bytes));
      }
    } catch (e) {
      debugPrint('[EditProfile] Avatar pick error: $e');
    }
  }

  Future<void> _saveProfile() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final nomineeName = _nomineeNameCtrl.text.trim();
    final nomineePhone = _nomineePhoneCtrl.text.trim();

    if (name.length < 2) {
      setState(() => _errorText = 'Please enter your full name.');
      return;
    }
    if (email.isNotEmpty && !RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(email)) {
      setState(() => _errorText = 'Please enter a valid email address.');
      return;
    }

    setState(() {
      _errorText = null;
      _isSaving = true;
    });

    // 1. Real-time local state update (Profile tab updates immediately!)
    await UserStateService.instance.updateProfile(
      name: name,
      email: email,
      avatarBase64: _avatarBase64,
      emergencyName: nomineeName,
      emergencyPhone: nomineePhone,
    );

    // 2. Sync to backend in real time when authenticated
    if (UserStateService.instance.isLoggedIn) {
      try {
        await ApiClient().dio.patch('/auth/me', data: {
          'name': name,
          'email': email,
          'profileImageUrl': _avatarBase64.isNotEmpty ? 'data:image/png;base64,$_avatarBase64' : null,
        });
      } catch (e) {
        debugPrint('[EditProfile] Backend sync fallback: $e');
      }
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile updated successfully.'),
        backgroundColor: AppTheme.charcoalDark,
        duration: Duration(seconds: 2),
      ),
    );

    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home', extra: 4);
    }
  }

  @override
  Widget build(BuildContext context) {
    Uint8List? avatarBytes;
    if (_avatarBase64.isNotEmpty) {
      try {
        avatarBytes = base64Decode(_avatarBase64);
      } catch (_) {}
    }

    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Dark Top Header ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 22),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.white, size: 24),
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home', extra: 4);
                      }
                    },
                  ),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 48),
                        child: Text(
                          'Edit profile',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Overlapping White Curved Sheet + Centered Avatar ────────
            Expanded(
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 38),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.surface(context),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(22, 66, 22, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Full name
                                const _ProfileFieldLabel('Full name'),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _nameCtrl,
                                  textCapitalization: TextCapitalization.words,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.inkText(context),
                                  ),
                                  decoration: _outlinedDecoration(context, 'Enter your full name'),
                                ),

                                const SizedBox(height: 18),

                                // Email address
                                const _ProfileFieldLabel('Email address'),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.inkText(context),
                                  ),
                                  decoration: _outlinedDecoration(context, 'e.g. laura@example.com'),
                                ),

                                const SizedBox(height: 18),

                                // Phone number (OTP-locked, read-only)
                                const _ProfileFieldLabel('Phone number'),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _phoneCtrl,
                                  readOnly: true,
                                  enabled: false,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.inkText(context),
                                  ),
                                  decoration: _outlinedDecoration(context, 'OTP Verified Phone'),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '* Phone number is verified via OTP and cannot be changed.',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12.5,
                                    fontStyle: FontStyle.italic,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),

                                const SizedBox(height: 26),

                                // Emergency Contact (Nominee)
                                Row(
                                  children: [
                                    const Icon(Icons.verified_user_rounded, size: 19, color: Color(0xFFD97706)),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Emergency Contact (Nominee)',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFFB45309),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Used when someone needs to reach a guardian/emergency contact for your vehicle via masked calling.',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                    height: 1.4,
                                  ),
                                ),

                                const SizedBox(height: 16),

                                const _ProfileFieldLabel('Nominee Name'),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _nomineeNameCtrl,
                                  textCapitalization: TextCapitalization.words,
                                  style: GoogleFonts.plusJakartaSans(fontSize: 15.5, color: AppTheme.inkText(context)),
                                  decoration: _softDecoration(context, 'e.g. Ramesh Verma (Parent)'),
                                ),

                                const SizedBox(height: 14),

                                const _ProfileFieldLabel('Nominee Phone Number'),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _nomineePhoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10),
                                  ],
                                  style: GoogleFonts.plusJakartaSans(fontSize: 15.5, color: AppTheme.inkText(context)),
                                  decoration: _softDecoration(context, '10-digit emergency number'),
                                ),

                                if (_errorText != null) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    _errorText!,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.error,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),

                        // Bottom pinned Save Profile button
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
                            child: SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _isSaving ? null : _saveProfile,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.yellow,
                                  foregroundColor: AppTheme.ink,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  padding: const EdgeInsets.symmetric(horizontal: 22),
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
                                            'Save Profile',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 16.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.ink,
                                            ),
                                          ),
                                          const Icon(Icons.arrow_forward_rounded, size: 22, color: AppTheme.ink),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Overlapping Circular Avatar + Camera Badge ────────
                  Positioned(
                    top: -10,
                    child: GestureDetector(
                      onTap: _pickAvatar,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5E7EB),
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.white, width: 4),
                              boxShadow: AppTheme.softPillShadow,
                              image: avatarBytes != null
                                  ? DecorationImage(
                                      image: MemoryImage(avatarBytes),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: avatarBytes == null
                                ? const Icon(Icons.person_rounded, size: 54, color: Color(0xFF9CA3AF))
                                : null,
                          ),
                          Positioned(
                            right: 2,
                            bottom: 2,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: AppTheme.yellow,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppTheme.white, width: 2.5),
                              ),
                              child: const Icon(Icons.photo_camera_outlined, size: 15, color: AppTheme.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _outlinedDecoration(BuildContext context, String hint) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.plusJakartaSans(fontSize: 15.5, color: AppTheme.subText(context)),
        filled: true,
        fillColor: AppTheme.surface(context),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.hairline(context), width: 1.2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.hairline(context), width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.yellow, width: 1.6),
        ),
      );

  InputDecoration _softDecoration(BuildContext context, String hint) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.plusJakartaSans(fontSize: 15, color: AppTheme.subText(context)),
        filled: true,
        fillColor: AppTheme.mutedSurface(context),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.yellow, width: 1.5),
        ),
      );
}

class _ProfileFieldLabel extends StatelessWidget {
  final String text;
  const _ProfileFieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.textSecondary,
      ),
    );
  }
}
