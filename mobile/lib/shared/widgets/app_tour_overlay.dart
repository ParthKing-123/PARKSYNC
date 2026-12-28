import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class TourStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final int requiredTab; // 0=Home, 1=Map, 2=Bookings, 3=Vehicles, 4=Profile

  const TourStep({
    required this.targetKey,
    required this.title,
    required this.description,
    this.requiredTab = 0,
  });
}

/// Exact Interactive Spotlight App Tour Overlay matching attached screenshot:
/// - Full-screen dimmed backdrop with a clear cutout over the target widget
/// - Dashed ParkSync Yellow rounded border around the active feature
/// - Crisp white tooltip card with title, "×" close, description, "Skip Tour",
///   and yellow "Next Step →" button (or "Finish ✓" on last step)
class AppTourOverlay extends StatefulWidget {
  final List<TourStep> steps;
  final VoidCallback onComplete;
  final VoidCallback onSkip;
  final ValueChanged<int> onEnsureTab;

  const AppTourOverlay({
    super.key,
    required this.steps,
    required this.onComplete,
    required this.onSkip,
    required this.onEnsureTab,
  });

  @override
  State<AppTourOverlay> createState() => _AppTourOverlayState();
}

class _AppTourOverlayState extends State<AppTourOverlay> {
  int _index = 0;
  Rect? _targetRect;

  @override
  void initState() {
    super.initState();
    _prepareStep();
  }

  void _prepareStep() {
    final step = widget.steps[_index];
    widget.onEnsureTab(step.requiredTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 60), _measureTarget);
    });
  }

  void _measureTarget() {
    if (!mounted) return;
    final key = widget.steps[_index].targetKey;
    final ctx = key.currentContext;
    if (ctx == null) {
      setState(() => _targetRect = null);
      return;
    }
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      setState(() => _targetRect = null);
      return;
    }
    final overlayBox = context.findRenderObject() as RenderBox?;
    final origin = overlayBox != null
        ? box.localToGlobal(Offset.zero, ancestor: overlayBox)
        : box.localToGlobal(Offset.zero);
    setState(() {
      _targetRect = (origin & box.size).inflate(6);
    });
  }

  void _next() {
    if (_index >= widget.steps.length - 1) {
      widget.onComplete();
    } else {
      setState(() => _index++);
      _prepareStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_index];
    final size = MediaQuery.of(context).size;
    final isLast = _index == widget.steps.length - 1;

    final rect = _targetRect;
    final bool showCardBelow = rect == null || rect.center.dy < size.height * 0.56;
    double cardTop;
    if (rect == null) {
      cardTop = size.height * 0.34;
    } else if (showCardBelow) {
      cardTop = (rect.bottom + 14).clamp(16.0, size.height - 230.0);
    } else {
      cardTop = (rect.top - 206).clamp(16.0, size.height - 230.0);
    }

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Dimmed overlay with spotlight hole + dashed yellow border
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _next,
              child: CustomPaint(
                size: Size.infinite,
                painter: _SpotlightPainter(targetRect: rect),
              ),
            ),

            // Tooltip Card
            Positioned(
              left: 18,
              right: 18,
              top: cardTop,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 18),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            step.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ink,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_index + 1}/${widget.steps.length}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: widget.onSkip,
                          borderRadius: BorderRadius.circular(16),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.close_rounded, size: 19, color: AppTheme.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        step.description,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: widget.onSkip,
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.textSecondary,
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          ),
                          child: Text(
                            'Skip Tour',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _next,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.yellow,
                            foregroundColor: AppTheme.ink,
                            elevation: 0,
                            minimumSize: const Size(0, 42),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isLast ? 'Got It' : 'Next Step',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.ink,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                isLast ? Icons.check_rounded : Icons.arrow_forward_rounded,
                                size: 17,
                                color: AppTheme.ink,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Rect? targetRect;
  const _SpotlightPainter({this.targetRect});

  @override
  void paint(Canvas canvas, Size size) {
    final overlayPath = Path()..addRect(Offset.zero & size);
    RRect? holeRRect;

    if (targetRect != null) {
      final r = mathMin(16.0, targetRect!.shortestSide / 2);
      holeRRect = RRect.fromRectAndRadius(targetRect!, Radius.circular(r));
      overlayPath.addRRect(holeRRect);
      overlayPath.fillType = PathFillType.evenOdd;
    }

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.62),
    );

    // Draw crisp dashed ParkSync Yellow border around spotlight hole
    if (holeRRect != null) {
      final borderPath = Path()..addRRect(holeRRect);
      final dashPaint = Paint()
        ..color = AppTheme.yellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;

      const dashLen = 8.0;
      const gapLen = 6.0;
      for (final metric in borderPath.computeMetrics()) {
        double dist = 0.0;
        while (dist < metric.length) {
          final end = (dist + dashLen).clamp(0.0, metric.length);
          canvas.drawPath(metric.extractPath(dist, end), dashPaint);
          dist += dashLen + gapLen;
        }
      }
    }
  }

  double mathMin(double a, double b) => a < b ? a : b;

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.targetRect != targetRect;
}
