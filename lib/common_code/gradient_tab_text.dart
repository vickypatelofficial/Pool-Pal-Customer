import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:google_fonts/google_fonts.dart' hide Config;

// ignore: unused_element
class GradientTabText extends StatelessWidget {
  final String text;

  const GradientTabText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [Color(0xFF94A6E6), Color(0xFFFFFFFF)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
      blendMode: BlendMode.srcIn,
      child: Text(
        text,
        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
  }
}
