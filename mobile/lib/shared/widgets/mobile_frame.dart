import 'package:flutter/material.dart';

/// Constrains the application to a clean mobile-fit viewport on wide screens
/// (desktop/tablet web browsers), while remaining edge-to-edge on phones.
class MobileFrame extends StatelessWidget {
  final Widget child;
  const MobileFrame({super.key, required this.child});

  static const double maxMobileWidth = 430.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= maxMobileWidth + 40) {
          return child;
        }
        return ColoredBox(
          color: const Color(0xFFECEEF2),
          child: Center(
            child: Container(
              width: maxMobileWidth,
              height: constraints.maxHeight,
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 40,
                    spreadRadius: 2,
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  size: Size(maxMobileWidth, constraints.maxHeight),
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
