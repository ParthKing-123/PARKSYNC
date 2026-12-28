import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/parking_service.dart';
import '../../../../core/user_state_service.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/parksync_logo.dart';

class HomeDashboardTab extends StatefulWidget {
  final List<ParkingLotItem> spots;
  final int activeBookingsCount;
  final LatLng currentCenter;
  final bool gpsActive;
  final bool isLoadingSpots;
  final VoidCallback onOpenMapTab;
  final VoidCallback onOpenBookingsTab;
  final VoidCallback onRecenterGps;
  final VoidCallback onRefresh;
  final GlobalKey? tourHeaderActionsKey;
  final GlobalKey? tourSearchKey;
  final GlobalKey? tourFilterKey;
  final GlobalKey? tourChipsKey;
  final GlobalKey? tourMapCardKey;
  final GlobalKey? tourTodayKey;

  const HomeDashboardTab({
    super.key,
    required this.spots,
    required this.activeBookingsCount,
    required this.currentCenter,
    required this.gpsActive,
    required this.isLoadingSpots,
    required this.onOpenMapTab,
    required this.onOpenBookingsTab,
    required this.onRecenterGps,
    required this.onRefresh,
    this.tourHeaderActionsKey,
    this.tourSearchKey,
    this.tourFilterKey,
    this.tourChipsKey,
    this.tourMapCardKey,
    this.tourTodayKey,
  });

  @override
  State<HomeDashboardTab> createState() => _HomeDashboardTabState();
}

class _HomeDashboardTabState extends State<HomeDashboardTab> {
  final _searchCtrl = TextEditingController();
  final _previewMapCtrl = MapController();
  String _selectedFilter = 'All';
  double? _minPrice;
  double? _maxPrice;
  double? _radiusKm; // null = Any
  String _sortBy = 'default'; // 'default' | 'price_asc' | 'price_desc' | 'rating'

  @override
  void didUpdateWidget(covariant HomeDashboardTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentCenter != widget.currentCenter) {
      try {
        _previewMapCtrl.move(widget.currentCenter, 13.8);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<ParkingLotItem> get _filteredSpots {
    final q = _searchCtrl.text.trim().toLowerCase();
    final list = widget.spots.where((s) {
      if (q.isNotEmpty) {
        final match = s.name.toLowerCase().contains(q) ||
            s.area.toLowerCase().contains(q) ||
            s.city.toLowerCase().contains(q) ||
            s.address.toLowerCase().contains(q);
        if (!match) return false;
      }
      if (_minPrice != null && s.pricePerHour < _minPrice!) return false;
      if (_maxPrice != null && s.pricePerHour > _maxPrice!) return false;
      if (_radiusKm != null && s.distanceKm != null && s.distanceKm! > _radiusKm!) return false;
      switch (_selectedFilter) {
        case 'EV':
          return s.hasEv;
        case 'Nearby':
          return s.distanceKm == null || s.distanceKm! <= 15.0;
        case 'Camera Security':
          return s.cctv;
        case 'Open Now':
          return s.isOpenNow;
        default:
          return true;
      }
    }).toList();

    switch (_sortBy) {
      case 'price_asc':
        list.sort((a, b) => a.pricePerHour.compareTo(b.pricePerHour));
        break;
      case 'price_desc':
        list.sort((a, b) => b.pricePerHour.compareTo(a.pricePerHour));
        break;
      case 'rating':
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      default:
        break;
    }
    return list;
  }

  void _showContactSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'ParkSync Support',
              style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.ink),
            ),
            const SizedBox(height: 6),
            Text(
              'Need help with a booking, entry gate, or payment?',
              style: GoogleFonts.plusJakartaSans(fontSize: 13.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 18),
            const _SupportRow(icon: Icons.call_outlined, title: '24/7 Helpline', value: '+91 98765 43210'),
            const SizedBox(height: 12),
            const _SupportRow(icon: Icons.mail_outline_rounded, title: 'Email Support', value: 'support@parksync.in'),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/faqs');
                },
                child: const Text('Browse FAQs'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterSheet() {
    final minCtrl = TextEditingController(text: _minPrice?.toInt().toString() ?? '');
    final maxCtrl = TextEditingController(text: _maxPrice?.toInt().toString() ?? '');
    double? tempRadius = _radiusKm;
    String tempSort = _sortBy;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isDark = AppTheme.isDark(ctx);
          final bottomSafe = MediaQuery.of(ctx).padding.bottom;
          final keyboardInset = MediaQuery.of(ctx).viewInsets.bottom;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              22,
              12,
              22,
              keyboardInset + bottomSafe + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF3A4150) : const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'Filter & Sort',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.inkText(ctx),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // PRICE RANGE (₹/HR)
                Text(
                  'PRICE RANGE (₹/HR)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.subText(ctx),
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: TextField(
                          controller: minCtrl,
                          keyboardType: TextInputType.number,
                          style: GoogleFonts.plusJakartaSans(fontSize: 15, color: AppTheme.inkText(ctx)),
                          decoration: InputDecoration(
                            hintText: 'Min',
                            hintStyle: GoogleFonts.plusJakartaSans(color: AppTheme.subText(ctx)),
                            filled: true,
                            fillColor: AppTheme.mutedSurface(ctx),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: isDark ? const Color(0xFF2F3542) : const Color(0xFFD1D5DB)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppTheme.yellow, width: 1.6),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('-', style: TextStyle(fontSize: 18, color: AppTheme.subText(ctx))),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: TextField(
                          controller: maxCtrl,
                          keyboardType: TextInputType.number,
                          style: GoogleFonts.plusJakartaSans(fontSize: 15, color: AppTheme.inkText(ctx)),
                          decoration: InputDecoration(
                            hintText: 'Max',
                            hintStyle: GoogleFonts.plusJakartaSans(color: AppTheme.subText(ctx)),
                            filled: true,
                            fillColor: AppTheme.mutedSurface(ctx),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: isDark ? const Color(0xFF2F3542) : const Color(0xFFD1D5DB)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppTheme.yellow, width: 1.6),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // NEARBY RADIUS
                Text(
                  'NEARBY RADIUS',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.subText(ctx),
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <MapEntry<String, double?>>[
                    const MapEntry('Any', null),
                    const MapEntry('1 km', 1.0),
                    const MapEntry('2 km', 2.0),
                    const MapEntry('5 km', 5.0),
                    const MapEntry('10 km', 10.0),
                  ].map((entry) {
                    final selected = tempRadius == entry.value;
                    return _FilterOptionPill(
                      label: entry.key,
                      selected: selected,
                      onTap: () => setModalState(() => tempRadius = entry.value),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 18),

                // SORT BY
                Text(
                  'SORT BY',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.subText(ctx),
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 7,
                  runSpacing: 8,
                  children: const [
                    MapEntry('Default', 'default'),
                    MapEntry('Price ↑', 'price_asc'),
                    MapEntry('Price ↓', 'price_desc'),
                    MapEntry('Rating', 'rating'),
                  ].map((entry) {
                    final selected = tempSort == entry.value;
                    return _FilterOptionPill(
                      label: entry.key,
                      selected: selected,
                      compact: true,
                      onTap: () => setModalState(() => tempSort = entry.value),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 22),

                // Reset + Apply buttons
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _minPrice = null;
                              _maxPrice = null;
                              _radiusKm = null;
                              _sortBy = 'default';
                              _selectedFilter = 'All';
                            });
                            Navigator.pop(ctx);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.subText(ctx),
                            side: BorderSide(color: isDark ? const Color(0xFF3A4150) : const Color(0xFFD1D5DB)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                          ),
                          child: Text(
                            'Reset',
                            style: GoogleFonts.plusJakartaSans(fontSize: 15.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _minPrice = double.tryParse(minCtrl.text.trim());
                              _maxPrice = double.tryParse(maxCtrl.text.trim());
                              _radiusKm = tempRadius;
                              _sortBy = tempSort;
                            });
                            Navigator.pop(ctx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.yellow,
                            foregroundColor: AppTheme.ink,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                          ),
                          child: Text(
                            'Apply',
                            style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredSpots;
    final dateStr = DateFormat('EEEE, MMM d').format(DateTime.now());

    return RefreshIndicator(
      color: AppTheme.ink,
      backgroundColor: AppTheme.yellow,
      onRefresh: () async => widget.onRefresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 112),
        children: [
          // ── Header: ParkSync + Phone & Notification Icons ────────────
          Row(
            children: [
              const ParkSyncWordmark(fontSize: 27),
              const Spacer(),
              Row(
                key: widget.tourHeaderActionsKey,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CircleIconButton(
                    icon: Icons.call_outlined,
                    onTap: _showContactSheet,
                  ),
                  const SizedBox(width: 10),
                  ListenableBuilder(
                    listenable: UserStateService.instance,
                    builder: (context, _) {
                      final unread = UserStateService.instance.unreadNotificationCount;
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _CircleIconButton(
                            icon: Icons.notifications_outlined,
                            onTap: () => context.push('/notifications'),
                          ),
                          if (unread > 0)
                            Positioned(
                              right: 6,
                              top: 6,
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: const BoxDecoration(
                                  color: AppTheme.error,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Search Row + Filter Sliders Button ───────────────────────
          Row(
            children: [
              Expanded(
                child: Container(
                  key: widget.tourSearchKey,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppTheme.surface(context),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => widget.onOpenMapTab(),
                    style: GoogleFonts.plusJakartaSans(fontSize: 15, color: AppTheme.inkText(context)),
                    decoration: InputDecoration(
                      hintText: 'Search location, area...',
                      hintStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        color: AppTheme.subText(context),
                        fontWeight: FontWeight.w400,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18, color: AppTheme.textMuted),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                key: widget.tourFilterKey,
                child: _CircleIconButton(
                  icon: Icons.tune_rounded,
                  size: 48,
                  onTap: _showFilterSheet,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ── Horizontal Filter Chips Row ──────────────────────────────
          SizedBox(
            key: widget.tourChipsKey,
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              children: [
                _FilterChipPill(
                  label: 'All',
                  selected: _selectedFilter == 'All',
                  icon: Icons.grid_view_rounded,
                  iconColor: AppTheme.allBlue,
                  iconBg: const Color(0xFF1F2937),
                  onTap: () => setState(() => _selectedFilter = 'All'),
                ),
                const SizedBox(width: 10),
                _FilterChipPill(
                  label: 'EV',
                  selected: _selectedFilter == 'EV',
                  icon: Icons.bolt_rounded,
                  iconColor: AppTheme.evPink,
                  iconBg: AppTheme.evPinkSoft,
                  onTap: () => setState(() => _selectedFilter = 'EV'),
                ),
                const SizedBox(width: 10),
                _FilterChipPill(
                  label: 'Nearby',
                  selected: _selectedFilter == 'Nearby',
                  icon: Icons.location_on_outlined,
                  iconColor: AppTheme.success,
                  iconBg: AppTheme.successSoft,
                  onTap: () => setState(() => _selectedFilter = 'Nearby'),
                ),
                const SizedBox(width: 10),
                _FilterChipPill(
                  label: 'Camera Security',
                  selected: _selectedFilter == 'Camera Security',
                  icon: Icons.videocam_rounded,
                  iconColor: AppTheme.error,
                  iconBg: AppTheme.errorSoft,
                  onTap: () => setState(() => _selectedFilter = 'Camera Security'),
                ),
                const SizedBox(width: 10),
                _FilterChipPill(
                  label: 'Open Now',
                  selected: _selectedFilter == 'Open Now',
                  icon: Icons.access_time_filled_rounded,
                  iconColor: AppTheme.warning,
                  iconBg: AppTheme.warningSoft,
                  onTap: () => setState(() => _selectedFilter = 'Open Now'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Interactive Open-Source Light Map Preview Card ───────────
          ClipRRect(
            key: widget.tourMapCardKey,
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 186,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _previewMapCtrl,
                    options: MapOptions(
                      initialCenter: widget.currentCenter,
                      initialZoom: 13.8,
                      interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                      onTap: (_, __) => widget.onOpenMapTab(),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: ParkingService.lightMapTiles,
                        userAgentPackageName: 'in.parksync.app',
                        maxNativeZoom: 19,
                        maxZoom: 19,
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: widget.currentCenter,
                            width: 48,
                            height: 48,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppTheme.charcoalDark,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppTheme.white, width: 3),
                                boxShadow: AppTheme.floatingShadow,
                              ),
                              child: const Icon(
                                Icons.directions_car_filled_rounded,
                                color: AppTheme.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // GPS Active badge (top-left)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppTheme.softPillShadow,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 14,
                            color: widget.gpsActive ? AppTheme.success : AppTheme.warning,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.gpsActive ? 'GPS Active' : 'Pune Default',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: widget.gpsActive ? AppTheme.success : AppTheme.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // "Find Parking near you ›" floating pill
                  Positioned(
                    bottom: 14,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: GestureDetector(
                        onTap: widget.onOpenMapTab,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                          decoration: BoxDecoration(
                            color: AppTheme.white,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: AppTheme.softPillShadow,
                          ),
                          child: RichText(
                            text: TextSpan(
                              style: GoogleFonts.plusJakartaSans(fontSize: 14.5),
                              children: const [
                                TextSpan(
                                  text: 'Find Parking ',
                                  style: TextStyle(color: AppTheme.ink, fontWeight: FontWeight.w800),
                                ),
                                TextSpan(
                                  text: 'near you ›',
                                  style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Recenter GPS button (bottom-right)
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: GestureDetector(
                      onTap: () {
                        widget.onRecenterGps();
                        _previewMapCtrl.move(widget.currentCenter, 14.0);
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppTheme.white,
                          shape: BoxShape.circle,
                          boxShadow: AppTheme.softPillShadow,
                        ),
                        child: const Icon(Icons.near_me_rounded, size: 19, color: AppTheme.ink),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),

          // ── Today Section Header ─────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'Today',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.inkText(context),
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                dateStr,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.subText(context),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Two Side-by-Side Metric Cards: Booking & Activity ────────
          Row(
            key: widget.tourTodayKey,
            children: [
              Expanded(
                child: _TodayMetricCard(
                  title: 'Booking',
                  onTap: widget.onOpenBookingsTab,
                  body: widget.activeBookingsCount > 0
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ACTIVE NOW',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textSecondary,
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${widget.activeBookingsCount} active',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.yellowHover,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          'No active\nbooking found',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textSecondary,
                            height: 1.4,
                          ),
                        ),
                  artIcon: Icons.calendar_today_outlined,
                  artColor: const Color(0xFFFDE68A),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TodayMetricCard(
                  title: 'Activity',
                  onTap: widget.onOpenMapTab,
                  body: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PARKINGS AROUND',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${filtered.length} nearby',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.success,
                        ),
                      ),
                    ],
                  ),
                  artIcon: Icons.bar_chart_rounded,
                  artColor: const Color(0xFFA7F3D0),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // ── Nearby Parking Lot Header ────────────────────────────────
          Row(
            children: [
              Text(
                'Nearby Parking Lot',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.inkText(context),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.info_rounded, size: 17, color: AppTheme.inkText(context)),
              const Spacer(),
              GestureDetector(
                onTap: widget.onOpenMapTab,
                child: Text(
                  'Timeline >',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkText(context),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Horizontal Parking Lot Cards ─────────────────────────────
          if (widget.isLoadingSpots)
            SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 2,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, __) => Container(
                  width: 228,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEEEF0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            )
          else if (filtered.isEmpty)
            SizedBox(
              height: 158,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _EmptyLotPlaceholder(onExploreMap: widget.onOpenMapTab),
                  const SizedBox(width: 12),
                  _EmptyLotPlaceholder(onExploreMap: widget.onOpenMapTab, isSecondary: true),
                ],
              ),
            )
          else
            SizedBox(
              height: 205,
              child: ListenableBuilder(
                listenable: UserStateService.instance,
                builder: (context, _) {
                  final savedIds = UserStateService.instance.savedLocationIds;
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final spot = filtered[i];
                      final isSaved = savedIds.contains(spot.id);
                      return _NearbyLotCard(
                        spot: spot,
                        isSaved: isSaved,
                        onTap: () => context.push('/parking-detail', extra: spot.id),
                        onToggleSave: () => UserStateService.instance.toggleSavedLocation(spot.id),
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _CircleIconButton({required this.icon, required this.onTap, this.size = 42});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppTheme.surface(context),
          shape: BoxShape.circle,
          boxShadow: AppTheme.cardShadow,
        ),
        child: Icon(icon, size: 20, color: AppTheme.inkText(context)),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  final String label;
  final bool selected;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;

  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
        decoration: BoxDecoration(
          color: selected ? AppTheme.yellow : AppTheme.surface(context),
          borderRadius: BorderRadius.circular(28),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: selected ? Colors.black.withValues(alpha: 0.1) : iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 17, color: selected ? AppTheme.ink : iconColor),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: selected ? AppTheme.ink : AppTheme.inkText(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayMetricCard extends StatelessWidget {
  final String title;
  final Widget body;
  final IconData artIcon;
  final Color artColor;
  final VoidCallback onTap;

  const _TodayMetricCard({
    required this.title,
    required this.body,
    required this.artIcon,
    required this.artColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 138,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface(context),
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Stack(
          children: [
            Positioned(
              right: -6,
              bottom: -10,
              child: Icon(artIcon, size: 56, color: artColor.withValues(alpha: 0.7)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.inkText(context),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 20, color: AppTheme.subText(context)),
                  ],
                ),
                const SizedBox(height: 12),
                body,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NearbyLotCard extends StatelessWidget {
  final ParkingLotItem spot;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  const _NearbyLotCard({
    required this.spot,
    required this.isSaved,
    required this.onTap,
    required this.onToggleSave,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = spot.status == 'available'
        ? AppTheme.success
        : spot.status == 'full'
            ? AppTheme.warning
            : AppTheme.error;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 230,
        decoration: BoxDecoration(
          color: AppTheme.surface(context),
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppTheme.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image / Dark Thumbnail Area
            SizedBox(
              height: 124,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF1F1114), Color(0xFF2D2D2D)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: spot.imageUrl != null && spot.imageUrl!.isNotEmpty
                        ? Image.network(
                            spot.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Icon(Icons.local_parking_rounded, size: 42, color: Colors.white54),
                            ),
                          )
                        : const Center(
                            child: Icon(Icons.local_parking_rounded, size: 42, color: Colors.white54),
                          ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '₹${spot.pricePerHour.round()}/hr',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: GestureDetector(
                      onTap: onToggleSave,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppTheme.white,
                          shape: BoxShape.circle,
                          boxShadow: AppTheme.softPillShadow,
                        ),
                        child: Icon(
                          isSaved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          size: 18,
                          color: isSaved ? AppTheme.error : AppTheme.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spot.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.inkText(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 13, color: AppTheme.subText(context)),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          spot.distanceKm != null
                              ? '${spot.area} · ${spot.distanceKm!.toStringAsFixed(1)} km'
                              : spot.area,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: AppTheme.subText(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLotPlaceholder extends StatelessWidget {
  final VoidCallback onExploreMap;
  final bool isSecondary;
  const _EmptyLotPlaceholder({required this.onExploreMap, this.isSecondary = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onExploreMap,
      child: Container(
        width: isSecondary ? 160 : 230,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.mutedSurface(context),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.directions_car_outlined, size: 32, color: AppTheme.textMuted.withValues(alpha: 0.6)),
            const SizedBox(height: 8),
            Text(
              isSecondary ? 'Tap Map' : 'No lots listed yet',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterOptionPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _FilterOptionPill({
    required this.label,
    required this.selected,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: compact ? 13 : 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? AppTheme.yellow : const Color(0xFF141414))
              : AppTheme.mutedSurface(context),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected
                ? (isDark ? AppTheme.yellow : const Color(0xFF141414))
                : (isDark ? const Color(0xFF3A4150) : const Color(0xFFD1D5DB)),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: compact ? 12.8 : 13.5,
            fontWeight: FontWeight.w700,
            color: selected
                ? (isDark ? AppTheme.ink : AppTheme.white)
                : AppTheme.subText(context),
          ),
        ),
      ),
    );
  }
}

class _SupportRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const _SupportRow({required this.icon, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.bgScaffold,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.ink, size: 20),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSecondary)),
              Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppTheme.ink)),
            ],
          ),
        ],
      ),
    );
  }
}
