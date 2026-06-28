// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'package:poolpal/api_code/vihical_ride_complete_order_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_all_request_data_api_controller.dart';
import 'package:poolpal/app_screen/driver_startride_screen.dart';
import 'package:poolpal/app_screen/home_screen.dart';
import 'package:poolpal/app_screen/my_ride_detail_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
// RideCompletePaymentScreen disabled - redirect to home instead
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/please_wait_widget.dart';
import 'package:poolpal/common_code/common_parcel_flow_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/common_code/theme_data.dart';
import 'package:poolpal/parcel_screens/driver_parcel_start_ride_screen.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';
import 'package:poolpal/parcel_screens/parcel_ride_complete_screen.dart';
import 'package:poolpal/timer_screen.dart';

String appstatus = "";
String appstatusid = "";
String runtimestatusid = "";
bool driveridloader = false;

String plusetimer = "";

// String timerstop = "";

class GoodsTransportRidesScreen extends StatefulWidget {
  const GoodsTransportRidesScreen({super.key});

  @override
  State<GoodsTransportRidesScreen> createState() =>
      _GoodsTransportRidesScreenState();
}

class _GoodsTransportRidesScreenState extends State<GoodsTransportRidesScreen>
    with TickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    // socketConnect();
    _tabController = TabController(length: 3, vsync: this);
    datagetfunction();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  var decodeUid;
  var userid;
  var currencyy;

  ParcelAllRequestDataApiController allRequestDataApiController =
      Get.put(ParcelAllRequestDataApiController());
  GlobalParcelDriverAcceptClass globalDriverAcceptClass =
      Get.put(GlobalParcelDriverAcceptClass());

  bool loader = true;
  Future<void> datagetfunction() async {
    loader = true;
    setState(() {});

    final prefs = await SharedPreferences.getInstance();

    final uidRaw = prefs.getString("userLogin");
    final currencyRaw = prefs.getString("currenci");

    if (uidRaw == null || currencyRaw == null) {
      print("ERROR: SharedPreferences values missing!");
      loader = false;
      setState(() {});
      return;
    }

    decodeUid = jsonDecode(uidRaw);
    currencyy = jsonDecode(currencyRaw);

    userid = decodeUid['id'];

    print("++++ USER ID : $userid");
    print("++++ CURRENCY : $currencyy");

    // Calling all APIs in parallel
    await Future.wait([
      allRequestDataApiController.allrequestApi(
        uid: userid.toString(),
        status: "upcoming",
      ),
      allRequestDataApiController.allrequestApi(
        uid: userid.toString(),
        status: "completed",
      ),
      allRequestDataApiController.allrequestApi(
        uid: userid.toString(),
        status: "cancelled",
      ),
    ]);

    // After all API calls finish
    loader = false;
    print("🔥 Loader status: $loader");
    setState(() {});
  }

  ColorNotifier notifier = ColorNotifier();

  Map<int, bool> _loadingStates = {};
  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    return Scaffold(
      backgroundColor: notifier.background,
      appBar: AppBar(
        backgroundColor: notifier.background,
        automaticallyImplyLeading: false,
        elevation: 0,
        leading: InkWell(
            onTap: () {
              Get.back();
            },
            child: Padding(
              padding: EdgeInsets.all(15.0),
              child: Icon(Icons.arrow_back_ios, color: notifier.textColor),
            )),
        title: Transform.translate(
            offset: Offset(-10, 0),
            child: Text("My Rides".tr,
                style: GoogleFonts.roboto(
                    color: notifier.textColor, fontSize: 18))),
      ),
      body: GetBuilder<ParcelAllRequestDataApiController>(
        builder: (allRequestDataApiController) {
          return loader
              ? _buildShimmerLoading()
              : Padding(
                  padding:
                      const EdgeInsets.only(left: 15, right: 15, bottom: 15),
                  child: Column(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 0, right: 0),
                          child: Column(
                            children: [
                              const SizedBox(
                                height: 5,
                              ),
                              Container(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                        color: Colors.grey, width: 0.5),
                                  ),
                                ),
                                child: TabBar(
                                  indicatorColor: Colors.red,
                                  controller: _tabController,
                                  labelColor: Colors.red,
                                  unselectedLabelColor: Colors.grey,
                                  indicatorWeight: 3.0,
                                  labelStyle: GoogleFonts.roboto(
                                      fontWeight: FontWeight.bold),
                                  unselectedLabelStyle: GoogleFonts.roboto(
                                      fontWeight: FontWeight.normal),
                                  tabs: <Widget>[
                                    Tab(text: 'InProgress'.tr),
                                    Tab(text: 'Completed'.tr),
                                    Tab(text: 'Cancelled'.tr),
                                  ],
                                ),
                              ),
                              const SizedBox(
                                height: 6,
                              ),
                              Expanded(
                                child: TabBarView(
                                  controller: _tabController,
                                  children: <Widget>[
                                    allRequestDataApiController
                                            .allRequestDataModelupcoming!
                                            .reuqestList!
                                            .isEmpty
                                        ? _buildEmptyState(
                                            title: "No Upcoming Rides",
                                            subtitle:
                                                "You don't have any upcoming rides at the moment.\nBook a ride to get started!",
                                            icon: Icons.directions_car_outlined,
                                          )
                                        : ListView.separated(
                                            separatorBuilder: (context, index) {
                                              return const SizedBox(height: 0);
                                            },
                                            shrinkWrap: true,
                                            scrollDirection: Axis.vertical,
                                            itemCount:
                                                allRequestDataApiController
                                                    .allRequestDataModelupcoming!
                                                    .reuqestList!
                                                    .length,
                                            itemBuilder: (BuildContext context,
                                                int index) {
                                              bool isLoading =
                                                  _loadingStates[index] ??
                                                      false;
                                              return InkWell(
                                                onTap: () async {
                                                  setState(() {
                                                    _loadingStates[index] =
                                                        true;
                                                  });
                                                  try {
                                                    setState(() {
                                                      appstatus =
                                                          allRequestDataApiController
                                                              .allRequestDataModelupcoming!
                                                              .reuqestList![
                                                                  index]
                                                              .status
                                                              .toString();
                                                      runtimestatusid =
                                                          allRequestDataApiController
                                                              .allRequestDataModelupcoming!
                                                              .reuqestList![
                                                                  index]
                                                              .runTime!
                                                              .status
                                                              .toString();
                                                      appstatusid =
                                                          allRequestDataApiController
                                                              .allRequestDataModelupcoming!
                                                              .reuqestList![
                                                                  index]
                                                              .id
                                                              .toString();

                                                      if (appstatus == "1") {
                                                        print("IF CONDITION");
                                                        driveridloader = true;
                                                        loadertimer = true;

                                                        // driveridloader == true ? drive_id_list = allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].driverIdList! : [];
                                                        // print("Status 1 Status:-- $drive_id_list");
                                                        driver_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .dId
                                                                .toString();
                                                        tot_hour =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .hour
                                                                .toString();
                                                        tot_time =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .minute
                                                                .toString();
                                                        tot_secound =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .second
                                                                .toString();
                                                        print(
                                                            "@@@1@@@:--- ${tot_hour}");
                                                        print(
                                                            "@@@1@@@:--- ${tot_time}");
                                                        print(
                                                            "@@@1@@@:--- ${tot_secound}");

                                                        vihicalname =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleName
                                                                .toString();
                                                        vihicalimage =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleImage
                                                                .toString();

                                                        picktitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .pickup!
                                                                .title
                                                                .toString();
                                                        picksubtitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .pickup!
                                                                .subtitle
                                                                .toString();
                                                        droptitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .title
                                                                .toString();
                                                        dropsubtitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .subtitle
                                                                .toString();
                                                        request_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .id
                                                                .toString();

                                                        vihicalrice = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .price
                                                                .toString());

                                                        // for(int i=0; i<allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dropList!.length; i++){
                                                        //   droptitlelist.add(
                                                        //       {
                                                        //         "title" : allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dropList![i].title,
                                                        //         "subt": allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dropList![i].subtitle
                                                        //       }
                                                        //   );
                                                        //   print(".......111111......:--- ${droptitlelist}");
                                                        // }

                                                        for (int i = 0;
                                                            i <
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .dropList!
                                                                    .length;
                                                            i++) {
                                                          var dropItem =
                                                              allRequestDataApiController
                                                                  .allRequestDataModelupcoming!
                                                                  .reuqestList![
                                                                      index]
                                                                  .dropList![i];

                                                          droptitlelist.add({
                                                            "title": dropItem[
                                                                'title'], // Use the key ['title'] if it's a Map
                                                            "subt": dropItem[
                                                                'subtitle']
                                                          });

                                                          print(
                                                              ".......111111......:--- ${droptitlelist}");
                                                        }

                                                        globalDriverAcceptClass.driverdetailfunction(
                                                            lat: double.parse(
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .pickup!
                                                                    .latitude
                                                                    .toString()),
                                                            long: double.parse(
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .pickup!
                                                                    .longitude
                                                                    .toString()),
                                                            d_id:
                                                                "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dId}",
                                                            request_id:
                                                                "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].id}",
                                                            context: context);
                                                      } else if (appstatus ==
                                                          "2") {
                                                        driveridloader = true;
                                                        loadertimer = true;

                                                        plusetimer =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .status
                                                                .toString();
                                                        extratime =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .driverWaitTime
                                                                .toString();

                                                        print(
                                                            "plusetimer:222plusetimer:- ${plusetimer}");
                                                        print(
                                                            "extratime:222extratime:- ${extratime}");
                                                        print(
                                                            "appstatus:222appstatus:- ${appstatus}");
                                                        driver_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .dId
                                                                .toString();
                                                        tot_hour =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .hour
                                                                .toString();
                                                        tot_time =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .minute
                                                                .toString();
                                                        tot_secound =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .second
                                                                .toString();
                                                        print(
                                                            "@@@2@@@:--- ${tot_hour}");
                                                        print(
                                                            "@@@2@@@:--- ${tot_time}");

                                                        vihicalname =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleName
                                                                .toString();
                                                        vihicalimage =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleImage
                                                                .toString();

                                                        picktitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .pickup!
                                                                .title
                                                                .toString();
                                                        picksubtitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .pickup!
                                                                .subtitle
                                                                .toString();
                                                        droptitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .title
                                                                .toString();
                                                        dropsubtitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .subtitle
                                                                .toString();
                                                        vihicalrice = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .price
                                                                .toString());
                                                        parcel_request_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .id
                                                                .toString();

                                                        for (int i = 0;
                                                            i <
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .dropList!
                                                                    .length;
                                                            i++) {
                                                          var dropItem =
                                                              allRequestDataApiController
                                                                  .allRequestDataModelupcoming!
                                                                  .reuqestList![
                                                                      index]
                                                                  .dropList![i];

                                                          droptitlelist.add({
                                                            "title": dropItem[
                                                                'title'], // Use the key ['title'] if it's a Map
                                                            "subt": dropItem[
                                                                'subtitle']
                                                          });

                                                          print(
                                                              ".......111111......:--- ${droptitlelist}");
                                                        }

                                                        globalDriverAcceptClass.driverdetailfunction(
                                                            lat: double.parse(
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .pickup!
                                                                    .latitude
                                                                    .toString()),
                                                            long: double.parse(
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .pickup!
                                                                    .longitude
                                                                    .toString()),
                                                            d_id:
                                                                "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dId}",
                                                            request_id:
                                                                "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].id}",
                                                            context: context);
                                                      } else if (appstatus ==
                                                          "3") {
                                                        print(
                                                            "Status 3 Status:--");

                                                        driveridloader = true;
                                                        loadertimer = true;
                                                        otpstatus = true;

                                                        // timerstop = allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].runTime!.status.toString();
                                                        //
                                                        // print("***otpstatus***:---- ${otpstatus}");
                                                        // print("***timerstop***:---- ${timerstop}");

                                                        driver_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .dId
                                                                .toString();
                                                        vihicalname =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleName
                                                                .toString();
                                                        vihicalimage =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleImage
                                                                .toString();
                                                        // driveridloader == true ? drive_id_list = allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].driverIdList! : [];
                                                        tot_hour =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .hour
                                                                .toString();
                                                        tot_time =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .minute
                                                                .toString();
                                                        tot_secound =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .second
                                                                .toString();

                                                        picktitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .pickup!
                                                                .title
                                                                .toString();
                                                        picksubtitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .pickup!
                                                                .subtitle
                                                                .toString();
                                                        droptitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .title
                                                                .toString();
                                                        dropsubtitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .subtitle
                                                                .toString();
                                                        vihicalrice = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .price
                                                                .toString());
                                                        request_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .id
                                                                .toString();

                                                        // for(int i=0; i<allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dropList!.length; i++){
                                                        //   droptitlelist.add(
                                                        //       {
                                                        //         "title" : allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dropList![i].title,
                                                        //         "subt": allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dropList![i].subtitle
                                                        //       }
                                                        //   );
                                                        //   print(".......33333......:--- ${droptitlelist}");
                                                        // }

                                                        for (int i = 0;
                                                            i <
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .dropList!
                                                                    .length;
                                                            i++) {
                                                          var dropItem =
                                                              allRequestDataApiController
                                                                  .allRequestDataModelupcoming!
                                                                  .reuqestList![
                                                                      index]
                                                                  .dropList![i];

                                                          droptitlelist.add({
                                                            "title": dropItem[
                                                                'title'], // Use the key ['title'] if it's a Map
                                                            "subt": dropItem[
                                                                'subtitle']
                                                          });

                                                          print(
                                                              ".......111111......:--- ${droptitlelist}");
                                                        }

                                                        globalDriverAcceptClass.driverdetailfunction(
                                                            lat: double.parse(
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .pickup!
                                                                    .latitude
                                                                    .toString()),
                                                            long: double.parse(
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .pickup!
                                                                    .longitude
                                                                    .toString()),
                                                            d_id:
                                                                "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dId}",
                                                            request_id:
                                                                "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].id}",
                                                            context: context);
                                                      } else if (appstatus ==
                                                          "5") {
                                                        print(
                                                            "Status 5 Status:--");
                                                        loadertimer = true;
                                                        timervarable = true;
                                                        vihicalname =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleName
                                                                .toString();
                                                        vihicalimage =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleImage
                                                                .toString();

                                                        picktitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .pickup!
                                                                .title
                                                                .toString();
                                                        picksubtitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .pickup!
                                                                .subtitle
                                                                .toString();
                                                        droptitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .title
                                                                .toString();
                                                        dropsubtitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .subtitle
                                                                .toString();
                                                        vihicalrice = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .price
                                                                .toString());
                                                        statusridestart =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .status
                                                                .toString();

                                                        totaldrophour =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .hour
                                                                .toString();
                                                        totaldropmint =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .minute
                                                                .toString();
                                                        totaldropsecound =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .runTime!
                                                                .second
                                                                .toString();

                                                        livelat = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .latitude
                                                                .toString());
                                                        livelong = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .longitude
                                                                .toString());
                                                        imagenetwork =
                                                            Config.fullImageUrl(allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].mapImg);
                                                        droppointstartscreen.add(PointLatLng(
                                                            double.parse(
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .drop!
                                                                    .latitude
                                                                    .toString()),
                                                            double.parse(allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .longitude
                                                                .toString())));

                                                        print(
                                                            "Status !!totaldrophour!! Status:-- ${livelat}");
                                                        print(
                                                            "Status !!totaldropmint!! Status:-- ${livelong}");
                                                        print(
                                                            "Status !!totaldropsecound!! Status:-- ${imagenetwork}");

                                                        driver_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .dId
                                                                .toString();

                                                        drivername =
                                                            "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].firstName} ${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].lastName}";
                                                        drivervihicalnumber =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleNumber
                                                                .toString();
                                                        driverimage =
                                                            Config.fullImageUrl(allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].profileImage.toString());
                                                        driverrating =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .avgStar
                                                                .toString();
                                                        driverlanguage =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .language
                                                                .toString();
                                                        request_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .id
                                                                .toString();

                                                        for (int i = 0;
                                                            i <
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .dropList!
                                                                    .length;
                                                            i++) {
                                                          var dropItem =
                                                              allRequestDataApiController
                                                                  .allRequestDataModelupcoming!
                                                                  .reuqestList![
                                                                      index]
                                                                  .dropList![i];

                                                          droptitlelist.add({
                                                            "title": dropItem[
                                                                'title'], // Use the key ['title'] if it's a Map
                                                            "subt": dropItem[
                                                                'subtitle']
                                                          });

                                                          // droppointstartscreen.add(PointLatLng(double.parse(dropItem[i]['title']), double.parse(dropItem[i]['subtitle'])));

                                                          print(
                                                              ".......111111......:--- ${droptitlelist}");
                                                          // print(".......droppointstartscreen......:--- ${droppointstartscreen}");
                                                        }

                                                        Navigator.push(
                                                            context,
                                                            MaterialPageRoute(
                                                              builder: (context) =>
                                                                  DriverStartrideScreen(
                                                                lat: livelat,
                                                                long: livelong,
                                                                image:
                                                                    imagenetwork,
                                                                droppointstartscreen:
                                                                    droppointstartscreen,
                                                                timervarable:
                                                                    timervarable,
                                                                totaldrophour:
                                                                    '',
                                                                totaldropmint:
                                                                    '',
                                                                totaldropsecound:
                                                                    '',
                                                                driver_id:
                                                                    parcel_driver_id,
                                                                request_id:
                                                                    parcel_request_id,
                                                                drivercountrycode:
                                                                    drivercountrycode,
                                                                drivername:
                                                                    drivername,
                                                                driverphonenumber:
                                                                    driverphonenumber,
                                                              ),
                                                            ));
                                                      } else if (appstatus ==
                                                          "6") {
                                                        print(
                                                            "Status 6 Status:--");
                                                        loadertimer = true;
                                                        timervarable = false;
                                                        vihicalname =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleName
                                                                .toString();
                                                        vihicalimage =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleImage
                                                                .toString();
                                                        driver_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .dId
                                                                .toString();
                                                        picktitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .pickup!
                                                                .title
                                                                .toString();
                                                        picksubtitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .pickup!
                                                                .subtitle
                                                                .toString();
                                                        droptitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .title
                                                                .toString();
                                                        dropsubtitle =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .subtitle
                                                                .toString();
                                                        vihicalrice = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .price
                                                                .toString());
                                                        statusridestart =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .status
                                                                .toString();

                                                        drivername =
                                                            "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].firstName} ${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].lastName}";
                                                        drivervihicalnumber =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .vehicleNumber
                                                                .toString();
                                                        driverimage =
                                                            Config.fullImageUrl(allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].profileImage.toString());
                                                        driverrating =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .avgStar
                                                                .toString();
                                                        driverlanguage =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .language
                                                                .toString();
                                                        parcel_request_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .id
                                                                .toString();

                                                        // for(int i=0; i<allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dropList!.length; i++){
                                                        //   droptitlelist.add(
                                                        //       {
                                                        //         "title" : allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dropList![i].title,
                                                        //         "subt": allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].dropList![i].subtitle
                                                        //       }
                                                        //   );
                                                        //   print(".......33333......:--- ${droptitlelist}");
                                                        // }

                                                        livelat = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .latitude
                                                                .toString());
                                                        livelong = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .longitude
                                                                .toString());
                                                        imagenetwork =
                                                            Config.fullImageUrl(allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].mapImg);
                                                        droppointstartscreen.add(PointLatLng(
                                                            double.parse(
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .drop!
                                                                    .latitude
                                                                    .toString()),
                                                            double.parse(allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .drop!
                                                                .longitude
                                                                .toString())));

                                                        for (int i = 0;
                                                            i <
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .dropList!
                                                                    .length;
                                                            i++) {
                                                          var dropItem =
                                                              allRequestDataApiController
                                                                  .allRequestDataModelupcoming!
                                                                  .reuqestList![
                                                                      index]
                                                                  .dropList![i];

                                                          droptitlelist.add({
                                                            "title": dropItem[
                                                                'title'], // Use the key ['title'] if it's a Map
                                                            "subt": dropItem[
                                                                'subtitle']
                                                          });

                                                          print(
                                                              ".......111111......:--- ${droptitlelist}");
                                                        }

                                                        Navigator.push(
                                                            context,
                                                            MaterialPageRoute(
                                                              builder: (context) =>
                                                                  DriverParcelStartrideScreen(
                                                                lat: livelat,
                                                                long: livelong,
                                                                image:
                                                                    imagenetwork,
                                                                droppointstartscreen:
                                                                    droppointstartscreen,
                                                                timervarable:
                                                                    timervarable,
                                                                totaldrophour:
                                                                    '',
                                                                totaldropmint:
                                                                    '',
                                                                totaldropsecound:
                                                                    '',
                                                                driver_id:
                                                                    parcel_driver_id,
                                                                request_id:
                                                                    parcel_request_id,
                                                                drivercountrycode:
                                                                    drivercountrycode,
                                                                drivername:
                                                                    drivername,
                                                                driverphonenumber:
                                                                    driverphonenumber,
                                                              ),
                                                            ));
                                                      } else if (appstatus ==
                                                          "7") {
                                                        print(
                                                            "Status 7 Status:--");

                                                        // total = Vehicle_Ride_Payment["price_list"]["tot_price"];
                                                        // finaltotal = Vehicle_Ride_Payment["price_list"]["final_price"];
                                                        // coupontotal = Vehicle_Ride_Payment["price_list"]["coupon_amount"];
                                                        // additionaltotal = Vehicle_Ride_Payment["price_list"]["addi_time_price"];
                                                        // platformfee = Vehicle_Ride_Payment["price_list"]["platform_fee"];
                                                        // additionaltime = Vehicle_Ride_Payment["price_list"]["addi_time"];
                                                        print(
                                                            "//////:-- ${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].finalPrice}");

                                                        parceltotal = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .price
                                                                .toString());
                                                        parcelFinaltotal = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .finalPrice
                                                                .toString());
                                                        parcelcoupontotal = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .couponAmount
                                                                .toString());
                                                        parceladditionaltotal = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .addiTimePrice
                                                                .toString());
                                                        parcelplatformfee = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .platformFee
                                                                .toString());
                                                        parceladditionaltime =
                                                            double.parse(
                                                                allRequestDataApiController
                                                                    .allRequestDataModelupcoming!
                                                                    .reuqestList![
                                                                        index]
                                                                    .addiTime
                                                                    .toString());
                                                        parcelwhthercharge = double.parse(
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .weatherPrice
                                                                .toString());

                                                        driver_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .dId
                                                                .toString();
                                                        request_id =
                                                            allRequestDataApiController
                                                                .allRequestDataModelupcoming!
                                                                .reuqestList![
                                                                    index]
                                                                .id
                                                                .toString();
                                                        driverimage =
                                                            Config.fullImageUrl(allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].profileImage.toString());

                                                        // cashId =allRequestDataApiController
                                                        //     .allRequestDataModelupcoming!.reuqestList![index].

                                                        print(
                                                            "'''''':--- ${parceltotal}");
                                                        print(
                                                            "'''''':--- ${parcelFinaltotal}");
                                                        print(
                                                            "'''''':--- ${parcelcoupontotal}");
                                                        print(
                                                            "'''''':--- ${parceladditionaltotal}");
                                                        print(
                                                            "'''''':--- ${parcelplatformfee}");
                                                        print(
                                                            "'''''':--- ${parceladditionaltime}");

                                                        print(
                                                            'Parcel ride completed screen ............................');

                                                        // RideCompletePaymentScreen disabled - redirect to home
                                                        Get.offAll(BottomNavBarScreen(selectvihical: false));

                                                        // Navigator.push(
                                                        //     context,
                                                        //     MaterialPageRoute(
                                                        //       builder: (context) => ParcelRideCompleteScreen(
                                                        //           // bookingType:
                                                        //           //     allRequestDataApiController
                                                        //           //             .allRequestDataModelupcoming!
                                                        //           //             .bookingType ??
                                                        //           //         "",
                                                        //           ),
                                                        //     ));
                                                      } else {
                                                        print("ELSE");
                                                      }
                                                    });

                                                    await Future.delayed(
                                                        Duration.zero);
                                                  } finally {
                                                    // TODO
                                                    setState(() {
                                                      _loadingStates[index] =
                                                          false;
                                                    });
                                                  }
                                                },
                                                child: isLoading
                                                    ? const Center(
                                                        child: PleaseWaitWidget(
                                                          textColor: Colors.black87,
                                                        ),
                                                      )
                                                    : Container(
                                                        margin: const EdgeInsets
                                                            .only(bottom: 16.0),
                                                        padding:
                                                            const EdgeInsets
                                                                .all(16.0),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: Colors.white,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                                      12.0),
                                                          boxShadow: [
                                                            BoxShadow(
                                                              color: Colors.grey
                                                                  .withOpacity(
                                                                      0.1),
                                                              spreadRadius: 1,
                                                              blurRadius: 5,
                                                              offset:
                                                                  const Offset(
                                                                      0, 3),
                                                            ),
                                                          ],
                                                        ),
                                                        child: Column(
                                                          children: [
                                                            Row(
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .spaceBetween,
                                                              children: [
                                                                Text(
                                                                  '#${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].id}',
                                                                  style:
                                                                      GoogleFonts
                                                                          .roboto(
                                                                    fontSize:
                                                                        18.0,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                    color: Colors
                                                                        .black,
                                                                  ),
                                                                ),
                                                                // Container(
                                                                //   padding:
                                                                //       const EdgeInsets
                                                                //           .symmetric(
                                                                //           horizontal:
                                                                //               12,
                                                                //           vertical:
                                                                //               8),
                                                                //   decoration:
                                                                //       BoxDecoration(
                                                                //     color:
                                                                //         Colors.green,
                                                                //     borderRadius:
                                                                //         BorderRadius
                                                                //             .circular(
                                                                //                 30),
                                                                //   ),
                                                                //   child: Row(
                                                                //     children: [
                                                                //       Image.asset(
                                                                //         'assets/images/SealCheck.png',
                                                                //         color: Colors
                                                                //             .white,
                                                                //         height: 16,
                                                                //         width: 16,
                                                                //       ),
                                                                //       const SizedBox(
                                                                //           width: 8),
                                                                //       Text(
                                                                //         'InProgress'
                                                                //             ,
                                                                //         style:
                                                                //             GoogleFonts
                                                                //                 .roboto(
                                                                //           color: Colors
                                                                //               .white,
                                                                //           fontWeight:
                                                                //               FontWeight
                                                                //                   .bold,
                                                                //           fontSize:
                                                                //               16,
                                                                //         ),
                                                                //       ),
                                                                //     ],
                                                                //   ),
                                                                // ),
                                                              ],
                                                            ),
                                                            SizedBox(
                                                              height: 16,
                                                            ),
                                                            Row(
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .spaceBetween,
                                                              children: [
                                                                if (allRequestDataApiController
                                                                        .allRequestDataModelupcoming!
                                                                        .reuqestList?[
                                                                            index]
                                                                        .vehicleImage !=
                                                                    null)
                                                                  Row(
                                                                    children: [
                                                                      ClipOval(
                                                                        child: Image
                                                                            .network(
                                                                          Config.fullImageUrl(allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].vehicleImage),
                                                                          fit: BoxFit
                                                                              .cover,
                                                                          height:
                                                                              32,
                                                                          width:
                                                                              36,
                                                                          errorBuilder: (context,
                                                                              error,
                                                                              stackTrace) {
                                                                            return Image.asset(
                                                                              'assets/images/Motorcycle.png',
                                                                              height: 32,
                                                                              width: 36,
                                                                              fit: BoxFit.cover,
                                                                            );
                                                                          },
                                                                        ),
                                                                      ),
                                                                      const SizedBox(
                                                                          width:
                                                                              8.0),
                                                                      Text(
                                                                        '${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].vehicleName}',
                                                                        style: GoogleFonts
                                                                            .roboto(
                                                                          fontSize:
                                                                              15.0,
                                                                          fontWeight:
                                                                              FontWeight.bold,
                                                                          color:
                                                                              Colors.black,
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                Row(
                                                                  children: [
                                                                    allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].startTime ==
                                                                            ""
                                                                        ? SizedBox()
                                                                        : Text(
                                                                            "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].startTime.toString().split(",").first}, ${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].startTime.toString().split(",").last}",
                                                                            style:
                                                                                GoogleFonts.roboto(color: notifier.textColor),
                                                                          )
                                                                  ],
                                                                ),
                                                              ],
                                                            ),
                                                            SizedBox(
                                                              height: 16,
                                                            ),
                                                            // Trip Details and Payment Info
                                                            Row(
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .spaceBetween,
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .start,
                                                              children: [
                                                                Text(
                                                                  'Trip Details',
                                                                  style:
                                                                      GoogleFonts
                                                                          .roboto(
                                                                    fontSize:
                                                                        16.0,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                  ),
                                                                ),
                                                                Column(
                                                                  crossAxisAlignment:
                                                                      CrossAxisAlignment
                                                                          .end,
                                                                  children: [
                                                                    Text(
                                                                      '${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].pName} ${currencyy}${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].price}',
                                                                      style: GoogleFonts
                                                                          .roboto(
                                                                        fontSize:
                                                                            16,
                                                                        fontWeight:
                                                                            FontWeight.w900,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ],
                                                            ),
                                                            // Row(
                                                            //   children: [
                                                            //     Text(
                                                            //       "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].mRole}",
                                                            //       style: GoogleFonts.roboto(
                                                            //           color: notifier
                                                            //               .textColor),
                                                            //     ),
                                                            //     const SizedBox(
                                                            //       width: 10,
                                                            //     ),
                                                            //     Container(
                                                            //       height: 5,
                                                            //       width: 5,
                                                            //       decoration:
                                                            //           const BoxDecoration(
                                                            //         color:
                                                            //             Colors.grey,
                                                            //         shape: BoxShape
                                                            //             .circle,
                                                            //       ),
                                                            //     ),
                                                            //     const SizedBox(
                                                            //       width: 10,
                                                            //     ),
                                                            //     Text(
                                                            //       "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].vehicleName}",
                                                            //       style: GoogleFonts.roboto(
                                                            //           color: notifier
                                                            //               .textColor),
                                                            //     ),
                                                            //     const Spacer(),
                                                            //     Text(
                                                            //       "${currencyy}${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].price}",
                                                            //       style: GoogleFonts.roboto(
                                                            //           color: notifier
                                                            //               .textColor,
                                                            //           fontSize: 18),
                                                            //     )
                                                            //   ],
                                                            // ),
                                                            // Row(
                                                            //   children: [
                                                            //     allRequestDataApiController
                                                            //                 .allRequestDataModelupcoming!
                                                            //                 .reuqestList![
                                                            //                     index]
                                                            //                 .startTime ==
                                                            //             ""
                                                            //         ? SizedBox()
                                                            //         : Text(
                                                            //             "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].startTime.toString().split(",").first}, ${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].startTime.toString().split(",").last}",
                                                            //             style: GoogleFonts
                                                            //                 .roboto(
                                                            //                     color:
                                                            //                         notifier.textColor),
                                                            //           ),
                                                            //     const Spacer(),
                                                            //     Text(
                                                            //       "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].pName}",
                                                            //       style: GoogleFonts.roboto(
                                                            //           color: notifier
                                                            //               .textColor),
                                                            //     ),
                                                            //   ],
                                                            // ),
                                                            const SizedBox(
                                                              height: 10,
                                                            ),
                                                            ListTile(
                                                              // isThreeLine: true,
                                                              contentPadding:
                                                                  EdgeInsets
                                                                      .zero,
                                                              leading: Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .only(
                                                                        top:
                                                                            8.0),
                                                                child:
                                                                    Container(
                                                                  height: 22,
                                                                  width: 22,
                                                                  decoration: BoxDecoration(
                                                                      color: Colors
                                                                          .green
                                                                          .withOpacity(
                                                                              0.2),
                                                                      shape: BoxShape
                                                                          .circle),
                                                                  child:
                                                                      Padding(
                                                                    padding:
                                                                        const EdgeInsets
                                                                            .all(
                                                                            6),
                                                                    child:
                                                                        Container(
                                                                      // height: 10,
                                                                      // width: 10,
                                                                      decoration: const BoxDecoration(
                                                                          color: Colors
                                                                              .green,
                                                                          shape:
                                                                              BoxShape.circle),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                              title: Transform
                                                                  .translate(
                                                                      offset:
                                                                          const Offset(
                                                                              -20,
                                                                              0),
                                                                      child:
                                                                          Text(
                                                                        "Pickup"
                                                                            .tr,
                                                                        style: GoogleFonts.roboto(
                                                                            color:
                                                                                Colors.green),
                                                                      )),
                                                              subtitle: Transform
                                                                  .translate(
                                                                      offset:
                                                                          const Offset(
                                                                              -20,
                                                                              0),
                                                                      child:
                                                                          Text(
                                                                        "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].pickup!.title}",
                                                                        style: GoogleFonts.roboto(
                                                                            color:
                                                                                notifier.textColor,
                                                                            fontSize: 16),
                                                                        maxLines:
                                                                            1,
                                                                      )),
                                                            ),
                                                            ListTile(
                                                              // isThreeLine: true,
                                                              contentPadding:
                                                                  EdgeInsets
                                                                      .zero,
                                                              leading: Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .only(
                                                                        top:
                                                                            8.0),
                                                                child:
                                                                    Container(
                                                                  height: 22,
                                                                  width: 22,
                                                                  decoration: BoxDecoration(
                                                                      color: Colors
                                                                          .red
                                                                          .withOpacity(
                                                                              0.2),
                                                                      shape: BoxShape
                                                                          .circle),
                                                                  child:
                                                                      Padding(
                                                                    padding:
                                                                        const EdgeInsets
                                                                            .all(
                                                                            6),
                                                                    child:
                                                                        Container(
                                                                      // height: 10,
                                                                      // width: 10,
                                                                      decoration: const BoxDecoration(
                                                                          color: Colors
                                                                              .red,
                                                                          shape:
                                                                              BoxShape.circle),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                              title: Transform
                                                                  .translate(
                                                                      offset:
                                                                          const Offset(
                                                                              -20,
                                                                              0),
                                                                      child:
                                                                          Text(
                                                                        "Destination"
                                                                            .tr,
                                                                        style: GoogleFonts.roboto(
                                                                            color:
                                                                                Colors.red),
                                                                      )),
                                                              subtitle: Transform
                                                                  .translate(
                                                                      offset:
                                                                          Offset(
                                                                              -20,
                                                                              0),
                                                                      child:
                                                                          Text(
                                                                        "${allRequestDataApiController.allRequestDataModelupcoming!.reuqestList![index].drop!.title}",
                                                                        style: GoogleFonts.roboto(
                                                                            color:
                                                                                notifier.textColor,
                                                                            fontSize: 16),
                                                                        maxLines:
                                                                            2,
                                                                      )),
                                                            ),
                                                            const SizedBox(
                                                              height: 10,
                                                            ),
                                                            // Row(
                                                            //   crossAxisAlignment: CrossAxisAlignment.center,
                                                            //   mainAxisAlignment: MainAxisAlignment.center,
                                                            //   children: [
                                                            //     Icon(Icons.person,color: theamcolore,),
                                                            //     const SizedBox(width: 10,),
                                                            //     const Text("Driver arrived in",style: GoogleFonts.roboto(color: Colors.black,fontSize: 18),),
                                                            //     Text(" 15 mins",style: GoogleFonts.roboto(color: theamcolore,fontSize: 18),),
                                                            //   ],
                                                            // )
                                                            Row(
                                                              children: [
                                                                Text(
                                                                  "View Details",
                                                                  style: GoogleFonts.roboto(
                                                                      color: AppTheme
                                                                          .appColor,
                                                                      fontSize:
                                                                          16,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w700),
                                                                ),
                                                                const SizedBox(
                                                                  width: 8,
                                                                ),
                                                                Icon(
                                                                  Icons
                                                                      .arrow_forward,
                                                                  color: AppTheme
                                                                      .appColor,
                                                                )
                                                              ],
                                                            )
                                                          ],
                                                        ),
                                                      ),
                                              );
                                            }),
                                    allRequestDataApiController
                                            .allRequestDataModelcompleted!
                                            .reuqestList!
                                            .isEmpty
                                        ? _buildEmptyState(
                                            title: "No Completed Rides",
                                            subtitle:
                                                "You haven't completed any rides yet.\nYour ride history will appear here.",
                                            icon: Icons.check_circle_outline,
                                            iconColor: Colors.green,
                                          )
                                        : ListView.separated(
                                            separatorBuilder: (context, index) {
                                              return const SizedBox(height: 0);
                                            },
                                            shrinkWrap: true,
                                            scrollDirection: Axis.vertical,
                                            itemCount: allRequestDataApiController
                                                .allRequestDataModelcompleted!
                                                .reuqestList!
                                                .length,
                                            itemBuilder: (BuildContext context,
                                                int index) {
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                    top: 0),
                                                child: InkWell(
                                                  onTap: () {
                                                    driver_id =
                                                        allRequestDataApiController
                                                            .allRequestDataModelcompleted!
                                                            .reuqestList![index]
                                                            .dId
                                                            .toString();
                                                    ridecompleterequestid =
                                                        allRequestDataApiController
                                                            .allRequestDataModelcompleted!
                                                            .reuqestList![index]
                                                            .id
                                                            .toString();
                                                    driverimage =
                                                        Config.fullImageUrl(allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].profileImage.toString());
                                                    Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (context) =>
                                                              MyRideDetailScreen(
                                                            request_id:
                                                                "${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].id}",
                                                            status: "complete",
                                                          ),
                                                        ));
                                                  },
                                                  child: Container(
                                                    margin:
                                                        const EdgeInsets.only(
                                                            bottom: 16.0),
                                                    padding:
                                                        const EdgeInsets.all(
                                                            16.0),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12.0),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors.grey
                                                              .withOpacity(0.1),
                                                          spreadRadius: 1,
                                                          blurRadius: 5,
                                                          offset: const Offset(
                                                              0, 3),
                                                        ),
                                                      ],
                                                    ),
                                                    child: Column(
                                                      children: [
                                                        Row(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .spaceBetween,
                                                          children: [
                                                            Text(
                                                              '#${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].id}',
                                                              style: GoogleFonts
                                                                  .roboto(
                                                                fontSize: 18.0,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: Colors
                                                                    .black,
                                                              ),
                                                            ),
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          12,
                                                                      vertical:
                                                                          8),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: Colors
                                                                    .green,
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            30),
                                                              ),
                                                              child: Row(
                                                                children: [
                                                                  Image.asset(
                                                                    'assets/images/SealCheck.png',
                                                                    color: Colors
                                                                        .white,
                                                                    height: 16,
                                                                    width: 16,
                                                                  ),
                                                                  const SizedBox(
                                                                      width: 8),
                                                                  Text(
                                                                    'Completed',
                                                                    style: GoogleFonts
                                                                        .roboto(
                                                                      color: Colors
                                                                          .white,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .bold,
                                                                      fontSize:
                                                                          16,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        SizedBox(
                                                          height: 16,
                                                        ),
                                                        Row(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .spaceBetween,
                                                          children: [
                                                            Row(
                                                              children: [
                                                                ClipOval(
                                                                  child: Image
                                                                      .network(
                                                                    Config.fullImageUrl(allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].vehicleImage),
                                                                    fit: BoxFit
                                                                        .cover,
                                                                    height: 32,
                                                                    width: 37,
                                                                    errorBuilder:
                                                                        (context,
                                                                            error,
                                                                            stackTrace) {
                                                                      return Image
                                                                          .asset(
                                                                        'assets/images/Motorcycle.png',
                                                                        fit: BoxFit
                                                                            .cover,
                                                                      );
                                                                    },
                                                                  ),
                                                                ),
                                                                // Image.asset(
                                                                //   'assets/images/bike.png',
                                                                //   height: 32,
                                                                //   width: 37,
                                                                //   fit: BoxFit
                                                                //       .contain,
                                                                // ),
                                                                const SizedBox(
                                                                    width: 8.0),
                                                                Text(
                                                                  '${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].vehicleName}',
                                                                  style:
                                                                      GoogleFonts
                                                                          .roboto(
                                                                    fontSize:
                                                                        15.0,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                    color: Colors
                                                                        .black,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                            Text(
                                                              "${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].startTime.toString().split(",").first}, ${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].startTime.toString().split(",").last}",
                                                              style: GoogleFonts.roboto(
                                                                  color: notifier
                                                                      .textColor),
                                                            ),
                                                          ],
                                                        ),
                                                        SizedBox(
                                                          height: 16,
                                                        ),
                                                        // Trip Details and Payment Info
                                                        Row(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .spaceBetween,
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              'Trip Details',
                                                              style: GoogleFonts
                                                                  .roboto(
                                                                fontSize: 16.0,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                            ),
                                                            Row(
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .end,
                                                              children: [
                                                                allRequestDataApiController
                                                                            .allRequestDataModelcompleted!
                                                                            .reuqestList![
                                                                                index]
                                                                            .walletPrice ==
                                                                        0
                                                                    ? Text(
                                                                        "${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].pName}",
                                                                        style: GoogleFonts
                                                                            .roboto(
                                                                          fontSize:
                                                                              16,
                                                                          fontWeight:
                                                                              FontWeight.w900,
                                                                        ),
                                                                      )
                                                                    : allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].paidAmount ==
                                                                            0
                                                                        ? Text(
                                                                            "Wallet".tr,
                                                                            style:
                                                                                GoogleFonts.roboto(
                                                                              fontSize: 16,
                                                                              fontWeight: FontWeight.w900,
                                                                            ),
                                                                          )
                                                                        : Text(
                                                                            "Wallet + ${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].pName}",
                                                                            style:
                                                                                GoogleFonts.roboto(
                                                                              fontSize: 16,
                                                                              fontWeight: FontWeight.w900,
                                                                            ),
                                                                          ),
                                                                Text(
                                                                  ' ${currencyy}${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].finalPrice}',
                                                                  style:
                                                                      GoogleFonts
                                                                          .roboto(
                                                                    fontSize:
                                                                        16,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w900,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ],
                                                        ),
                                                        // Row(
                                                        //   children: [
                                                        //     Text(
                                                        //       "${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].mRole}",
                                                        //       style: GoogleFonts.roboto(
                                                        //           color: notifier
                                                        //               .textColor),
                                                        //     ),
                                                        //     const SizedBox(
                                                        //       width: 10,
                                                        //     ),
                                                        //     Container(
                                                        //       height: 5,
                                                        //       width: 5,
                                                        //       decoration:
                                                        //           const BoxDecoration(
                                                        //         color: Colors
                                                        //             .grey,
                                                        //         shape: BoxShape
                                                        //             .circle,
                                                        //       ),
                                                        //     ),
                                                        //     const SizedBox(
                                                        //       width: 10,
                                                        //     ),
                                                        //     Text(
                                                        //       "${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].vehicleName}",
                                                        //       style: GoogleFonts.roboto(
                                                        //           color: notifier
                                                        //               .textColor),
                                                        //     ),
                                                        //     const Spacer(),
                                                        //     Text(
                                                        //       "${currencyy}${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].finalPrice}",
                                                        //       style: GoogleFonts.roboto(
                                                        //           color: notifier
                                                        //               .textColor,
                                                        //           fontSize:
                                                        //               18),
                                                        //     )
                                                        //   ],
                                                        // ),
                                                        // Row(
                                                        //   children: [
                                                        //     Text(
                                                        //       "${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].startTime.toString().split(",").first}, ${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].startTime.toString().split(",").last}",
                                                        //       style: GoogleFonts.roboto(
                                                        //           color: notifier
                                                        //               .textColor),
                                                        //     ),
                                                        //     // const Text("18/11/2024, 10:24 AM"),
                                                        //     const Spacer(),
                                                        //     allRequestDataApiController
                                                        //                 .allRequestDataModelcompleted!
                                                        //                 .reuqestList![
                                                        //                     index]
                                                        //                 .walletPrice ==
                                                        //             0
                                                        //         ? Text(
                                                        //             "${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].pName}",
                                                        //             style: GoogleFonts
                                                        //                 .roboto(
                                                        //                     color:
                                                        //                         notifier.textColor),
                                                        //           )
                                                        //         : allRequestDataApiController
                                                        //                     .allRequestDataModelcompleted!
                                                        //                     .reuqestList![index]
                                                        //                     .paidAmount ==
                                                        //                 0
                                                        //             ? Text(
                                                        //                 "Wallet"
                                                        //                     .tr,
                                                        //                 style: GoogleFonts.roboto(
                                                        //                     color:
                                                        //                         notifier.textColor),
                                                        //               )
                                                        //             : Text(
                                                        //                 "Wallet + ${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].pName}",
                                                        //                 style: GoogleFonts.roboto(
                                                        //                     color:
                                                        //                         notifier.textColor),
                                                        //               )
                                                        //   ],
                                                        // ),
                                                        const SizedBox(
                                                          height: 10,
                                                        ),
                                                        ListTile(
                                                          // isThreeLine: true,
                                                          contentPadding:
                                                              EdgeInsets.zero,
                                                          leading: Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .only(
                                                                    top: 8.0),
                                                            child: Container(
                                                              height: 22,
                                                              width: 22,
                                                              decoration: BoxDecoration(
                                                                  color: Colors
                                                                      .green
                                                                      .withOpacity(
                                                                          0.2),
                                                                  shape: BoxShape
                                                                      .circle),
                                                              child: Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(6),
                                                                child:
                                                                    Container(
                                                                  // height: 10,
                                                                  // width: 10,
                                                                  decoration: const BoxDecoration(
                                                                      color: Colors
                                                                          .green,
                                                                      shape: BoxShape
                                                                          .circle),
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          title: Transform
                                                              .translate(
                                                                  offset:
                                                                      const Offset(
                                                                          -20,
                                                                          0),
                                                                  child: Text(
                                                                    "Pickup from"
                                                                        .tr,
                                                                    style: GoogleFonts
                                                                        .roboto(
                                                                            color:
                                                                                Colors.green),
                                                                  )),
                                                          subtitle: Transform
                                                              .translate(
                                                                  offset:
                                                                      const Offset(
                                                                          -20,
                                                                          0),
                                                                  child: Text(
                                                                    "${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].pickup!.title}",
                                                                    style: GoogleFonts.roboto(
                                                                        color: notifier
                                                                            .textColor,
                                                                        fontSize:
                                                                            16),
                                                                    maxLines: 1,
                                                                  )),
                                                        ),
                                                        ListTile(
                                                          // isThreeLine: true,
                                                          contentPadding:
                                                              EdgeInsets.zero,
                                                          leading: Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .only(
                                                                    top: 8.0),
                                                            child: Container(
                                                              height: 22,
                                                              width: 22,
                                                              decoration: BoxDecoration(
                                                                  color: Colors
                                                                      .red
                                                                      .withOpacity(
                                                                          0.2),
                                                                  shape: BoxShape
                                                                      .circle),
                                                              child: Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(6),
                                                                child:
                                                                    Container(
                                                                  // height: 10,
                                                                  // width: 10,
                                                                  decoration: const BoxDecoration(
                                                                      color: Colors
                                                                          .red,
                                                                      shape: BoxShape
                                                                          .circle),
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          title: Transform
                                                              .translate(
                                                                  offset:
                                                                      const Offset(
                                                                          -20,
                                                                          0),
                                                                  child: Text(
                                                                    "Drop to"
                                                                        .tr,
                                                                    style: GoogleFonts
                                                                        .roboto(
                                                                            color:
                                                                                Colors.red),
                                                                  )),
                                                          subtitle: Transform
                                                              .translate(
                                                                  offset:
                                                                      const Offset(
                                                                          -20,
                                                                          0),
                                                                  child: Text(
                                                                    "${allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].drop!.title}",
                                                                    style: GoogleFonts.roboto(
                                                                        color: notifier
                                                                            .textColor,
                                                                        fontSize:
                                                                            16),
                                                                    maxLines: 2,
                                                                  )),
                                                        ),
                                                        const SizedBox(
                                                          height: 10,
                                                        ),
                                                        Row(
                                                          children: [
                                                            Text(
                                                              "View Details",
                                                              style: GoogleFonts.roboto(
                                                                  color: AppTheme
                                                                      .appColor,
                                                                  fontSize: 16,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700),
                                                            ),
                                                            const SizedBox(
                                                              width: 8,
                                                            ),
                                                            Icon(
                                                              Icons
                                                                  .arrow_forward,
                                                              color: AppTheme
                                                                  .appColor,
                                                            )
                                                          ],
                                                        )
                                                        // Row(
                                                        //   crossAxisAlignment: CrossAxisAlignment.center,
                                                        //   mainAxisAlignment: MainAxisAlignment.center,
                                                        //   children: [
                                                        //     Icon(Icons.person,color: theamcolore,),
                                                        //     const SizedBox(width: 10,),
                                                        //     const Text("Driver arrived in",style: GoogleFonts.roboto(color: Colors.black,fontSize: 18),),
                                                        //     Text(" 15mins",style: GoogleFonts.roboto(color: theamcolore,fontSize: 18),),
                                                        //   ],
                                                        // )
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }),
                                    allRequestDataApiController
                                            .allRequestDataModelcancelled!
                                            .reuqestList!
                                            .isEmpty
                                        ? _buildEmptyState(
                                            title: "No Cancelled Rides",
                                            subtitle:
                                                "You don't have any cancelled rides.\nAll your cancelled rides will be shown here.",
                                            icon: Icons.cancel_outlined,
                                            iconColor: Colors.orange,
                                          )
                                        : ListView.separated(
                                            separatorBuilder: (context, index) {
                                              return const SizedBox(height: 0);
                                            },
                                            shrinkWrap: true,
                                            scrollDirection: Axis.vertical,
                                            itemCount: allRequestDataApiController
                                                .allRequestDataModelcancelled!
                                                .reuqestList!
                                                .length,
                                            itemBuilder: (BuildContext context,
                                                int index) {
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                    top: 0),
                                                child: InkWell(
                                                  onTap: () {
                                                    Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (context) =>
                                                              MyRideDetailScreen(
                                                            request_id:
                                                                "${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].id}",
                                                            status: "cancel",
                                                          ),
                                                        ));
                                                    print(
                                                        "***:-- ${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].id}");
                                                  },
                                                  child: Container(
                                                    margin:
                                                        const EdgeInsets.only(
                                                            bottom: 16.0),
                                                    padding:
                                                        const EdgeInsets.all(
                                                            16.0),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12.0),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors.grey
                                                              .withOpacity(0.1),
                                                          spreadRadius: 1,
                                                          blurRadius: 5,
                                                          offset: const Offset(
                                                              0, 3),
                                                        ),
                                                      ],
                                                    ),
                                                    child: Column(
                                                      children: [
                                                        Row(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .spaceBetween,
                                                          children: [
                                                            Text(
                                                              '#${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].id}',
                                                              style: GoogleFonts
                                                                  .roboto(
                                                                fontSize: 18.0,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: Colors
                                                                    .black,
                                                              ),
                                                            ),
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          12,
                                                                      vertical:
                                                                          8),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color:
                                                                    Colors.red,
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            30),
                                                              ),
                                                              child: Row(
                                                                children: [
                                                                  Icon(
                                                                    Icons
                                                                        .cancel_outlined,
                                                                    color: Colors
                                                                        .white,
                                                                    size: 24,
                                                                  ),
                                                                  const SizedBox(
                                                                      width: 8),
                                                                  Text(
                                                                    'Cancelled'
                                                                        .tr,
                                                                    style: GoogleFonts
                                                                        .roboto(
                                                                      color: Colors
                                                                          .white,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .bold,
                                                                      fontSize:
                                                                          16,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        SizedBox(
                                                          height: 16,
                                                        ),
                                                        Row(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .spaceBetween,
                                                          children: [
                                                            Row(
                                                              children: [
                                                                ClipOval(
                                                                  child: Image
                                                                      .network(
                                                                    Config.fullImageUrl(allRequestDataApiController.allRequestDataModelcompleted!.reuqestList![index].vehicleImage),
                                                                    fit: BoxFit
                                                                        .cover,
                                                                    height: 32,
                                                                    width: 37,
                                                                    errorBuilder:
                                                                        (context,
                                                                            error,
                                                                            stackTrace) {
                                                                      return Image
                                                                          .asset(
                                                                        'assets/images/Motorcycle.png',
                                                                        fit: BoxFit
                                                                            .cover,
                                                                      );
                                                                    },
                                                                  ),
                                                                ),
                                                                const SizedBox(
                                                                    width: 8.0),
                                                                Text(
                                                                  '${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].vehicleName}',
                                                                  style:
                                                                      GoogleFonts
                                                                          .roboto(
                                                                    fontSize:
                                                                        15.0,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                    color: Colors
                                                                        .black,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                            Row(
                                                              children: [
                                                                allRequestDataApiController
                                                                            .allRequestDataModelcancelled!
                                                                            .reuqestList![index]
                                                                            .startTime ==
                                                                        ""
                                                                    ? SizedBox()
                                                                    : Text(
                                                                        "${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].startTime.toString().split(",").first}, ${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].startTime.toString().split(",").last}",
                                                                        style: GoogleFonts.roboto(
                                                                            color:
                                                                                notifier.textColor),
                                                                      )
                                                              ],
                                                            ),
                                                          ],
                                                        ),
                                                        SizedBox(
                                                          height: 16,
                                                        ),
                                                        // Trip Details and Payment Info
                                                        Row(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .spaceBetween,
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              'Trip Details',
                                                              style: GoogleFonts
                                                                  .roboto(
                                                                fontSize: 16.0,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                            ),
                                                            Row(
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .end,
                                                              children: [
                                                                allRequestDataApiController
                                                                            .allRequestDataModelcancelled!
                                                                            .reuqestList![
                                                                                index]
                                                                            .walletPrice ==
                                                                        0
                                                                    ? Text(
                                                                        "${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].pName}",
                                                                        style: GoogleFonts
                                                                            .roboto(
                                                                          fontSize:
                                                                              16,
                                                                          fontWeight:
                                                                              FontWeight.w900,
                                                                        ),
                                                                      )
                                                                    : allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].paidAmount ==
                                                                            0
                                                                        ? Text(
                                                                            "Wallet".tr,
                                                                            style:
                                                                                GoogleFonts.roboto(
                                                                              fontSize: 16,
                                                                              fontWeight: FontWeight.w900,
                                                                            ),
                                                                          )
                                                                        : Text(
                                                                            "Wallet + ${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].pName}",
                                                                            style:
                                                                                GoogleFonts.roboto(
                                                                              fontSize: 16,
                                                                              fontWeight: FontWeight.w900,
                                                                            ),
                                                                          ),
                                                                Text(
                                                                  '${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].pName} ${currencyy}${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].price}',
                                                                  style:
                                                                      GoogleFonts
                                                                          .roboto(
                                                                    fontSize:
                                                                        16,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w900,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ],
                                                        ),
                                                        // Row(
                                                        //   children: [
                                                        //     Text(
                                                        //       "${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].mRole}",
                                                        //       style: GoogleFonts.roboto(
                                                        //           color: notifier
                                                        //               .textColor),
                                                        //     ),
                                                        //     const SizedBox(
                                                        //       width: 10,
                                                        //     ),
                                                        //     Container(
                                                        //       height: 5,
                                                        //       width: 5,
                                                        //       decoration:
                                                        //           const BoxDecoration(
                                                        //         color:
                                                        //             Colors.grey,
                                                        //         shape: BoxShape
                                                        //             .circle,
                                                        //       ),
                                                        //     ),
                                                        //     const SizedBox(
                                                        //       width: 10,
                                                        //     ),
                                                        //     Text(
                                                        //       "${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].vehicleName}",
                                                        //       style: GoogleFonts.roboto(
                                                        //           color: notifier
                                                        //               .textColor),
                                                        //     ),
                                                        //     const Spacer(),
                                                        //     Text(
                                                        //       "${currencyy}${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].price}",
                                                        //       style: GoogleFonts.roboto(
                                                        //           color: notifier
                                                        //               .textColor,
                                                        //           fontSize: 18),
                                                        //     ),
                                                        //   ],
                                                        // ),
                                                        // Row(
                                                        //   children: [
                                                        //     // const Text("18/11/2024, 10:24 AM"),
                                                        //     Text(
                                                        //       "${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].startTime.toString().split(",").first}, ${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].startTime.toString().split(",").last}",
                                                        //       style: GoogleFonts.roboto(
                                                        //           color: notifier
                                                        //               .textColor),
                                                        //     ),
                                                        //     const Spacer(),
                                                        //     allRequestDataApiController
                                                        //                 .allRequestDataModelcancelled!
                                                        //                 .reuqestList![
                                                        //                     index]
                                                        //                 .walletPrice ==
                                                        //             0
                                                        //         ? Text(
                                                        //             "${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].pName}",
                                                        //             style: GoogleFonts
                                                        //                 .roboto(
                                                        //                     color:
                                                        //                         notifier.textColor),
                                                        //           )
                                                        //         : allRequestDataApiController
                                                        //                     .allRequestDataModelcancelled!
                                                        //                     .reuqestList![index]
                                                        //                     .paidAmount ==
                                                        //                 0
                                                        //             ? Text(
                                                        //                 "Wallet"
                                                        //                     .tr,
                                                        //                 style: GoogleFonts.roboto(
                                                        //                     color:
                                                        //                         notifier.textColor),
                                                        //               )
                                                        //             : Text(
                                                        //                 "Wallet + ${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].pName}",
                                                        //                 style: GoogleFonts.roboto(
                                                        //                     color:
                                                        //                         notifier.textColor),
                                                        //               )

                                                        //     // Text("${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].pName}"),
                                                        //   ],
                                                        // ),
                                                        const SizedBox(
                                                          height: 10,
                                                        ),
                                                        ListTile(
                                                          // isThreeLine: true,
                                                          contentPadding:
                                                              EdgeInsets.zero,
                                                          leading: Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .only(
                                                                    top: 8.0),
                                                            child: Container(
                                                              height: 22,
                                                              width: 22,
                                                              decoration: BoxDecoration(
                                                                  color: Colors
                                                                      .green
                                                                      .withOpacity(
                                                                          0.2),
                                                                  shape: BoxShape
                                                                      .circle),
                                                              child: Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(6),
                                                                child:
                                                                    Container(
                                                                  // height: 10,
                                                                  // width: 10,
                                                                  decoration: const BoxDecoration(
                                                                      color: Colors
                                                                          .green,
                                                                      shape: BoxShape
                                                                          .circle),
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          title: Transform.translate(
                                                              offset:
                                                                  const Offset(
                                                                      -20, 0),
                                                              child: Text(
                                                                  "Pickup".tr,
                                                                  style: GoogleFonts
                                                                      .roboto(
                                                                          color:
                                                                              Colors.green))),
                                                          subtitle: Transform
                                                              .translate(
                                                                  offset:
                                                                      const Offset(
                                                                          -20,
                                                                          0),
                                                                  child: Text(
                                                                    "${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].pickup!.title}",
                                                                    style: GoogleFonts.roboto(
                                                                        color: notifier
                                                                            .textColor,
                                                                        fontSize:
                                                                            16),
                                                                    maxLines: 1,
                                                                  )),
                                                        ),
                                                        ListTile(
                                                          // isThreeLine: true,
                                                          contentPadding:
                                                              EdgeInsets.zero,
                                                          leading: Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .only(
                                                                    top: 8.0),
                                                            child: Container(
                                                              height: 22,
                                                              width: 22,
                                                              decoration: BoxDecoration(
                                                                  color: Colors
                                                                      .red
                                                                      .withOpacity(
                                                                          0.2),
                                                                  shape: BoxShape
                                                                      .circle),
                                                              child: Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(6),
                                                                child:
                                                                    Container(
                                                                  // height: 10,
                                                                  // width: 10,
                                                                  decoration: const BoxDecoration(
                                                                      color: Colors
                                                                          .red,
                                                                      shape: BoxShape
                                                                          .circle),
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          title: Transform
                                                              .translate(
                                                                  offset:
                                                                      const Offset(
                                                                          -20,
                                                                          0),
                                                                  child: Text(
                                                                    "Destination"
                                                                        .tr,
                                                                    style: GoogleFonts
                                                                        .roboto(
                                                                            color:
                                                                                Colors.red),
                                                                  )),
                                                          subtitle: Transform
                                                              .translate(
                                                                  offset:
                                                                      const Offset(
                                                                          -20,
                                                                          0),
                                                                  child: Text(
                                                                    "${allRequestDataApiController.allRequestDataModelcancelled!.reuqestList![index].drop!.title}",
                                                                    style: GoogleFonts.roboto(
                                                                        color: notifier
                                                                            .textColor,
                                                                        fontSize:
                                                                            16),
                                                                    maxLines: 2,
                                                                  )),
                                                        ),
                                                        const SizedBox(
                                                          height: 10,
                                                        ),
                                                        Row(
                                                          children: [
                                                            Text(
                                                              "View Details",
                                                              style: GoogleFonts.roboto(
                                                                  color: AppTheme
                                                                      .appColor,
                                                                  fontSize: 16,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700),
                                                            ),
                                                            const SizedBox(
                                                              width: 8,
                                                            ),
                                                            Icon(
                                                              Icons
                                                                  .arrow_forward,
                                                              color: AppTheme
                                                                  .appColor,
                                                            )
                                                          ],
                                                        )
                                                        // Row(
                                                        //   crossAxisAlignment: CrossAxisAlignment.center,
                                                        //   mainAxisAlignment: MainAxisAlignment.center,
                                                        //   children: [
                                                        //     Icon(Icons.person,color: theamcolore,),
                                                        //     const SizedBox(width: 10,),
                                                        //     const Text("Driver arrived in",style: GoogleFonts.roboto(color: Colors.black,fontSize: 18),),
                                                        //     Text(" 15 mins",style: GoogleFonts.roboto(color: theamcolore,fontSize: 18),),
                                                        //   ],
                                                        // )
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
        },
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: notifier.isDark ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: notifier.isDark ? Colors.grey[700]! : Colors.grey[100]!,
      child: Column(
        children: [
          // ---------------- TABBAR SHIMMER ----------------
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                // TAB 1
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 20,
                        width: 70,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 3,
                        width: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),

                // TAB 2
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 20,
                        width: 70,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 3,
                        width: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),

                // TAB 3
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 20,
                        width: 70,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 3,
                        width: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // --------------- LISTVIEW SHIMMER ----------------
          Expanded(
            child: ListView.builder(
              itemCount: 5,
              padding: const EdgeInsets.all(15),
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 100,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Container(
                            width: 60,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 80,
                            height: 14,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Container(
                            width: 80,
                            height: 14,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required String title,
    required String subtitle,
    required IconData icon,
    Color? iconColor,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: (iconColor ?? theamcolor).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 60,
                color: iconColor ?? theamcolor,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: GoogleFonts.roboto(
                color: notifier.textColor,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: GoogleFonts.roboto(
                fontSize: 15,
                color: notifier.textColor.withOpacity(0.6),
                fontWeight: FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theamcolor.withOpacity(0.1),
                    theamcolor.withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: theamcolor.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: theamcolor,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Book a ride to get started',
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      color: theamcolor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GoodsTransportationCard extends StatelessWidget {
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
                style: GoogleFonts.roboto(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                '12/07/2025  5:30 PM',
                style:
                    GoogleFonts.roboto(fontSize: 14, color: Colors.grey[600]),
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
                '2 wheeler',
                style: GoogleFonts.roboto(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(width: 5),
              Text(
                '( 20 kg )',
                style: GoogleFonts.roboto(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600]),
              ),
            ],
          ),
          SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Location Details',
                style: GoogleFonts.roboto(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(
                'Cash ₹70',
                style: GoogleFonts.roboto(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          SizedBox(height: 10),
          _buildLocationRow(
            isPickup: true,
            label: 'Pickup from',
            address: 'Shri Peddamma talli Devalayam, Hyderabad, Telangana',
          ),
          SizedBox(height: 10),
          _buildLocationRow(
            isPickup: false,
            label: 'Drop to',
            address: 'Madhapur metro station, madhapur, Telangana',
          ),
          SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () {
                // Handle view details
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View Details',
                    style: GoogleFonts.roboto(
                        color: AppTheme.appColor, fontWeight: FontWeight.bold),
                  ),
                  Icon(Icons.arrow_forward, color: AppTheme.appColor, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationRow({
    required bool isPickup,
    required String label,
    required String address,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.circle,
          color: isPickup ? Colors.green : Colors.red,
          size: 16,
        ),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.roboto(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 2),
              Text(
                address,
                style:
                    GoogleFonts.roboto(fontSize: 14, color: Colors.grey[700]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
