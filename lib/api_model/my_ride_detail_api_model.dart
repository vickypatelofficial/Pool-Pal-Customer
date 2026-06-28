// To parse this JSON data, do
//
//     final myRideDetailApiModel = myRideDetailApiModelFromJson(jsonString);

import 'dart:convert';
import 'package:poolpal/utills/safe_parser.dart';

MyRideDetailApiModel myRideDetailApiModelFromJson(String str) =>
    MyRideDetailApiModel.fromJson(json.decode(str));

String myRideDetailApiModelToJson(MyRideDetailApiModel data) =>
    json.encode(data.toJson());

class MyRideDetailApiModel {
  int? responseCode;
  bool? result;
  String? message;
  ReuqestList? reuqestList;

  MyRideDetailApiModel({
    this.responseCode,
    this.result,
    this.message,
    this.reuqestList,
  });

  factory MyRideDetailApiModel.fromJson(Map<String, dynamic> json) {
    // API may return Reuqest_list as a List or a Map — handle both
    final raw = json["Reuqest_list"];
    Map<String, dynamic>? listMap;
    if (raw is List && raw.isNotEmpty) {
      listMap = raw.first as Map<String, dynamic>;
    } else if (raw is Map<String, dynamic>) {
      listMap = raw;
    }

    return MyRideDetailApiModel(
      responseCode: SafeParser.toInt(json["ResponseCode"]),
      result: SafeParser.toBool(json["Result"]),
      message: SafeParser.toStr(json["message"]),
      reuqestList: listMap != null ? ReuqestList.fromJson(listMap) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "message": message,
        "Reuqest_list": reuqestList?.toJson(),
      };
}

class ReuqestList {
  int? id;
  String? cId;
  String? dId;
  num? price;
  num? finalPrice;
  num? paidAmount;
  num? couponAmount;
  num? addiTimePrice;
  num? platformFee;
  num? weatherPrice;
  num? walletPrice;
  num? rideGst;
  num? rideCgst;
  num? rideSgst;
  num? rideGstPercentage;
  num? userPlatformGst;
  num? userPlatformCgst;
  num? userPlatformSgst;
  num? userPlatformGstPercentage;
  String? invoiceUrl;
  String? status;
  num? totKm;
  num? totHour;
  num? totMinute;
  String? mRole;
  String? vehicleName;
  String? profileImage;
  String? vehicleImage;
  String? firstName;
  String? lastName;
  String? vehicleNumber;
  String? pImage;
  String? pName;
  int? reviewCheck;
  String? cTitle;
  int? addiTime;
  String? startTime;
  RunTime? runTime;
  Pickup? pickup;
  List<Pickup>? drop;
  dynamic tipPrice;
  PriceBreakdown? priceBreakdown;

  ReuqestList({
    this.id,
    this.cId,
    this.dId,
    this.price,
    this.finalPrice,
    this.paidAmount,
    this.couponAmount,
    this.addiTimePrice,
    this.platformFee,
    this.weatherPrice,
    this.walletPrice,
    this.rideGst,
    this.rideCgst,
    this.rideSgst,
    this.rideGstPercentage,
    this.userPlatformGst,
    this.userPlatformCgst,
    this.userPlatformSgst,
    this.userPlatformGstPercentage,
    this.invoiceUrl,
    this.status,
    this.totKm,
    this.totHour,
    this.totMinute,
    this.mRole,
    this.vehicleName,
    this.profileImage,
    this.vehicleImage,
    this.firstName,
    this.lastName,
    this.vehicleNumber,
    this.pImage,
    this.pName,
    this.reviewCheck,
    this.cTitle,
    this.addiTime,
    this.startTime,
    this.runTime,
    this.pickup,
    this.drop,
    this.tipPrice,
    this.priceBreakdown,
  });

  factory ReuqestList.fromJson(Map<String, dynamic> json) => ReuqestList(
        id: json["id"] != null ? SafeParser.toInt(json["id"]) : null,
        cId: SafeParser.toStr(json["c_id"]),
        dId: SafeParser.toStr(json["d_id"]),
        price: json["price"] != null ? SafeParser.toDouble(json["price"]) : null,
        tipPrice: json["tip_price"] != null ? SafeParser.toDouble(json["tip_price"]) : null,
        finalPrice: json["final_price"] != null ? SafeParser.toDouble(json["final_price"]) : null,
        paidAmount: json["paid_amount"] != null ? SafeParser.toDouble(json["paid_amount"]) : null,
        couponAmount: json["coupon_amount"] != null ? SafeParser.toDouble(json["coupon_amount"]) : null,
        addiTimePrice: json["addi_time_price"] != null ? SafeParser.toDouble(json["addi_time_price"]) : null,
        platformFee: json["platform_fee"] != null ? SafeParser.toDouble(json["platform_fee"]) : null,
        weatherPrice: json["weather_price"] != null ? SafeParser.toDouble(json["weather_price"]) : null,
        walletPrice: json["wallet_price"] != null ? SafeParser.toDouble(json["wallet_price"]) : null,
        rideGst: SafeParser.toDouble(json["price_breakdown"]?["ride_gst"]),
        rideCgst: SafeParser.toDouble(json["price_breakdown"]?["ride_cgst"]),
        rideSgst: SafeParser.toDouble(json["price_breakdown"]?["ride_sgst"]),
        rideGstPercentage: SafeParser.toDouble(json["price_breakdown"]?["ride_gst_percentage"]),
        userPlatformGst: SafeParser.toDouble(json["price_breakdown"]?["user_platform_gst"]),
        userPlatformCgst: SafeParser.toDouble(json["price_breakdown"]?["user_platform_cgst"]),
        userPlatformSgst: SafeParser.toDouble(json["price_breakdown"]?["user_platform_sgst"]),
        userPlatformGstPercentage: SafeParser.toDouble(json["price_breakdown"]?["user_platform_gst_percentage"]),
        invoiceUrl: json["invoice_url"]?.toString(),
        status: SafeParser.toStr(json["status"]),
        totKm: json["tot_km"] != null ? SafeParser.toDouble(json["tot_km"]) : null,
        totHour: json["tot_hour"] != null ? SafeParser.toDouble(json["tot_hour"]) : null,
        totMinute: json["tot_minute"] != null ? SafeParser.toDouble(json["tot_minute"]) : null,
        mRole: SafeParser.toStr(json["m_role"]),
        vehicleName: SafeParser.toStr(json["vehicle_name"]),
        profileImage: SafeParser.toStr(json["profile_image"]),
        vehicleImage: SafeParser.toStr(json["vehicle_image"]),
        firstName: SafeParser.toStr(json["first_name"]),
        lastName: SafeParser.toStr(json["last_name"]),
        vehicleNumber: SafeParser.toStr(json["vehicle_number"]),
        pImage: SafeParser.toStr(json["p_image"]),
        pName: SafeParser.toStr(json["p_name"]),
        reviewCheck: json["review_check"] != null ? SafeParser.toInt(json["review_check"]) : null,
        cTitle: SafeParser.toStr(json["c_title"]),
        addiTime: json["addi_time"] != null ? SafeParser.toInt(json["addi_time"]) : null,
        startTime: SafeParser.toStr(json["start_time"]),
        runTime: json["run_time"] != null ? RunTime.fromJson(json["run_time"]) : null,
        pickup: json["pickup"] != null ? Pickup.fromJson(json["pickup"]) : null,
        drop: SafeParser.toList(json["drop"])
            .map((x) => Pickup.fromJson(x as Map<String, dynamic>))
            .toList(),
        priceBreakdown: json["price_breakdown"] != null
            ? PriceBreakdown.fromJson(
                json["price_breakdown"] as Map<String, dynamic>)
            : null,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "c_id": cId,
        "d_id": dId,
        "price": price,
        "final_price": finalPrice,
        "paid_amount": paidAmount,
        "coupon_amount": couponAmount,
        "addi_time_price": addiTimePrice,
        "platform_fee": platformFee,
        "weather_price": weatherPrice,
        "wallet_price": walletPrice,
        "ride_gst": rideGst,
        "user_platform_gst": userPlatformGst,
        "status": status,
        "tot_km": totKm,
        "tot_hour": totHour,
        "tot_minute": totMinute,
        "m_role": mRole,
        "vehicle_name": vehicleName,
        "profile_image": profileImage,
        "vehicle_image": vehicleImage,
        "first_name": firstName,
        "last_name": lastName,
        "vehicle_number": vehicleNumber,
        "p_image": pImage,
        "p_name": pName,
        "review_check": reviewCheck,
        "c_title": cTitle,
        "addi_time": addiTime,
        "start_time": startTime,
        "run_time": runTime?.toJson(),
        "pickup": pickup?.toJson(),
        "drop": drop == null
            ? []
            : List<dynamic>.from(drop!.map((x) => x.toJson())),
        "price_breakdown": priceBreakdown?.toJson(),
      };
}

class PriceBreakdown {
  num? basePrice;
  num? platformFee;
  num? couponDiscount;
  num? additionalTimeCharge;
  num? weatherCharge;
  num? tip;
  num? walletUsed;
  num? total;
  num? paid;
  num? rideGst;
  num? rideCgst;
  num? rideSgst;
  num? userPlatformGst;
  num? userPlatformCgst;
  num? userPlatformSgst;
  num? driverPlatformGst;
  num? rideGstPercentage;
  num? userPlatformGstPercentage;
  num? driverPlatformGstPercentage;
  num? driverReceives;
  num? customerPays;

  PriceBreakdown({
    this.basePrice,
    this.platformFee,
    this.couponDiscount,
    this.additionalTimeCharge,
    this.weatherCharge,
    this.tip,
    this.walletUsed,
    this.total,
    this.paid,
    this.rideGst,
    this.rideCgst,
    this.rideSgst,
    this.userPlatformGst,
    this.userPlatformCgst,
    this.userPlatformSgst,
    this.driverPlatformGst,
    this.rideGstPercentage,
    this.userPlatformGstPercentage,
    this.driverPlatformGstPercentage,
    this.driverReceives,
    this.customerPays,
  });

  factory PriceBreakdown.fromJson(Map<String, dynamic> json) => PriceBreakdown(
        basePrice: SafeParser.toDouble(json["base_price"]),
        platformFee: SafeParser.toDouble(json["platform_fee"]),
        couponDiscount: SafeParser.toDouble(json["coupon_discount"]),
        additionalTimeCharge:
            SafeParser.toDouble(json["additional_time_charge"]),
        weatherCharge: SafeParser.toDouble(json["weather_charge"]),
        tip: SafeParser.toDouble(json["tip"]),
        walletUsed: SafeParser.toDouble(json["wallet_used"]),
        total: SafeParser.toDouble(json["total"]),
        paid: SafeParser.toDouble(json["paid"]),
        rideGst: SafeParser.toDouble(json["ride_gst"]),
        rideCgst: SafeParser.toDouble(json["ride_cgst"]),
        rideSgst: SafeParser.toDouble(json["ride_sgst"]),
        userPlatformGst: SafeParser.toDouble(json["user_platform_gst"]),
        userPlatformCgst: SafeParser.toDouble(json["user_platform_cgst"]),
        userPlatformSgst: SafeParser.toDouble(json["user_platform_sgst"]),
        driverPlatformGst: SafeParser.toDouble(json["driver_platform_gst"]),
        rideGstPercentage: SafeParser.toDouble(json["ride_gst_percentage"]),
        userPlatformGstPercentage:
            SafeParser.toDouble(json["user_platform_gst_percentage"]),
        driverPlatformGstPercentage:
            SafeParser.toDouble(json["driver_platform_gst_percentage"]),
        driverReceives: SafeParser.toDouble(json["driver_receives"]),
        customerPays: SafeParser.toDouble(json["customer_pays"]),
      );

  Map<String, dynamic> toJson() => {
        "base_price": basePrice,
        "platform_fee": platformFee,
        "coupon_discount": couponDiscount,
        "additional_time_charge": additionalTimeCharge,
        "weather_charge": weatherCharge,
        "tip": tip,
        "wallet_used": walletUsed,
        "total": total,
        "paid": paid,
        "ride_gst": rideGst,
        "user_platform_gst": userPlatformGst,
        "driver_platform_gst": driverPlatformGst,
        "ride_gst_percentage": rideGstPercentage,
        "user_platform_gst_percentage": userPlatformGstPercentage,
        "driver_platform_gst_percentage": driverPlatformGstPercentage,
        "driver_receives": driverReceives,
        "customer_pays": customerPays,
      };
}

class Pickup {
  String? title;
  String? subtitle;
  String? latitude;
  String? longitude;

  Pickup({
    this.title,
    this.subtitle,
    this.latitude,
    this.longitude,
  });

  factory Pickup.fromJson(Map<String, dynamic> json) => Pickup(
        title: SafeParser.toStr(json["title"]),
        subtitle: SafeParser.toStr(json["subtitle"]),
        latitude: SafeParser.toStr(json["latitude"]),
        longitude: SafeParser.toStr(json["longitude"]),
      );

  Map<String, dynamic> toJson() => {
        "title": title,
        "subtitle": subtitle,
        "latitude": latitude,
        "longitude": longitude,
      };
}

class RunTime {
  int? hour;
  int? minute;
  int? second;
  int? status;

  RunTime({
    this.hour,
    this.minute,
    this.second,
    this.status,
  });

  factory RunTime.fromJson(Map<String, dynamic> json) => RunTime(
        hour: json["hour"] != null ? SafeParser.toInt(json["hour"]) : null,
        minute: json["minute"] != null ? SafeParser.toInt(json["minute"]) : null,
        second: json["second"] != null ? SafeParser.toInt(json["second"]) : null,
        status: json["status"] != null ? SafeParser.toInt(json["status"]) : null,
      );

  Map<String, dynamic> toJson() => {
        "hour": hour,
        "minute": minute,
        "second": second,
        "status": status,
      };
}
