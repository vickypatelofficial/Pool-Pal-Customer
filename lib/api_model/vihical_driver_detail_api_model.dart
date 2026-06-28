// To parse this JSON data, do
//
//     final vihicalDriverDetailModel = vihicalDriverDetailModelFromJson(jsonString);

import 'dart:convert';
import 'package:poolpal/utills/safe_parser.dart';

VihicalDriverDetailModel vihicalDriverDetailModelFromJson(String str) =>
    VihicalDriverDetailModel.fromJson(json.decode(str));

String vihicalDriverDetailModelToJson(VihicalDriverDetailModel data) =>
    json.encode(data.toJson());

class VihicalDriverDetailModel {
  int? responseCode;
  bool? result;
  String? message;
  AcceptedDDetail? acceptedDDetail;

  VihicalDriverDetailModel({
    this.responseCode,
    this.result,
    this.message,
    this.acceptedDDetail,
  });

  factory VihicalDriverDetailModel.fromJson(Map<String, dynamic> json) =>
      VihicalDriverDetailModel(
        responseCode: SafeParser.toInt(json["ResponseCode"]),
        result: SafeParser.toBool(json["Result"]),
        message: SafeParser.toStr(json["message"]),
        acceptedDDetail: json["accepted_d_detail"] == null
            ? null
            : AcceptedDDetail.fromJson(json["accepted_d_detail"]),
      );

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "message": message,
        "accepted_d_detail": acceptedDDetail?.toJson(),
      };
}

class AcceptedDDetail {
  int? id;
  String? shareCode;
  String? trackingUrl;
  String? cId;
  String? dId;
  String? bookingType;
  num? price;
  dynamic tipPrice;
  String? totKm;
  String? status;
  String? otp;
  num? totHour;
  num? totMinute;
  String? profileImage;
  String? vehicleImage;
  String? firstName;
  String? lastName;
  String? primaryCcode;
  String? primaryPhoneNo;
  String? language;
  String? vehicleNumber;
  String? carColor;
  String? passengerCapacity;
  String? prefrenceName;
  String? joinDate; // keep as String to handle ""
  String? carName;
  num? totReview;
  num? totCompleteOrder;
  num? rating;
  String? latitude;
  String? longitude;
  String? mapImg;
  int? arrivedAtUtc;
  num? driverWaitPrice;
  String? driverDistance;
  String? driverDuration;
  String? driverEta;
  num? driverEtaMinutes;
  num? baseFare;
  num? customerPays;        // original fare before promo
  AcceptedDDetailWalletPromotion? walletPromotion;
  String? picLatLong;
  String? dropLatLong;
  String? picAddress;
  String? dropAddress;

  AcceptedDDetail({
    this.id,
    this.shareCode,
    this.trackingUrl,
    this.cId,
    this.dId,
    this.price,
    this.totKm,
    this.status,
    this.bookingType,
    this.otp,
    this.totHour,
    this.totMinute,
    this.profileImage,
    this.vehicleImage,
    this.firstName,
    this.lastName,
    this.primaryCcode,
    this.primaryPhoneNo,
    this.language,
    this.vehicleNumber,
    this.carColor,
    this.passengerCapacity,
    this.prefrenceName,
    this.joinDate,
    this.carName,
    this.totReview,
    this.totCompleteOrder,
    this.rating,
    this.latitude,
    this.longitude,
    this.mapImg,
    this.tipPrice,
    this.arrivedAtUtc,
    this.driverWaitPrice,
    this.driverDistance,
    this.driverDuration,
    this.driverEta,
    this.driverEtaMinutes,
    this.baseFare,
    this.customerPays,
    this.walletPromotion,
    this.picLatLong,
    this.dropLatLong,
    this.picAddress,
    this.dropAddress,
  });

  factory AcceptedDDetail.fromJson(Map<String, dynamic> json) =>
      AcceptedDDetail(
        id: SafeParser.toInt(json["id"]),
        shareCode: SafeParser.toStr(json["share_code"]),
        trackingUrl: SafeParser.toStr(json["tracking_url"]),
        cId: SafeParser.toStr(json["c_id"]),
        dId: SafeParser.toStr(json["d_id"]),
        price: SafeParser.toDouble(json["price"]),
        tipPrice: json["tip_price"],
        bookingType: SafeParser.toStr(json["booking_type"]),
        totKm: SafeParser.toStr(json["tot_km"]),
        status: SafeParser.toStr(json["status"]),
        otp: SafeParser.toStr(json["otp"]),
        totHour: SafeParser.toDouble(json["tot_hour"]),
        totMinute: SafeParser.toDouble(json["tot_minute"]),
        profileImage: SafeParser.toStr(json["profile_image"]),
        vehicleImage: SafeParser.toStr(json["vehicle_image"]),
        firstName: SafeParser.toStr(json["first_name"]),
        lastName: SafeParser.toStr(json["last_name"]),
        primaryCcode: SafeParser.toStr(json["primary_ccode"]),
        primaryPhoneNo: SafeParser.toStr(json["primary_phoneNo"]),
        language: SafeParser.toStr(json["language"]),
        vehicleNumber: SafeParser.toStr(json["vehicle_number"]),
        carColor: SafeParser.toStr(json["car_color"]),
        passengerCapacity: SafeParser.toStr(json["passenger_capacity"]),
        prefrenceName: SafeParser.toStr(json["prefrence_name"]),
        joinDate: SafeParser.toStr(json["join_date"]),
        carName: SafeParser.toStr(json["car_name"]),
        totReview: SafeParser.toDouble(json["tot_review"]),
        totCompleteOrder: SafeParser.toDouble(json["tot_complete_order"]),
        rating: SafeParser.toDouble(json["rating"]),
        latitude: SafeParser.toStr(json["latitude"]),
        longitude: SafeParser.toStr(json["longitude"]),
        mapImg: SafeParser.toStr(json["map_img"]),
        arrivedAtUtc: json["arrived_at_utc"] != null ? SafeParser.toInt(json["arrived_at_utc"]) : null,
        driverWaitPrice: json["driver_wait_price"] != null ? SafeParser.toDouble(json["driver_wait_price"]) : null,
        driverDistance: SafeParser.toStr(json["driver_distance"]),
        driverDuration: SafeParser.toStr(json["driver_duration"]),
        driverEta: SafeParser.toStr(json["driver_eta"]),
        driverEtaMinutes: SafeParser.toDouble(json["driver_eta_minutes"]),
        baseFare: SafeParser.toDouble(json["base_fare"]),
        customerPays: SafeParser.toDouble(json["customer_pays"]),
        walletPromotion: json["wallet_promotion"] != null
            ? AcceptedDDetailWalletPromotion.fromJson(json["wallet_promotion"] as Map<String, dynamic>)
            : null,
        picLatLong: SafeParser.toStr(json["pic_lat_long"]),
        dropLatLong: SafeParser.toStr(json["drop_lat_long"]),
        picAddress: SafeParser.toStr(json["pic_address"]),
        dropAddress: SafeParser.toStr(json["drop_address"]),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "share_code": shareCode,
        "tracking_url": trackingUrl,
        "c_id": cId,
        "d_id": dId,
        "price": price,
        "tot_km": totKm,
        "status": status,
        "otp": otp,
        "tot_hour": totHour,
        "tot_minute": totMinute,
        "profile_image": profileImage,
        "vehicle_image": vehicleImage,
        "first_name": firstName,
        "last_name": lastName,
        "primary_ccode": primaryCcode,
        "primary_phoneNo": primaryPhoneNo,
        "language": language,
        "vehicle_number": vehicleNumber,
        "car_color": carColor,
        "passenger_capacity": passengerCapacity,
        "prefrence_name": prefrenceName,
        "join_date": joinDate,
        "car_name": carName,
        "tot_review": totReview,
        "tot_complete_order": totCompleteOrder,
        "rating": rating,
        "latitude": latitude,
        "longitude": longitude,
        "map_img": mapImg,
        "base_fare": baseFare,
        "customer_pays": customerPays,
        "wallet_promotion": walletPromotion?.toJson(),
        "pic_lat_long": picLatLong,
        "drop_lat_long": dropLatLong,
        "pic_address": picAddress,
        "drop_address": dropAddress,
      };
}

class AcceptedDDetailWalletPromotion {
  int? promoId;
  num? discount;
  num? cashback;
  num? walletFare;
  num? originalFare;

  AcceptedDDetailWalletPromotion({
    this.promoId,
    this.discount,
    this.cashback,
    this.walletFare,
    this.originalFare,
  });

  factory AcceptedDDetailWalletPromotion.fromJson(Map<String, dynamic> json) =>
      AcceptedDDetailWalletPromotion(
        promoId: SafeParser.toInt(json["promo_id"]),
        discount: SafeParser.toDouble(json["discount"]),
        cashback: SafeParser.toDouble(json["cashback"]),
        walletFare: SafeParser.toDouble(json["wallet_fare"]),
        originalFare: SafeParser.toDouble(json["original_fare"]),
      );

  Map<String, dynamic> toJson() => {
        "promo_id": promoId,
        "discount": discount,
        "cashback": cashback,
        "wallet_fare": walletFare,
        "original_fare": originalFare,
      };
}
