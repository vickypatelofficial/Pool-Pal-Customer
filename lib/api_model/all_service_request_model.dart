import 'dart:convert';
import 'package:poolpal/utills/safe_parser.dart';

AllServiceRequestModel allServiceRequestModelFromJson(String str) =>
    AllServiceRequestModel.fromJson(json.decode(str));

class AllServiceRequestModel {
  int? responseCode;
  bool? result;
  String? message;
  int? driverWaitTime;
  String? bookingType;
  List<RequestList>? requestList;

  AllServiceRequestModel({
    this.responseCode,
    this.result,
    this.message,
    this.driverWaitTime,
    this.bookingType,
    this.requestList,
  });

  factory AllServiceRequestModel.fromJson(Map<String, dynamic> json) {
    return AllServiceRequestModel(
      responseCode: SafeParser.toInt(json["ResponseCode"]),
      result: SafeParser.toBool(json["Result"]),
      message: SafeParser.toStr(json["message"]),
      driverWaitTime: SafeParser.toInt(json["driver_wait_time"]),
      bookingType: SafeParser.toStr(json["booking_type"]),
      requestList: SafeParser.toList(json["Reuqest_list"])
          .map((e) => RequestList.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}


class RequestList {
  int? id;
  String? dId;
  double? price;
  String? status;
  double? finalPrice;
  double? paidAmount;
  double? couponAmount;
  double? addiTimePrice;
  double? platformFee;
  double? weatherPrice;
  double? walletPrice;
  int? totHour;
  int? totMinute;
  String? totKm;
  String? mRole;
  String? reqId;
  String? vehicleName;
  String? pName;
  String? profileImage;
  String? vehicleImage;
  String? firstName;
  String? lastName;
  String? primaryCcode;
  String? primaryPhoneNo;
  String? language;
  String? vehicleNumber;
  String? carColor;
  String? latitude;
  String? longitude;
  String? mapImg;
  int? totReview;
  int? avgStar;
  String? invoiceUrl;
  List<int>? driverIdList;
  String? otp;
  dynamic driverDistance;
  dynamic driverDuration;
  dynamic driverEta;
  dynamic driverEtaMinutes;
  int? addiTime;
  String? startTime;
  int? totDrop;
  RunTime? runTime;
  Pickup? pickup;
  Drop? drop;
  List<dynamic>? dropList;

  RequestList({
    this.id,
    this.dId,
    this.price,
    this.status,
    this.finalPrice,
    this.paidAmount,
    this.couponAmount,
    this.addiTimePrice,
    this.platformFee,
    this.weatherPrice,
    this.walletPrice,
    this.totHour,
    this.totMinute,
    this.totKm,
    this.mRole,
    this.reqId,
    this.vehicleName,
    this.pName,
    this.profileImage,
    this.vehicleImage,
    this.firstName,
    this.lastName,
    this.primaryCcode,
    this.primaryPhoneNo,
    this.language,
    this.vehicleNumber,
    this.carColor,
    this.latitude,
    this.longitude,
    this.mapImg,
    this.totReview,
    this.avgStar,
    this.invoiceUrl,
    this.driverIdList,
    this.otp,
    this.driverDistance,
    this.driverDuration,
    this.driverEta,
    this.driverEtaMinutes,
    this.addiTime,
    this.startTime,
    this.totDrop,
    this.runTime,
    this.pickup,
    this.drop,
    this.dropList,
  });

  factory RequestList.fromJson(Map<String, dynamic> json) {
    return RequestList(
      id: json["id"] != null ? SafeParser.toInt(json["id"]) : null,
      dId: SafeParser.toStr(json["d_id"]),
      price: json["price"] != null ? SafeParser.toDouble(json["price"]) : null,
      status: SafeParser.toStr(json["status"]),
      finalPrice: json["final_price"] != null ? SafeParser.toDouble(json["final_price"]) : null,
      paidAmount: json["paid_amount"] != null ? SafeParser.toDouble(json["paid_amount"]) : null,
      couponAmount: json["coupon_amount"] != null ? SafeParser.toDouble(json["coupon_amount"]) : null,
      addiTimePrice: json["addi_time_price"] != null ? SafeParser.toDouble(json["addi_time_price"]) : null,
      platformFee: json["platform_fee"] != null ? SafeParser.toDouble(json["platform_fee"]) : null,
      weatherPrice: json["weather_price"] != null ? SafeParser.toDouble(json["weather_price"]) : null,
      walletPrice: json["wallet_price"] != null ? SafeParser.toDouble(json["wallet_price"]) : null,
      totHour: json["tot_hour"] != null ? SafeParser.toInt(json["tot_hour"]) : null,
      totMinute: json["tot_minute"] != null ? SafeParser.toInt(json["tot_minute"]) : null,
      totKm: SafeParser.toStr(json["tot_km"]),
      mRole: SafeParser.toStr(json["m_role"]),
      reqId: SafeParser.toStr(json["req_id"]),
      vehicleName: SafeParser.toStr(json["vehicle_name"]),
      pName: SafeParser.toStr(json["p_name"]),
      profileImage: SafeParser.toStr(json["profile_image"]),
      vehicleImage: SafeParser.toStr(json["vehicle_image"]),
      firstName: SafeParser.toStr(json["first_name"]),
      lastName: SafeParser.toStr(json["last_name"]),
      primaryCcode: SafeParser.toStr(json["primary_ccode"]),
      primaryPhoneNo: SafeParser.toStr(json["primary_phoneNo"]),
      language: SafeParser.toStr(json["language"]),
      vehicleNumber: SafeParser.toStr(json["vehicle_number"]),
      carColor: SafeParser.toStr(json["car_color"]),
      latitude: SafeParser.toStr(json["latitude"]),
      longitude: SafeParser.toStr(json["longitude"]),
      mapImg: SafeParser.toStr(json["map_img"]),
      totReview: json["tot_review"] != null ? SafeParser.toInt(json["tot_review"]) : null,
      avgStar: json["avg_star"] != null ? SafeParser.toInt(json["avg_star"]) : null,
      invoiceUrl: SafeParser.toStr(json["invoice_url"]),
      driverIdList: SafeParser.toList(json["driver_id_list"])
          .map((e) => SafeParser.toInt(e))
          .toList(),
      otp: SafeParser.toStr(json["otp"]),
      driverDistance: json["driver_distance"],
      driverDuration: json["driver_duration"],
      driverEta: json["driver_eta"],
      driverEtaMinutes: json["driver_eta_minutes"],
      addiTime: json["addi_time"] != null ? SafeParser.toInt(json["addi_time"]) : null,
      startTime: SafeParser.toStr(json["start_time"]),
      totDrop: json["tot_drop"] != null ? SafeParser.toInt(json["tot_drop"]) : null,
      runTime: json["run_time"] != null ? RunTime.fromJson(json["run_time"]) : null,
      pickup: json["pickup"] != null ? Pickup.fromJson(json["pickup"]) : null,
      drop: json["drop"] != null ? Drop.fromJson(json["drop"]) : null,
      dropList: SafeParser.toList(json["drop_list"]),
    );
  }
}

class RunTime {
  int? hour;
  int? minute;
  int? second;
  int? status;

  RunTime({this.hour, this.minute, this.second, this.status});

  factory RunTime.fromJson(Map<String, dynamic> json) {
    return RunTime(
      hour: json["hour"] != null ? SafeParser.toInt(json["hour"]) : null,
      minute: json["minute"] != null ? SafeParser.toInt(json["minute"]) : null,
      second: json["second"] != null ? SafeParser.toInt(json["second"]) : null,
      status: json["status"] != null ? SafeParser.toInt(json["status"]) : null,
    );
  }
}


class Pickup {
  String? title;
  String? subtitle;
  String? latitude;
  String? longitude;

  Pickup({this.title, this.subtitle, this.latitude, this.longitude});

  factory Pickup.fromJson(Map<String, dynamic> json) {
    return Pickup(
      title: SafeParser.toStr(json["title"]),
      subtitle: SafeParser.toStr(json["subtitle"]),
      latitude: SafeParser.toStr(json["latitude"]),
      longitude: SafeParser.toStr(json["longitude"]),
    );
  }
}

class Drop {
  String? title;
  String? subtitle;
  String? latitude;
  String? longitude;

  Drop({this.title, this.subtitle, this.latitude, this.longitude});

  factory Drop.fromJson(Map<String, dynamic> json) {
    return Drop(
      title: SafeParser.toStr(json["title"]),
      subtitle: SafeParser.toStr(json["subtitle"]),
      latitude: SafeParser.toStr(json["latitude"]),
      longitude: SafeParser.toStr(json["longitude"]),
    );
  }
}
