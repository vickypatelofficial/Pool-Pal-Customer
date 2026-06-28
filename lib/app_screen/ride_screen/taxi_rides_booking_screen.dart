import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/ride_details_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/theme_data.dart';

class TaxiRidesBookingScreen extends StatelessWidget {
  const TaxiRidesBookingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon:
                const Icon(Icons.arrow_back_ios, color: Colors.black, size: 16),
            onPressed: () {
              Get.back();
            },
          ),
          title: Text(
            'Taxi Booking',
            style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.black),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48.0),
            child: Container(
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey, width: 0.5),
                ),
              ),
              child: TabBar(
                indicatorColor: Colors.red,
                labelColor: Colors.red,
                unselectedLabelColor: Colors.grey,
                indicatorWeight: 3.0,
                labelStyle: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold),
                unselectedLabelStyle:
                    TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.normal),
                tabs: const [
                  Tab(text: 'In Progress'),
                  Tab(text: 'Completed'),
                  Tab(text: 'Cancelled'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            // 'In Progress' Tab Content
            _buildBookingsList(),
            // 'Completed' Tab Content
            ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: 5, // Display 5 example cards
              itemBuilder: (context, index) {
                return InkWell(
                  onTap: () {
                    Get.to(() => RideDetailsScreen());
                  },
                  child: _buildTripCard(
                    status: 'Completed',
                    vehicleType: 'Bike',
                    date: '12/07/2025',
                    time: '5:30 PM',
                    paymentType: 'Cash',
                    price: '₹70',
                    pickupAddress:
                        'Shri Peddamma talli Devalayam, Hyderabad, Telangana',
                    dropAddress: 'Madhapur metro station, madhapur, Telangana',
                  ),
                );
              },
            ),
            // 'Cancelled' Tab Content
            ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: 5, // Display 5 example cards
              itemBuilder: (context, index) {
                return InkWell(
                  onTap: () {
                    Get.to(() => RideDetailsScreen());
                  },
                  child: _buildTripCard(
                    status: 'Cancelled',
                    vehicleType: 'Bike',
                    date: '12/07/2025',
                    time: '5:30 PM',
                    paymentType: 'Cash',
                    price: '₹70',
                    pickupAddress:
                        'Shri Peddamma talli Devalayam, Hyderabad, Telangana',
                    dropAddress: 'Madhapur metro station, madhapur, Telangana',
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: 5, // Display 5 example cards
      itemBuilder: (context, index) {
        return InkWell(
          onTap: () {
            Get.to(() => RideDetailsScreen());
          },
          child: _buildTripCard(
            status: 'In Progress',
            vehicleType: 'Bike',
            date: '12/07/2025',
            time: '5:30 PM',
            paymentType: 'Cash',
            price: '₹70',
            pickupAddress:
                'Shri Peddamma talli Devalayam, Hyderabad, Telangana',
            dropAddress: 'Madhapur metro station, madhapur, Telangana',
          ),
        );
      },
    );
  }

  Widget _buildTripCard({
    required String status,
    required String vehicleType,
    required String date,
    required String time,
    required String paymentType,
    required String price,
    required String pickupAddress,
    required String dropAddress,
  }) {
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
          // Status, Vehicle, Date, Time row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$price',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (status != 'In Progress' && status != 'Cancelled')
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
                if (status != 'In Progress' && status == 'Cancelled')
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
          const SizedBox(
            height: 16,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/images/bike.png',
                    height: 32,
                    width: 37,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 8.0),
                  Text(
                    vehicleType,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 15.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    date,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14.0,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Text(
                    time,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14.0,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20.0),

          // Trip Details and Payment Info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Trip Details',
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 16.0,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$paymentType $price',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 15.0),

          // Pickup Location
          _buildLocationRow(
            dotColor: Colors.green,
            label: 'Pickup from',
            address: pickupAddress,
          ),
          const SizedBox(height: 15.0),

          // Drop-off Location
          _buildLocationRow(
            dotColor: Colors.red,
            label: 'Drop to',
            address: dropAddress,
          ),

          const SizedBox(
            height: 16,
          ),
          Row(
            children: [
              Text(
                "View Details",
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    color: AppTheme.appColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w700),
              ),
              const SizedBox(
                width: 8,
              ),
              Icon(
                Icons.arrow_forward,
                color: AppTheme.appColor,
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildLocationRow({
    required Color dotColor,
    required String label,
    required String address,
  }) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start, // Align dot and text at the top
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4.0, right: 10.0),
          child: Icon(
            Icons.circle,
            color: dotColor,
            size: 20,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                address,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
