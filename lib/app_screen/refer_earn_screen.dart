import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart'; // For Clipboard

class ReferAndEarnScreen extends StatelessWidget {
  const ReferAndEarnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: Colors.black,
          ),
          onPressed: () {
            // Handle back button press
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Refer and earn',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.black),
        ),
        centerTitle: false, // Align title to the left as in the image
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top section with image and text
            Image.asset("assets/images/refer_image.png"),
            const SizedBox(height: 30),

            // "Invite all your friend to POOLPAL" text
            Text(
              'Invite all your friend to POOLPAL',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 20),

            // "Refer & Earn in 3 Easy Steps"
            Text(
              'Refer & Earn in 3 Easy Steps',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 15),

            // Steps
            _buildReferralStep(
              stepNumber: 1,
              description:
                  'Share your unique referral link with friends, family, or anyone you know.',
            ),
            _buildReferralStep(
              stepNumber: 2,
              description:
                  'Invite them to sign up and place their first ride through Poolpal app.',
            ),
            _buildReferralStep(
              stepNumber: 3,
              description:
                  'Earn ₹100 cashback instantly when their ride is completed successfully.',
            ),
            const SizedBox(height: 30),

            // Referral Code Input
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Text(
                    '#95486968', // Replace with dynamic referral code
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      Clipboard.setData(const ClipboardData(text: '95486968'))
                          .then((_) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Referral code copied!',
                                  style: TextStyle(
                                      color: toastSnackbarTextColor)),
                              backgroundColor: toastSnackbarBackgroundColor,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      });
                    },
                    child: Text(
                      'Copy',
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                        color: theamcolor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: GradientButton(text: "Continue", onPressed: () {}),
          ),
        ),
      ),
    );
  }

  Widget _buildReferralStep({
    required int stepNumber,
    required String description,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$stepNumber.',
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              description,
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 16,
                color: Colors.black87,
                height: 1.5, // For better readability
              ),
            ),
          ),
        ],
      ),
    );
  }
}
