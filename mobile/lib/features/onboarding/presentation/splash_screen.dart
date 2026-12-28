import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/user_state_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/parksync_logo.dart';

/// Exact Splash Screen matching attached screenshot:
/// Pure white background, centered black rounded-square ParkSync logo mark,
/// bold "ParkSync" wordmark (black + yellow), and "Find • Reserve • Park" tagline.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();

    Future.delayed(const Duration(milliseconds: 1900), () {
      if (!mounted) return;
      if (UserStateService.instance.isLoggedIn) {
        context.go('/home');
      } else {
        context.go('/login');
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffold(context),
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(_scale),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ParkSyncLogoMark(size: 168),
                const SizedBox(height: 28),
                const ParkSyncWordmark(fontSize: 40),
                const SizedBox(height: 14),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    _TaglineWord('Find'),
                    _TaglineDot(),
                    _TaglineWord('Reserve'),
                    _TaglineDot(),
                    _TaglineWord('Park'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TaglineWord extends StatelessWidget {
  final String text;
  const _TaglineWord(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppTheme.inkText(context),
        letterSpacing: 1.4,
      ),
    );
  }
}

class _TaglineDot extends StatelessWidget {
  const _TaglineDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      width: 5,
      height: 5,
      decoration: const BoxDecoration(
        color: AppTheme.yellow,
        shape: BoxShape.circle,
      ),
    );
  }
}
