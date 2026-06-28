import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:poolpal/api_code/home_controller.dart';
import 'package:poolpal/app_screen/faq_screen_new.dart';
import 'package:poolpal/app_screen/my_ride_new_screen.dart';
import 'package:poolpal/app_screen/notification_screen_new.dart';
import 'package:poolpal/app_screen/pagelist_description.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/app_screen/profile_screen.dart';
import 'package:poolpal/app_screen/refer_earn_screen.dart';
import 'package:poolpal/app_screen/ride_option_content.dart';
import 'package:poolpal/app_screen/top_up_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import '../api_code/login_controller.dart';
import '../api_code/pagelist_api_controller.dart';
import '../auth_screen/onbording_screen.dart';
import 'language_screen.dart';

class NewMapScreen extends StatefulWidget {
  const NewMapScreen({super.key});

  @override
  State<NewMapScreen> createState() => _NewMapScreenState();
}

class _NewMapScreenState extends State<NewMapScreen> {
  late GoogleMapController mapController;

  final LatLng startPoint = const LatLng(17.436169, 78.391945); // Shri Peddamma
  final LatLng endPoint = const LatLng(17.437462, 78.386341); // Madhapur Metro

  final Set<Polyline> _polylines = {};
  final Set<Marker> _markers = {};
  HomeApiController homeApiController = Get.put(HomeApiController());

  pagelistApiController pagelistcontroller = Get.put(pagelistApiController());

  final GlobalKey<ScaffoldState> _key = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _addMarkers();
    _addPolyline();
  }

  void _addMarkers() {
    _markers.addAll([
      Marker(
        markerId: const MarkerId("start"),
        position: startPoint,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      ),
      Marker(
        markerId: const MarkerId("end"),
        position: endPoint,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ),
    ]);
  }

  void _addPolyline() {
    _polylines.add(
      Polyline(
        polylineId: const PolylineId("route"),
        points: [startPoint, endPoint],
        color: Colors.black,
        width: 3,
        patterns: [PatternItem.dash(20), PatternItem.gap(10)],
      ),
    );
  }

  List drowertitle = [
    "Home".tr,
    "My Ride".tr,
    "Wallet".tr,
    "Profile".tr,
    "Language".tr,
    "Refer and earn".tr,
    "Faq".tr,
    "Notifications".tr,
    // "Dark Mode".tr,
    // "Invite friends",
  ];

  List drowerimage = [
    "assets/svgpicture/myride.svg",
    "assets/images/myride.png",
    "assets/images/wallet.png",
    "assets/images/profile.png",
    "assets/images/language.png",
    "assets/images/refer.png",
    "assets/images/faq.png",
    "assets/images/notification.png",
    // "assets/images/darkmode.png",
  ];
  List drowerimage1 = [
    "assets/images/privacy_policy.png",
    "assets/images/terms.png",
    "assets/images/contact_us.png",
    "assets/images/cancellation_policy.png",
  ];

  ColorNotifier notifier = ColorNotifier();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _key,
      drawer: draweropen(context),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: LatLng(17.436169, 78.391945),
              zoom: 15.5,
            ),
            markers: _markers,
            polylines: _polylines,
            onMapCreated: (controller) => mapController = controller,
            myLocationEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
          ),
          Positioned(
            top: 40,
            left: 16,
            right: 16,
            child: Row(
              children: [
                Expanded(
                  flex: 1,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _key.currentState!.openDrawer();
                      });
                    },
                    child: Container(
                      height: 50,
                      // width: 50,
                      decoration: BoxDecoration(
                          color: notifier.containercolore,
                          shape: BoxShape.circle),
                      child: Center(
                          child: Image(
                        image: const AssetImage("assets/menu.png"),
                        height: 20,
                        color: notifier.textColor,
                      )),
                    ),
                  ),
                ),
                SizedBox(
                  width: 8,
                ),
                Expanded(flex: 6, child: _buildLocationCard()),
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildServicePanel(),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            _locationTile("Shri Peddamma talli Devalayam", Icons.location_on,
                Colors.green),
            const Divider(height: 12),
            _locationTile(
                "Madhapur metro station", Icons.location_on, Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _locationTile(String title, IconData icon, Color iconColor) {
    return Row(
      children: [
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 8),
        Expanded(child: Text(title, style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 14))),
        const Icon(Icons.settings, size: 18, color: Colors.grey),
      ],
    );
  }

  Widget _buildServicePanel() {
    List<Map<String, String>> services = [
      {"title": "Taxi Booking", "image": "assets/images/home1.png"},
      {"title": "Goods Transportation", "image": "assets/images/home1.png"},
      {"title": "Car Pooling", "image": "assets/images/home1.png"},
      {"title": "Poolpal Yatra", "image": "assets/images/home1.png"},
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(blurRadius: 5, color: Colors.black26)],
      ),
      padding: const EdgeInsets.all(16),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        physics: const NeverScrollableScrollPhysics(),
        children: services.map((service) {
          return InkWell(
            onTap: () {
              showModalBottomSheet(
                enableDrag: false,
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(30.0)),
                ),
                builder: (BuildContext context) {
                  return FractionallySizedBox(
                    heightFactor: 0.75,
                    child: RideOptionsContent(),
                  );
                },
              );
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: service['title'] == "Taxi Booking"
                      ? Colors.blue
                      : Colors.grey.shade300,
                ),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    service['image']!,
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    service['title']!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                        fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget draweropen(context) {
    return Drawer(
      width: MediaQuery.of(context).size.width * 0.8,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      backgroundColor: notifier.containercolore,
      child: GetBuilder<HomeApiController>(
        builder: (homeApiController) {
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  const SizedBox(
                    height: 60,
                  ),
                  // Row(
                  //   children: [
                  //     Spacer(),
                  //     Text(
                  //       "V 1.3",
                  //       style: TextStyle(
                      // fontFamily: AppFonts.fontFamily,
                  //           color: Colors.grey.withOpacity(0.8),
                  //           fontWeight: FontWeight.bold),
                  //     ),
                  //     SizedBox(width: 10),
                  //   ],
                  // ),
                  // homeApiController.isLoading
                  //     ? Center(
                  //         child: CircularProgressIndicator(
                  //         color: theamcolore,
                  //       ))
                  //     :
                  InkWell(
                    onTap: () {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (context) => const ProfileScreen(),
                      ));
                    },
                    child: Stack(
                      children: [
                        Container(
                          height: 80,
                          width: 80,
                          decoration: BoxDecoration(
                              color: greaycolore, shape: BoxShape.circle),
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(65),
                              child: Image.network(
                                "https://www.pngall.com/wp-content/uploads/5/Profile.png",
                                fit: BoxFit.cover,
                              )),
                        ),
                        // Positioned(
                        //   right: 0,
                        //   bottom: 0,
                        //   child: Container(
                        //     height: 25,
                        //     width: 25,
                        //     decoration: BoxDecoration(
                        //         color: theamcolore,
                        //         border: Border.all(color: Colors.white),
                        //         shape: BoxShape.circle),
                        //     child: const Center(
                        //       child: Icon(
                        //         Icons.add,
                        //         color: Colors.white,
                        //         size: 20,
                        //       ),
                        //     ),
                        //   ),
                        // ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  Center(
                    child: Container(
                      height: 25,
                      // width: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: theamcolor)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Text(
                              "4.0",
                              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                  fontSize: 14, color: notifier.textColor),
                            ),
                          ),
                          const SizedBox(
                            width: 5,
                          ),
                          SvgPicture.asset(
                            "assets/svgpicture/star-fill.svg",
                            height: 12,
                          )
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  Text(
                    "Subramanyam",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                        color: notifier.textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 20),
                  ),
                  const SizedBox(
                    height: 5,
                  ),
                  GradientButton(
                    width: 140,
                    text: 'View profile',
                    onPressed: () {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (context) => const ProfileScreen(),
                      ));
                    },
                    height: 40,
                  ),

                  const SizedBox(
                    height: 5,
                  ),
                  Divider(
                    color: Colors.grey.withOpacity(0.4),
                  ),
                  // const SizedBox(height: 5,),
                  ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: drowertitle.length,
                    physics: const NeverScrollableScrollPhysics(),
                    itemBuilder: (context, index) {
                      return InkWell(
                        onTap: () {
                          switch (index) {
                            case 0:
                              Get.back();
                              pickupcontroller.text = "";
                              dropcontroller.text = "";
                              latitudepick = 0.00;
                              longitudepick = 0.00;
                              latitudedrop = 0.00;
                              longitudedrop = 0.00;
                              picktitle = "";
                              picksubtitle = "";
                              droptitle = "";
                              dropsubtitle = "";
                              droptitlelist = [];
                            // Get.offAll(const MapScreen(
                            //   selectvihical: false,
                            // ));
                            case 1:
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (context) => const MyRidesNewScreen(),
                                // builder: (context) => const MyRideScreen(),
                              ));
                            case 2:
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (context) => const TopUpScreen(),
                              ));
                            case 3:
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (context) => const ProfileScreen(),
                              ));
                            case 4:
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (context) => const LanguageScreen(),
                              ));
                            case 5:
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (context) =>
                                    const ReferAndEarnScreen(),
                              ));
                            case 6:
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (context) =>   FAQsScreen(),
                              ));
                            case 7:
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (context) =>
                                    const NewNotificationScreen(),
                              ));
                            case 8:
                              return;
                            case 9:
                              return;
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(
                              left: 10, right: 10, top: 20),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  // Image.asset(
                                  //   "${drowerimage[index]}",
                                  //   height: 25,
                                  //   color: notifier.textColor,
                                  // ),
                                  index == 0
                                      ? Container(
                                          padding: EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                              color:
                                                  Colors.grey.withOpacity(0.1),
                                              shape: BoxShape.circle),
                                          child: SvgPicture.asset(
                                            "assets/svgpicture/myride.svg",
                                            height: 26,
                                          ),
                                        )
                                      : Image(
                                          image: AssetImage(
                                              "${drowerimage[index]}"),
                                          height: 42,
                                        ),
                                  const SizedBox(
                                    width: 15,
                                  ),
                                  Text(
                                    "${drowertitle[index]}".tr,
                                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                        fontSize: 16,
                                        color: notifier.textColor),
                                  ),
                                  const Spacer(),
                                  index != 8
                                      ? Icon(
                                          Icons.arrow_forward_ios,
                                          size: 16,
                                        )
                                      : const SizedBox(),
                                  index == 8
                                      ? const SizedBox()
                                      // SizedBox(
                                      //     height: 20,
                                      //     width: 30,
                                      //     child: Transform.scale(
                                      //       scale: 0.8,
                                      //       child: CupertinoSwitch(
                                      //         // This bool value toggles the switch.
                                      //         value: notifier.isDark,
                                      //         activeColor: theamcolore,
                                      //         onChanged: (bool value) {
                                      //           setState(() async {
                                      //             SharedPreferences prefs =
                                      //                 await SharedPreferences
                                      //                     .getInstance();
                                      //             prefs.setBool(
                                      //                 "isDark", value);
                                      //             notifier.isAvailable(value);
                                      //             // darkMode = value;
                                      //             // Get.offAll(MapScreen(
                                      //             //   selectvihical: false,
                                      //             // ));
                                      //           });
                                      //           // mapThemeStyle(context: context);
                                      //         },
                                      //       ),
                                      //     ),
                                      //   )
                                      : const SizedBox(),
                                  const SizedBox(
                                    width: 10,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  GetBuilder<pagelistApiController>(
                    builder: (pagelistcontroller) {
                      return pagelistcontroller.isLoading
                          ? const SizedBox()
                          : ListView.separated(
                              physics: const NeverScrollableScrollPhysics(),
                              padding: EdgeInsets.zero,
                              separatorBuilder: (context, index) {
                                return const SizedBox(width: 5);
                              },
                              shrinkWrap: true,
                              scrollDirection: Axis.vertical,
                              itemCount: pagelistcontroller
                                  .pageListApiiimodel!.pagesList!.length,
                              itemBuilder: (BuildContext context, int index) {
                                return InkWell(
                                  onTap: () {
                                    Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              Page_List_description(
                                                  title: pagelistcontroller
                                                      .pageListApiiimodel!
                                                      .pagesList![index]
                                                      .title
                                                      .toString(),
                                                  description:
                                                      pagelistcontroller
                                                          .pageListApiiimodel!
                                                          .pagesList![index]
                                                          .description
                                                          .toString()),
                                        ));
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                        left: 10, right: 10, top: 20),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            // SvgPicture.asset(
                                            //   "assets/svgpicture/pagelist.svg",
                                            //   height: 25,
                                            //   color: notifier.textColor,
                                            // ),
                                            Image(
                                              image: AssetImage(
                                                  "${drowerimage1[index]}"),
                                              height: 42,
                                            ),
                                            const SizedBox(
                                              width: 15,
                                            ),
                                            Text(
                                              "${pagelistcontroller.pageListApiiimodel!.pagesList![index].title}",
                                              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                                  fontSize: 16,
                                                  color: notifier.textColor),
                                            ),
                                            const Spacer(),
                                            Icon(
                                              Icons.arrow_forward_ios,
                                              size: 16,
                                            )
                                            // index == 3 ? Container(
                                            //    height: 8,
                                            //    width: 8,
                                            //    decoration: const BoxDecoration(
                                            //      color: Colors.red,
                                            //      shape: BoxShape.circle
                                            //    ),
                                            //  ) : const SizedBox()
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              });
                    },
                  ),
                  // Padding(
                  //   padding: const EdgeInsets.only(left: 10,top: 15,right: 10),
                  //   child: CommonOutLineButton(bordercolore: theamcolore, onPressed1: () {
                  //     loginSharedPreferencesSet(true);
                  //     Get.offAll(const OnbordingScreen());
                  //   },context: context,txt1: "Log Out"),
                  // ),
                  InkWell(
                    onTap: () {
                      loginSharedPreferencesSet(true);
                      Get.offAll(const OnbordingScreen());
                    },
                    child: Padding(
                      padding:
                          const EdgeInsets.only(left: 10, right: 10, top: 20),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                    color: Colors.grey.withOpacity(0.1),
                                    shape: BoxShape.circle),
                                child: SvgPicture.asset(
                                  "assets/svgpicture/logout.svg",
                                  height: 26,
                                  color: Colors.red,
                                ),
                              ),
                              const SizedBox(
                                width: 15,
                              ),
                              Text(
                                "Log Out".tr,
                                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                    fontSize: 16, color: Colors.red),
                              ),
                              const Spacer(),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 20,
                  ),
                  Container(
                    margin: EdgeInsets.all(16),
                    width: 300,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(10), // Rounded corners
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF193599), // Darker purple-blue
                          Color(0xFF94A6E6), // Lighter purple-blue
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Material(
                      color: Colors
                          .transparent, // Make Material widget transparent to show gradient
                      child: InkWell(
                        onTap: () {
                          Get.back();
                          showModalBottomSheet<void>(
                            shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.only(
                                    topRight: Radius.circular(15),
                                    topLeft: Radius.circular(15))),
                            context: context,
                            builder: (BuildContext context) {
                              return Container(
                                height: 200,
                                decoration: BoxDecoration(
                                    color: notifier.containercolore,
                                    borderRadius: const BorderRadius.only(
                                        topRight: Radius.circular(15),
                                        topLeft: Radius.circular(15))),
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                      left: 15, right: 15),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      const SizedBox(
                                        height: 25,
                                      ),
                                      Text('Delete Account'.tr,
                                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                              color: theamcolor,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 20)),
                                      const SizedBox(height: 12.5),
                                      const Divider(
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(
                                        height: 12.5,
                                      ),
                                      Text(
                                          'Are you sure you want to delete account?'
                                              .tr,
                                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                              color: notifier.textColor,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold)),
                                      const SizedBox(
                                        height: 25,
                                      ),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          ElevatedButton(
                                            style: ButtonStyle(
                                                fixedSize:
                                                    const WidgetStatePropertyAll(
                                                        Size(130, 40)),
                                                elevation:
                                                    const WidgetStatePropertyAll(
                                                        0),
                                                shape: WidgetStatePropertyAll(
                                                    RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10))),
                                                backgroundColor:
                                                    const WidgetStatePropertyAll(
                                                        Colors.white)),
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: Text('Cancel'.tr,
                                                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                                    color: Colors.black)),
                                          ),
                                          const SizedBox(
                                            width: 10,
                                          ),
                                          ElevatedButton(
                                            style: ButtonStyle(
                                                fixedSize:
                                                    const WidgetStatePropertyAll(
                                                        Size(130, 40)),
                                                elevation:
                                                    const WidgetStatePropertyAll(
                                                        0),
                                                shape: WidgetStatePropertyAll(
                                                    RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10))),
                                                backgroundColor:
                                                    WidgetStatePropertyAll(
                                                        theamcolor)),
                                            onPressed: () =>
                                                {Get.offAll(OnbordingScreen())},
                                            child: Text('Yes,Remove'.tr,
                                                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                                    color: Colors.white)),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.person_outline,
                              color: Colors.white,
                              size: 24,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Delete account',
                              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 30,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
