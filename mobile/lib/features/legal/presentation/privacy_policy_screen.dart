import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../shared/theme/app_theme.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  final int initialTab;
  const PrivacyPolicyScreen({super.key, this.initialTab = 0});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  late int _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final surface = AppTheme.surface(context);
    final ink = AppTheme.inkText(context);

    return Scaffold(
      backgroundColor: AppTheme.scaffold(context),
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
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
          _activeTab == 0 ? 'Privacy Policy' : 'Terms & Conditions',
          style: GoogleFonts.plusJakartaSans(fontSize: 18.5, fontWeight: FontWeight.w800, color: ink),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Segmented Tab Switcher (ParkSync Yellow theme)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
              child: Container(
                height: 46,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.mutedSurface(context),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    _tabPill('Privacy Policy', 0),
                    _tabPill('Terms & Conditions', 1),
                  ],
                ),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                child: _activeTab == 0 ? _buildPrivacyContent(isDark) : _buildTermsContent(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabPill(String label, int index) {
    final active = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppTheme.yellow : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: active ? AppTheme.ink : AppTheme.subText(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrivacyContent(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _badge('Effective: December 2026 • DPDP Act 2023 Compliant (India)'),
        const SizedBox(height: 12),
        _intro(
          'ParkSync ("we", "our", "us") operates a smart parking discovery, reservation, and space-sharing platform across India. This Privacy Policy explains precisely what personal information we collect, why we collect it, how we protect it, and the rights you hold as a Driver (Seeker) or Parking Host (Provider).',
        ),
        _section(
          icon: Icons.person_outline_rounded,
          title: '1. Categories of Data We Collect',
          points: const [
            'Account & Identity Data: Full name, verified mobile number, optional email address, and optional profile photograph used to create and authenticate your ParkSync account.',
            'Vehicle & RC Metadata: Vehicle make, model, variant, year, registration plate number, fuel/body type, and optional 17-character chassis/VIN number used for vehicle verification and Smart Dimension compatibility checks.',
            'Booking & Transaction Records: Parking lot ID, date/time window, monthly pass duration, assigned bay number, payment method metadata (e.g. GPay / PhonePe / BharatPe / super.money / Card / Cash), optional coupon code, and damage liability protection elections.',
            'Emergency Nominee & Sharing Details: Optional emergency contact name and mobile number saved solely to enable masked emergency alerts/calls when you tap "Call Nominee", plus family/driver delegation records for Vehicle Sharing.',
            'Device & Diagnostic Information: App version, language preference (English, Hindi, Marathi), theme preference, and anonymized crash logs to maintain service reliability.',
          ],
        ),
        _section(
          icon: Icons.location_on_outlined,
          title: '2. Location & GPS Usage',
          points: const [
            'Foreground Location Only: We request precise or approximate location solely while you actively use ParkSync to show nearby parking bays, compute distances, and center the map on your current position.',
            'No Continuous Background Tracking: We do not track or sell your continuous movement history when the app is closed.',
            'Open-Source Geocoding: Address lookups use keyless OpenStreetMap Nominatim and ESRI basemap tiles; your identity is never attached to map tile requests.',
            'External Navigation: When you tap "Show Me" or "Google Maps", only the destination coordinates of the parking lot are passed to your chosen navigation app.',
          ],
        ),
        _section(
          icon: Icons.straighten_rounded,
          title: '3. RC Verification & Smart Dimension Check',
          points: const [
            'When verifying a vehicle chassis/VIN number, ParkSync may query public format validators and the NHTSA vPIC decoder solely to confirm manufacturing details (make, model, year).',
            'Your registration plate is checked against Indian RTO prefix formats. Full government VAHAN owner records are not stored without your explicit consent.',
            'Smart Dimension comparisons (length, width, height) are calculated locally on your device or server from standard manufacturer specifications.',
          ],
        ),
        _section(
          icon: Icons.call_outlined,
          title: '4. Masked Calling & Emergency Nominee Privacy',
          points: const [
            'The "Contact Vehicle Owner" feature is designed to keep both the caller’s and recipient’s phone numbers private during parking obstruction notices.',
            'Your saved Emergency Nominee phone number is stored securely and is never shared with advertisers, other users, or parking hosts.',
          ],
        ),
        _section(
          icon: Icons.payments_outlined,
          title: '5. Payments & Financial Data',
          points: const [
            'ParkSync never stores raw debit/credit card numbers, CVV codes, UPI PINs, or net banking passwords.',
            'In live production deployments, payments are processed exclusively through RBI-authorized Payment Aggregators / UPI PSPs (Google Pay, PhonePe, BharatPe, super.money, Card/Net Banking networks).',
            'During demo/test builds, simulated payment confirmations store only the chosen method label and booking total for receipt display inside My Bookings.',
          ],
        ),
        _section(
          icon: Icons.lock_outline_rounded,
          title: '6. Data Sharing, Storage & Security',
          points: const [
            'With Parking Hosts: Only booking essentials (assigned bay, time window, vehicle plate/type, reference ID) are visible to the service provider to honor your entry QR pass.',
            'No Sale of Personal Data: We never sell, rent, or trade your mobile number, email, or parking history to data brokers or third-party marketers.',
            'Infrastructure Security: Data transmitted between the ParkSync app and our cloud backend uses HTTPS/TLS encryption, hashed passwords, signed JWT sessions, and access-controlled PostgreSQL storage.',
            'Retention: Active account and transaction records are retained as required for service operation, dispute resolution, and Indian tax/accounting compliance.',
          ],
        ),
        _section(
          icon: Icons.verified_user_outlined,
          title: '7. Your Rights (DPDP Act 2023)',
          points: const [
            'Right to Access & Correction: You may view and update your name, email, nominee contact, and vehicles in real time via Profile → Edit Profile and My Vehicles.',
            'Right to Withdraw Consent: You may revoke GPS permissions from your phone settings at any time or disable notifications.',
            'Right to Erasure: You may request permanent deletion of your account and personal records by emailing support@parksync.in with your registered mobile number.',
          ],
        ),
        _section(
          icon: Icons.support_agent_rounded,
          title: '8. Grievance Officer & Contact',
          points: const [
            'For privacy concerns, data access requests, or complaints under India’s Information Technology Rules and DPDP Act 2023:',
            'Email: support@parksync.in',
            'Helpline: +91 98765 43210 (Mon–Sun, 9:00 AM – 9:00 PM IST)',
            'Office: ParkSync Operations, Kolhapur, Maharashtra, India',
          ],
        ),
      ],
    );
  }

  Widget _buildTermsContent(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _badge('ParkSync Terms & Conditions • Last Updated: December 2026'),
        const SizedBox(height: 12),
        _intro(
          'Welcome to ParkSync. By installing, registering for, or using the ParkSync mobile application, booking a parking bay, or listing a parking space, you agree to be legally bound by these Terms & Conditions. Please read them carefully before confirming any booking.',
        ),
        _section(
          icon: Icons.fact_check_outlined,
          title: '1. Acceptance & Account Eligibility',
          points: const [
            'You must be at least 18 years old and hold a valid driving license (for vehicle operation) to create a ParkSync account and make bookings.',
            'You agree to provide accurate mobile numbers, vehicle plate details, and emergency nominee information, and to keep your login credentials confidential.',
            'One-time OTP verification is required during sign-up; you remain responsible for all activity occurring under your account or delegated Vehicle Sharing profiles.',
          ],
        ),
        _section(
          icon: Icons.directions_car_outlined,
          title: '2. Driver (Seeker) Obligations & Overstay',
          points: const [
            'Accurate Vehicle Selection: You must select the correct vehicle entering the bay so Smart Dimension checks and host security gates match your reservation.',
            'Entry QR Pass: Present the booking QR code from My Bookings at the facility entry barrier. Sharing or duplicating QR codes for unauthorized vehicles is strictly prohibited.',
            'Overstay Policy: Exiting later than your booked end time may attract additional hourly pro-rata charges or host late fees payable before exit.',
            'Lawful Conduct: Vehicles must carry valid RC, insurance, and PUC certificates and must not contain hazardous, flammable, or illegal items.',
          ],
        ),
        _section(
          icon: Icons.storefront_outlined,
          title: '3. Service Provider (Host) Obligations',
          points: const [
            'Authority to List: Hosts represent that they own or hold valid legal rights to offer listed parking spaces for short-term hourly or monthly passes.',
            'Bay Accuracy: Listed dimensions, covered/open status, height clearance, operating hours, CCTV/EV amenities, and pricing must truthfully reflect on-site conditions.',
            'Guaranteed Access: Once a booking is confirmed, the host must keep the assigned bay clear, unobstructed, and accessible throughout the reserved window.',
          ],
        ),
        _section(
          icon: Icons.event_available_outlined,
          title: '4. Bookings, Monthly Passes & Cancellations',
          points: const [
            'Hourly Bookings: Charged based on the selected start/end date and time at the listed hourly rate, displayed transparently before confirmation.',
            'Monthly Passes (1 to 6 Months): Valid for 30 consecutive days per month from the selected start date, with tiered bundle discounts shown at checkout. Maximum duration per pass is 6 months.',
            'Free Cancellation: Hourly bookings cancelled at least 30 minutes prior to the scheduled arrival time are eligible for a 100% refund of the parking fee.',
            'Late Cancellation / No-Show: Cancellations made within 30 minutes of start time or unused bookings may incur up to 1 hour’s base fee.',
          ],
        ),
        _section(
          icon: Icons.health_and_safety_outlined,
          title: '5. Damage Liability Protection Plan',
          points: const [
            'When opted in at Payment Summary (₹25.00 per booking), the optional Damage Liability Protection provides conditional assistance for documented minor exterior scratches or dents occurring inside the reserved bay up to ₹25,000.',
            'To remain eligible, Drivers must capture clear timestamped entry and exit photos via the Capture Photo feature and report incidents within 2 hours of checkout.',
            'Pre-existing damage, mechanical failure, theft of loose personal valuables left inside cabins, natural calamities, or driving outside marked bays are excluded.',
          ],
        ),
        _section(
          icon: Icons.credit_card_outlined,
          title: '6. Payments, Coupons & Demo Notice',
          points: const [
            'Supported checkout options include UPI apps (Google Pay, PhonePe, BharatPe, super.money, or verified UPI ID), Credit/Debit Cards, Net Banking, and Pay on Arrival (Cash).',
            'Promotional coupons (e.g., PARKSYNC20, FIRST50, SAVE10) are subject to minimum booking value, maximum discount caps, and single-use eligibility.',
            'Prototype / Demo Builds: Certain sample Kolhapur listings and mock payment confirmations are provided for evaluation purposes only and do not process real-money bank debits.',
          ],
        ),
        _section(
          icon: Icons.straighten_rounded,
          title: '7. Smart Dimension Compatibility Disclaimer',
          points: const [
            'Smart Dimension Check estimates vehicle length, width, and height from standard Indian model specifications and compares them to listed bay dimensions.',
            'Aftermarket roof racks, bull bars, oversized tyres, or mirrors may increase actual vehicle dimensions. Drivers remain responsible for verifying physical clearance before entering low-ceiling garages.',
          ],
        ),
        _section(
          icon: Icons.gpp_bad_outlined,
          title: '8. Prohibited Activities & Termination',
          points: const [
            'Users must not forge RC/plate numbers, bypass barrier access, harass hosts/security personnel, list fraudulent bays, reverse-engineer the app, or spam the emergency owner-call feature.',
            'ParkSync may suspend or permanently terminate accounts that violate these terms, pose safety risks, or engage in payment abuse.',
          ],
        ),
        _section(
          icon: Icons.gavel_rounded,
          title: '9. Limitation of Liability & Governing Law',
          points: const [
            'ParkSync acts as a technology marketplace connecting Drivers and independent Service Providers. To the fullest extent permitted by Indian law, ParkSync’s total liability for any claim arising out of a booking is limited to the fees paid for that booking (excluding separately accepted Protection Plan limits).',
            'These Terms & Conditions are governed by the laws of India. Any unresolved disputes shall be subject to the exclusive jurisdiction of the competent courts in Kolhapur, Maharashtra, India.',
          ],
        ),
      ],
    );
  }

  Widget _badge(String text) {
    final isDark = AppTheme.isDark(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.yellow.withValues(alpha: isDark ? 0.16 : 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.yellow.withValues(alpha: 0.45)),
      ),
      child: Text(
        text,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: isDark ? AppTheme.yellow : AppTheme.ink,
        ),
      ),
    );
  }

  Widget _intro(String text) {
    return Text(
      text,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 13.5,
        height: 1.55,
        color: AppTheme.subText(context),
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required List<String> points,
  }) {
    final isDark = AppTheme.isDark(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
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
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.yellow.withValues(alpha: isDark ? 0.16 : 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: isDark ? AppTheme.yellow : AppTheme.ink),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.inkText(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...points.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 8),
                    child: Container(
                      width: 4.5,
                      height: 4.5,
                      decoration: const BoxDecoration(
                        color: AppTheme.yellow,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      p,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.8,
                        height: 1.48,
                        color: AppTheme.subText(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
