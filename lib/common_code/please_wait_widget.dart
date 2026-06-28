import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

/// Shows "Please wait..." with animated dots instead of a loader.
/// Use when a button is pressed and an action is in progress.
class PleaseWaitWidget extends StatefulWidget {
  final Color? textColor;
  final double fontSize;

  const PleaseWaitWidget({
    super.key,
    this.textColor,
    this.fontSize = 15,
  });

  @override
  State<PleaseWaitWidget> createState() => _PleaseWaitWidgetState();
}

class _PleaseWaitWidgetState extends State<PleaseWaitWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.textColor ?? Colors.black87;
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Opacity(
          opacity: _animation.value,
          child: Text(
            'Please wait...',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: widget.fontSize,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        );
      },
    );
  }
}
