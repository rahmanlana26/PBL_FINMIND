import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';

/// Shared anchors keep the spotlight attached to the actual controls.
class TutorialTargets extends InheritedWidget {
  const TutorialTargets({
    super.key,
    required this.addTransaction,
    required this.profile,
    required this.notifications,
    required super.child,
  });

  final GlobalKey addTransaction;
  final GlobalKey profile;
  final GlobalKey notifications;

  static TutorialTargets? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TutorialTargets>();

  @override
  bool updateShouldNotify(TutorialTargets oldWidget) => false;
}

class TutorialStep {
  const TutorialStep(
    this.title,
    this.description,
    this.hint,
    this.icon, {
    this.tab = 0,
    this.target,
  });

  final String title;
  final String description;
  final String hint;
  final IconData icon;
  final int tab;
  final GlobalKey? target;
}

class FeatureTutorial extends StatefulWidget {
  const FeatureTutorial({
    super.key,
    required this.step,
    required this.index,
    required this.count,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
  });

  final TutorialStep step;
  final int index;
  final int count;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  @override
  State<FeatureTutorial> createState() => _FeatureTutorialState();
}

class _FeatureTutorialState extends State<FeatureTutorial> {
  Rect? _target;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  @override
  void didUpdateWidget(FeatureTutorial oldWidget) {
    super.didUpdateWidget(oldWidget);
    _measure();
  }

  void _measure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final anchor = widget.step.target?.currentContext?.findRenderObject();
      final overlay = context.findRenderObject();
      Rect? rect;
      if (anchor is RenderBox && anchor.hasSize && overlay is RenderBox) {
        rect =
            (overlay.globalToLocal(anchor.localToGlobal(Offset.zero)) &
                    anchor.size)
                .inflate(6);
      }
      if (_target != rect) setState(() => _target = rect);
    });
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final last = widget.index == widget.count - 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        _measure();
        final targetAtTop =
            _target != null && _target!.center.dy < constraints.maxHeight / 2;
        final safe = MediaQuery.paddingOf(context);
        final top = targetAtTop
            ? math.max(safe.top + 16, _target!.bottom + 24)
            : safe.top + 24;
        final bottom = !targetAtTop && _target != null
            ? math.max(
                safe.bottom + 16,
                constraints.maxHeight - _target!.top + 24,
              )
            : safe.bottom + 24;
        return Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _SpotlightPainter(_target)),
              ),
              // Consume all taps so the tour cannot submit or navigate by accident.
              const Positioned.fill(
                child: ModalBarrier(color: Colors.transparent),
              ),
              Positioned(
                top: top,
                bottom: bottom,
                left: 20,
                right: 20,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Semantics(
                      explicitChildNodes: true,
                      scopesRoute: true,
                      namesRoute: true,
                      label: 'Panduan FinMind',
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: AppColors.blueBorder),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 32,
                              offset: Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Flexible(
                              child: SingleChildScrollView(
                                key: ValueKey(widget.index),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: AppColors.primarySoft,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          child: Icon(
                                            step.icon,
                                            color: AppColors.primary,
                                            size: 28,
                                          ),
                                        ),
                                        const Spacer(),
                                        TextButton(
                                          onPressed: widget.onSkip,
                                          child: const Text('Lewati'),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    Text(
                                      'PANDUAN • ${widget.index + 1} DARI ${widget.count}',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Semantics(
                                      liveRegion: true,
                                      header: true,
                                      child: Text(
                                        step.title,
                                        style: const TextStyle(
                                          color: AppColors.primaryDark,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                          height: 1.2,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      step.description,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 14,
                                        height: 1.6,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: AppColors.lightBlueBackground,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Icon(
                                            Icons.lightbulb_outline_rounded,
                                            size: 20,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              step.hint,
                                              style: const TextStyle(
                                                color: AppColors.primaryDark,
                                                fontSize: 12,
                                                height: 1.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: (widget.index + 1) / widget.count,
                                minHeight: 5,
                                color: AppColors.primary,
                                backgroundColor: AppColors.primarySoft,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                if (widget.index > 0)
                                  TextButton(
                                    onPressed: widget.onBack,
                                    child: const Text('Kembali'),
                                  ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: widget.onNext,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      minimumSize: const Size(0, 50),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 14,
                                      ),
                                    ),
                                    icon: Icon(
                                      last
                                          ? Icons.check_rounded
                                          : Icons.arrow_forward_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      last ? 'Mulai catat keuangan' : 'Lanjut',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter(this.target);
  final Rect? target;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (target != null) {
      path.addRRect(
        RRect.fromRectAndRadius(target!, const Radius.circular(18)),
      );
    }
    canvas.drawPath(path, Paint()..color = const Color(0xC71D3557));
    if (target != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(target!, const Radius.circular(18)),
        Paint()
          ..color = AppColors.blueBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_SpotlightPainter oldDelegate) =>
      target != oldDelegate.target;
}
