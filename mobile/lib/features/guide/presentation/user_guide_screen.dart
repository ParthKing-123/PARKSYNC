import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../shared/theme/app_theme.dart';

/// Exact "FAQs" screen matching attached screenshot:
/// - Light off-white background
/// - Top bar: back arrow "←" + bold "FAQs"
/// - Heading: "Customer FAQs" + description
/// - Clean white rounded expandable accordion cards branded ParkSync
class UserGuideScreen extends StatefulWidget {
  final int initialTab;
  const UserGuideScreen({super.key, this.initialTab = 0});

  @override
  State<UserGuideScreen> createState() => _UserGuideScreenState();
}

class _UserGuideScreenState extends State<UserGuideScreen> {
  final Set<int> _expandedIndices = {};

  static const List<Map<String, String>> _faqs = [
    {
      'q': 'What is ParkSync?',
      'a': 'ParkSync is India’s smart parking marketplace that connects drivers with verified, compatible parking spaces in real time. Find, reserve, and navigate to guaranteed spots without circling.',
    },
    {
      'q': 'How do I register?',
      'a': 'Tap Create Account or Log In, enter your 10-digit mobile number, verify with the 4-digit OTP, and complete your personal details in under a minute.',
    },
    {
      'q': 'Can I register multiple vehicles?',
      'a': 'Yes! Open the Vehicles tab, tap the + button, and add as many cars or two-wheelers as you need. You can set a default vehicle for faster bookings.',
    },
    {
      'q': 'Is my parking space guaranteed after booking?',
      'a': 'Yes. Once your booking is confirmed, your bay is held exclusively for your selected time window so you can arrive stress-free.',
    },
    {
      'q': 'How do I enter and exit the parking location?',
      'a': 'Navigate to the facility from your booking card and present your booking reference or QR pass to the host or gate attendant upon arrival and exit.',
    },
    {
      'q': 'Can I book parking in advance?',
      'a': 'Yes, you can choose your preferred date, start slot, and duration ahead of time from the parking lot detail screen.',
    },
    {
      'q': 'Can I extend or cancel my booking?',
      'a': 'You can cancel pending bookings from My Bookings. Extensions are supported whenever the bay has no overlapping upcoming reservation.',
    },
    {
      'q': 'What happens if I stay beyond my booked duration?',
      'a': 'Additional time beyond your reserved slot is billed transparently at the facility’s standard hourly rate directly on your final summary.',
    },
    {
      'q': 'What payment methods are supported?',
      'a': 'ParkSync supports UPI, cards, and Pay/Cash on Arrival options depending on the selected parking host.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final bg = AppTheme.scaffold(context);
    final surface = AppTheme.surface(context);
    final ink = AppTheme.inkText(context);
    final sub = AppTheme.subText(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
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
        titleSpacing: 0,
        title: Text(
          'FAQs',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: ink,
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          Text(
            'Customer FAQs',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: ink,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Answers to common questions about registering, booking, payments, entry/exit, and support.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              color: sub,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 22),

          ...List.generate(_faqs.length, (i) {
            final item = _faqs[i];
            final expanded = _expandedIndices.contains(i);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: surface,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    setState(() {
                      if (expanded) {
                        _expandedIndices.remove(i);
                      } else {
                        _expandedIndices.add(i);
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item['q']!,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            AnimatedRotation(
                              duration: const Duration(milliseconds: 180),
                              turns: expanded ? 0.5 : 0.0,
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: sub,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                        if (expanded) ...[
                          const SizedBox(height: 10),
                          Text(
                            item['a']!,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              color: sub,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
