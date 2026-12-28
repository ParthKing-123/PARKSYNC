import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/locale_provider.dart';
import '../../../../core/parking_service.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/booking_qr_code.dart';

/// "My Bookings" screen with tappable booking cards opening the full
/// Booking Details & Entry QR Pass + Service Provider Details + Google Maps navigation.
class BookingsTab extends StatefulWidget {
  final List<Map<String, dynamic>> bookings;
  final bool isLoading;
  final VoidCallback onFindParking;
  final VoidCallback onRefresh;

  const BookingsTab({
    super.key,
    required this.bookings,
    required this.isLoading,
    required this.onFindParking,
    required this.onRefresh,
  });

  @override
  State<BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends State<BookingsTab> {
  static const _mapsChannel = MethodChannel('in.parksync.app/maps');
  bool _showActive = true;

  ParkingLotItem? _findSampleSpace(String? id, String? title) {
    final samples = ParkingService.defaultSampleSpaces();
    for (final s in samples) {
      if ((id != null && s.id == id) || (title != null && s.name == title)) return s;
    }
    return null;
  }

  Future<void> _openDirections(double lat, double lng, String label) async {
    try {
      await _mapsChannel.invokeMethod('openGoogleMaps', {
        'lat': lat,
        'lng': lng,
        'label': label,
      });
    } catch (_) {}
  }

  void _showBookingDetailsSheet(Map<String, dynamic> booking) {
    final space = booking['parkingSpace'] as Map<String, dynamic>?;
    final spaceId = space?['id']?.toString();
    final title = space?['title']?.toString() ?? 'ParkSync Space';
    final sample = _findSampleSpace(spaceId, title);

    final ref = booking['bookingReference']?.toString() ?? booking['id']?.toString() ?? 'PS-BOOK';
    final status = booking['status']?.toString().toUpperCase() ?? 'CONFIRMED';
    final amount = (booking['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final amountLabel = '₹${amount.toStringAsFixed(amount == amount.roundToDouble() ? 0 : 2)}';
    final start = DateTime.tryParse(booking['startTime']?.toString() ?? '');
    final end = DateTime.tryParse(booking['endTime']?.toString() ?? '');
    final mode = booking['mode']?.toString() ?? 'hourly';
    final months = (booking['months'] as num?)?.toInt() ?? 0;

    final dateLabel = start != null
        ? (mode == 'monthly' && end != null
            ? '${DateFormat('MMM d, yyyy').format(start.toLocal())} → ${DateFormat('MMM d, yyyy').format(end.toLocal())}'
            : DateFormat('EEE, MMM d, yyyy').format(start.toLocal()))
        : 'Upcoming';

    final timeWindow = (start != null && end != null)
        ? (mode == 'monthly'
            ? '24/7 Monthly Pass ($months mo)'
            : '${DateFormat('h:mm a').format(start.toLocal())} to ${DateFormat('h:mm a').format(end.toLocal())}')
        : 'Scheduled Session';

    final paymentMethod = booking['paymentMethod']?.toString() ?? 'UPI Payment';
    final protection = booking['damageProtection'] == true;
    final coupon = booking['couponCode']?.toString();
    final vehicleName = booking['vehicleName']?.toString() ?? '';
    final vehiclePlate = booking['vehiclePlate']?.toString() ?? '';
    final vehicleDisplay = vehicleName.isNotEmpty && vehiclePlate.isNotEmpty
        ? '$vehicleName ($vehiclePlate)'
        : (vehiclePlate.isNotEmpty ? vehiclePlate : 'Assigned Vehicle');

    // Service provider metadata (falls back smoothly to sample host details for demo bookings)
    final providerName = booking['providerName']?.toString() ??
        space?['providerName']?.toString() ??
        sample?.hostName ??
        'ParkSync Verified Host';
    final providerPhone = booking['providerPhone']?.toString() ??
        sample?.hostPhone ??
        '+91 98765 43210';
    final providerEmail = booking['providerEmail']?.toString() ??
        sample?.hostEmail ??
        'support@parksync.in';
    final address = booking['address']?.toString() ??
        space?['address']?.toString() ??
        sample?.address ??
        '${space?['area'] ?? ''}, ${space?['city'] ?? 'Kolhapur'}';
    final operatingHours = booking['operatingHours']?.toString() ??
        sample?.operatingHours ??
        '6:00 AM - 11:00 PM';
    final bayNumber = booking['bayNumber']?.toString() ?? 'Bay A4';
    final lat = (booking['latitude'] as num?)?.toDouble() ?? sample?.latitude ?? 16.6928;
    final lng = (booking['longitude'] as num?)?.toDouble() ?? sample?.longitude ?? 74.2122;

    Color badgeColor = AppTheme.warning;
    if (status == 'CONFIRMED' || status == 'ACTIVE') badgeColor = AppTheme.success;
    if (status == 'CANCELLED' || status == 'REJECTED') badgeColor = AppTheme.error;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final isDark = AppTheme.isDark(ctx);
        final ink = AppTheme.inkText(ctx);
        final sub = AppTheme.subText(ctx);
        final bottomSafe = MediaQuery.of(ctx).padding.bottom;

        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.90),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle & Title
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 6),
                  child: Column(
                    children: [
                      Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF3A4150) : const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Booking Pass & Details',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: ink,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              status,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: badgeColor,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: Icon(Icons.close_rounded, color: sub),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Entry QR Pass Card ───────────────────────────
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                          decoration: BoxDecoration(
                            color: AppTheme.mutedSurface(ctx),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.hairline(ctx)),
                          ),
                          child: Column(
                            children: [
                              BookingQrCode(data: ref, size: 132),
                              const SizedBox(height: 10),
                              Text(
                                'Ref: $ref • $bayNumber',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Scan this QR code at the entry barrier',
                                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: sub),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // ── Booking Summary Card ─────────────────────────
                        Text(
                          'Reservation Summary',
                          style: GoogleFonts.plusJakartaSans(fontSize: 14.5, fontWeight: FontWeight.w800, color: ink),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: AppTheme.mutedSurface(ctx),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            children: [
                              _detailRow(ctx, 'Parking Lot', title),
                              const SizedBox(height: 8),
                              _detailRow(ctx, 'Address', address),
                              const SizedBox(height: 8),
                              _detailRow(ctx, 'Date', dateLabel),
                              const SizedBox(height: 8),
                              _detailRow(ctx, 'Time Window', timeWindow),
                              const SizedBox(height: 8),
                              _detailRow(ctx, 'Vehicle', vehicleDisplay),
                              const SizedBox(height: 8),
                              _detailRow(ctx, 'Payment Mode', paymentMethod),
                              const SizedBox(height: 8),
                              _detailRow(
                                ctx,
                                'Damage Protection',
                                protection ? 'Active (₹25)' : 'Not Added',
                                valueColor: protection ? AppTheme.success : sub,
                              ),
                              if (coupon != null && coupon.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                _detailRow(ctx, 'Coupon Applied', coupon, valueColor: AppTheme.success),
                              ],
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Divider(height: 1, color: AppTheme.hairline(ctx)),
                              ),
                              _detailRow(
                                ctx,
                                paymentMethod.toLowerCase().contains('cash') ? 'Amount Due' : 'Amount Paid',
                                amountLabel,
                                isBold: true,
                                valueColor: AppTheme.yellow,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // ── Service Provider Details Card ────────────────
                        Text(
                          'Service Provider Details',
                          style: GoogleFonts.plusJakartaSans(fontSize: 14.5, fontWeight: FontWeight.w800, color: ink),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: AppTheme.mutedSurface(ctx),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppTheme.hairline(ctx)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppTheme.yellow.withValues(alpha: isDark ? 0.18 : 0.25),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.storefront_rounded,
                                      size: 21,
                                      color: isDark ? AppTheme.yellow : AppTheme.ink,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                providerName,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.plusJakartaSans(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: ink,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            const Icon(Icons.verified_rounded, size: 15, color: AppTheme.success),
                                          ],
                                        ),
                                        Text(
                                          'Assigned Spot: $bayNumber · $operatingHours',
                                          style: GoogleFonts.plusJakartaSans(fontSize: 11.8, color: sub),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Divider(height: 1, color: AppTheme.hairline(ctx)),
                              ),
                              _iconInfoRow(ctx, Icons.call_outlined, providerPhone),
                              const SizedBox(height: 6),
                              _iconInfoRow(ctx, Icons.mail_outline_rounded, providerEmail),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom action buttons
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, bottomSafe + 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: ink,
                              side: BorderSide(color: isDark ? const Color(0xFF3A4150) : const Color(0xFFD1D5DB)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                            ),
                            child: Text('Close', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: () => _openDirections(lat, lng, title),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.yellow,
                              foregroundColor: AppTheme.ink,
                              elevation: 0,
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                            ),
                            icon: const Icon(Icons.near_me_rounded, size: 17, color: AppTheme.ink),
                            label: Text(
                              'Google Maps',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                                color: AppTheme.ink,
                              ),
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
        );
      },
    );
  }

  Widget _detailRow(
    BuildContext context,
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: AppTheme.subText(context)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.plusJakartaSans(
              fontSize: isBold ? 15.5 : 12.8,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
              color: valueColor ?? AppTheme.inkText(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _iconInfoRow(BuildContext context, IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.yellow),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.8,
              fontWeight: FontWeight.w600,
              color: AppTheme.inkText(context),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeList = widget.bookings.where((b) {
      final s = b['status']?.toString().toUpperCase() ?? '';
      return s == 'PENDING' || s == 'CONFIRMED' || s == 'ACTIVE';
    }).toList();

    final historyList = widget.bookings.where((b) {
      final s = b['status']?.toString().toUpperCase() ?? '';
      return s == 'COMPLETED' || s == 'CANCELLED' || s == 'REJECTED' || s == 'NO_SHOW';
    }).toList();

    final list = _showActive ? activeList : historyList;

    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, __) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.tr('my_bookings'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppTheme.inkText(context),
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 16),

            // Segmented Active / History pill
            Container(
              height: 48,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.mutedSurface(context),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _SegmentButton(
                      label: AppStrings.tr('active'),
                      selected: _showActive,
                      onTap: () => setState(() => _showActive = true),
                    ),
                  ),
                  Expanded(
                    child: _SegmentButton(
                      label: AppStrings.tr('history'),
                      selected: !_showActive,
                      onTap: () => setState(() => _showActive = false),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Expanded(
              child: widget.isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.yellow))
                  : list.isEmpty
                      ? _EmptyBookingsState(
                          isActiveTab: _showActive,
                          onFindParking: widget.onFindParking,
                        )
                      : RefreshIndicator(
                          color: AppTheme.ink,
                          backgroundColor: AppTheme.yellow,
                          onRefresh: () async => widget.onRefresh(),
                          child: ListView.separated(
                            padding: const EdgeInsets.only(bottom: 112),
                            itemCount: list.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (_, i) => _BookingCard(
                              booking: list[i],
                              onTap: () => _showBookingDetailsSheet(list[i]),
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

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.yellow : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: selected ? AppTheme.ink : AppTheme.subText(context),
          ),
        ),
      ),
    );
  }
}

class _EmptyBookingsState extends StatelessWidget {
  final bool isActiveTab;
  final VoidCallback onFindParking;

  const _EmptyBookingsState({
    required this.isActiveTab,
    required this.onFindParking,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1F232B) : const Color(0xFFF5F6F8),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.directions_car_filled_rounded,
                  size: 46,
                  color: Color(0xFFE53935),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              isActiveTab ? AppStrings.tr('no_active_bookings') : AppStrings.tr('no_history_yet'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.inkText(context),
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isActiveTab ? AppStrings.tr('no_active_bookings_desc') : AppStrings.tr('no_history_desc'),
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                color: AppTheme.subText(context),
                height: 1.45,
              ),
            ),
            if (isActiveTab) ...[
              const SizedBox(height: 26),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: onFindParking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.yellow,
                    foregroundColor: AppTheme.ink,
                    elevation: 0,
                    minimumSize: const Size(190, 50),
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    AppStrings.tr('find_parking_spots'),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final VoidCallback onTap;
  const _BookingCard({required this.booking, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final space = booking['parkingSpace'] as Map<String, dynamic>?;
    final title = space?['title']?.toString() ?? 'ParkSync Space';
    final status = booking['status']?.toString().toUpperCase() ?? 'PENDING';
    final ref = booking['bookingReference']?.toString() ?? 'BK';
    final amount = (booking['totalAmount'] as num?)?.toStringAsFixed(0) ?? '0';
    final start = DateTime.tryParse(booking['startTime']?.toString() ?? '');
    final timeStr = start != null ? DateFormat('MMM d, h:mm a').format(start.toLocal()) : 'Upcoming';
    final plate = booking['vehiclePlate']?.toString() ?? '';

    Color badgeColor = AppTheme.warning;
    if (status == 'CONFIRMED' || status == 'ACTIVE') badgeColor = AppTheme.success;
    if (status == 'CANCELLED' || status == 'REJECTED') badgeColor = AppTheme.error;

    return Material(
      color: AppTheme.surface(context),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: isDark ? Border.all(color: AppTheme.hairline(context)) : null,
            boxShadow: isDark ? null : AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      status,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    ref,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.subText(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.inkText(context),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      plate.isNotEmpty ? '$timeStr • $plate' : timeStr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.subText(context)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '₹$amount',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.inkText(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(height: 1, color: AppTheme.hairline(context)),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.qr_code_2_rounded, size: 16, color: AppTheme.yellow),
                  const SizedBox(width: 6),
                  Text(
                    'Tap to view entry QR & provider details',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.yellow : AppTheme.ink,
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.subText(context)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
