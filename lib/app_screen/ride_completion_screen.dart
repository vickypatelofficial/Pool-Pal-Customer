import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/payment_success_widget.dart';
import 'package:poolpal/app_screen/ride_option_content.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';

class RideCompletionScreen extends StatefulWidget {
  const RideCompletionScreen({super.key});

  @override
  State<RideCompletionScreen> createState() => _RideCompletionScreenState();
}

class _RideCompletionScreenState extends State<RideCompletionScreen> {
    PaymentMethod? _selectedPaymentMethod =
      PaymentMethod.cash; 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 0, // Hides the default app bar
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 50),
            Image.asset(
              "assets/images/ride_completed.png",
              height: 100,
              fit: BoxFit.cover,
            ),
            const SizedBox(height: 20),
            Text(
              'Ride completed',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 20.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 40),
            _buildRideDetailRow('Total ride far', '₹45'),
            const SizedBox(height: 10),
            _buildRideDetailRow('Platform fee', '₹10'),
            const SizedBox(height: 10),
            _buildRideDetailRow('Ride charge', '₹15'),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 15.0),
              child: Divider(
                color: Colors.grey,
                thickness: 1,
              ),
            ),
            _buildRideDetailRow('Amount to be paid', '₹65', isTotal: true),
             SizedBox(height: 44.h),
            Text(
              'Select your Payment',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 16.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 20),
             _buildPaymentOption(
            PaymentMethod.cash,
            'Cash',
            'Pay with cash',
            'assets/images/cash_hand.png',
          ),
          _buildPaymentOption(
            PaymentMethod.payAtDrop,
            'Pay at drop',
            'Pay using QR Code',
            'assets/images/qrcode.png',
          ),
          _buildPaymentOption(
            PaymentMethod.wallet,
            'Wallet',
            'Balance ₹500',
            'assets/images/qrcode.png',
          ),
            const Spacer(),
            GradientButton(
              text: 'Continue',
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  // showDragHandle: true,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(30.0)),
                  ),
                  builder: (BuildContext context) {
                    return DraggableScrollableSheet(
                      initialChildSize: 0.85, 
                      minChildSize: 0.4,
                      maxChildSize: 0.85,
                      expand: false,
                      builder: (_, scrollController) {
                        return PaymentSuccessScreen(
                          // scrollController: scrollController,
                        );
                      },
                    );
                  },
                );
              //  Get.to(()=>const PaymentSuccessScreen());
              },
              height: 50,
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildRideDetailRow(String label, String amount,
      {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
            fontSize: isTotal ? 20 : 16.sp,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        Text(
          amount,
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
            fontSize: isTotal ? 20 : 16,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentOption(
    PaymentMethod method,
    String title,
    String subtitle,
    String iconPath,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedPaymentMethod = method;
          });
        },
        child: Row(
          children: [
            Image.asset(
              iconPath,
              height: 28, // Adjust icon size
              width: 28,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 15.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16.0,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14.0,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Radio<PaymentMethod>(
              value: method,
              groupValue: _selectedPaymentMethod,
              onChanged: (PaymentMethod? newValue) {
                setState(() {
                  _selectedPaymentMethod = newValue;
                });
              },
              activeColor:
                  theamcolor, // Use theamcolore for active radio button color
            ),
          ],
        ),
      ),
    );
  }

  
}
