import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/api_client.dart';
import '../../../core/user_state_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/parksync_toast.dart';
import '../../../shared/widgets/payment_app_logos.dart';
import '../../../shared/widgets/status_popup.dart';

class _PaymentOption {
  final String id;
  final String backendCode;
  final String label;
  final String subtitle;
  final String category; // 'UPI' | 'CARDS' | 'OTHER'
  final String badgeText;
  final Color badgeBg;
  final Color badgeFg;
  final IconData? icon;

  const _PaymentOption({
    required this.id,
    required this.backendCode,
    required this.label,
    required this.subtitle,
    required this.category,
    required this.badgeText,
    required this.badgeBg,
    required this.badgeFg,
    this.icon,
  });
}

class BookingCheckoutScreen extends StatefulWidget {
  final Object? bookingData;
  const BookingCheckoutScreen({super.key, this.bookingData});

  @override
  State<BookingCheckoutScreen> createState() => _BookingCheckoutScreenState();
}

class _BookingCheckoutScreenState extends State<BookingCheckoutScreen> {
  static const double _protectionFee = 25.0;

  static const List<_PaymentOption> _paymentOptions = [
    _PaymentOption(
      id: 'GPAY',
      backendCode: 'UPI',
      label: 'Google Pay',
      subtitle: 'Fast & secure UPI via GPay',
      category: 'UPI',
      badgeText: 'G',
      badgeBg: Color(0xFFFFFFFF),
      badgeFg: Color(0xFF1A73E8),
    ),
    _PaymentOption(
      id: 'PHONEPE',
      backendCode: 'UPI',
      label: 'PhonePe',
      subtitle: 'Pay via PhonePe UPI or bank',
      category: 'UPI',
      badgeText: 'पे',
      badgeBg: Color(0xFF5F259F),
      badgeFg: Colors.white,
    ),
    _PaymentOption(
      id: 'BHARATPE',
      backendCode: 'UPI',
      label: 'BharatPe',
      subtitle: 'Pay seamlessly via BharatPe UPI',
      category: 'UPI',
      badgeText: 'BP',
      badgeBg: Color(0xFFFFFFFF),
      badgeFg: Color(0xFF012B72),
    ),
    _PaymentOption(
      id: 'SUPERMONEY',
      backendCode: 'UPI',
      label: 'super.money',
      subtitle: 'Earn instant UPI cashback rewards',
      category: 'UPI',
      badgeText: 's₹',
      badgeBg: Color(0xFF141414),
      badgeFg: Color(0xFFFFD600),
    ),
    _PaymentOption(
      id: 'UPI_ID',
      backendCode: 'UPI',
      label: 'Enter UPI ID',
      subtitle: 'Verify & pay using name@bank handle',
      category: 'UPI',
      badgeText: '@',
      badgeBg: Color(0xFFF3F4F6),
      badgeFg: Color(0xFF374151),
      icon: Icons.alternate_email_rounded,
    ),
    _PaymentOption(
      id: 'CARD',
      backendCode: 'CARD',
      label: 'Credit / Debit Card',
      subtitle: 'Visa, Mastercard, RuPay',
      category: 'CARDS',
      badgeText: 'C',
      badgeBg: Color(0xFFDBEAFE),
      badgeFg: Color(0xFF2563EB),
      icon: Icons.credit_card_rounded,
    ),
    _PaymentOption(
      id: 'NETBANKING',
      backendCode: 'NET_BANKING',
      label: 'Net Banking',
      subtitle: 'HDFC, ICICI, SBI, Axis, Kotak & more',
      category: 'CARDS',
      badgeText: 'NB',
      badgeBg: Color(0xFFEDE9FE),
      badgeFg: Color(0xFF6D28D9),
      icon: Icons.account_balance_rounded,
    ),
    _PaymentOption(
      id: 'CASH_ON_ARRIVAL',
      backendCode: 'CASH_ON_ARRIVAL',
      label: 'Pay on Arrival (Cash)',
      subtitle: 'Pay directly at the parking entry gate',
      category: 'OTHER',
      badgeText: '₹',
      badgeBg: Color(0xFFFFFBEB),
      badgeFg: Color(0xFFD97706),
      icon: Icons.payments_rounded,
    ),
  ];

  static const List<Map<String, dynamic>> _availableCoupons = [
    {
      'code': 'PARKSYNC20',
      'title': '20% OFF on Parking',
      'desc': 'Save up to ₹150 on hourly or monthly bookings',
      'type': 'PERCENT',
      'value': 20.0,
      'max': 150.0,
    },
    {
      'code': 'FIRST50',
      'title': '₹50 Flat Discount',
      'desc': 'Valid on bookings above ₹120',
      'type': 'FLAT',
      'value': 50.0,
      'minAmount': 120.0,
    },
    {
      'code': 'SAVE10',
      'title': '₹10 Instant Off',
      'desc': 'No minimum booking amount required',
      'type': 'FLAT',
      'value': 10.0,
      'minAmount': 0.0,
    },
  ];

  static const List<String> _popularBanks = [
    'HDFC Bank',
    'ICICI Bank',
    'State Bank of India',
    'Axis Bank',
    'Kotak Mahindra Bank',
    'Bank of Baroda',
  ];

  bool _protectionEnabled = true;
  bool _summaryExpanded = true;
  bool _isSubmitting = false;

  String _selectedOptionId = 'GPAY';
  String _upiId = '';
  bool _upiVerified = false;
  String _upiVerifiedName = '';
  String _selectedBank = 'HDFC Bank';

  String? _appliedCouponCode;
  double _couponDiscount = 0.0;

  static const Set<String> _knownPspHandles = {
    'okaxis', 'okhdfcbank', 'okicici', 'oksbi', 'ybl', 'ibl', 'axl',
    'paytm', 'upi', 'apl', 'fbl', 'kotak', 'sbi', 'hdfcbank', 'icici',
    'indus', 'pnb', 'bob', 'bharatpe', 'superyes', 'sliceaxis', 'jupiteraxis',
  };

  late Map<String, dynamic> _data;

  @override
  void initState() {
    super.initState();
    _data = widget.bookingData is Map
        ? Map<String, dynamic>.from(widget.bookingData as Map)
        : <String, dynamic>{};
  }

  String get _parkingId => _data['parkingId']?.toString() ?? 'demo_rankala_plaza';
  String get _parkingName => _data['parkingName']?.toString() ?? 'Rankala Lake Plaza Parking';
  String get _parkingArea => _data['parkingArea']?.toString() ?? 'Kolhapur';
  String get _parkingCity => _data['parkingCity']?.toString() ?? 'Kolhapur';
  String get _address => _data['address']?.toString() ?? '$_parkingArea, $_parkingCity';
  double get _latitude => (_data['latitude'] as num?)?.toDouble() ?? 16.6928;
  double get _longitude => (_data['longitude'] as num?)?.toDouble() ?? 74.2122;
  String get _providerName => _data['providerName']?.toString() ?? 'Rankala Plaza Host';
  String get _providerPhone => _data['providerPhone']?.toString() ?? '+91 98230 11223';
  String get _providerEmail => _data['providerEmail']?.toString() ?? 'support@parksync.in';
  String get _operatingHours => _data['operatingHours']?.toString() ?? '6:00 AM - 11:00 PM';
  String get _bayNumber => _data['bayNumber']?.toString() ?? 'Bay A4';
  String get _duration => _data['duration']?.toString() ?? '2.0 hours';
  String get _mode => _data['mode']?.toString() ?? 'hourly';
  int get _months => (_data['months'] as num?)?.toInt() ?? 0;

  DateTime get _startDateTime {
    final raw = _data['startTime']?.toString();
    return (raw != null ? DateTime.tryParse(raw) : null) ?? DateTime.now();
  }

  DateTime get _endDateTime {
    final raw = _data['endTime']?.toString();
    return (raw != null ? DateTime.tryParse(raw) : null) ?? _startDateTime.add(const Duration(hours: 2));
  }

  double get _baseFee {
    final rawNum = _data['baseAmount'];
    if (rawNum is num) return rawNum.toDouble();
    final str = _data['amount']?.toString() ?? '60';
    return double.tryParse(str.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 60.0;
  }

  String get _vehicleName {
    final passed = _data['vehicleName']?.toString();
    if (passed != null && passed.isNotEmpty) return passed;
    final active = UserStateService.instance.activeVehicle;
    if (active != null) return '${active.make} ${active.model}';
    return 'Selected Vehicle';
  }

  String get _vehiclePlate {
    final passed = _data['vehiclePlate']?.toString();
    if (passed != null && passed.isNotEmpty) return passed;
    return UserStateService.instance.activeVehicle?.plateNumber ?? '';
  }

  double get _grandTotal {
    final raw = _baseFee + (_protectionEnabled ? _protectionFee : 0.0) - _couponDiscount;
    return raw < 0 ? 0.0 : raw;
  }

  _PaymentOption get _selectedOption => _paymentOptions.firstWhere(
        (o) => o.id == _selectedOptionId,
        orElse: () => _paymentOptions.first,
      );

  String get _displayPaymentSubtitle {
    final opt = _selectedOption;
    if (opt.id == 'UPI_ID' && _upiId.isNotEmpty) return _upiId;
    if (opt.id == 'NETBANKING') return 'Net Banking · $_selectedBank';
    return opt.label;
  }

  void _recalcCoupon(String code) {
    final c = _availableCoupons.firstWhere(
      (item) => item['code'] == code.toUpperCase(),
      orElse: () => <String, dynamic>{},
    );
    if (c.isEmpty) {
      ParkSyncToast.show(context, message: 'Invalid coupon code.', isError: true);
      return;
    }
    final minAmt = (c['minAmount'] as num?)?.toDouble() ?? 0.0;
    if (_baseFee < minAmt) {
      ParkSyncToast.show(
        context,
        message: 'Minimum booking ₹${minAmt.toInt()} required for $code.',
        isError: true,
      );
      return;
    }
    double disc;
    if (c['type'] == 'PERCENT') {
      final pct = (c['value'] as num).toDouble();
      final maxD = (c['max'] as num).toDouble();
      disc = (_baseFee * pct / 100.0).clamp(0.0, maxD);
    } else {
      disc = (c['value'] as num).toDouble();
    }
    setState(() {
      _appliedCouponCode = code.toUpperCase();
      _couponDiscount = disc.roundToDouble();
    });
    ParkSyncToast.show(context, message: 'Coupon $_appliedCouponCode applied! Saved ₹${_couponDiscount.toInt()}');
  }

  void _showPlanDetailsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final ink = AppTheme.inkText(ctx);
        final sub = AppTheme.subText(ctx);
        final bottomSafe = MediaQuery.of(ctx).padding.bottom;
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(22, 14, 22, bottomSafe + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppTheme.hairline(ctx), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.success.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.verified_user_rounded, color: AppTheme.success, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Damage Liability Protection',
                        style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800, color: ink),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _planBullet(ctx, 'Covers accidental scratches or minor dents inside the bay up to ₹25,000.'),
                _planBullet(ctx, 'Backed by ParkSync timestamped entry/exit photo verification.'),
                _planBullet(ctx, 'Zero paperwork claim initiation directly from My Bookings.'),
                const SizedBox(height: 14),
                Text(
                  'Cost: ₹25.00 per booking (optional — toggle anytime before paying).',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: sub),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.yellow,
                      foregroundColor: AppTheme.ink,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    child: Text('Got it', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _planBullet(BuildContext ctx, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.check_circle_rounded, size: 17, color: AppTheme.success),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.plusJakartaSans(fontSize: 13.5, color: AppTheme.inkText(ctx), height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  void _showCouponSheet() {
    final codeCtrl = TextEditingController(text: _appliedCouponCode ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        final ink = AppTheme.inkText(ctx);
        final sub = AppTheme.subText(ctx);
        final bottomSafe = MediaQuery.of(ctx).padding.bottom;
        final kb = MediaQuery.of(ctx).viewInsets.bottom;

        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 12, 20, kb + bottomSafe + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppTheme.hairline(ctx), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Apply Coupon',
                  style: GoogleFonts.plusJakartaSans(fontSize: 19, fontWeight: FontWeight.w800, color: ink),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: TextField(
                          controller: codeCtrl,
                          textCapitalization: TextCapitalization.characters,
                          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: ink),
                          decoration: InputDecoration(
                            hintText: 'Enter coupon code',
                            hintStyle: GoogleFonts.plusJakartaSans(color: sub),
                            filled: true,
                            fillColor: AppTheme.mutedSurface(ctx),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: AppTheme.hairline(ctx)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: AppTheme.hairline(ctx)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: AppTheme.yellow, width: 1.6),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          final code = codeCtrl.text.trim();
                          if (code.isEmpty) return;
                          Navigator.pop(ctx);
                          _recalcCoupon(code);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.yellow,
                          foregroundColor: AppTheme.ink,
                          elevation: 0,
                          minimumSize: const Size(86, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text('Apply', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ..._availableCoupons.map((c) {
                  final code = c['code'] as String;
                  final applied = _appliedCouponCode == code;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: applied
                          ? AppTheme.yellow.withValues(alpha: 0.14)
                          : AppTheme.mutedSurface(ctx),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: applied ? AppTheme.yellow : AppTheme.hairline(ctx),
                        width: applied ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                code,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                c['title'] as String,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.success,
                                ),
                              ),
                              Text(
                                c['desc'] as String,
                                style: GoogleFonts.plusJakartaSans(fontSize: 11.5, color: sub),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            if (applied) {
                              setState(() {
                                _appliedCouponCode = null;
                                _couponDiscount = 0;
                              });
                            } else {
                              _recalcCoupon(code);
                            }
                          },
                          child: Text(
                            applied ? 'Remove' : 'Apply',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              color: applied ? AppTheme.error : AppTheme.yellow,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Opens the categorized Payment Options Sheet:
  /// Google Pay, PhonePe, BharatPe, super.money, Enter UPI ID (with Verify), Cards, Net Banking, Cash.
  void _showPaymentOptionsSheet() {
    final upiCtrl = TextEditingController(text: _upiId);
    String tempSelected = _selectedOptionId;
    String tempBank = _selectedBank;
    bool tempVerified = _upiVerified && _upiId.isNotEmpty;
    String tempVerifiedName = _upiVerifiedName;
    bool verifying = false;
    String? verifyError;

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
        final kb = MediaQuery.of(ctx).viewInsets.bottom;

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> verifyUpiId() async {
              final raw = upiCtrl.text.trim().toLowerCase();
              final match = RegExp(r'^([a-z0-9.\-_]{3,})@([a-z]{2,})$').firstMatch(raw);
              if (match == null) {
                setModalState(() {
                  tempVerified = false;
                  verifyError = 'Enter a valid UPI ID (e.g. parth@okicici or 98xxxx@ybl).';
                });
                return;
              }
              final localPart = match.group(1)!;
              final handle = match.group(2)!;
              setModalState(() {
                verifying = true;
                verifyError = null;
                tempVerified = false;
              });
              await Future.delayed(const Duration(milliseconds: 550));
              if (!ctx.mounted) return;
              if (!_knownPspHandles.contains(handle)) {
                setModalState(() {
                  verifying = false;
                  tempVerified = false;
                  verifyError = 'Unrecognized UPI handle "@$handle". Try @okaxis, @okicici, @ybl, @oksbi, @bharatpe.';
                });
                return;
              }
              final cleanHolder = localPart
                  .replaceAll(RegExp(r'[._\-0-9]+'), ' ')
                  .trim()
                  .split(' ')
                  .where((w) => w.isNotEmpty)
                  .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
                  .join(' ');
              setModalState(() {
                verifying = false;
                tempVerified = true;
                tempVerifiedName = cleanHolder.isNotEmpty ? cleanHolder : 'Verified UPI Account';
                verifyError = null;
              });
            }

            Widget buildSection(String heading, String category) {
              final items = _paymentOptions.where((o) => o.category == category).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                    child: Text(
                      heading,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: sub,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  ...items.map((opt) {
                    final active = tempSelected == opt.id;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: active
                            ? AppTheme.yellow.withValues(alpha: isDark ? 0.14 : 0.15)
                            : AppTheme.mutedSurface(ctx),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: active ? AppTheme.yellow : AppTheme.hairline(ctx),
                          width: active ? 1.6 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => setModalState(() => tempSelected = opt.id),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              child: Row(
                                children: [
                                  _PaymentBadge(option: opt, size: 40),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          opt.label,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: ink,
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          opt.subtitle,
                                          style: GoogleFonts.plusJakartaSans(fontSize: 11.8, color: sub),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    active ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                                    color: active ? AppTheme.yellow : sub.withValues(alpha: 0.55),
                                    size: 22,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Inline UPI ID input + Verify button
                          if (active && opt.id == 'UPI_ID')
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: upiCtrl,
                                          keyboardType: TextInputType.emailAddress,
                                          onChanged: (_) {
                                            if (tempVerified || verifyError != null) {
                                              setModalState(() {
                                                tempVerified = false;
                                                verifyError = null;
                                              });
                                            }
                                          },
                                          style: GoogleFonts.plusJakartaSans(fontSize: 13.5, color: ink),
                                          decoration: InputDecoration(
                                            hintText: 'e.g. name@okicici / @ybl',
                                            hintStyle: GoogleFonts.plusJakartaSans(fontSize: 12.8, color: sub),
                                            filled: true,
                                            fillColor: AppTheme.surface(ctx),
                                            isDense: true,
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide(color: AppTheme.hairline(ctx)),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: tempVerified ? AppTheme.success : AppTheme.hairline(ctx),
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: const BorderSide(color: AppTheme.yellow, width: 1.5),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        height: 42,
                                        child: ElevatedButton(
                                          onPressed: verifying ? null : verifyUpiId,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: tempVerified ? AppTheme.success : AppTheme.yellow,
                                            foregroundColor: tempVerified ? Colors.white : AppTheme.ink,
                                            elevation: 0,
                                            minimumSize: const Size(78, 42),
                                            padding: const EdgeInsets.symmetric(horizontal: 14),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          child: verifying
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.ink),
                                                )
                                              : Text(
                                                  tempVerified ? 'Verified' : 'Verify',
                                                  style: GoogleFonts.plusJakartaSans(
                                                    fontSize: 12.8,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (tempVerified) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Icon(Icons.verified_rounded, size: 15, color: AppTheme.success),
                                        const SizedBox(width: 5),
                                        Expanded(
                                          child: Text(
                                            'Verified UPI ID · $tempVerifiedName (mock check)',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11.8,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.success,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ] else if (verifyError != null) ...[
                                    const SizedBox(height: 7),
                                    Text(
                                      verifyError!,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.6,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.error,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          // Inline Bank Selector pills for Net Banking
                          if (active && opt.id == 'NETBANKING')
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _popularBanks.map((bank) {
                                  final selBank = tempBank == bank;
                                  return GestureDetector(
                                    onTap: () => setModalState(() => tempBank = bank),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: selBank ? AppTheme.yellow : AppTheme.surface(ctx),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: selBank ? AppTheme.yellow : AppTheme.hairline(ctx),
                                        ),
                                      ),
                                      child: Text(
                                        bank,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: selBank ? AppTheme.ink : ink,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              );
            }

            return SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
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
                                  'Choose Payment Option',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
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
                        padding: EdgeInsets.fromLTRB(20, 0, 20, kb + 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            buildSection('UPI APPS', 'UPI'),
                            buildSection('CARDS & NET BANKING', 'CARDS'),
                            buildSection('OTHER', 'OTHER'),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, 8, 20, bottomSafe + 14),
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () {
                            if (tempSelected == 'UPI_ID' && !tempVerified) {
                              setModalState(() {
                                verifyError = 'Please verify your UPI ID before continuing.';
                              });
                              return;
                            }
                            setState(() {
                              _selectedOptionId = tempSelected;
                              _upiId = upiCtrl.text.trim();
                              _upiVerified = tempVerified;
                              _upiVerifiedName = tempVerifiedName;
                              _selectedBank = tempBank;
                            });
                            Navigator.pop(ctx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.yellow,
                            foregroundColor: AppTheme.ink,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                          ),
                          child: Text(
                            'Use This Payment Method',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ink,
                            ),
                          ),
                        ),
                      ),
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

  Future<void> _confirmAndPay() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final opt = _selectedOption;
    final ref = 'PS-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final total = _grandTotal;
    final vehicleLabel = _vehiclePlate.isNotEmpty ? '$_vehicleName ($_vehiclePlate)' : _vehicleName;
    final displayMethod = _displayPaymentSubtitle;

    // 1. Always save locally for instant My Bookings → Active display
    await UserStateService.instance.addLocalBooking({
      'id': ref,
      'bookingReference': ref,
      'status': 'CONFIRMED',
      'totalAmount': total,
      'startTime': _startDateTime.toIso8601String(),
      'endTime': _endDateTime.toIso8601String(),
      'mode': _mode,
      'months': _months,
      'paymentMethod': displayMethod,
      'damageProtection': _protectionEnabled,
      'couponCode': _appliedCouponCode,
      'providerName': _providerName,
      'providerPhone': _providerPhone,
      'providerEmail': _providerEmail,
      'address': _address,
      'latitude': _latitude,
      'longitude': _longitude,
      'operatingHours': _operatingHours,
      'bayNumber': _bayNumber,
      'vehicleName': _vehicleName,
      'parkingSpace': {
        'id': _parkingId,
        'title': _parkingName,
        'area': _parkingArea,
        'city': _parkingCity,
        'address': _address,
        'providerName': _providerName,
      },
      'vehiclePlate': _vehiclePlate,
    });

    // 2. Sync to live Render backend when it's a real database lot
    if (!_parkingId.startsWith('demo_') && UserStateService.instance.isLoggedIn) {
      try {
        await ApiClient().dio.post('/bookings', data: {
          'parkingSpaceId': _parkingId,
          'startTime': _startDateTime.toIso8601String(),
          'endTime': _endDateTime.toIso8601String(),
          'vehiclePlate': _vehiclePlate,
          'vehicleModel': _vehicleName,
          'paymentMethod': opt.backendCode,
        });
      } catch (e) {
        debugPrint('[BookingCheckout] Backend booking sync fallback: $e');
      }
    }

    await UserStateService.instance.addNotification(
      'Booking Confirmed • $ref',
      '$_parkingName reserved ($_duration) for ₹${total.toInt()} via $displayMethod.',
    );

    if (!mounted) return;
    final formattedTotal = '₹${total.toStringAsFixed(total == total.roundToDouble() ? 0 : 2)}';

    // Show crisp Google Pay / Zomato-style green & white Booking Confirmation pop-up
    await StatusPopup.showPaymentSuccess(
      context,
      amount: formattedTotal,
      parkingName: _parkingName,
      paymentMethod: displayMethod,
      bookingRef: ref,
      bayNumber: _bayNumber,
      isCash: opt.id == 'CASH_ON_ARRIVAL',
    );

    if (!mounted) return;
    context.go('/booking-confirmation', extra: {
      'bookingRef': ref,
      'parkingName': _parkingName,
      'date': _mode == 'monthly'
          ? '${DateFormat('MMM d, yyyy').format(_startDateTime)} → ${DateFormat('MMM d, yyyy').format(_endDateTime)}'
          : DateFormat('MMM d, yyyy').format(_startDateTime),
      'slot': _mode == 'monthly'
          ? '24/7 Monthly Pass'
          : '${DateFormat('h:mm a').format(_startDateTime)} to ${DateFormat('h:mm a').format(_endDateTime)}',
      'duration': _duration,
      'amount': formattedTotal,
      'vehicle': vehicleLabel,
      'paymentMethod': displayMethod,
      'providerName': _providerName,
      'bayNumber': _bayNumber,
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final scaffold = AppTheme.scaffold(context);
    final surface = AppTheme.surface(context);
    final ink = AppTheme.inkText(context);
    final sub = AppTheme.subText(context);
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final opt = _selectedOption;
    final arrivalLabel =
        '${DateFormat('MMM d, yyyy').format(_startDateTime)} | ${DateFormat('hh:mm a').format(_startDateTime)}';

    return Scaffold(
      backgroundColor: scaffold,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: ink),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        title: Text(
          'Payment Summary',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Booking Details Block (exact clean white/dark surface) ──
                  Container(
                    width: double.infinity,
                    color: surface,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Booking Details',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _detailItem(
                          context,
                          icon: Icons.location_on_rounded,
                          label: 'Parking Location',
                          value: _parkingName,
                        ),
                        _dashedDivider(context),
                        _detailItem(
                          context,
                          icon: Icons.calendar_today_rounded,
                          label: _mode == 'monthly' ? 'Pass Start & Duration' : 'Arrival Date & Time',
                          value: _mode == 'monthly'
                              ? '${DateFormat('MMM d, yyyy').format(_startDateTime)} | $_duration'
                              : arrivalLabel,
                        ),
                        _dashedDivider(context),
                        _detailItem(
                          context,
                          icon: Icons.directions_car_filled_rounded,
                          label: _vehicleName,
                          value: _vehiclePlate.isNotEmpty ? _vehiclePlate : 'Plate not set',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Damage Liability Protection Card ───────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 16, 14, 14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF15261D) : const Color(0xFFE6F6EA),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark
                              ? AppTheme.success.withValues(alpha: 0.35)
                              : AppTheme.success.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: surface,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.health_and_safety_rounded,
                                  color: AppTheme.success,
                                  size: 27,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Damage liability protection',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '₹25.00 • Cover up to ₹25,000',
                                      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: sub),
                                    ),
                                  ],
                                ),
                              ),
                              Transform.scale(
                                scale: 1.15,
                                child: Checkbox(
                                  value: _protectionEnabled,
                                  onChanged: (v) => setState(() => _protectionEnabled = v ?? false),
                                  activeColor: AppTheme.yellow,
                                  checkColor: AppTheme.ink,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: _showPlanDetailsSheet,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'View Plan Details',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? AppTheme.yellow : AppTheme.ink,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: isDark ? AppTheme.yellow : AppTheme.ink,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Apply Coupon Row ───────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Material(
                      color: surface,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _showCouponSheet,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: isDark ? Border.all(color: AppTheme.hairline(context)) : null,
                            boxShadow: isDark ? null : AppTheme.cardShadow,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: AppTheme.success.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.percent_rounded, size: 16, color: AppTheme.success),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _appliedCouponCode != null
                                      ? '$_appliedCouponCode applied (-₹${_couponDiscount.toInt()})'
                                      : 'Apply Coupon',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: _appliedCouponCode != null ? AppTheme.success : ink,
                                  ),
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: sub, size: 22),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Expandable Payment Summary Card ────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(18),
                        border: isDark ? Border.all(color: AppTheme.hairline(context)) : null,
                        boxShadow: isDark ? null : AppTheme.cardShadow,
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () => setState(() => _summaryExpanded = !_summaryExpanded),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Payment summary',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                  ),
                                ),
                                Icon(
                                  _summaryExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                  color: ink,
                                ),
                              ],
                            ),
                          ),
                          if (_summaryExpanded) ...[
                            const SizedBox(height: 12),
                            _summaryRow(
                              context,
                              _mode == 'monthly' ? 'Monthly Pass Fee' : 'Parking Fee',
                              '₹${_baseFee.toStringAsFixed(2)}',
                            ),
                            if (_protectionEnabled) ...[
                              const SizedBox(height: 8),
                              _summaryRow(
                                context,
                                'Damage Liability Protection',
                                '₹${_protectionFee.toStringAsFixed(2)}',
                              ),
                            ],
                            if (_couponDiscount > 0) ...[
                              const SizedBox(height: 8),
                              _summaryRow(
                                context,
                                'Coupon Discount ($_appliedCouponCode)',
                                '-₹${_couponDiscount.toStringAsFixed(2)}',
                                valueColor: AppTheme.success,
                              ),
                            ],
                            const SizedBox(height: 10),
                            Divider(height: 1, color: AppTheme.hairline(context)),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Grand Total',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                  ),
                                ),
                                Text(
                                  '₹${_grandTotal.toStringAsFixed(2)}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Disclaimer & Terms Link ────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GestureDetector(
                      onTap: () => context.push('/privacy-policy'),
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.plusJakartaSans(fontSize: 12.8, color: sub),
                          children: [
                            const TextSpan(text: 'Read our '),
                            TextSpan(
                              text: 'Disclaimer',
                              style: TextStyle(
                                color: isDark ? AppTheme.yellow : const Color(0xFFB45309),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const TextSpan(text: ' and '),
                            TextSpan(
                              text: 'Terms & Conditions',
                              style: TextStyle(
                                color: isDark ? AppTheme.yellow : const Color(0xFFB45309),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const TextSpan(text: ' here'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom Pinned Payment Selector + "Pay now >" Bar ───────────────
          Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, bottomSafe + 12),
            decoration: BoxDecoration(
              color: surface,
              border: Border(top: BorderSide(color: AppTheme.hairline(context))),
            ),
            child: Row(
              children: [
                // Left: Selected Payment App dropdown trigger
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _showPaymentOptionsSheet,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          _PaymentBadge(option: opt, size: 36),
                          const SizedBox(width: 4),
                          Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: sub),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '₹${_grandTotal.toInt()}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                    height: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  _displayPaymentSubtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: sub,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Right: Primary "Pay now >" Button
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _confirmAndPay,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.yellow,
                      foregroundColor: AppTheme.ink,
                      elevation: 0,
                      minimumSize: const Size(132, 50),
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.2, color: AppTheme.ink),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                opt.id == 'CASH_ON_ARRIVAL' ? 'Confirm' : 'Pay now',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.ink,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right_rounded, size: 22, color: AppTheme.ink),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final isDark = AppTheme.isDark(context);
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.mutedSurface(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? const Color(0xFF2D3340) : const Color(0xFFE5E7EB),
            ),
          ),
          child: Icon(icon, size: 21, color: AppTheme.inkText(context)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.2,
                  color: AppTheme.subText(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.inkText(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dashedDivider(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: LayoutBuilder(
        builder: (ctx, c) {
          final dashCount = (c.maxWidth / 8).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              dashCount,
              (_) => Container(
                width: 4,
                height: 1,
                color: AppTheme.hairline(context),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _summaryRow(
    BuildContext context,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              color: AppTheme.subText(context),
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppTheme.inkText(context),
          ),
        ),
      ],
    );
  }
}

class _PaymentBadge extends StatelessWidget {
  final _PaymentOption option;
  final double size;

  const _PaymentBadge({required this.option, required this.size});

  @override
  Widget build(BuildContext context) {
    switch (option.id) {
      case 'GPAY':
        return GPayLogo(size: size);
      case 'PHONEPE':
        return PhonePeLogo(size: size);
      case 'BHARATPE':
        return BharatPeLogo(size: size);
      case 'SUPERMONEY':
        return SuperMoneyLogo(size: size);
      default:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: option.badgeBg,
            borderRadius: BorderRadius.circular(size * 0.26),
          ),
          alignment: Alignment.center,
          child: option.icon != null
              ? Icon(option.icon, size: size * 0.54, color: option.badgeFg)
              : Text(
                  option.badgeText,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: option.badgeText.length > 2 ? size * 0.28 : size * 0.42,
                    fontWeight: FontWeight.w900,
                    color: option.badgeFg,
                  ),
                ),
        );
    }
  }
}
