import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/common_code/theme_data.dart';

class PassengerDetailsScreen extends StatelessWidget {
  const PassengerDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Container(
          margin: EdgeInsets.all(8),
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
        title: Text(
          'Passenger Details',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.black),
        ),
        // centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 20),
              Row(
                children: [
                  CircleAvatar(
                    radius: 35,
                    backgroundImage: NetworkImage(
                        'https://i.pravatar.cc/150?img=3'), // Replace with actual image
                  ),
                  SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sumanth',
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(Icons.verified_user,
                                color: Color(0xFF193599), size: 16),
                            Text(
                              'Verified profile',
                              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                  color: Color(0xFF193599), fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        '4.5',
                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.green),
                      ),
                      Icon(Icons.star, color: Colors.green, size: 20),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 16),
              Text(
                'About Suresh Kumar',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 5),
              Text(
                'I am a working as a employee a',
                style:
                    TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 14, color: Colors.grey[700]),
              ),
              SizedBox(height: 20),
              Divider(color: Colors.grey[300], thickness: 1),
              SizedBox(height: 10),
              Text(
                'Profile verified',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10),
              _buildVerificationRow('Documents verified'),
              _buildVerificationRow('Email ID verified'),
              _buildVerificationRow('Mobile number verified'),
              SizedBox(height: 10),
              Text(
                'Member since 2024',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.blue, fontSize: 14),
              ),
              SizedBox(height: 20),
              Divider(color: Colors.grey[300], thickness: 1),
              SizedBox(height: 10),
              Text(
                'Reviews & ratings',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10),
              _buildReviewCard('Manoj', '2 days ago', 5.0,
                  'Great experience! Saved money and met cool people on the way'),
              SizedBox(height: 10),
              _buildReviewCard('Manoj', '2 days ago', 5.0,
                  'Great experience! Saved money and met cool people on the way'),
              SizedBox(height: 20),
              Center(
                child: Text(
                  'Report this person',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      color: AppTheme.appColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
              ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerificationRow(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5.0),
      child: Row(
        children: [
          Image.asset(
            "assets/images/SealCheck.png",
            height: 26,
          ),
          SizedBox(width: 10),
          Text(text, style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildReviewCard(
      String name, String date, double rating, String reviewText) {
    return Container(
      padding: EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: Colors.grey[300],
                // You can add an image here if available
              ),
              SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Row(
                          children: [
                            Icon(Icons.star, color: Colors.orange, size: 16),
                            Text(
                              rating.toString(),
                              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 2),
                    Text(
                      date,
                      style:
                          TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            reviewText,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 14),
          ),
        ],
      ),
    );
  }
}
