import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/common_code/custom_button_widget.dart';

class RideCancelledCarPooling extends StatelessWidget {
  const RideCancelledCarPooling({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Spacer(),
            // A placeholder for the image, you would use an actual asset here
            Image.asset(
              "assets/images/car_pooling_cancel_image.png",
              height: 229,
            ),
            SizedBox(height: 30),
            Text(
              'Ride cancelled',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Text(
                'We\'re sorry your ride didn\'t work out. Hope to see you on the next one!',
                textAlign: TextAlign.center,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 16,
                  color: Colors.grey[700],
                ),
              ),
            ),
            Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: GradientButton(
                onPressed: () {
                 Get.back();
                },
                text: 'Explore more rides',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
