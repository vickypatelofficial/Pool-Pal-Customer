import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/common_code/custom_button_widget.dart';

class CarPoolingSuccessScreen extends StatelessWidget {
  const CarPoolingSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Image.asset("assets/images/car_pooliing_succes.gif")),
      bottomNavigationBar: SafeArea(
        top: false,
        left: false,
        right: false,
        child: _buildBottomButtons(),
      ),
    );
  }

  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      // color: Color(0xFF94A6E6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GradientButton(
            onPressed: () {
              Get.back();
            },
            text: 'Review Bookings',
            height: 50,
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: () {
              Get.back();
            },
            child: Container(
              height: 50,
              // decoration: BoxDecoration(
              //     color: Color(0xFF94A6E6).withAlpha(80),
              //     borderRadius: BorderRadius.circular(16)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Back',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF193599)),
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
