import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';

/// Supported user roles in ParkSync
enum UserRole {
  seeker,
  provider,
}

/// Verification status state machine for providers
enum VerificationStatus {
  draft,
  submitted,
  underReview,
  actionRequired,
  approved,
  rejected,
  suspended,
}

extension VerificationStatusExtension on VerificationStatus {
  String get label {
    switch (this) {
      case VerificationStatus.draft:
        return 'Draft';
      case VerificationStatus.submitted:
        return 'Submitted';
      case VerificationStatus.underReview:
        return 'Under Review';
      case VerificationStatus.actionRequired:
        return 'Action Required';
      case VerificationStatus.approved:
        return 'Active ✓';
      case VerificationStatus.rejected:
        return 'Rejected';
      case VerificationStatus.suspended:
        return 'Suspended';
    }
  }

  String get code {
    switch (this) {
      case VerificationStatus.draft:
        return 'DRAFT';
      case VerificationStatus.submitted:
        return 'SUBMITTED';
      case VerificationStatus.underReview:
        return 'UNDER_REVIEW';
      case VerificationStatus.actionRequired:
        return 'ACTION_REQUIRED';
      case VerificationStatus.approved:
        return 'APPROVED';
      case VerificationStatus.rejected:
        return 'REJECTED';
      case VerificationStatus.suspended:
        return 'SUSPENDED';
    }
  }

  static VerificationStatus fromCode(String? code) {
    switch (code) {
      case 'SUBMITTED':
        return VerificationStatus.submitted;
      case 'UNDER_REVIEW':
        return VerificationStatus.underReview;
      case 'ACTION_REQUIRED':
        return VerificationStatus.actionRequired;
      case 'APPROVED':
      case 'VERIFIED':
        return VerificationStatus.approved;
      case 'REJECTED':
        return VerificationStatus.rejected;
      case 'SUSPENDED':
        return VerificationStatus.suspended;
      case 'DRAFT':
      default:
        return VerificationStatus.draft;
    }
  }
}

/// Seeker Vehicle Data Model
class UserVehicle {
  final String id;
  final String make;
  final String model;
  final String year;
  final String variant;
  final String plateNumber;
  final String chassisNumber;
  final String type; // Hatchback, Sedan, SUV, Compact SUV, 2-Wheeler, EV
  final bool isDefault;
  final bool isVerified;
  final String? rtoOffice;

  const UserVehicle({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    required this.variant,
    required this.plateNumber,
    this.chassisNumber = '',
    required this.type,
    this.isDefault = false,
    this.isVerified = false,
    this.rtoOffice,
  });

  UserVehicle copyWith({
    String? id,
    String? make,
    String? model,
    String? year,
    String? variant,
    String? plateNumber,
    String? chassisNumber,
    String? type,
    bool? isDefault,
    bool? isVerified,
    String? rtoOffice,
  }) =>
      UserVehicle(
        id: id ?? this.id,
        make: make ?? this.make,
        model: model ?? this.model,
        year: year ?? this.year,
        variant: variant ?? this.variant,
        plateNumber: plateNumber ?? this.plateNumber,
        chassisNumber: chassisNumber ?? this.chassisNumber,
        type: type ?? this.type,
        isDefault: isDefault ?? this.isDefault,
        isVerified: isVerified ?? this.isVerified,
        rtoOffice: rtoOffice ?? this.rtoOffice,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'make': make,
        'model': model,
        'year': year,
        'variant': variant,
        'plateNumber': plateNumber,
        'chassisNumber': chassisNumber,
        'type': type,
        'isDefault': isDefault,
        'isVerified': isVerified,
        'rtoOffice': rtoOffice,
      };

  factory UserVehicle.fromJson(Map<String, dynamic> map) => UserVehicle(
        id: map['id']?.toString() ?? 'v_${DateTime.now().millisecondsSinceEpoch}',
        make: map['make']?.toString() ?? '',
        model: map['model']?.toString() ?? '',
        year: map['year']?.toString() ?? '2024',
        variant: map['variant']?.toString() ?? 'Standard',
        plateNumber: map['plateNumber']?.toString() ?? '',
        chassisNumber: map['chassisNumber']?.toString() ?? '',
        type: map['type']?.toString() ?? 'Car',
        isDefault: map['isDefault'] == true,
        isVerified: map['isVerified'] == true,
        rtoOffice: map['rtoOffice']?.toString(),
      );
}

/// Vehicle Sharing Delegation Model
class VehicleDelegation {
  final String id;
  final String vehicleId;
  final String vehicleName;
  final String plateNumber;
  final String delegateName;
  final String delegatePhone;
  final String ownerName;
  final String status; // 'ACTIVE' | 'PENDING'
  final bool isIncoming;
  final DateTime createdAt;

  const VehicleDelegation({
    required this.id,
    required this.vehicleId,
    required this.vehicleName,
    required this.plateNumber,
    required this.delegateName,
    required this.delegatePhone,
    this.ownerName = '',
    this.status = 'PENDING',
    this.isIncoming = false,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'vehicleId': vehicleId,
        'vehicleName': vehicleName,
        'plateNumber': plateNumber,
        'delegateName': delegateName,
        'delegatePhone': delegatePhone,
        'ownerName': ownerName,
        'status': status,
        'isIncoming': isIncoming,
        'createdAt': createdAt.toIso8601String(),
      };

  factory VehicleDelegation.fromJson(Map<String, dynamic> map) => VehicleDelegation(
        id: map['id']?.toString() ?? '',
        vehicleId: map['vehicleId']?.toString() ?? '',
        vehicleName: map['vehicleName']?.toString() ?? '',
        plateNumber: map['plateNumber']?.toString() ?? '',
        delegateName: map['delegateName']?.toString() ?? '',
        delegatePhone: map['delegatePhone']?.toString() ?? '',
        ownerName: map['ownerName']?.toString() ?? '',
        status: map['status']?.toString() ?? 'PENDING',
        isIncoming: map['isIncoming'] == true,
        createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

/// App Notification Model
class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool read;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.read = false,
  });

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        title: title,
        body: body,
        timestamp: timestamp,
        read: read ?? this.read,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'timestamp': timestamp.toIso8601String(),
        'read': read,
      };

  factory AppNotification.fromJson(Map<String, dynamic> map) => AppNotification(
        id: map['id']?.toString() ?? '',
        title: map['title']?.toString() ?? '',
        body: map['body']?.toString() ?? '',
        timestamp: DateTime.tryParse(map['timestamp']?.toString() ?? '') ?? DateTime.now(),
        read: map['read'] == true,
      );
}

/// Provider Facility Data Model
class ProviderFacility {
  final String id;
  final String category;
  final String businessName;
  final String contactPerson;
  final String contactPhone;
  final String contactEmail;
  final String facilityName;
  final String address;
  final String city;
  final String pincode;
  final double latitude;
  final double longitude;
  final int totalBays;
  final int availableBays;
  final String slotType;
  final String heightClearance;
  final List<String> allowedVehicles;
  final List<String> amenities;
  final double hourlyRate;
  final String operatingHours;
  final String operatingDays;
  final bool isInstantBooking;
  final VerificationStatus verificationStatus;

  const ProviderFacility({
    required this.id,
    required this.category,
    required this.businessName,
    required this.contactPerson,
    required this.contactPhone,
    required this.contactEmail,
    required this.facilityName,
    required this.address,
    required this.city,
    required this.pincode,
    required this.latitude,
    required this.longitude,
    required this.totalBays,
    required this.availableBays,
    required this.slotType,
    required this.heightClearance,
    required this.allowedVehicles,
    required this.amenities,
    required this.hourlyRate,
    required this.operatingHours,
    required this.operatingDays,
    this.isInstantBooking = true,
    this.verificationStatus = VerificationStatus.approved,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'businessName': businessName,
        'contactPerson': contactPerson,
        'contactPhone': contactPhone,
        'contactEmail': contactEmail,
        'facilityName': facilityName,
        'address': address,
        'city': city,
        'pincode': pincode,
        'latitude': latitude,
        'longitude': longitude,
        'totalBays': totalBays,
        'availableBays': availableBays,
        'slotType': slotType,
        'heightClearance': heightClearance,
        'allowedVehicles': allowedVehicles,
        'amenities': amenities,
        'hourlyRate': hourlyRate,
        'operatingHours': operatingHours,
        'operatingDays': operatingDays,
        'isInstantBooking': isInstantBooking,
        'verificationStatus': verificationStatus.code,
      };

  factory ProviderFacility.fromJson(Map<String, dynamic> map) => ProviderFacility(
        id: map['id']?.toString() ?? 'fac_01',
        category: map['category']?.toString() ?? 'INDIVIDUAL',
        businessName: map['businessName']?.toString() ?? 'Personal Bay',
        contactPerson: map['contactPerson']?.toString() ?? 'Host Owner',
        contactPhone: map['contactPhone']?.toString() ?? '',
        contactEmail: map['contactEmail']?.toString() ?? '',
        facilityName: map['facilityName']?.toString() ?? 'Prime Parking Slot',
        address: map['address']?.toString() ?? '',
        city: map['city']?.toString() ?? 'Pune',
        pincode: map['pincode']?.toString() ?? '',
        latitude: (map['latitude'] as num?)?.toDouble() ?? 18.5204,
        longitude: (map['longitude'] as num?)?.toDouble() ?? 73.8567,
        totalBays: (map['totalBays'] as num?)?.toInt() ?? 4,
        availableBays: (map['availableBays'] as num?)?.toInt() ?? 3,
        slotType: map['slotType']?.toString() ?? 'Covered',
        heightClearance: map['heightClearance']?.toString() ?? '2.4 m',
        allowedVehicles: List<String>.from(map['allowedVehicles'] ?? ['Hatchback', 'Sedan', 'SUV']),
        amenities: List<String>.from(map['amenities'] ?? ['CCTV 24/7', 'Security Guard']),
        hourlyRate: (map['hourlyRate'] as num?)?.toDouble() ?? 40.0,
        operatingHours: map['operatingHours']?.toString() ?? '24 Hours',
        operatingDays: map['operatingDays']?.toString() ?? 'All Days',
        isInstantBooking: map['isInstantBooking'] ?? true,
        verificationStatus: VerificationStatusExtension.fromCode(map['verificationStatus']?.toString()),
      );

  ProviderFacility copyWith({
    VerificationStatus? verificationStatus,
    int? availableBays,
  }) =>
      ProviderFacility(
        id: id,
        category: category,
        businessName: businessName,
        contactPerson: contactPerson,
        contactPhone: contactPhone,
        contactEmail: contactEmail,
        facilityName: facilityName,
        address: address,
        city: city,
        pincode: pincode,
        latitude: latitude,
        longitude: longitude,
        totalBays: totalBays,
        availableBays: availableBays ?? this.availableBays,
        slotType: slotType,
        heightClearance: heightClearance,
        allowedVehicles: allowedVehicles,
        amenities: amenities,
        hourlyRate: hourlyRate,
        operatingHours: operatingHours,
        operatingDays: operatingDays,
        isInstantBooking: isInstantBooking,
        verificationStatus: verificationStatus ?? this.verificationStatus,
      );
}

/// Central State Service for ParkSync (zero admin logic, real persistence).
class UserStateService extends ChangeNotifier {
  static final UserStateService instance = UserStateService._internal();
  UserStateService._internal();

  /// Default demo vehicle seeded for logged-in members with no vehicles yet
  /// so anyone can immediately select it and test the booking & payment flow.
  static const UserVehicle defaultDemoVehicle = UserVehicle(
    id: 'demo_vehicle_dzire',
    make: 'Maruti Suzuki',
    model: 'Dzire',
    year: '2024',
    variant: 'ZXi+ AT',
    plateNumber: 'MH09DA6230',
    chassisNumber: 'MA3FJEB1S00123456',
    type: 'Sedan',
    isDefault: true,
    isVerified: true,
    rtoOffice: 'Kolhapur RTO',
  );

  bool _initialized = false;
  bool _isLoggedIn = false;
  String _phoneNumber = '';
  String _userName = '';
  String _userEmail = '';
  String _avatarBase64 = '';
  String _emergencyContactName = '';
  String _emergencyContactPhone = '';
  UserRole _activeRole = UserRole.seeker;

  final List<UserVehicle> _vehicles = [];
  UserVehicle? _activeVehicle;
  final Set<String> _savedLocationIds = {};
  final Set<String> _registeredPhones = {};
  final List<AppNotification> _notifications = [];
  final List<VehicleDelegation> _delegations = [];
  final List<Map<String, dynamic>> _localBookings = [];
  bool _hasCompletedTour = false;
  bool _pendingLoginToast = false;
  ProviderFacility? _providerFacility;

  // Getters
  bool get isLoggedIn => _isLoggedIn;
  String get phoneNumber => _phoneNumber;
  String get userName => _userName.isEmpty ? (_isLoggedIn ? 'ParkSync Driver' : 'Guest User') : _userName;
  String get rawUserName => _userName;
  String get userEmail => _userEmail;
  String get avatarBase64 => _avatarBase64;
  String get emergencyContactName => _emergencyContactName;
  String get emergencyContactPhone => _emergencyContactPhone;
  UserRole get activeRole => _activeRole;
  List<UserVehicle> get vehicles => List.unmodifiable(_vehicles);
  UserVehicle? get activeVehicle => _activeVehicle ?? (_vehicles.isNotEmpty ? _vehicles.first : null);
  Set<String> get savedLocationIds => Set.unmodifiable(_savedLocationIds);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationCount => _notifications.where((n) => !n.read).length;
  List<VehicleDelegation> get myDelegations =>
      List.unmodifiable(_delegations.where((d) => !d.isIncoming));
  List<VehicleDelegation> get sharedWithMe =>
      List.unmodifiable(_delegations.where((d) => d.isIncoming));
  List<Map<String, dynamic>> get localBookings => List.unmodifiable(_localBookings);
  bool get hasCompletedTour => _hasCompletedTour;
  bool get pendingLoginToast => _pendingLoginToast;
  ProviderFacility? get providerFacility => _providerFacility;
  bool get hasVehicles => _vehicles.isNotEmpty;
  bool get isProviderRegistered => _providerFacility != null;

  Future<void> init() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _isLoggedIn = prefs.getBool('auth_logged_in') ?? false;
      _phoneNumber = prefs.getString('auth_phone') ?? '';
      _userName = prefs.getString('auth_name') ?? '';
      _userEmail = prefs.getString('auth_email') ?? '';
      _avatarBase64 = prefs.getString('auth_avatar_b64') ?? '';
      _emergencyContactName = prefs.getString('emergency_contact_name') ?? '';
      _emergencyContactPhone = prefs.getString('emergency_contact_phone') ?? '';
      final roleStr = prefs.getString('auth_active_role');
      _activeRole = roleStr == 'provider' ? UserRole.provider : UserRole.seeker;

      // Load user vehicles; seed one default demo vehicle for logged-in members
      // with an empty garage so the booking & payment flow is immediately testable.
      _vehicles.clear();
      final vehiclesJson = prefs.getString('user_vehicles_list');
      if (vehiclesJson != null && vehiclesJson.isNotEmpty) {
        final decoded = jsonDecode(vehiclesJson) as List<dynamic>;
        for (final item in decoded) {
          _vehicles.add(UserVehicle.fromJson(Map<String, dynamic>.from(item as Map)));
        }
      }
      if (_isLoggedIn && _vehicles.isEmpty) {
        _vehicles.add(defaultDemoVehicle);
        await prefs.setString(
          'user_vehicles_list',
          jsonEncode(_vehicles.map((v) => v.toJson()).toList()),
        );
        await prefs.setString('selected_vehicle_name', '${defaultDemoVehicle.make} ${defaultDemoVehicle.model}');
        await prefs.setString('selected_vehicle_reg', defaultDemoVehicle.plateNumber);
      }
      _activeVehicle = _vehicles.isNotEmpty
          ? _vehicles.firstWhere((v) => v.isDefault, orElse: () => _vehicles.first)
          : null;

      // Load saved parking IDs
      final savedList = prefs.getStringList('saved_parking_ids') ?? [];
      _savedLocationIds
        ..clear()
        ..addAll(savedList);

      // Load notifications
      _notifications.clear();
      final notifJson = prefs.getString('user_notifications');
      if (notifJson != null && notifJson.isNotEmpty) {
        final decoded = jsonDecode(notifJson) as List<dynamic>;
        for (final item in decoded) {
          _notifications.add(AppNotification.fromJson(Map<String, dynamic>.from(item as Map)));
        }
      }

      // Load vehicle sharing delegations
      _delegations.clear();
      final delJson = prefs.getString('vehicle_delegations');
      if (delJson != null && delJson.isNotEmpty) {
        final decoded = jsonDecode(delJson) as List<dynamic>;
        for (final item in decoded) {
          _delegations.add(VehicleDelegation.fromJson(Map<String, dynamic>.from(item as Map)));
        }
      }

      // Load locally registered phones (supports direct no-OTP login after first OTP sign-up)
      final regPhones = prefs.getStringList('registered_phone_numbers') ?? [];
      _registeredPhones
        ..clear()
        ..addAll(regPhones);

      // Load locally created bookings (for instant Slide-to-Book display)
      _localBookings.clear();
      final lbJson = prefs.getString('user_local_bookings');
      if (lbJson != null && lbJson.isNotEmpty) {
        final decoded = jsonDecode(lbJson) as List<dynamic>;
        for (final item in decoded) {
          _localBookings.add(Map<String, dynamic>.from(item as Map));
        }
      }

      // Load app tour status
      _hasCompletedTour = prefs.getBool('has_completed_app_tour') ?? false;

      // Restore provider facility
      final facilityJson = prefs.getString('provider_facility_data');
      if (facilityJson != null && facilityJson.isNotEmpty) {
        try {
          _providerFacility = ProviderFacility.fromJson(jsonDecode(facilityJson) as Map<String, dynamic>);
        } catch (_) {
          _providerFacility = null;
        }
      }

      _initialized = true;
      notifyListeners();

      if (_isLoggedIn && _activeRole == UserRole.provider) {
        syncProviderProfileFromBackend();
      }
    } catch (_) {
      _initialized = true;
    }
  }

  Future<void> login({
    required String phone,
    required UserRole role,
    String? name,
    String? email,
  }) async {
    _isLoggedIn = true;
    _phoneNumber = phone;
    _activeRole = role;
    _pendingLoginToast = true;
    if (name != null && name.isNotEmpty) _userName = name;
    if (email != null && email.isNotEmpty) _userEmail = email;

    final normalized = _normalizeLast10(phone);
    if (normalized.length == 10) {
      _registeredPhones.add(normalized);
    }

    if (_vehicles.isEmpty) {
      _vehicles.add(defaultDemoVehicle);
      _activeVehicle = defaultDemoVehicle;
      await _persistVehicles();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auth_logged_in', true);
    await prefs.setString('auth_phone', phone);
    await prefs.setString('auth_active_role', role == UserRole.provider ? 'provider' : 'seeker');
    await prefs.setStringList('registered_phone_numbers', _registeredPhones.toList());
    if (_userName.isNotEmpty) await prefs.setString('auth_name', _userName);
    if (_userEmail.isNotEmpty) await prefs.setString('auth_email', _userEmail);
    notifyListeners();
  }

  /// Checks whether a phone number was previously verified via OTP sign-up (offline fallback).
  bool isPhoneRegisteredLocally(String phone) {
    final norm = _normalizeLast10(phone);
    return norm.length == 10 && _registeredPhones.contains(norm);
  }

  String _normalizeLast10(String phone) {
    final d = phone.replaceAll(RegExp(r'\D'), '');
    return d.length >= 10 ? d.substring(d.length - 10) : d;
  }

  Future<void> switchRole(UserRole newRole) async {
    _activeRole = newRole;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_active_role', newRole == UserRole.provider ? 'provider' : 'seeker');
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    String? phone,
    String? email,
    String? avatarBase64,
    String? emergencyName,
    String? emergencyPhone,
  }) async {
    _userName = name;
    if (phone != null && phone.isNotEmpty) _phoneNumber = phone;
    if (email != null) _userEmail = email;
    if (avatarBase64 != null) _avatarBase64 = avatarBase64;
    if (emergencyName != null) _emergencyContactName = emergencyName;
    if (emergencyPhone != null) _emergencyContactPhone = emergencyPhone;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_name', _userName);
    if (phone != null && phone.isNotEmpty) await prefs.setString('auth_phone', _phoneNumber);
    if (email != null) await prefs.setString('auth_email', _userEmail);
    if (avatarBase64 != null) await prefs.setString('auth_avatar_b64', _avatarBase64);
    await prefs.setString('emergency_contact_name', _emergencyContactName);
    await prefs.setString('emergency_contact_phone', _emergencyContactPhone);
    notifyListeners();
  }

  Future<void> addVehicle(UserVehicle vehicle) async {
    final normalized = _vehicles.isEmpty ? vehicle.copyWith(isDefault: true) : vehicle;
    if (normalized.isDefault) {
      for (var i = 0; i < _vehicles.length; i++) {
        _vehicles[i] = _vehicles[i].copyWith(isDefault: false);
      }
    }
    _vehicles.add(normalized);
    _activeVehicle = normalized;
    await _persistVehicles();
    notifyListeners();
  }

  Future<void> removeVehicle(String id) async {
    _vehicles.removeWhere((v) => v.id == id);
    if (_activeVehicle?.id == id) {
      _activeVehicle = _vehicles.isNotEmpty ? _vehicles.first : null;
    }
    await _persistVehicles();
    notifyListeners();
  }

  Future<void> setActiveVehicle(UserVehicle vehicle) async {
    for (var i = 0; i < _vehicles.length; i++) {
      _vehicles[i] = _vehicles[i].copyWith(isDefault: _vehicles[i].id == vehicle.id);
    }
    _activeVehicle = vehicle.copyWith(isDefault: true);
    await _persistVehicles();
    notifyListeners();
  }

  Future<void> _persistVehicles() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'user_vehicles_list',
      jsonEncode(_vehicles.map((v) => v.toJson()).toList()),
    );
    if (_activeVehicle != null) {
      await prefs.setString('selected_vehicle_name', '${_activeVehicle!.make} ${_activeVehicle!.model}');
      await prefs.setString('selected_vehicle_reg', _activeVehicle!.plateNumber);
    }
  }

  Future<void> toggleSavedLocation(String spotId) async {
    if (_savedLocationIds.contains(spotId)) {
      _savedLocationIds.remove(spotId);
    } else {
      _savedLocationIds.add(spotId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('saved_parking_ids', _savedLocationIds.toList());
    notifyListeners();
  }

  Future<void> addNotification(String title, String body) async {
    _notifications.insert(
      0,
      AppNotification(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        body: body,
        timestamp: DateTime.now(),
      ),
    );
    await _persistNotifications();
    notifyListeners();
  }

  Future<void> markAllNotificationsRead() async {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(read: true);
    }
    await _persistNotifications();
    notifyListeners();
  }

  Future<void> addLocalBooking(Map<String, dynamic> booking) async {
    _localBookings.insert(0, booking);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_local_bookings', jsonEncode(_localBookings));
    notifyListeners();
  }

  Future<void> clearNotifications() async {
    _notifications.clear();
    await _persistNotifications();
    notifyListeners();
  }

  void consumeLoginToast() {
    _pendingLoginToast = false;
  }

  Future<void> markTourCompleted() async {
    _hasCompletedTour = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_completed_app_tour', true);
    notifyListeners();
  }

  Future<void> resetTour() async {
    _hasCompletedTour = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_completed_app_tour', false);
    notifyListeners();
  }

  Future<void> addDelegation(VehicleDelegation delegation) async {
    _delegations.insert(0, delegation);
    await _persistDelegations();
    notifyListeners();
  }

  Future<void> removeDelegation(String id) async {
    _delegations.removeWhere((d) => d.id == id);
    await _persistDelegations();
    notifyListeners();
  }

  Future<void> _persistDelegations() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'vehicle_delegations',
      jsonEncode(_delegations.map((d) => d.toJson()).toList()),
    );
  }

  Future<void> _persistNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'user_notifications',
      jsonEncode(_notifications.map((n) => n.toJson()).toList()),
    );
  }

  Future<void> saveProviderFacility(ProviderFacility facility) async {
    _providerFacility = facility;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('provider_facility_data', jsonEncode(facility.toJson()));
    notifyListeners();
  }

  Future<void> updateFacilityVerificationStatus(VerificationStatus status) async {
    if (_providerFacility != null) {
      _providerFacility = _providerFacility!.copyWith(verificationStatus: status);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('provider_facility_data', jsonEncode(_providerFacility!.toJson()));
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> loginWithPassword({
    required String identifier,
    required String password,
    required UserRole role,
  }) async {
    final cleanIdentifier = identifier.trim();
    final cleanPwd = password.trim();
    final roleStr = role == UserRole.provider ? 'PROVIDER' : 'SEEKER';

    try {
      final response = await ApiClient().dio.post('/auth/login-password', data: {
        'identifier': cleanIdentifier,
        'password': cleanPwd,
        'role': roleStr,
      });

      if (response.data != null && response.data['success'] == true) {
        final userData = response.data['user'];
        final token = response.data['token']?.toString();
        final providerProfile = response.data['providerProfile'];

        final phone = userData?['phone']?.toString() ?? cleanIdentifier;
        final name = userData?['name']?.toString() ?? '';
        final email = userData?['email']?.toString() ?? '';

        final prefs = await SharedPreferences.getInstance();
        if (token != null) await prefs.setString('jwt_token', token);

        await login(
          phone: phone,
          role: role,
          name: name.isNotEmpty ? name : null,
          email: email.isNotEmpty ? email : null,
        );

        await savePassword(phone, cleanPwd);

        if (role == UserRole.provider) {
          if (providerProfile is Map<String, dynamic>) {
            _restoreFacilityFromBackendData(providerProfile, phone: phone, name: name, email: email);
          } else {
            await syncProviderProfileFromBackend();
          }
        }
        return {'success': true, 'user': userData};
      }
    } catch (e) {
      if (e is DioException && e.response != null) {
        final data = e.response?.data;
        final errorMsg = data is Map && data['error'] != null
            ? data['error'].toString()
            : 'Authentication failed. Please check credentials.';
        throw Exception(errorMsg);
      }
      debugPrint('[Auth] Backend offline, checking local password fallback: $e');
    }

    final prefs = await SharedPreferences.getInstance();
    final sanitized = _sanitizePhone(cleanIdentifier);
    final savedPwd = prefs.getString('user_pwd_$sanitized');
    if (savedPwd != null && savedPwd == cleanPwd) {
      await login(
        phone: prefs.getString('auth_phone') ?? cleanIdentifier,
        role: role,
        name: prefs.getString('auth_name'),
        email: prefs.getString('auth_email'),
      );
      return {'success': true, 'offline': true};
    }

    throw Exception('Incorrect mobile/username or password. If this is your first time, please sign up.');
  }

  Future<void> savePassword(String phone, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_pwd_${_sanitizePhone(phone)}', password.trim());
    await prefs.setBool('user_has_password', true);
  }

  static String _sanitizePhone(String phone) => phone.replaceAll(RegExp(r'[^0-9]'), '');

  Future<void> syncProviderProfileFromBackend() async {
    try {
      final res = await ApiClient().dio.get('/providers/dashboard');
      if (res.data != null && res.data['profile'] != null) {
        final profile = res.data['profile'] as Map<String, dynamic>;
        final user = profile['user'] as Map<String, dynamic>?;
        _restoreFacilityFromBackendData(
          profile,
          phone: user?['phone']?.toString() ?? _phoneNumber,
          name: user?['name']?.toString() ?? _userName,
          email: user?['email']?.toString() ?? _userEmail,
        );
      }
    } catch (e) {
      debugPrint('[UserState] syncProviderProfileFromBackend error: $e');
    }
  }

  void _restoreFacilityFromBackendData(
    Map<String, dynamic> profileData, {
    required String phone,
    String? name,
    String? email,
  }) {
    try {
      final spaces = profileData['parkingSpaces'] as List<dynamic>?;
      final space = (spaces != null && spaces.isNotEmpty) ? spaces.first as Map<String, dynamic> : null;
      final displayName = profileData['displayName']?.toString() ?? (name?.isNotEmpty == true ? name! : 'My Parking Bay');

      final facility = ProviderFacility(
        id: space?['id']?.toString() ?? profileData['id']?.toString() ?? 'fac_${DateTime.now().millisecondsSinceEpoch}',
        category: profileData['providerType']?.toString() ?? 'INDIVIDUAL',
        businessName: displayName,
        contactPerson: name?.isNotEmpty == true ? name! : displayName,
        contactPhone: phone,
        contactEmail: email ?? '',
        facilityName: space?['title']?.toString() ?? '$displayName Parking',
        address: space?['address']?.toString() ?? '',
        city: space?['city']?.toString() ?? 'Pune',
        pincode: space?['pincode']?.toString() ?? '',
        latitude: (space?['latitude'] as num?)?.toDouble() ?? 18.5204,
        longitude: (space?['longitude'] as num?)?.toDouble() ?? 73.8567,
        totalBays: (space?['totalBays'] as num?)?.toInt() ?? 4,
        availableBays: (space?['availableBays'] as num?)?.toInt() ?? 4,
        slotType: space?['spaceType']?.toString() ?? 'Covered',
        heightClearance: '2.4 m',
        allowedVehicles: const ['Hatchback', 'Sedan', 'SUV'],
        amenities: [
          if (space?['cctv'] == true) 'CCTV 24/7',
          if (space?['security'] == true) 'Security Guard',
          if (space?['covered'] == true) 'Covered',
        ],
        hourlyRate: (space?['pricePerHour'] as num?)?.toDouble() ?? 40.0,
        operatingHours: '24 Hours',
        operatingDays: 'All Days',
        isInstantBooking: true,
        verificationStatus: VerificationStatus.approved,
      );
      saveProviderFacility(facility);
    } catch (e) {
      debugPrint('[UserState] Error restoring facility from backend: $e');
    }
  }

  Future<void> logout() async {
    _isLoggedIn = false;
    _phoneNumber = '';
    _userName = '';
    _userEmail = '';
    _avatarBase64 = '';
    _emergencyContactName = '';
    _emergencyContactPhone = '';
    _activeRole = UserRole.seeker;
    _providerFacility = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auth_logged_in', false);
    await prefs.remove('jwt_token');
    await prefs.remove('auth_phone');
    await prefs.remove('auth_name');
    await prefs.remove('auth_email');
    await prefs.remove('auth_avatar_b64');
    await prefs.remove('auth_active_role');
    await prefs.remove('emergency_contact_name');
    await prefs.remove('emergency_contact_phone');
    await prefs.remove('provider_facility_data');
    notifyListeners();
  }
}
