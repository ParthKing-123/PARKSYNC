import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/booking_qr_code.dart';

class BookingConfirmationScreen extends StatelessWidget {
  final Object? bookingData;
  const BookingConfirmationScreen({super.key, this.bookingData});

  String _formatPaymentLabel(String raw) {
    switch (raw.toUpperCase()) {
      case 'UPI':
        return 'UPI Instant';
      case 'CARD':
        return 'Card / Netbanking';
      case 'CASH_ON_ARRIVAL':
        return 'Pay on Arrival (Cash)';
      default:
        return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    String bookingRef = 'PS-8924';
    String parkingName = 'Rankala Lake Plaza Parking';
    String date = 'Today';
    String slot = '6:00 PM to 8:00 PM';
    String duration = '2.0 hours';
    String amount = '₹60';
    String vehicle = '';
    String paymentMethod = 'UPI';
    String providerName = '';
    String bayNumber = 'Bay A4';

    if (bookingData is Map<String, dynamic>) {
      final map = bookingData as Map<String, dynamic>;
      bookingRef = map['bookingRef']?.toString() ?? bookingRef;
      parkingName = map['parkingName']?.toString() ?? parkingName;
      date = map['date']?.toString() ?? date;
      slot = map['slot']?.toString() ?? slot;
      duration = map['duration']?.toString() ?? duration;
      amount = map['amount']?.toString() ?? amount;
      vehicle = map['vehicle']?.toString() ?? '';
      paymentMethod = map['paymentMethod']?.toString() ?? paymentMethod;
      providerName = map['providerName']?.toString() ?? '';
      bayNumber = map['bayNumber']?.toString() ?? bayNumber;
    } else if (bookingData is String) {
      bookingRef = bookingData as String;
    }

    final isDark = AppTheme.isDark(context);
    final ink = AppTheme.inkText(context);
    final sub = AppTheme.subText(context);
    final surface = AppTheme.surface(context);

    return Scaffold(
      backgroundColor: AppTheme.scaffold(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            children: [
              const SizedBox(height: 16),

              // Success Icon Badge
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.success.withValues(alpha: 0.35),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  size: 62,
                  color: AppTheme.success,
                ),
              ),
              const SizedBox(height: 18),

              Text(
                'Your booking was\nsuccessful.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: ink,
                  letterSpacing: -0.5,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Confirmed by Parking Host • Bay Reserved',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.success,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),

              const SizedBox(height: 26),

              // Booking Pass Details Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: isDark ? null : AppTheme.cardShadow,
                  border: isDark ? Border.all(color: AppTheme.hairline(context)) : null,
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            parkingName,
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.success.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'CONFIRMED ✓',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppTheme.success,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Divider(height: 1, color: AppTheme.hairline(context)),
                    const SizedBox(height: 14),
                    if (providerName.isNotEmpty) ...[
                      _buildDetailRow(context, 'Service Provider', '$providerName • $bayNumber'),
                      const SizedBox(height: 9),
                    ],
                    if (vehicle.isNotEmpty) ...[
                      _buildDetailRow(context, 'Vehicle', vehicle),
                      const SizedBox(height: 9),
                    ],
                    _buildDetailRow(context, 'Date', date),
                    const SizedBox(height: 9),
                    _buildDetailRow(context, 'Time Window', slot),
                    const SizedBox(height: 9),
                    _buildDetailRow(context, 'Duration', duration),
                    const SizedBox(height: 9),
                    _buildDetailRow(context, 'Payment Mode', _formatPaymentLabel(paymentMethod)),
                    const SizedBox(height: 9),
                    _buildDetailRow(
                      context,
                      paymentMethod == 'CASH_ON_ARRIVAL' ? 'Amount Due' : 'Amount Paid',
                      amount,
                      isBold: true,
                      valueColor: AppTheme.yellow,
                    ),
                    const SizedBox(height: 9),
                    _buildDetailRow(context, 'Booking Reference', bookingRef),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // QR Code Card for Entry
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: isDark ? null : AppTheme.cardShadow,
                  border: isDark ? Border.all(color: AppTheme.hairline(context)) : null,
                ),
                child: Column(
                  children: [
                    BookingQrCode(data: bookingRef, size: 128),
                    const SizedBox(height: 10),
                    Text(
                      'Scan at entry barrier to open bay gate',
                      style: GoogleFonts.plusJakartaSans(
                        color: sub,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap this booking in My Bookings anytime to view QR & host details',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        color: sub.withValues(alpha: 0.8),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Action Buttons (ParkSync Yellow & Dark/Light themed!)
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () {
                          context.push(
                            '/capture-evidence',
                            extra: {'bookingId': bookingRef, 'type': 'BEFORE'},
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ink,
                          side: BorderSide(color: isDark ? const Color(0xFF3A4150) : const Color(0xFFD1D5DB)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                        ),
                        child: Text(
                          'Capture Photo',
                          style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () => context.go('/home'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.yellow,
                          foregroundColor: AppTheme.ink,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                        ),
                        child: Text(
                          'Go to Home',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            color: AppTheme.subText(context),
            fontSize: 13,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
              fontSize: isBold ? 15.5 : 13.5,
              color: valueColor ?? AppTheme.inkText(context),
            ),
          ),
        ),
      ],
    );
  }
}
