import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/utills/app_fonts.dart';

/// Shows a "Ride Confirmed" popup when driver accepts the ride
class RideConfirmationPopup {
  static void show(BuildContext context, {VoidCallback? onDismiss}) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'RideConfirmed',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 350),
      transitionBuilder: (context, anim1, anim2, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: anim1, child: child),
        );
      },
      pageBuilder: (context, _, __) {
        return _RideConfirmationDialog(onDismiss: onDismiss);
      },
    );
  }
}

class _RideConfirmationDialog extends StatefulWidget {
  final VoidCallback? onDismiss;
  const _RideConfirmationDialog({this.onDismiss});

  @override
  State<_RideConfirmationDialog> createState() =>
      _RideConfirmationDialogState();
}

class _RideConfirmationDialogState extends State<_RideConfirmationDialog> {
  Timer? _timer;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2500), _dismiss);
  }

  void _dismiss() {
    if (_dismissed || !mounted) return;
    _dismissed = true;
    _timer?.cancel();
    Navigator.of(context).pop();
    widget.onDismiss?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: _dismiss,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 36),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 40,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated check icon
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF6C945), Color(0xFFE7BA34)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE7BA34)
                            .withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 44,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 24),

                // Title
                Text(
                  'Ride Confirmed!'.tr,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1A1A1A),
                    letterSpacing: -0.5,
                    height: 1.2,
                  ),
                ),

                const SizedBox(height: 8),

                // Subtitle
                Text(
                  'Your captain is on the way.\nGet ready at the pickup point.'.tr,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 14,
                    color: Colors.grey.shade500,
                    height: 1.5,
                    letterSpacing: -0.2,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
