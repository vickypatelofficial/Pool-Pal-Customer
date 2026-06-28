import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/app_screen/car_pooling/widget/car_pooling_card.dart';
import 'package:poolpal/app_screen/ride_details_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';

class CarPoolingRidesScreen extends StatelessWidget {
  const CarPoolingRidesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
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
            'Car Pooling',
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
                isScrollable:
                    true, 
                indicatorColor: theamcolor,
                labelColor: theamcolor,
                unselectedLabelColor: Colors.grey,
                indicatorWeight: 3.0,
                labelStyle: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.bold),
                unselectedLabelStyle:
                    TextStyle(
                      fontFamily: AppFonts.fontFamily,fontWeight: FontWeight.normal),
                tabs: const [
                  Tab(text: 'Waiting for Approval'),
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
            _buildCarPoolingList("Waiting for approval"),
            _buildCarPoolingList("In Progress"),
            // 'Completed' Tab Content
            _buildCarPoolingList("Completed"),
            // 'Cancelled' Tab Content
            _buildCarPoolingList("Cancelled"),
          ],
        ),
      ),
    );
  }

  Widget _buildCarPoolingList(String status) {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: 5, // Display 5 example cards
      itemBuilder: (context, index) {
        return InkWell(
          onTap: () {
            Get.to(() => RideDetailsScreen());
          },
          child: CarPoolingCard(
            status: status,
          ),
        );
      },
    );
  }
}
