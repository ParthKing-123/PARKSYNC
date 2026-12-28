import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/api_client.dart';
import '../../../core/parking_service.dart';
import '../../../core/user_state_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/app_tour_overlay.dart';
import '../../../shared/widgets/floating_bottom_nav.dart';
import '../../../shared/widgets/parksync_toast.dart';
import 'tabs/bookings_tab.dart';
import 'tabs/home_dashboard_tab.dart';
import 'tabs/map_explore_tab.dart';
import 'tabs/profile_tab.dart';
import 'tabs/vehicles_tab.dart';

/// Main 5-tab mobile shell hosting:
/// 0 = Home, 1 = Map (Dark Open-Source), 2 = Bookings (P), 3 = Vehicles, 4 = Profile
/// overlaid with the Floating Charcoal Pill Bottom Navigation Bar and
/// interactive Spotlight App Tour (auto-launched once for new users, replayable anytime).
class HomeScreen extends StatefulWidget {
  final int initialTab;
  final String? focusSpotId;
  const HomeScreen({super.key, this.initialTab = 0, this.focusSpotId});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _currentTab;
  String? _pendingFocusSpotId;
  int _focusTrigger = 0;
  LatLng _userLocation = const LatLng(18.5204, 73.8567); // Fallback until GPS resolves
  bool _gpsActive = false;

  List<ParkingLotItem> _spots = [];
  bool _isLoadingSpots = true;

  List<Map<String, dynamic>> _bookings = [];
  bool _isLoadingBookings = false;

  // Interactive App Tour state & target keys
  bool _showTour = false;
  final _tourHeaderActionsKey = GlobalKey();
  final _tourSearchKey = GlobalKey();
  final _tourFilterKey = GlobalKey();
  final _tourChipsKey = GlobalKey();
  final _tourMapCardKey = GlobalKey();
  final _tourTodayKey = GlobalKey();
  final List<GlobalKey> _navKeys = List.generate(5, (_) => GlobalKey());

  List<TourStep> get _tourSteps => [
        TourStep(
          targetKey: _tourSearchKey,
          title: 'Search Locations',
          description: 'Type any address, area name, or city to find parking lots nearby in real-time.',
          requiredTab: 0,
        ),
        TourStep(
          targetKey: _tourFilterKey,
          title: 'Filter & Sort',
          description: 'Set your price range (₹/hr), nearby radius, and sort by lowest price or rating.',
          requiredTab: 0,
        ),
        TourStep(
          targetKey: _tourChipsKey,
          title: 'Quick Category Filters',
          description: 'Instantly filter lots with EV charging, Nearby distance, Camera Security, or Open Now.',
          requiredTab: 0,
        ),
        TourStep(
          targetKey: _tourMapCardKey,
          title: 'Live Map Preview & GPS',
          description: 'See your GPS status and tap "Find Parking near you" to open the full interactive map.',
          requiredTab: 0,
        ),
        TourStep(
          targetKey: _tourTodayKey,
          title: "Today's Booking & Activity",
          description: 'Track active reservations and see how many parking lots are available around you.',
          requiredTab: 0,
        ),
        TourStep(
          targetKey: _tourHeaderActionsKey,
          title: 'Support & Notifications',
          description: 'Reach 24/7 ParkSync helpline or view booking, vehicle, and account alerts.',
          requiredTab: 0,
        ),
        TourStep(
          targetKey: _navKeys[1],
          title: 'Interactive Dark Map',
          description: 'Explore every parking lot pin with live status dots (Available, Full, Closed) and autocomplete search.',
          requiredTab: 0,
        ),
        TourStep(
          targetKey: _navKeys[2],
          title: 'My Bookings',
          description: 'View ongoing Active reservations and your complete parking History in one place.',
          requiredTab: 0,
        ),
        TourStep(
          targetKey: _navKeys[3],
          title: 'My Vehicles & Verification',
          description: 'Add your cars and verify license plate & chassis numbers right from your RC card.',
          requiredTab: 0,
        ),
        TourStep(
          targetKey: _navKeys[4],
          title: 'Profile & Vehicle Sharing',
          description: 'Edit your profile in real time, share vehicles with family, browse FAQs, or tap "Replay App Tutorial" anytime.',
          requiredTab: 0,
        ),
      ];

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab.clamp(0, 4);
    if (widget.focusSpotId != null && widget.focusSpotId!.isNotEmpty) {
      _pendingFocusSpotId = widget.focusSpotId;
      _focusTrigger = 1;
    }
    _restoreLastKnownGpsAndFetch();
    _fetchSpaces();
    _fetchBookings();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (UserStateService.instance.pendingLoginToast) {
        UserStateService.instance.consumeLoginToast();
        ParkSyncToast.show(context, message: 'Logged in successfully!');
      }
      // Show tutorial strictly ONCE for a brand-new user only
      if (!UserStateService.instance.hasCompletedTour) {
        // Persist completed flag immediately so refreshing mid-tour never re-shows it
        UserStateService.instance.markTourCompleted();
        Future.delayed(const Duration(milliseconds: 550), () {
          if (mounted) {
            setState(() {
              _currentTab = 0;
              _showTour = true;
            });
          }
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab ||
        widget.focusSpotId != oldWidget.focusSpotId) {
      setState(() {
        _currentTab = widget.initialTab.clamp(0, 4);
        if (widget.focusSpotId != null && widget.focusSpotId!.isNotEmpty) {
          _pendingFocusSpotId = widget.focusSpotId;
          _focusTrigger++;
        }
      });
    }
  }

  Future<void> _restoreLastKnownGpsAndFetch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble('last_gps_lat');
      final lng = prefs.getDouble('last_gps_lng');
      if (lat != null && lng != null && mounted) {
        setState(() {
          _userLocation = LatLng(lat, lng);
          _gpsActive = true;
        });
      }
    } catch (_) {}
    await _initLocation();
  }

  Future<void> _initLocation() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        return;
      }

      // Fast first fix from OS last known position (if available)
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null && mounted && !_gpsActive) {
          final lastLoc = LatLng(last.latitude, last.longitude);
          setState(() {
            _userLocation = lastLoc;
            _gpsActive = true;
          });
        }
      } catch (_) {}

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
      if (!mounted) return;
      final loc = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _userLocation = loc;
        _gpsActive = true;
        _spots = _spots.map((s) => s.withDistanceFrom(loc)).toList()
          ..sort((a, b) => (a.distanceKm ?? 999).compareTo(b.distanceKm ?? 999));
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('last_gps_lat', loc.latitude);
      await prefs.setDouble('last_gps_lng', loc.longitude);
    } catch (e) {
      debugPrint('[HomeScreen] GPS fallback: $e');
    }
  }

  Future<void> _fetchSpaces() async {
    setState(() => _isLoadingSpots = true);
    final items = await ParkingService.fetchSpaces(near: _userLocation);
    if (!mounted) return;
    setState(() {
      _spots = items;
      _isLoadingSpots = false;
    });
  }

  Future<void> _fetchBookings() async {
    if (!UserStateService.instance.isLoggedIn) {
      setState(() => _bookings = []);
      return;
    }
    setState(() => _isLoadingBookings = true);
    try {
      final res = await ApiClient().dio.get('/bookings/my-bookings');
      if (res.data is List && mounted) {
        setState(() {
          _bookings = (res.data as List)
              .map((b) => Map<String, dynamic>.from(b as Map))
              .toList();
        });
      }
    } catch (e) {
      debugPrint('[HomeScreen] Fetch bookings error: $e');
    }
    if (mounted) setState(() => _isLoadingBookings = false);
  }

  void _switchTab(int index) {
    setState(() => _currentTab = index);
    if (index == 1 && !_gpsActive) _initLocation();
    if (index == 2) _fetchBookings();
  }

  void _replayTour() {
    setState(() {
      _currentTab = 0;
      _showTour = true;
    });
  }

  Future<void> _finishTour() async {
    setState(() => _showTour = false);
    await UserStateService.instance.markTourCompleted();
  }

  @override
  Widget build(BuildContext context) {
    final mergedBookings = <Map<String, dynamic>>[
      ...UserStateService.instance.localBookings,
      ..._bookings,
    ];
    final activeBookingsCount = mergedBookings.where((b) {
      final s = b['status']?.toString().toUpperCase() ?? '';
      return s == 'PENDING' || s == 'CONFIRMED' || s == 'ACTIVE';
    }).length;

    final isWhiteTab = _currentTab == 2 || _currentTab == 3;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 80;
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0F1115)
          : (isWhiteTab ? AppTheme.white : AppTheme.bgScaffold),
      extendBody: true,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          SafeArea(
            top: _currentTab != 1,
            bottom: false,
            child: IndexedStack(
              index: _currentTab,
              children: [
                HomeDashboardTab(
                  spots: _spots,
                  activeBookingsCount: activeBookingsCount,
                  currentCenter: _userLocation,
                  gpsActive: _gpsActive,
                  isLoadingSpots: _isLoadingSpots,
                  onOpenMapTab: () => _switchTab(1),
                  onOpenBookingsTab: () => _switchTab(2),
                  onRecenterGps: _initLocation,
                  onRefresh: () {
                    _initLocation();
                    _fetchSpaces();
                    _fetchBookings();
                  },
                  tourHeaderActionsKey: _tourHeaderActionsKey,
                  tourSearchKey: _tourSearchKey,
                  tourFilterKey: _tourFilterKey,
                  tourChipsKey: _tourChipsKey,
                  tourMapCardKey: _tourMapCardKey,
                  tourTodayKey: _tourTodayKey,
                ),
                MapExploreTab(
                  spots: _spots,
                  userLocation: _userLocation,
                  gpsActive: _gpsActive,
                  focusSpotId: _pendingFocusSpotId,
                  focusTrigger: _focusTrigger,
                  onRecenterGps: _initLocation,
                ),
                BookingsTab(
                  bookings: mergedBookings,
                  isLoading: _isLoadingBookings,
                  onFindParking: () => _switchTab(1),
                  onRefresh: _fetchBookings,
                ),
                const VehiclesTab(),
                ProfileTab(
                  spots: _spots,
                  onSwitchTab: _switchTab,
                  onReplayTour: _replayTour,
                ),
              ],
            ),
          ),

          // Floating Dark Pill Bottom Navigation Bar (hidden while keyboard is open)
          if (!keyboardOpen)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FloatingBottomNav(
                currentIndex: _currentTab,
                onTap: _switchTab,
                itemKeys: _navKeys,
              ),
            ),

          // Interactive Spotlight App Tour Overlay
          if (_showTour)
            AppTourOverlay(
              steps: _tourSteps,
              onComplete: _finishTour,
              onSkip: _finishTour,
              onEnsureTab: (tab) {
                if (_currentTab != tab) {
                  setState(() => _currentTab = tab);
                }
              },
            ),
        ],
      ),
    );
  }
}
