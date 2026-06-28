import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/help_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import 'package:poolpal/common_code/dotted_divider.dart';

class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            InkWell(
              onTap: () {
                Get.to(()=>const HelpScreen());
              },
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Chip(
                    label: Text(
                      'Help',
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          fontSize: 12.sp, fontWeight: FontWeight.w700),
                    ),
                    avatar: const Icon(
                      Icons.help_outline,
                      color: Colors.black,
                      size: 18,
                    ),
                    backgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 30.h),
            Image.asset(
              "assets/images/SealCheck.png",
              height: 100,
              fit: BoxFit.cover,
            ),
            SizedBox(height: 16.h),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.black),
                children: [
                  const TextSpan(text: 'Successfully paid '),
                  TextSpan(
                    text: '₹65',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 30.h),
            _buildPriceDetailRow('Total ride far', '₹45'),
            _buildPriceDetailRow('Platform fee', '₹10'),
            _buildPriceDetailRow('Ride charge', '₹15'),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0, horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                height: 1.0,
                child: DottedDivider(height: 1.0, color: Color(0xFFD5CBCB)),
              ),
            ),
            _buildPriceDetailRow('Amount to be paid', '₹65', isBold: true),
            SizedBox(height: 30.h),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Trip Details',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            SizedBox(height: 16.h),
            _buildTripDetailRow(
              Colors.green,
              'Pickup from',
              'Shri Peddamma talli Devalayam, Hyderabad, Telangana',
            ),
            const SizedBox(height: 15),
            _buildTripDetailRow(
              Colors.red,
              'Drop to',
              'Madhapur metro station, madhapur, Telangana',
            ),
            const SizedBox(
              height: 24,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        image: const DecorationImage(
                          image: NetworkImage(
                              'https://tse2.mm.bing.net/th/id/OIP.0w9Ot94P5KyfeNvkvkUEjwHaE8?r=0&rs=1&pid=ImgDetMain&o=7&rm=3'), // Replace with actual image URL if available or use an Asset
                          fit: BoxFit.cover,
                        ),
                        border:
                            Border.all(color: Colors.grey.shade300, width: 2),
                      ),
                    ),
                    SizedBox(width: 20),
                    Expanded(
                      child: Text(
                        'How was your ride with\nsuresh kumar',
                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: List.generate(
                    5,
                    (index) => Icon(
                      index < 4 ? Icons.star : Icons.star_border,
                      color: index < 4 ? Colors.yellow[600] : Colors.grey,
                      size: 40,
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Text(
                  'Great , what did you like most',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 18,
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[400]!),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: TextField(
                      maxLines: 5,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Describe about your experience, Here',
                        hintStyle: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey[500]),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 24,
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 20.0),
              child: GradientButton(
                text: 'Okay',
                onPressed: () {
                  // showModalBottomSheet(
                  //   context: context,
                  //   isScrollControlled: true,
                  //   shape: const RoundedRectangleBorder(
                  //     borderRadius:
                  //         BorderRadius.vertical(top: Radius.circular(20.0)),
                  //   ),
                  //   builder: (BuildContext context) {
                  //     return const RideRatingBottomSheet();
                  //   },
                  // );
                },
                height: 50,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceDetailRow(String label, String amount,
      {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              fontSize: 16.sp,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w700,
            ),
          ),
          Text(
            amount,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              fontSize: 16.sp,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripDetailRow(Color iconColor, String title, String address) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Icon(
            Icons.circle,
            color: iconColor,
            size: 14,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                address,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 14.sp,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class RideRatingBottomSheet extends StatefulWidget {
  const RideRatingBottomSheet({super.key});

  @override
  State<RideRatingBottomSheet> createState() => _RideRatingBottomSheetState();
}

class _RideRatingBottomSheetState extends State<RideRatingBottomSheet> {
  int _selectedRating = 0; // To keep track of the selected star rating

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(
          bottom:
              MediaQuery.of(context).viewInsets.bottom, // Adjusts for keyboard
        ),
        child: Column(
          mainAxisSize:
              MainAxisSize.min, // Make column only as big as its children
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Chip(
                  avatar: const Icon(Icons.help_outline,
                      color: Colors.black, size: 18),
                  label: Text('Help',
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          fontSize: 12.sp, fontWeight: FontWeight.w700)),
                  backgroundColor: Colors.grey[200],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // User profile image
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                image: const DecorationImage(
                  image: NetworkImage(
                      'https://tse2.mm.bing.net/th/id/OIP.0w9Ot94P5KyfeNvkvkUEjwHaE8?r=0&rs=1&pid=ImgDetMain&o=7&rm=3'), // Replace with actual image URL if available or use an Asset
                  fit: BoxFit.cover,
                ),
                border: Border.all(color: Colors.grey.shade300, width: 2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'How was your ride with',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.black),
            ),
            Text(
              'Suresh kumar',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black),
            ),
            SizedBox(height: 18.h),
            // Star rating
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return IconButton(
                  icon: Icon(
                    index < _selectedRating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 32,
                  ),
                  onPressed: () {
                    setState(() {
                      _selectedRating = index + 1;
                    });
                  },
                );
              }),
            ),
            SizedBox(height: 8.h),
            Text(
              'Great, what did you like most',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 14.sp,
              ),
            ),
            SizedBox(height: 18.h),
            // Text input field
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: TextField(
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Describe about your experience, Here',
                  hintStyle: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey[400]),
                  fillColor: Colors.grey[100],
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    // borderSide: BorderSide.,
                  ),
                  contentPadding: const EdgeInsets.all(15.0),
                ),
              ),
            ),
            const SizedBox(height: 30),
            // Continue button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: GradientButton(
                text: 'Continue',
                onPressed: () {},
                height: 50,
              ),
            ),
            const SizedBox(height: 15),
            // Skip button
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [Color(0xFF94A6E6), Color(0xFF193599)],
                ).createShader(
                    Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
                blendMode: BlendMode.srcIn,
                child: Text(
                  'Skip',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
