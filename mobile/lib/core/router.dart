import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/verify_otp_screen.dart';
import '../features/bookings/presentation/booking_checkout_screen.dart';
import '../features/bookings/presentation/booking_confirmation_screen.dart';
import '../features/bookings/presentation/capture_evidence_screen.dart';
import '../features/guide/presentation/user_guide_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/legal/presentation/privacy_policy_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/onboarding/presentation/role_selection_screen.dart';
import '../features/onboarding/presentation/seeker_profile_screen.dart';
import '../features/onboarding/presentation/splash_screen.dart';
import '../features/parking/presentation/add_parking_screen.dart';
import '../features/parking/presentation/parking_detail_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/provider/presentation/provider_home_screen.dart';
import '../features/provider/presentation/provider_onboarding_screen.dart';
import '../features/reviews/presentation/add_review_screen.dart';
import '../features/search/presentation/search_screen.dart';
import '../features/vehicles/presentation/add_vehicle_screen.dart';
import '../features/vehicles/presentation/vehicle_sharing_screen.dart';

CustomTransitionPage<T> _buildPage<T>({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.025, 0.0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const SplashScreen(),
      ),
    ),
    GoRoute(
      path: '/role-selection',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const RoleSelectionScreen(),
      ),
    ),
    GoRoute(
      path: '/login',
      pageBuilder: (context, state) {
        final role = state.extra is String ? state.extra as String : 'seeker';
        return _buildPage(
          state: state,
          child: LoginScreen(initialRole: role),
        );
      },
    ),
    GoRoute(
      path: '/verify-otp',
      pageBuilder: (context, state) {
        String phone = '';
        String role = 'seeker';
        String? verificationId;
        bool isSignUp = false;
        String? pendingName;
        String? pendingEmergencyName;
        String? pendingEmergencyPhone;
        if (state.extra is Map<String, dynamic>) {
          final m = state.extra as Map<String, dynamic>;
          phone = m['phone']?.toString() ?? '';
          role = m['role']?.toString() ?? 'seeker';
          verificationId = m['verificationId']?.toString();
          isSignUp = m['isSignUp'] == true;
          pendingName = m['name']?.toString();
          pendingEmergencyName = m['emergencyName']?.toString();
          pendingEmergencyPhone = m['emergencyPhone']?.toString();
        } else if (state.extra is String) {
          phone = state.extra as String;
        }
        return _buildPage(
          state: state,
          child: VerifyOtpScreen(
            phoneNumber: phone,
            role: role,
            verificationId: verificationId,
            isSignUp: isSignUp,
            pendingName: pendingName,
            pendingEmergencyName: pendingEmergencyName,
            pendingEmergencyPhone: pendingEmergencyPhone,
          ),
        );
      },
    ),
    GoRoute(
      path: '/edit-profile',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const EditProfileScreen(),
      ),
    ),
    GoRoute(
      path: '/seeker-profile-setup',
      pageBuilder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return _buildPage(
          state: state,
          child: SeekerProfileScreen(
            initialPhone: extra?['phone']?.toString(),
            role: extra?['role']?.toString() ?? 'seeker',
          ),
        );
      },
    ),
    GoRoute(
      path: '/seeker-vehicle-setup',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const AddVehicleScreen(isFromOnboarding: true),
      ),
    ),
    GoRoute(
      path: '/home',
      pageBuilder: (context, state) {
        int initialTab = 0;
        String? focusSpotId;
        if (state.extra is int) {
          initialTab = state.extra as int;
        } else if (state.extra is Map) {
          final m = Map<String, dynamic>.from(state.extra as Map);
          initialTab = (m['tab'] as int?) ?? 0;
          focusSpotId = m['focusSpotId']?.toString();
        }
        return _buildPage(
          state: state,
          child: HomeScreen(initialTab: initialTab, focusSpotId: focusSpotId),
        );
      },
    ),
    GoRoute(
      path: '/guest-home',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const HomeScreen(initialTab: 0),
      ),
    ),
    GoRoute(
      path: '/notifications',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const NotificationsScreen(),
      ),
    ),
    GoRoute(
      path: '/user-guide',
      pageBuilder: (context, state) {
        final tab = state.extra is int ? state.extra as int : 0;
        return _buildPage(
          state: state,
          child: UserGuideScreen(initialTab: tab),
        );
      },
    ),
    GoRoute(
      path: '/faqs',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const UserGuideScreen(initialTab: 0),
      ),
    ),
    GoRoute(
      path: '/privacy-policy',
      pageBuilder: (context, state) {
        final tab = state.extra is int ? state.extra as int : 0;
        return _buildPage(
          state: state,
          child: PrivacyPolicyScreen(initialTab: tab),
        );
      },
    ),
    GoRoute(
      path: '/provider-onboarding',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const ProviderOnboardingScreen(),
      ),
    ),
    GoRoute(
      path: '/add-parking',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: AddParkingScreen(providerType: state.extra as String? ?? 'OTHER'),
      ),
    ),
    GoRoute(
      path: '/provider-home',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const ProviderHomeScreen(),
      ),
    ),
    GoRoute(
      path: '/add-vehicle',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const AddVehicleScreen(isFromOnboarding: false),
      ),
    ),
    GoRoute(
      path: '/vehicle-sharing',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: const VehicleSharingScreen(),
      ),
    ),
    GoRoute(
      path: '/search',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: SearchScreen(destination: state.extra as String? ?? ''),
      ),
    ),
    GoRoute(
      path: '/parking-detail',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: ParkingDetailScreen(parkingId: state.extra as String? ?? ''),
      ),
    ),
    GoRoute(
      path: '/booking-checkout',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: BookingCheckoutScreen(bookingData: state.extra),
      ),
    ),
    GoRoute(
      path: '/booking-confirmation',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: BookingConfirmationScreen(bookingData: state.extra),
      ),
    ),
    GoRoute(
      path: '/capture-evidence',
      pageBuilder: (context, state) {
        final args = state.extra as Map<String, dynamic>? ?? {};
        return _buildPage(
          state: state,
          child: CaptureEvidenceScreen(
            bookingId: args['bookingId'] ?? '',
            type: args['type'] ?? 'BEFORE',
          ),
        );
      },
    ),
    GoRoute(
      path: '/add-review',
      pageBuilder: (context, state) => _buildPage(
        state: state,
        child: AddReviewScreen(bookingId: state.extra as String? ?? ''),
      ),
    ),
  ],
);
