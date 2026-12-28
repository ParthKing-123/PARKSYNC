import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/api_client.dart';
import '../../../core/parking_service.dart';
import '../../../core/user_state_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/parksync_toast.dart';

enum _BookingMode { hourly, customDate, monthly }

/// Exact Parking Detail & Slide-to-Book interface matching attached screenshots:
/// - Dark hero header with floating back & heart buttons + carousel dots
/// - Curved overlapping sheet with title, ₹/hr, location, nav icon, rating badge
/// - Facilities chips ("6 Slots", "6:00 AM - 11:00 PM", CCTV, Covered, EV)
/// - Select Vehicle (dashed yellow "+ Add a Vehicle to Book" if empty, else selectable chips)
/// - 3 Booking Modes: Hourly | Custom Date | Monthly (full 30-day pass with 20% off!)
/// - Select Time timeline card (yellow dot → line → red square) opening crisp
///   Cupertino scroll-wheel "Select Start Time" & "Select End Time" modals
/// - Bottom SafeArea bar: Duration & Total Amount + draggable "Slide To Book • ₹XX" control
class ParkingDetailScreen extends StatefulWidget {
  final String parkingId;
  const ParkingDetailScreen({super.key, required this.parkingId});

  @override
  State<ParkingDetailScreen> createState() => _ParkingDetailScreenState();
}

class _ParkingDetailScreenState extends State<ParkingDetailScreen> {
  ParkingLotItem? _space;
  bool _loading = true;
  bool _isBooking = false;

  _BookingMode _mode = _BookingMode.hourly;
  late DateTime _startDateTime;
  late DateTime _endDateTime;
  double _sliderProgress = 0.0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // Default 6:00 PM to 8:00 PM today (or next rounded hour if past)
    final startHour = now.hour >= 18 ? (now.hour + 1) % 24 : 18;
    _startDateTime = DateTime(now.year, now.month, now.day, startHour, 0);
    _endDateTime = _startDateTime.add(const Duration(hours: 2));
    _loadSpace();
  }

  Future<void> _loadSpace() async {
    final loaded = await ParkingService.fetchSpaceById(widget.parkingId);
    if (!mounted) return;
    setState(() {
      _space = loaded ??
          ParkingLotItem(
            id: widget.parkingId,
            name: 'Rankala Lake Plaza Parking',
            area: 'Rankala Lake',
            city: 'Kolhapur',
            address: 'Phulewadi Rankala Rd, Kolhapur',
            latitude: 16.6928,
            longitude: 74.2122,
            pricePerHour: 30,
            totalBays: 6,
            availableBays: 4,
            covered: true,
            cctv: true,
            security: true,
            rating: 4.8,
          );
      _loading = false;
    });
  }

  double get _rate => _space?.pricePerHour ?? 40.0;

  double get _durationHours {
    if (_mode == _BookingMode.monthly) return 24.0 * 30;
    final mins = _endDateTime.difference(_startDateTime).inMinutes;
    return (mins <= 0 ? 60 : mins) / 60.0;
  }

  double get _totalAmount {
    if (_mode == _BookingMode.monthly) {
      // Realistic monthly pass: 5 hrs/day * 30 days with 20% discount
      return (_rate * 5 * 30 * 0.8).roundToDouble();
    }
    return (_durationHours * _rate).roundToDouble();
  }

  String get _durationLabel {
    if (_mode == _BookingMode.monthly) return '30 days (Monthly Pass)';
    if (_mode == _BookingMode.customDate) {
      final days = (_endDateTime.difference(_startDateTime).inMinutes / (60 * 24));
      if (days >= 1.0) {
        return '${days.toStringAsFixed(days == days.roundToDouble() ? 0 : 1)} days';
      }
    }
    final h = _durationHours;
    return '${h.toStringAsFixed(h == h.roundToDouble() ? 1 : 1)} hours';
  }

  String _formatDateTime(DateTime dt) {
    final t = DateFormat('h:mm a').format(dt);
    final d = DateFormat('EEE, d MMM').format(dt);
    return '$t • $d';
  }

  /// Opens the exact Cupertino scroll-wheel "Select Start Time" / "Select End Time" modal
  Future<void> _openWheelTimePicker({required bool isStart}) async {
    final current = isStart ? _startDateTime : _endDateTime;
    int selectedHour12 = current.hour % 12 == 0 ? 12 : current.hour % 12;
    int selectedMinIdx = const [0, 15, 30, 45].indexOf(
      (current.minute ~/ 15) * 15,
    );
    if (selectedMinIdx < 0) selectedMinIdx = 0;
    int selectedPeriod = current.hour >= 12 ? 1 : 0; // 0 = AM, 1 = PM

    const minutes = [0, 15, 30, 45];
    final hourCtrl = FixedExtentScrollController(initialItem: selectedHour12 - 1);
    final minCtrl = FixedExtentScrollController(initialItem: selectedMinIdx);
    final periodCtrl = FixedExtentScrollController(initialItem: selectedPeriod);

    await showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final isDark = AppTheme.isDark(ctx);
        final ink = AppTheme.inkText(ctx);
        final sub = AppTheme.subText(ctx);
        final bottomSafe = MediaQuery.of(ctx).padding.bottom;

        return StatefulBuilder(
          builder: (ctx, setModalState) => SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(22, 12, 22, bottomSafe + 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF3A4150) : const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isStart ? 'Select Start Time' : 'Select End Time',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 196,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Center selection highlight bar
                        Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF232730) : const Color(0xFFFBF9F2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Hour wheel
                            SizedBox(
                              width: 78,
                              child: CupertinoPicker(
                                scrollController: hourCtrl,
                                itemExtent: 46,
                                selectionOverlay: const SizedBox.shrink(),
                                onSelectedItemChanged: (i) {
                                  setModalState(() => selectedHour12 = i + 1);
                                },
                                children: List.generate(12, (i) {
                                  final val = (i + 1).toString().padLeft(2, '0');
                                  final active = selectedHour12 == i + 1;
                                  return Center(
                                    child: Text(
                                      val,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: active ? 26 : 20,
                                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                        color: active ? ink : sub.withValues(alpha: 0.55),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            Text(
                              ':',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: ink,
                              ),
                            ),
                            // Minute wheel
                            SizedBox(
                              width: 78,
                              child: CupertinoPicker(
                                scrollController: minCtrl,
                                itemExtent: 46,
                                selectionOverlay: const SizedBox.shrink(),
                                onSelectedItemChanged: (i) {
                                  setModalState(() => selectedMinIdx = i);
                                },
                                children: List.generate(minutes.length, (i) {
                                  final val = minutes[i].toString().padLeft(2, '0');
                                  final active = selectedMinIdx == i;
                                  return Center(
                                    child: Text(
                                      val,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: active ? 26 : 20,
                                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                        color: active ? ink : sub.withValues(alpha: 0.55),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            // AM / PM wheel
                            SizedBox(
                              width: 78,
                              child: CupertinoPicker(
                                scrollController: periodCtrl,
                                itemExtent: 46,
                                selectionOverlay: const SizedBox.shrink(),
                                onSelectedItemChanged: (i) {
                                  setModalState(() => selectedPeriod = i);
                                },
                                children: ['AM', 'PM'].asMap().entries.map((entry) {
                                  final active = selectedPeriod == entry.key;
                                  return Center(
                                    child: Text(
                                      entry.value,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: active ? 25 : 19,
                                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                        color: active ? ink : sub.withValues(alpha: 0.55),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              int hour24 = selectedHour12 % 12;
                              if (selectedPeriod == 1) hour24 += 12;
                              final updated = DateTime(
                                current.year,
                                current.month,
                                current.day,
                                hour24,
                                minutes[selectedMinIdx],
                              );
                              setState(() {
                                if (isStart) {
                                  _startDateTime = updated;
                                  if (!_endDateTime.isAfter(_startDateTime)) {
                                    _endDateTime = _startDateTime.add(const Duration(hours: 2));
                                  }
                                } else {
                                  _endDateTime = updated.isAfter(_startDateTime)
                                      ? updated
                                      : updated.add(const Duration(days: 1));
                                }
                              });
                              Navigator.pop(ctx);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.yellow,
                              foregroundColor: AppTheme.ink,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: Text(
                              'Confirm',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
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
      },
    );
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDateTime : _endDateTime;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: AppTheme.yellow, onPrimary: AppTheme.ink),
        ),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDateTime = DateTime(picked.year, picked.month, picked.day, _startDateTime.hour, _startDateTime.minute);
        if (_mode == _BookingMode.monthly) {
          _endDateTime = _startDateTime.add(const Duration(days: 30));
        } else if (!_endDateTime.isAfter(_startDateTime)) {
          _endDateTime = _startDateTime.add(const Duration(hours: 2));
        }
      } else {
        final nextEnd = DateTime(picked.year, picked.month, picked.day, _endDateTime.hour, _endDateTime.minute);
        _endDateTime = nextEnd.isAfter(_startDateTime) ? nextEnd : _startDateTime.add(const Duration(hours: 2));
      }
    });
  }

  Future<void> _completeBooking() async {
    if (_isBooking || _space == null) return;
    setState(() => _isBooking = true);

    final ref = 'PS-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final space = _space!;
    final vehicle = UserStateService.instance.activeVehicle;
    final total = _totalAmount;

    // 1. Always save locally so it appears immediately in My Bookings → Active
    await UserStateService.instance.addLocalBooking({
      'id': ref,
      'bookingReference': ref,
      'status': 'CONFIRMED',
      'totalAmount': total,
      'startTime': _startDateTime.toIso8601String(),
      'endTime': _endDateTime.toIso8601String(),
      'mode': _mode.name,
      'parkingSpace': {
        'id': space.id,
        'title': space.name,
        'area': space.area,
        'city': space.city,
      },
      'vehiclePlate': vehicle?.plateNumber ?? '',
    });

    // 2. Also submit to live backend when it's a real DB space (not demo_*)
    if (!space.id.startsWith('demo_') && UserStateService.instance.isLoggedIn) {
      try {
        await ApiClient().dio.post('/bookings', data: {
          'parkingSpaceId': space.id,
          'startTime': _startDateTime.toIso8601String(),
          'endTime': _endDateTime.toIso8601String(),
          'vehiclePlate': vehicle?.plateNumber,
          'vehicleModel': vehicle != null ? '${vehicle.make} ${vehicle.model}' : 'Car',
          'paymentMethod': 'CASH_ON_ARRIVAL',
        });
      } catch (e) {
        debugPrint('[ParkingDetail] Backend booking sync fallback: $e');
      }
    }

    await UserStateService.instance.addNotification(
      'Booking Confirmed • $ref',
      '${space.name} reserved (${_durationLabel}) for ₹${total.toInt()}.',
    );

    if (!mounted) return;
    ParkSyncToast.show(context, message: 'Booking Confirmed • $ref');

    context.go('/booking-confirmation', extra: {
      'bookingRef': ref,
      'parkingName': space.name,
      'date': DateFormat('EEE, d MMM').format(_startDateTime),
      'slot': '${DateFormat('h:mm a').format(_startDateTime)} to ${DateFormat('h:mm a').format(_endDateTime)}',
      'duration': _durationLabel,
      'amount': '₹${total.toInt()}',
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final surface = AppTheme.surface(context);
    final ink = AppTheme.inkText(context);
    final sub = AppTheme.subText(context);
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    if (_loading) {
      return Scaffold(
        backgroundColor: AppTheme.scaffold(context),
        body: const Center(child: CircularProgressIndicator(color: AppTheme.yellow)),
      );
    }

    final space = _space!;

    return Scaffold(
      backgroundColor: surface,
      body: Column(
        children: [
          // ── Scrollable Hero + Overlapping Detail Sheet ───────────────
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Dark Hero Banner
                  SizedBox(
                    height: 196,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF1F0C0F), Color(0xFF14181F)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.local_parking_rounded,
                              size: 64,
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                        // Top overlay controls
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _HeroCircleButton(
                                  icon: Icons.arrow_back_rounded,
                                  color: Colors.black.withValues(alpha: 0.45),
                                  iconColor: Colors.white,
                                  onTap: () {
                                    if (context.canPop()) {
                                      context.pop();
                                    } else {
                                      context.go('/home');
                                    }
                                  },
                                ),
                                ListenableBuilder(
                                  listenable: UserStateService.instance,
                                  builder: (context, _) {
                                    final saved = UserStateService.instance.savedLocationIds.contains(space.id);
                                    return _HeroCircleButton(
                                      icon: saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                      color: Colors.white,
                                      iconColor: saved ? AppTheme.error : AppTheme.ink,
                                      onTap: () => UserStateService.instance.toggleSavedLocation(space.id),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Carousel dots
                        Positioned(
                          bottom: 34,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(color: AppTheme.yellow, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Overlapping White / Dark Curved Sheet
                  Transform.translate(
                    offset: const Offset(0, -24),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF3A4150) : const Color(0xFFE5E7EB),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Title + Rate
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  space.name,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                    letterSpacing: -0.5,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '₹${space.pricePerHour.round()} ',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: ink,
                                      ),
                                    ),
                                    TextSpan(
                                      text: '/hr',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: sub,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          // Location + Navigate Icon + Rating
                          Row(
                            children: [
                              const Icon(Icons.location_on_rounded, size: 16, color: AppTheme.yellow),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${space.area}, ${space.city}',
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(fontSize: 14, color: sub),
                                ),
                              ),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppTheme.yellow, width: 1.3),
                                ),
                                child: const Icon(Icons.near_me_rounded, size: 16, color: AppTheme.yellow),
                              ),
                              const SizedBox(width: 10),
                              const Icon(Icons.star_rounded, size: 18, color: AppTheme.yellow),
                              const SizedBox(width: 3),
                              Text(
                                space.rating.toStringAsFixed(1),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Facilities
                          Text(
                            'Facilities',
                            style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: ink),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _FacilityChip(
                                icon: Icons.directions_car_filled_rounded,
                                label: '${space.totalBays} Slots',
                              ),
                              const _FacilityChip(
                                icon: Icons.access_time_filled_rounded,
                                label: '6:00 AM - 11:00 PM',
                              ),
                              if (space.cctv)
                                const _FacilityChip(icon: Icons.videocam_rounded, label: 'CCTV'),
                              if (space.covered)
                                const _FacilityChip(icon: Icons.roofing_rounded, label: 'Covered'),
                              if (space.hasEv)
                                const _FacilityChip(icon: Icons.bolt_rounded, label: 'EV'),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Select Vehicle
                          Text(
                            'Select Vehicle',
                            style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: ink),
                          ),
                          const SizedBox(height: 10),
                          ListenableBuilder(
                            listenable: UserStateService.instance,
                            builder: (context, _) {
                              final vehicles = UserStateService.instance.vehicles;
                              if (vehicles.isEmpty) {
                                return GestureDetector(
                                  onTap: () => context.push('/add-vehicle'),
                                  child: CustomPaint(
                                    painter: _DashedBorderPainter(color: AppTheme.yellow.withValues(alpha: 0.55)),
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                                      alignment: Alignment.center,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.add_circle_outline_rounded, size: 19, color: AppTheme.yellow),
                                          const SizedBox(width: 8),
                                          Text(
                                            '+ Add a Vehicle to Book',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.yellow,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final active = UserStateService.instance.activeVehicle;
                              return SizedBox(
                                height: 54,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: vehicles.length,
                                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                                  itemBuilder: (_, i) {
                                    final v = vehicles[i];
                                    final sel = active?.id == v.id;
                                    return GestureDetector(
                                      onTap: () => UserStateService.instance.setActiveVehicle(v),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        decoration: BoxDecoration(
                                          color: sel
                                              ? AppTheme.yellow.withValues(alpha: isDark ? 0.16 : 0.2)
                                              : AppTheme.mutedSurface(context),
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: sel ? AppTheme.yellow : AppTheme.hairline(context),
                                            width: sel ? 1.6 : 1,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.directions_car_filled_rounded,
                                                size: 18, color: sel ? AppTheme.yellow : ink),
                                            const SizedBox(width: 8),
                                            Text(
                                              '${v.make} ${v.model} (${v.plateNumber})',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: ink,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),

                          const SizedBox(height: 22),

                          // Booking Mode Switcher (Hourly | Custom Date | Monthly)
                          Container(
                            height: 44,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppTheme.mutedSurface(context),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              children: [
                                _ModePill(
                                  label: 'Hourly',
                                  selected: _mode == _BookingMode.hourly,
                                  onTap: () => setState(() {
                                    _mode = _BookingMode.hourly;
                                    _endDateTime = _startDateTime.add(const Duration(hours: 2));
                                  }),
                                ),
                                _ModePill(
                                  label: 'Custom Date',
                                  selected: _mode == _BookingMode.customDate,
                                  onTap: () => setState(() {
                                    _mode = _BookingMode.customDate;
                                    if (_endDateTime.difference(_startDateTime).inHours < 24) {
                                      _endDateTime = _startDateTime.add(const Duration(days: 1));
                                    }
                                  }),
                                ),
                                _ModePill(
                                  label: 'Monthly',
                                  selected: _mode == _BookingMode.monthly,
                                  onTap: () => setState(() {
                                    _mode = _BookingMode.monthly;
                                    _endDateTime = _startDateTime.add(const Duration(days: 30));
                                  }),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Select Time / Date Timeline Card
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _mode == _BookingMode.hourly ? 'Select Time' : 'Select Date & Time',
                                style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: ink),
                              ),
                              if (_mode == _BookingMode.monthly)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppTheme.successSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '20% OFF PASS',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.success,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: AppTheme.mutedSurface(context),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                // Vertical timeline indicator
                                Column(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(color: AppTheme.yellow, shape: BoxShape.circle),
                                    ),
                                    Container(
                                      width: 1.5,
                                      height: 44,
                                      color: isDark ? const Color(0xFF3A4150) : const Color(0xFFD1D5DB),
                                    ),
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEF4444),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    children: [
                                      _TimeRow(
                                        label: 'Start Time',
                                        value: _formatDateTime(_startDateTime),
                                        onTap: () => _mode == _BookingMode.hourly
                                            ? _openWheelTimePicker(isStart: true)
                                            : _pickDate(isStart: true),
                                      ),
                                      Divider(height: 20, color: AppTheme.hairline(context)),
                                      _TimeRow(
                                        label: _mode == _BookingMode.monthly ? 'Pass Ends (30 Days)' : 'End Time',
                                        value: _formatDateTime(_endDateTime),
                                        onTap: _mode == _BookingMode.monthly
                                            ? () {}
                                            : () => _mode == _BookingMode.hourly
                                                ? _openWheelTimePicker(isStart: false)
                                                : _pickDate(isStart: false),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom Pinned Summary + Slide To Book (SafeArea padded!) ─
          Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, bottomSafe + 14),
            decoration: BoxDecoration(
              color: surface,
              border: Border(top: BorderSide(color: AppTheme.hairline(context))),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.plusJakartaSans(fontSize: 13.5),
                        children: [
                          TextSpan(text: 'Duration: ', style: TextStyle(color: sub)),
                          TextSpan(
                            text: _durationLabel,
                            style: TextStyle(color: ink, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.plusJakartaSans(fontSize: 13.5),
                        children: [
                          TextSpan(text: 'Total Amount: ', style: TextStyle(color: sub)),
                          TextSpan(
                            text: '₹${_totalAmount.toInt()}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              color: AppTheme.yellow,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Draggable Slide-To-Book Track
                LayoutBuilder(
                  builder: (context, constraints) {
                    final trackWidth = constraints.maxWidth;
                    const knobSize = 48.0;
                    const pad = 4.0;
                    final maxTravel = (trackWidth - knobSize - pad * 2).clamp(1.0, 1000.0);

                    return Container(
                      height: 56,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppTheme.yellow,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Text(
                            _isBooking ? 'Confirming...' : 'Slide To Book • ₹${_totalAmount.toInt()}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ink,
                            ),
                          ),
                          Positioned(
                            right: 18,
                            child: Icon(
                              Icons.lock_rounded,
                              size: 18,
                              color: AppTheme.ink.withValues(alpha: 0.45),
                            ),
                          ),
                          Positioned(
                            left: pad + _sliderProgress * maxTravel,
                            child: GestureDetector(
                              onHorizontalDragUpdate: _isBooking
                                  ? null
                                  : (d) {
                                      setState(() {
                                        _sliderProgress = (_sliderProgress + d.delta.dx / maxTravel).clamp(0.0, 1.0);
                                      });
                                    },
                              onHorizontalDragEnd: _isBooking
                                  ? null
                                  : (_) {
                                      if (_sliderProgress >= 0.72) {
                                        setState(() => _sliderProgress = 1.0);
                                        _completeBooking();
                                      } else {
                                        setState(() => _sliderProgress = 0.0);
                                      }
                                    },
                              child: Container(
                                width: knobSize,
                                height: knobSize,
                                decoration: BoxDecoration(
                                  color: AppTheme.white,
                                  shape: BoxShape.circle,
                                  boxShadow: AppTheme.softPillShadow,
                                ),
                                child: _isBooking
                                    ? const Padding(
                                        padding: EdgeInsets.all(14),
                                        child: CircularProgressIndicator(strokeWidth: 2.2, color: AppTheme.ink),
                                      )
                                    : const Icon(Icons.chevron_right_rounded, color: AppTheme.yellow, size: 28),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCircleButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  const _HeroCircleButton({
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: iconColor),
      ),
    );
  }
}

class _FacilityChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FacilityChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.mutedSurface(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.subText(context)),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.inkText(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModePill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppTheme.yellow : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? AppTheme.ink : AppTheme.subText(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  const _TimeRow({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.subText(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkText(context),
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppTheme.subText(context), size: 20),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  const _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        canvas.drawPath(metric.extractPath(dist, (dist + 6).clamp(0, metric.length)), paint);
        dist += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) => old.color != color;
}
