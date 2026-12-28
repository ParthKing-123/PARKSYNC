import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/locale_provider.dart';
import '../../../../shared/theme/app_theme.dart';

/// Exact "My Bookings" screen matching attached screenshots:
/// - Bold "My Bookings" header
/// - Rounded grey segmented toggle ("Active" | "History") with yellow active pill
/// - Exact empty states with soft grey circle + red car icon
/// - "Find Parking Spots" yellow pill CTA on Active tab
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
  bool _showActive = true;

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
                          itemBuilder: (_, i) => _BookingCard(booking: list[i]),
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
            color: selected ? AppTheme.ink : AppTheme.textSecondary,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: Color(0xFFF5F6F8),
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
              isActiveTab
                  ? AppStrings.tr('no_active_bookings_desc')
                  : AppStrings.tr('no_history_desc'),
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
  const _BookingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final space = booking['parkingSpace'] as Map<String, dynamic>?;
    final title = space?['title']?.toString() ?? 'ParkSync Space';
    final status = booking['status']?.toString().toUpperCase() ?? 'PENDING';
    final ref = booking['bookingReference']?.toString() ?? 'BK';
    final amount = (booking['totalAmount'] as num?)?.toStringAsFixed(0) ?? '0';
    final start = DateTime.tryParse(booking['startTime']?.toString() ?? '');
    final timeStr = start != null ? DateFormat('MMM d, h:mm a').format(start.toLocal()) : 'Upcoming';

    Color badgeColor = AppTheme.warning;
    if (status == 'CONFIRMED' || status == 'ACTIVE') badgeColor = AppTheme.success;
    if (status == 'CANCELLED' || status == 'REJECTED') badgeColor = AppTheme.error;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.cardShadow,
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
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.inkText(context)),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                timeStr,
                style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.subText(context)),
              ),
              Text(
                '₹$amount',
                style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.inkText(context)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
