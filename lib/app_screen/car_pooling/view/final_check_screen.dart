import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/car_pooling/view/car_pooling_success_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';

class FinalCheckScreen extends StatelessWidget {
  const FinalCheckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Container(
          margin: EdgeInsets.only(left: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios,
              color: Colors.black,
              size: 16,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Final Check – Then Book Your Seat!',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 24),
            Text(
              'Fri, Aug 08,2025',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 16,
                color: Colors.grey[700],
              ),
            ),
            SizedBox(height: 24),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Timestamps column
                  Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('15:30',
                          style:
                              TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold)),
                      Text('17:30',
                          style:
                              TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(width: 10),

                  // Timeline visualization column
                  Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 2,
                              color: Colors.grey,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '2hrs',
                                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                    color: Colors.grey, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsets.only(top: 4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),

                  // Location details column
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      // mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Peddamma talli temple',
                              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Shri Peddamma talli Devalayam,\nHyderabad, Telangana',
                              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey),
                            ),
                          ],
                        ),
                        const SizedBox(
                          height: 24,
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Madhapur Bus stand',
                              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Madhapur metro station, madhapur,\nTelangana',
                              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: theamcolor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ride Details',
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 15),
                    _buildDetailRow(Icons.person_outline, '1 seat', '₹350.00'),
                    SizedBox(height: 10),
                    _buildDetailRow(
                        Icons.payments_outlined, 'Payment mode', 'Cash'),
                    SizedBox(height: 10),
                    Text(
                      'Note : Pay in the car',
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          color: Colors.grey[700], fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Sent message to Suresh kumar',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 16, color: Colors.black),
              ),
            ),
            Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: GradientButton(
                onPressed: () {
                  Get.to(() => const CarPoolingSuccessScreen());
                },
                text: 'Confirm',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.black),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 16),
          ),
        ),
        Text(
          value,
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color:theamcolor),
        ),
      ],
    );
  }
}
