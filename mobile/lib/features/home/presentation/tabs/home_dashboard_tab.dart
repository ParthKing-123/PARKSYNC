import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/locale_provider.dart';
import '../../../../core/parking_service.dart';
import '../../../../core/theme_provider.dart';
import '../../../../core/user_state_service.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/parksync_logo.dart';
import '../../../../shared/widgets/parksync_toast.dart';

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
  double? _radiusKm;
  String _sortBy = 'default';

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

  /// Exact "Contact Vehicle Owner" centered dialog with Call Owner + Call Nominee
  void _showContactOwnerDialog() {
    final plateCtrl = TextEditingController();
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) {
        final isDark = AppTheme.isDark(ctx);
        String? statusMessage;
        bool statusError = false;

        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            void triggerCallNominee() {
              final state = UserStateService.instance;
              final nomName = state.emergencyContactName;
              final nomPhone = state.emergencyContactPhone;
              if (nomPhone.isEmpty) {
                Navigator.pop(ctx);
                context.push('/edit-profile');
                ParkSyncToast.show(
                  context,
                  message: 'Add a Nominee in Edit Profile first.',
                  isError: true,
                );
                return;
              }
              final plate = plateCtrl.text.trim().toUpperCase();
              final label = nomName.isNotEmpty ? nomName : 'Emergency Nominee';
              UserStateService.instance.addNotification(
                'Emergency Alert Sent to $label',
                'Masked emergency call & alert initiated${plate.isNotEmpty ? " for $plate" : ""}.',
              );
              Navigator.pop(ctx);
              ParkSyncToast.show(
                context,
                message: 'Calling $label privately...',
              );
            }

            void triggerCallOwner() {
              final plate = plateCtrl.text.trim().toUpperCase();
              if (plate.length < 6) {
                setDialogState(() {
                  statusError = true;
                  statusMessage = 'Enter a valid license plate (e.g. MH12AB1234).';
                });
                return;
              }
              UserStateService.instance.addNotification(
                'Owner Call Initiated',
                'Masked privacy call requested for vehicle $plate.',
              );
              Navigator.pop(ctx);
              ParkSyncToast.show(
                context,
                message: 'Connecting to owner of $plate...',
              );
            }

            return Dialog(
              backgroundColor: AppTheme.surface(ctx),
              insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 4, right: 10),
                          child: Icon(Icons.call_rounded, size: 22, color: Colors.blue.shade600),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.tr('contact_owner_title'),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.inkText(ctx),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                AppStrings.tr('contact_owner_sub'),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12.8,
                                  color: AppTheme.subText(ctx),
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.pop(ctx),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: AppTheme.mutedSurface(ctx),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.close_rounded, size: 17, color: AppTheme.inkText(ctx)),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Search plate bar
                    Container(
                      height: 48,
                      padding: const EdgeInsets.only(left: 16, right: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.mutedSurface(ctx),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: AppTheme.hairline(ctx)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: plateCtrl,
                              textCapitalization: TextCapitalization.characters,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.inkText(ctx),
                              ),
                              decoration: InputDecoration(
                                hintText: AppStrings.tr('search_plate_hint'),
                                hintStyle: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  color: AppTheme.subText(ctx),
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
                            onTap: triggerCallOwner,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: isDark ? AppTheme.yellow : const Color(0xFF141824),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.search_rounded,
                                size: 19,
                                color: isDark ? AppTheme.ink : AppTheme.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (statusMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        statusMessage!,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: statusError ? AppTheme.error : AppTheme.success,
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Two Action Cards: Call Owner & Call Nominee
                    Row(
                      children: [
                        Expanded(
                          child: _ContactActionCard(
                            icon: Icons.call_rounded,
                            iconColor: const Color(0xFFD97706),
                            iconBg: isDark ? const Color(0xFF3A3014) : const Color(0xFFFFF0C2),
                            cardBg: isDark ? const Color(0xFF252116) : const Color(0xFFFFFAEB),
                            buttonBg: isDark ? const Color(0xFF3D3418) : const Color(0xFFFFF0C2),
                            buttonTextColor: isDark ? AppTheme.yellow : const Color(0xFFB45309),
                            title: AppStrings.tr('call_owner'),
                            subtitle: AppStrings.tr('parked_no_parking'),
                            buttonLabel: AppStrings.tr('call_now'),
                            onTap: triggerCallOwner,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ContactActionCard(
                            icon: Icons.phone_callback_rounded,
                            iconColor: const Color(0xFFDC2626),
                            iconBg: isDark ? const Color(0xFF3B1B20) : const Color(0xFFFCE2E6),
                            cardBg: isDark ? const Color(0xFF26181B) : const Color(0xFFFFF4F6),
                            buttonBg: isDark ? const Color(0xFF3D1C22) : const Color(0xFFFCE2E6),
                            buttonTextColor: const Color(0xFFEF4444),
                            title: AppStrings.tr('call_nominee'),
                            subtitle: AppStrings.tr('accident_emergency'),
                            buttonLabel: AppStrings.tr('call_now'),
                            onTap: triggerCallNominee,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Privacy note
                    Row(
                      children: [
                        Icon(Icons.lock_rounded, size: 14, color: AppTheme.subText(ctx)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            AppStrings.tr('privacy_note'),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.8,
                              color: AppTheme.subText(ctx),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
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
            padding: EdgeInsets.fromLTRB(22, 12, 22, keyboardInset + bottomSafe + 24),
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
                    AppStrings.tr('filter_sort'),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.inkText(ctx),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                Text(
                  AppStrings.tr('price_range'),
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
                            hintText: AppStrings.tr('min'),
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
                            hintText: AppStrings.tr('max'),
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

                Text(
                  AppStrings.tr('nearby_radius'),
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
                    MapEntry(AppStrings.tr('any'), null),
                    const MapEntry('1 km', 1.0),
                    const MapEntry('2 km', 2.0),
                    const MapEntry('5 km', 5.0),
                    const MapEntry('10 km', 10.0),
                  ].map((entry) {
                    return _FilterOptionPill(
                      label: entry.key,
                      selected: tempRadius == entry.value,
                      onTap: () => setModalState(() => tempRadius = entry.value),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 18),

                Text(
                  AppStrings.tr('sort_by'),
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
                  children: [
                    MapEntry(AppStrings.tr('default'), 'default'),
                    MapEntry(AppStrings.tr('price_asc'), 'price_asc'),
                    MapEntry(AppStrings.tr('price_desc'), 'price_desc'),
                    MapEntry(AppStrings.tr('rating'), 'rating'),
                  ].map((entry) {
                    return _FilterOptionPill(
                      label: entry.key,
                      selected: tempSort == entry.value,
                      compact: true,
                      onTap: () => setModalState(() => tempSort = entry.value),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 22),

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
                            AppStrings.tr('reset'),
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
                            AppStrings.tr('apply'),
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
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, _, __) {
        final filtered = _filteredSpots;
        final dateStr = DateFormat('EEEE, MMM d').format(DateTime.now());
        final isDark = AppTheme.isDark(context);

        return RefreshIndicator(
          color: AppTheme.ink,
          backgroundColor: AppTheme.yellow,
          onRefresh: () async => widget.onRefresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 112),
            children: [
              // ── Header: ParkSync + Dark Mode, Language, Call, Bell ────
              Row(
                children: [
                  const ParkSyncWordmark(fontSize: 25),
                  const Spacer(),
                  Row(
                    key: widget.tourHeaderActionsKey,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Small Dark/Light Night Icon
                      ValueListenableBuilder<ThemeMode>(
                        valueListenable: appThemeMode,
                        builder: (context, mode, _) => _CircleIconButton(
                          icon: mode == ThemeMode.dark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_outlined,
                          size: 38,
                          iconSize: 18,
                          onTap: toggleThemeMode,
                        ),
                      ),
                      const SizedBox(width: 7),
                      // Language Icon (EN / HI / MR)
                      _CircleIconButton(
                        icon: Icons.translate_rounded,
                        size: 38,
                        iconSize: 18,
                        onTap: () => showLanguagePickerSheet(context),
                      ),
                      const SizedBox(width: 7),
                      // Call Vehicle Owner / Nominee
                      _CircleIconButton(
                        icon: Icons.call_outlined,
                        size: 38,
                        iconSize: 18,
                        onTap: _showContactOwnerDialog,
                      ),
                      const SizedBox(width: 7),
                      // Notifications Bell
                      ListenableBuilder(
                        listenable: UserStateService.instance,
                        builder: (context, _) {
                          final unread = UserStateService.instance.unreadNotificationCount;
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              _CircleIconButton(
                                icon: Icons.notifications_outlined,
                                size: 38,
                                iconSize: 19,
                                onTap: () => context.push('/notifications'),
                              ),
                              if (unread > 0)
                                Positioned(
                                  right: 5,
                                  top: 5,
                                  child: Container(
                                    width: 8,
                                    height: 8,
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
                          hintText: AppStrings.tr('search_location'),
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
                                  icon: Icon(Icons.close_rounded, size: 18, color: AppTheme.subText(context)),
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
                      label: AppStrings.tr('all'),
                      selected: _selectedFilter == 'All',
                      icon: Icons.grid_view_rounded,
                      iconColor: AppTheme.allBlue,
                      iconBg: const Color(0xFF1F2937),
                      onTap: () => setState(() => _selectedFilter = 'All'),
                    ),
                    const SizedBox(width: 10),
                    _FilterChipPill(
                      label: AppStrings.tr('ev'),
                      selected: _selectedFilter == 'EV',
                      icon: Icons.bolt_rounded,
                      iconColor: AppTheme.evPink,
                      iconBg: isDark ? const Color(0xFF3A1C2F) : AppTheme.evPinkSoft,
                      onTap: () => setState(() => _selectedFilter = 'EV'),
                    ),
                    const SizedBox(width: 10),
                    _FilterChipPill(
                      label: AppStrings.tr('nearby'),
                      selected: _selectedFilter == 'Nearby',
                      icon: Icons.location_on_outlined,
                      iconColor: AppTheme.success,
                      iconBg: isDark ? const Color(0xFF123026) : AppTheme.successSoft,
                      onTap: () => setState(() => _selectedFilter = 'Nearby'),
                    ),
                    const SizedBox(width: 10),
                    _FilterChipPill(
                      label: AppStrings.tr('camera_security'),
                      selected: _selectedFilter == 'Camera Security',
                      icon: Icons.videocam_rounded,
                      iconColor: AppTheme.error,
                      iconBg: isDark ? const Color(0xFF3B1A1D) : AppTheme.errorSoft,
                      onTap: () => setState(() => _selectedFilter = 'Camera Security'),
                    ),
                    const SizedBox(width: 10),
                    _FilterChipPill(
                      label: AppStrings.tr('open_now'),
                      selected: _selectedFilter == 'Open Now',
                      icon: Icons.access_time_filled_rounded,
                      iconColor: AppTheme.warning,
                      iconBg: isDark ? const Color(0xFF3B2D12) : AppTheme.warningSoft,
                      onTap: () => setState(() => _selectedFilter = 'Open Now'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Interactive Open-Source Map Preview Card ─────────────────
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
                            urlTemplate: isDark ? ParkingService.darkMapTiles : ParkingService.lightMapTiles,
                            userAgentPackageName: 'in.parksync.app',
                            maxNativeZoom: isDark ? 16 : 19,
                            maxZoom: 19,
                          ),
                          if (isDark)
                            TileLayer(
                              urlTemplate: ParkingService.darkMapLabels,
                              userAgentPackageName: 'in.parksync.app',
                              maxNativeZoom: 16,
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

                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.surface(context),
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
                                widget.gpsActive ? AppStrings.tr('gps_active') : AppStrings.tr('default_loc'),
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
                                color: AppTheme.surface(context),
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: AppTheme.softPillShadow,
                              ),
                              child: RichText(
                                text: TextSpan(
                                  style: GoogleFonts.plusJakartaSans(fontSize: 14.5),
                                  children: [
                                    TextSpan(
                                      text: AppStrings.tr('find_parking'),
                                      style: TextStyle(color: AppTheme.inkText(context), fontWeight: FontWeight.w800),
                                    ),
                                    TextSpan(
                                      text: AppStrings.tr('near_you'),
                                      style: TextStyle(color: AppTheme.subText(context), fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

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
                              color: AppTheme.surface(context),
                              shape: BoxShape.circle,
                              boxShadow: AppTheme.softPillShadow,
                            ),
                            child: Icon(Icons.near_me_rounded, size: 19, color: AppTheme.inkText(context)),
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
                    AppStrings.tr('today'),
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

              // ── Booking & Activity Metric Cards (Zero Text/Icon Overlap!) ─
              Row(
                key: widget.tourTodayKey,
                children: [
                  Expanded(
                    child: _TodayMetricCard(
                      title: AppStrings.tr('booking'),
                      onTap: widget.onOpenBookingsTab,
                      body: widget.activeBookingsCount > 0
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.tr('active_now'),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.subText(context),
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${widget.activeBookingsCount} ${AppStrings.tr('active')}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.yellow,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              AppStrings.tr('no_active_booking'),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.subText(context),
                                height: 1.38,
                              ),
                            ),
                      artIcon: Icons.calendar_today_outlined,
                      artColor: const Color(0xFFFDE68A),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TodayMetricCard(
                      title: AppStrings.tr('activity'),
                      onTap: widget.onOpenMapTab,
                      body: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.tr('parkings_around'),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.subText(context),
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${filtered.length} ${AppStrings.tr('nearby_count_suffix')}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.success,
                              ),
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
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            AppStrings.tr('nearby_parking_lot'),
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.inkText(context),
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.info_rounded, size: 17, color: AppTheme.inkText(context)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onOpenMapTab,
                    child: Text(
                      AppStrings.tr('timeline'),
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
                        color: AppTheme.mutedSurface(context),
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
      },
    );
  }
}

class _ContactActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color cardBg;
  final Color buttonBg;
  final Color buttonTextColor;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onTap;

  const _ContactActionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.cardBg,
    required this.buttonBg,
    required this.buttonTextColor,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.inkText(context),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.8,
              color: AppTheme.subText(context),
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 34,
            child: Material(
              color: buttonBg,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onTap,
                child: Center(
                  child: Text(
                    buttonLabel,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: buttonTextColor,
                    ),
                  ),
                ),
              ),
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
  final double iconSize;

  const _CircleIconButton({
    required this.icon,
    required this.onTap,
    this.size = 42,
    this.iconSize = 20,
  });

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
        child: Icon(icon, size: iconSize, color: AppTheme.inkText(context)),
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
        height: 146,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppTheme.surface(context),
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.inkText(context),
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: AppTheme.subText(context)),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: body,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    artIcon,
                    size: 32,
                    color: artColor.withValues(alpha: 0.48),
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
                        ? (spot.imageUrl!.startsWith('assets/')
                            ? Image.asset(
                                spot.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.local_parking_rounded, size: 42, color: Colors.white54),
                                ),
                              )
                            : Image.network(
                                spot.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.local_parking_rounded, size: 42, color: Colors.white54),
                                ),
                              ))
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
                          color: AppTheme.surface(context),
                          shape: BoxShape.circle,
                          boxShadow: AppTheme.softPillShadow,
                        ),
                        child: Icon(
                          isSaved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          size: 18,
                          color: isSaved ? AppTheme.error : AppTheme.inkText(context),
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
            Icon(Icons.directions_car_outlined, size: 32, color: AppTheme.subText(context).withValues(alpha: 0.6)),
            const SizedBox(height: 8),
            Text(
              isSecondary ? 'Tap Map' : 'No lots listed yet',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.subText(context),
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
