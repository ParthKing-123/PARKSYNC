import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Google Pay / Zomato-inspired crisp green & white animated pop-ups
/// for Payment / Booking Confirmation, OTP Verification, and status feedback.
class StatusPopup {
  static const Color _payGreen = Color(0xFF00B259);
  static const Color _payGreenDark = Color(0xFF009149);
  static const Color _payGreenSoft = Color(0xFFE6F8EE);
  static const Color _errRed = Color(0xFFE53935);
  static const Color _errRedSoft = Color(0xFFFDECEC);

  /// Shows a crisp green & white Google Pay / Zomato-style Booking Confirmation pop-up.
  static Future<void> showPaymentSuccess(
    BuildContext context, {
    required String amount,
    required String parkingName,
    required String paymentMethod,
    required String bookingRef,
    required String bayNumber,
    bool isCash = false,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Payment Confirmation',
      barrierColor: Colors.black.withValues(alpha: 0.58),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => _PaymentSuccessDialog(
        amount: amount,
        parkingName: parkingName,
        paymentMethod: paymentMethod,
        bookingRef: bookingRef,
        bayNumber: bayNumber,
        isCash: isCash,
      ),
      transitionBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: Tween<double>(begin: 0.84, end: 1.0).animate(curved), child: child),
        );
      },
    );
  }

  /// Shows an animated OTP verification result pop-up (green & white for verified, red & white for invalid).
  static Future<void> showOtpResult(
    BuildContext context, {
    required bool verified,
    required String title,
    required String message,
    String? buttonLabel,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'OTP Result',
      barrierColor: Colors.black.withValues(alpha: 0.52),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => _ResultDialog(
        isSuccess: verified,
        title: title,
        message: message,
        buttonLabel: buttonLabel ?? (verified ? 'Continue' : 'Try Again'),
      ),
      transitionBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: Tween<double>(begin: 0.85, end: 1.0).animate(curved), child: child),
        );
      },
    );
  }

  /// Clean reusable white status pop-up for key confirmations or errors.
  static Future<void> showMessage(
    BuildContext context, {
    required bool isSuccess,
    required String title,
    required String message,
    String buttonLabel = 'Got it',
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => _ResultDialog(
        isSuccess: isSuccess,
        title: title,
        message: message,
        buttonLabel: buttonLabel,
      ),
      transitionBuilder: (_, anim, __, child) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.0).animate(
            CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _PaymentSuccessDialog extends StatefulWidget {
  final String amount;
  final String parkingName;
  final String paymentMethod;
  final String bookingRef;
  final String bayNumber;
  final bool isCash;

  const _PaymentSuccessDialog({
    required this.amount,
    required this.parkingName,
    required this.paymentMethod,
    required this.bookingRef,
    required this.bayNumber,
    required this.isCash,
  });

  @override
  State<_PaymentSuccessDialog> createState() => _PaymentSuccessDialogState();
}

class _PaymentSuccessDialogState extends State<_PaymentSuccessDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: (MediaQuery.of(context).size.width - 44).clamp(280.0, 380.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: StatusPopup._payGreen.withValues(alpha: 0.24),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Emerald Green top header band (GPay / Zomato style)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [StatusPopup._payGreen, StatusPopup._payGreenDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    AnimatedBuilder(
                      animation: _ctrl,
                      builder: (_, __) {
                        final pop = Curves.elasticOut.transform(_ctrl.value.clamp(0.0, 1.0));
                        final ripple = Curves.easeOut.transform(_ctrl.value);
                        return SizedBox(
                          width: 116,
                          height: 116,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Outer expanding ring
                              Container(
                                width: 72 + 42 * ripple,
                                height: 72 + 42 * ripple,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: (1 - ripple) * 0.28),
                                ),
                              ),
                              // Sparkle dots bursting out
                              ...List.generate(8, (i) {
                                final angle = (i * math.pi / 4) + 0.2;
                                final dist = 36 + 22 * ripple;
                                return Transform.translate(
                                  offset: Offset(math.cos(angle) * dist, math.sin(angle) * dist),
                                  child: Opacity(
                                    opacity: (1 - ripple * 0.65).clamp(0.0, 1.0),
                                    child: Container(
                                      width: i.isEven ? 7 : 5,
                                      height: i.isEven ? 7 : 5,
                                      decoration: BoxDecoration(
                                        color: i.isEven ? Colors.white : const Color(0xFFFFE57F),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              // Crisp white badge with green check
                              Transform.scale(
                                scale: pop,
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    size: 46,
                                    color: StatusPopup._payGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.isCash ? 'Booking Confirmed!' : 'Payment Successful!',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.amount,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),

              // Crisp White body
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                child: Column(
                  children: [
                    Text(
                      widget.parkingName,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF111111),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.isCash
                          ? 'Reserved • Pay on Arrival at Gate'
                          : 'Paid via ${widget.paymentMethod}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.2,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF4B5563),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: StatusPopup._payGreenSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded, size: 16, color: StatusPopup._payGreen),
                          const SizedBox(width: 6),
                          Text(
                            'Ref ${widget.bookingRef} • ${widget.bayNumber}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: StatusPopup._payGreenDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: StatusPopup._payGreen,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(
                          'View Entry QR Pass',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultDialog extends StatelessWidget {
  final bool isSuccess;
  final String title;
  final String message;
  final String buttonLabel;

  const _ResultDialog({
    required this.isSuccess,
    required this.title,
    required this.message,
    required this.buttonLabel,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSuccess ? StatusPopup._payGreen : StatusPopup._errRed;
    final softBg = isSuccess ? StatusPopup._payGreenSoft : StatusPopup._errRedSoft;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: (MediaQuery.of(context).size.width - 56).clamp(260.0, 348.0),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.2),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: softBg, shape: BoxShape.circle),
                child: Icon(
                  isSuccess ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  size: 46,
                  color: accent,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111111),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.8,
                  color: const Color(0xFF6B7280),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    buttonLabel,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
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
