import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/car_pooling/view/ride_car_pooling_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/theme_data.dart';

class CarPoolingCard extends StatelessWidget {
  final String status;
  const CarPoolingCard({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '#25',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (status == 'Waiting for Approval')
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber, color: Colors.orange, size: 18),
                      SizedBox(width: 5),
                      Text(
                        'Waiting for approval',
                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            color: Colors.orange, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              if (status == 'Completed')
                Container(
                  width: 112,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8.0, vertical: 8.0),
                  decoration: BoxDecoration(
                    color: Color(0xFF14821F), // Light green background
                    borderRadius: BorderRadius.circular(30.0),
                  ),
                  child: Row(
                    children: [
                      Image.asset(
                        "assets/images/SealCheck.png",
                        color: Colors.white,
                        height: 24,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        status,
                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          fontSize: 12.0,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              if (status == 'Cancelled')
                Container(
                  width: 112,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8.0, vertical: 8.0),
                  decoration: BoxDecoration(
                    color: theamcolor, // Light green background
                    borderRadius: BorderRadius.circular(30.0),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cancel, color: Colors.white, size: 20),
                      const SizedBox(width: 5),
                      Text(
                        status,
                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          fontSize: 12.0,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: 10),
          Row(
            children: [
              Image.asset(
                'assets/images/bike.png', // Replace with your image asset
                width: 50,
              ),
              SizedBox(width: 10),
              Text(
                'Mahindra thar',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Spacer(),
              Text(
                '12/07/2025',
                style:
                    TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 14, color: Colors.grey[600]),
              ),
              SizedBox(width: 10),
              Text(
                '5:30 PM',
                style:
                    TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ),
          SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Fri, Aug 08,2025',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(
                'Cash ₹350.00',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Timestamps column
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('15:30',
                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold)),
                    Text('17:30',
                        style: TextStyle(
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
                            style:
                                TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold),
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
                            style:
                                TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold),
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
          SizedBox(height: 10),
          // Divider(color: Colors.grey[300], thickness: 1),
          SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundImage:
                    NetworkImage('https://i.pravatar.cc/150?img=3'),
              ),
              SizedBox(width: 10),
              Text(
                'Suresh Kumar',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Spacer(),
              Row(
                children: [
                  const Icon(Icons.star_border, color: Colors.black, size: 20),
                  Text(
                    '4.5/ 6',
                    style:
                        TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 14, color: Colors.black),
                  ),
                ],
              ),
              SizedBox(height: 10),
            ],
          ),
          SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              Get.to(() => const CarPoolingRideDetailsScreen());
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'View Details',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      color: AppTheme.appColor, fontWeight: FontWeight.bold),
                ),
                Icon(Icons.arrow_forward, color: AppTheme.appColor, size: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
