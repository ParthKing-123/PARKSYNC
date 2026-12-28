import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/api_client.dart';
import '../../../../core/parking_service.dart';
import '../../../../core/user_state_service.dart';
import '../../../../shared/theme/app_theme.dart';

/// Exact "Add Vehicle" screen matching attached screenshot:
/// - Light off-white bg, "← Add Vehicle" app bar
/// - White rounded card: "Register Vehicle" + "Enter details below to add a car to your profile"
/// - Make (Brand), Model, License Plate Number (with inline "Verify" button), Chassis Number
/// - Free third-party verification via backend /api/vehicles/verify (NHTSA vPIC + Indian RTO/WMI)
/// - Bottom full-width yellow "Save & Register →" button
class AddVehicleScreen extends StatefulWidget {
  final bool isFromOnboarding;
  const AddVehicleScreen({super.key, this.isFromOnboarding = false});

  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  final _makeCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _chassisCtrl = TextEditingController();

  bool _isVerifying = false;
  bool _isSaving = false;
  bool _isVerified = false;
  Map<String, dynamic>? _verificationResult;
  String? _errorText;

  @override
  void dispose() {
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _plateCtrl.dispose();
    _chassisCtrl.dispose();
    super.dispose();
  }

  void _resetVerification() {
    if (_isVerified || _verificationResult != null) {
      setState(() {
        _isVerified = false;
        _verificationResult = null;
      });
    }
  }

  Future<void> _onVerify() async {
    final plate = _plateCtrl.text.trim();
    final chassis = _chassisCtrl.text.trim();

    if (plate.isEmpty) {
      setState(() => _errorText = 'Please enter a license plate number first.');
      return;
    }

    setState(() {
      _errorText = null;
      _isVerifying = true;
    });

    final result = await ParkingService.verifyVehicle(
      plateNumber: plate,
      chassisNumber: chassis,
      make: _makeCtrl.text.trim(),
      model: _modelCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() {
      _isVerifying = false;
      _verificationResult = result;
      _isVerified = result['verified'] == true;
      // Auto-fill Make / Model if decoded and currently blank
      if (_makeCtrl.text.trim().isEmpty && result['decodedMake'] != null) {
        _makeCtrl.text = result['decodedMake'].toString();
      }
      if (_modelCtrl.text.trim().isEmpty && result['decodedModel'] != null) {
        _modelCtrl.text = result['decodedModel'].toString();
      }
    });
  }

  Future<void> _onSave() async {
    final make = _makeCtrl.text.trim();
    final model = _modelCtrl.text.trim();
    final plate = _plateCtrl.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final chassis = _chassisCtrl.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

    if (make.isEmpty || model.isEmpty || plate.isEmpty) {
      setState(() => _errorText = 'Please fill in Make, Model, and License Plate Number.');
      return;
    }

    setState(() {
      _errorText = null;
      _isSaving = true;
    });

    final vehicle = UserVehicle(
      id: 'veh_${DateTime.now().millisecondsSinceEpoch}',
      make: make,
      model: model,
      year: _verificationResult?['decodedYear']?.toString() ?? DateTime.now().year.toString(),
      variant: 'Standard',
      plateNumber: plate,
      chassisNumber: chassis,
      type: _verificationResult?['vehicleType']?.toString() ?? 'Car',
      isVerified: _isVerified,
      rtoOffice: _verificationResult?['rtoOffice']?.toString(),
    );

    await UserStateService.instance.addVehicle(vehicle);

    // Sync to backend in real time when logged in
    if (UserStateService.instance.isLoggedIn) {
      try {
        await ApiClient().dio.post('/vehicles', data: {
          'registrationNumber': plate,
          'make': make,
          'model': model,
          'vehicleType': vehicle.type,
          'isPrimary': UserStateService.instance.vehicles.length == 1,
        });
      } catch (e) {
        debugPrint('[AddVehicle] Backend sync skipped/offline: $e');
      }
    }

    await UserStateService.instance.addNotification(
      'Vehicle Added',
      '$make $model ($plate)${_isVerified ? " — verified" : ""} saved to your profile.',
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (widget.isFromOnboarding) {
      context.go('/home');
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home', extra: 3);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppTheme.scaffold(context);
    final surface = AppTheme.surface(context);
    final ink = AppTheme.inkText(context);
    final sub = AppTheme.subText(context);
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: ink),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home', extra: 3);
            }
          },
        ),
        titleSpacing: 0,
        title: Text(
          'Add Vehicle',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: ink,
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Register Vehicle',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: ink,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Enter details below to add a car to your profile',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          color: sub,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Divider(color: AppTheme.hairline(context), height: 1),
                      const SizedBox(height: 20),

                      // Make (Brand)
                      const _FieldLabel('Make (Brand)'),
                      const SizedBox(height: 8),
                      _SoftInput(
                        controller: _makeCtrl,
                        hint: 'e.g. Honda, Maruti, Tata',
                        capitalization: TextCapitalization.words,
                      ),

                      const SizedBox(height: 18),

                      // Model
                      const _FieldLabel('Model'),
                      const SizedBox(height: 8),
                      _SoftInput(
                        controller: _modelCtrl,
                        hint: 'e.g. Civic, Swift, Nexon',
                        capitalization: TextCapitalization.words,
                      ),

                      const SizedBox(height: 18),

                      // License Plate Number with inline Verify button
                      const _FieldLabel('License Plate Number'),
                      const SizedBox(height: 8),
                      Container(
                        height: 52,
                        padding: const EdgeInsets.only(left: 16, right: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(12),
                          border: _isVerified
                              ? Border.all(color: AppTheme.success, width: 1.4)
                              : null,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _plateCtrl,
                                textCapitalization: TextCapitalization.characters,
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9 ]')),
                                  LengthLimitingTextInputFormatter(13),
                                ],
                                onChanged: (_) => _resetVerification(),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.ink,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'e.g. MH14HZ4329',
                                  hintStyle: GoogleFonts.plusJakartaSans(
                                    fontSize: 15,
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: _isVerifying ? null : _onVerify,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: _isVerified ? AppTheme.successSoft : const Color(0xFFE5E7EB),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: _isVerifying
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppTheme.ink,
                                        ),
                                      )
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (_isVerified) ...[
                                            const Icon(Icons.verified_rounded, size: 15, color: AppTheme.success),
                                            const SizedBox(width: 4),
                                          ],
                                          Text(
                                            _isVerified ? 'Verified' : 'Verify',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: _isVerified ? AppTheme.success : const Color(0xFF4B5563),
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Chassis Number
                      const _FieldLabel('Chassis Number'),
                      const SizedBox(height: 8),
                      _SoftInput(
                        controller: _chassisCtrl,
                        hint: 'e.g. MA3EYD32S00123456',
                        capitalization: TextCapitalization.characters,
                        maxLength: 20,
                        onChanged: (_) => _resetVerification(),
                      ),

                      const SizedBox(height: 8),
                      Text(
                        'Found on your RC card · checked with the plate number when you tap Verify.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                          height: 1.4,
                        ),
                      ),

                      // Live verification status banner
                      if (_verificationResult != null) ...[
                        const SizedBox(height: 16),
                        _VerificationBanner(result: _verificationResult!),
                      ],

                      if (_errorText != null) ...[
                        const SizedBox(height: 14),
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
            ),

            // Bottom pinned "Save & Register →" button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _onSave,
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
                              'Save & Register',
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
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: AppTheme.inkText(context),
      ),
    );
  }
}

class _SoftInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextCapitalization capitalization;
  final int? maxLength;
  final ValueChanged<String>? onChanged;

  const _SoftInput({
    required this.controller,
    required this.hint,
    this.capitalization = TextCapitalization.none,
    this.maxLength,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.mutedSurface(context),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: controller,
        textCapitalization: capitalization,
        onChanged: onChanged,
        inputFormatters: maxLength != null ? [LengthLimitingTextInputFormatter(maxLength)] : null,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 15.5,
          fontWeight: FontWeight.w500,
          color: AppTheme.inkText(context),
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            color: AppTheme.subText(context),
            fontWeight: FontWeight.w400,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

class _VerificationBanner extends StatelessWidget {
  final Map<String, dynamic> result;
  const _VerificationBanner({required this.result});

  @override
  Widget build(BuildContext context) {
    final ok = result['verified'] == true;
    final color = ok ? AppTheme.success : AppTheme.warning;
    final bg = ok ? AppTheme.successSoft.withValues(alpha: 0.65) : AppTheme.warningSoft.withValues(alpha: 0.65);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.verified_user_rounded : Icons.info_outline_rounded,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ok ? 'Vehicle Verified' : 'Verification Notice',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  result['message']?.toString() ?? '',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    color: AppTheme.ink.withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                ),
                if (result['verificationSource'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Source: ${result['verificationSource']}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
