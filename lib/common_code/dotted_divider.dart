import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 

class DottedDivider extends StatelessWidget {
  final double height;
  final Color color;

  const DottedDivider({this.height = 1, this.color = Colors.grey, super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DottedLinePainter(color: color, height: height),
      child: SizedBox(height: height),
    );
  }
}

class _DottedLinePainter extends CustomPainter {
  final double height;
  final Color color;

  _DottedLinePainter({required this.color, required this.height});

  @override
  void paint(Canvas canvas, Size size) {
    var paint = Paint()
      ..color = color
      ..strokeWidth = height;
    double dashWidth = 6;
    double dashSpace = 3;
    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(Offset(startX, 0), Offset(startX + dashWidth, 0), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
