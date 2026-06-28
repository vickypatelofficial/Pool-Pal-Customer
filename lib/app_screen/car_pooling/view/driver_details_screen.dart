import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/car_pooling/view/final_check_screen.dart';
import 'package:poolpal/app_screen/car_pooling/widget/passenger_card';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';

class DriverDetailsScreen extends StatefulWidget {
  const DriverDetailsScreen({super.key});

  @override
  State<DriverDetailsScreen> createState() => _DriverDetailsScreenState();
}

class _DriverDetailsScreenState extends State<DriverDetailsScreen> {
  int selectedIndex = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              _buildTripDetails(),
              const SizedBox(height: 16),
              _buildPickupLocations(),
              const SizedBox(height: 16),
              _buildRideSummary(),
              const SizedBox(height: 16),
              _buildDriverProfile(),
              const SizedBox(height: 16),
              _buildAboutDriver(),
              const SizedBox(height: 16),
              _buildReviews(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        left: false,
        right: false,
        child: _buildBottomButtons(),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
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
      title: Text('Fri, Aug 08, 2025',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.black)),
      centerTitle: false,
      actions: [
        TextButton(
          onPressed: () {},
          child: Row(
            children: [
              Icon(Icons.share, color: theamcolor),
              SizedBox(width: 4),
              Text('Share ride', style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: theamcolor)),
            ],
          ),
        ),
      ],
    );
  }

  // Section 1: Trip Details
  Widget _buildTripDetails() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          _buildTripLocation(
            'Hitech city',
            'Hitech city x road Hyderabad, Telangana',
            '5:30',
            Colors.grey,
            isFirst: true,
          ),
          _buildLocationLine(),
          _buildTripLocation(
            'Peddamma talli temple',
            'Shri Peddamma talli Devalayam, Hyderabad, Telangana',
            '15:30',
            Colors.green,
          ),
          _buildLocationLine(showDuration: true, duration: '2hrs'),
          _buildTripLocation(
            'Madhapur Bus stand',
            'Madhapur metro station, madhapur, Telangana',
            '15:30',
            Colors.red,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildTripLocation(
    String title,
    String subtitle,
    String time,
    Color color, {
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            // if (!isFirst) Container(width: 2, height: 12, color: Colors.grey),
            Container(
              width: 16,
              height: 16,
              margin: const EdgeInsets.only(top: 12, bottom: 12),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
              ),
            ),
            // if (!isLast) Container(width: 2, height: 12, color: Colors.grey),
          ],
        ),
        SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontWeight: FontWeight.bold, fontSize: 14)),
              SizedBox(height: 2),
              Text(subtitle,
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      color: Colors.grey[600], fontSize: 12)),
            ],
          ),
        ),
        Text(time,
            style:
                TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  Widget _buildLocationLine({bool showDuration = false, String duration = ''}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
            width: 16,
            alignment: Alignment.center,
            child: Container(width: 2, height: 40, color: Colors.grey)),
        SizedBox(width: 16),
        if (showDuration)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(duration,
                textAlign: TextAlign.end,
                style:
                    TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey[700], fontSize: 12)),
          ),
      ],
    );
  }

  // Section 2: Pickup Locations Card
  Widget _buildPickupLocations() {
    return Card(
      elevation: 0,
      color: Colors.grey.shade100,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pickup locations',
              style:
                  TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
            _LocationTile(
              index: 0,
              selectedIndex: selectedIndex,
              onChanged: (value) {
                setState(() => selectedIndex = value);
              },
              location: 'Image hospital - 5:30',
              address: 'Begumpet Bus stop, Hyderabad',
              iconColor: Colors.blue.shade100,
            ),
            const SizedBox(height: 16),
            _LocationTile(
              index: 1,
              selectedIndex: selectedIndex,
              onChanged: (value) {
                setState(() => selectedIndex = value);
              },
              location: 'Peddamma temple - 8:30',
              address:
                  'Jubilee Hills Rd 65, Peddamma temple Rd, Hyderabad, Telangana',
              iconColor: Colors.blue.shade300,
            ),
          ],
        ),
      ),
    );
  }

  // Section 3: Ride Summary Card
  Widget _buildRideSummary() {
    return Card(
      elevation: 0,
      color: theamcolor.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.person,
                ),
                const SizedBox(width: 8),
                Text(
                  '1 Passenger',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold),
                ),
              ],
            ),
            Text(
              '₹350.00',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: theamcolor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Section 4: Driver Profile
  Widget _buildDriverProfile() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              backgroundImage: NetworkImage(
                  'https://i.pravatar.cc/150?img=3'), // Example image
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Suresh Kumar',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(Icons.verified_user, color: Color(0xFF193599), size: 16),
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text('4.5',
                      style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.green.shade800)),
                  Icon(Icons.star, color: Colors.green.shade800, size: 12),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Driving since June 20, 2025',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              color: Colors.black, fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 16),
        _ProfileCheckItem(
          icon: Icons.people,
          text: 'Max 2 in the book',
        ),
        _ProfileCheckItem(
          icon: Icons.verified_user,
          text: 'Your booking will be confirmed shortly',
        ),
        _ProfileCheckItem(
          icon: Icons.cancel,
          text: 'Never cancels ride',
          textColor: Colors.red,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Image.asset(
              "assets/images/bike.png",
              height: 47,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Mahindra thar',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            Text('Vehicle',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey, fontSize: 16)),
          ],
        ),
      ],
    );
  }

  // Section 5: About Driver
  Widget _buildAboutDriver() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Profile verified',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        _VerifiedItem(text: 'Documents verified'),
        _VerifiedItem(text: 'Email ID verified'),
        _VerifiedItem(text: 'Mobile number verified'),
        const SizedBox(height: 16),
        Text(
          'About Suresh Kumar',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Text(
          'I am a working as a employee and travelling between vgn and Hyderabad',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey),
        ),
        SizedBox(
          height: 16,
        ),
        PassengerCard()
      ],
    );
  }

  // Section 6: Reviews and Ratings
  Widget _buildReviews() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Reviews & ratings',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 16),
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey)),
          child: _ReviewItem(
            name: 'Manoj',
            time: '2 days ago',
            rating: 5.0,
            review:
                'Great experience, Saved money and met cool people on the way',
          ),
        ),
      ],
    );
  }

  // Bottom Buttons
  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      // color: Color(0xFF94A6E6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 50,
            decoration: BoxDecoration(
                color: Color(0xFF94A6E6).withAlpha(80),
                borderRadius: BorderRadius.circular(16)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.chat_rounded, color: Color(0xFF193599)),
                const SizedBox(width: 8),
                Text(
                  'Chat',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontWeight: FontWeight.bold, color: Color(0xFF193599)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: GradientButton(
              onPressed: () {
                Get.to(()=>const FinalCheckScreen());
              },
              text: 'Book Now',
              height: 50,
            ),
          ),
        ],
      ),
    );
  }
}

// Custom widget for a location tile in the pickup locations card
class _LocationTile extends StatelessWidget {
  final int index;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final String location;
  final String address;
  final Color iconColor;

  const _LocationTile({
    required this.index,
    required this.selectedIndex,
    required this.onChanged,
    required this.location,
    required this.address,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Icon(Icons.circle, color: iconColor, size: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(location,
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold)),
              Text(address, style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey)),
            ],
          ),
        ),
        Radio<int>(
          value: index,
          groupValue: selectedIndex,
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
          activeColor: theamcolor,
        ),
      ],
    );
  }
}

// Custom widget for verified profile items
class _ProfileCheckItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? textColor;

  const _ProfileCheckItem({
    required this.icon,
    required this.text,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, color: textColor ?? theamcolor, size: 16),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              color: textColor ?? theamcolor,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// Custom widget for a single review item
class _ReviewItem extends StatelessWidget {
  final String name;
  final String time;
  final double rating;
  final String review;

  const _ReviewItem({
    required this.name,
    required this.time,
    required this.rating,
    required this.review,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CircleAvatar(
          radius: 20,
          backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=3'),
        ),
        const SizedBox(width: 16),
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
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Row(
                    children: [
                      Icon(Icons.star, color: Colors.yellow.shade700, size: 16),
                      const SizedBox(
                        width: 6,
                      ),
                      Text(
                        rating.toString(),
                        style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                time,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Text(review),
            ],
          ),
        ),
      ],
    );
  }
}

// Custom widget for a green verified item
class _VerifiedItem extends StatelessWidget {
  final String text;

  const _VerifiedItem({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Image.asset(
            "assets/images/SealCheck.png",
            height: 26,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
