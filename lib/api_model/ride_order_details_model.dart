import 'dart:convert';
import 'package:poolpal/utills/safe_parser.dart';

RideOrderDetailsModel rideOrderDetailsModelFromJson(String str) =>
    RideOrderDetailsModel.fromJson(json.decode(str));

String rideOrderDetailsModelToJson(RideOrderDetailsModel data) =>
    json.encode(data.toJson());

class RideOrderDetailsModel {
  int? responseCode;
  bool? result;
  String? message;
  RideData? data;

  RideOrderDetailsModel({
    this.responseCode,
    this.result,
    this.message,
    this.data,
  });

  factory RideOrderDetailsModel.fromJson(Map<String, dynamic> json) =>
      RideOrderDetailsModel(
        responseCode: SafeParser.toInt(json["ResponseCode"]),
        result: SafeParser.toBool(json["Result"]),
        message: SafeParser.toStr(json["message"]),
        data: json["data"] != null ? RideData.fromJson(json["data"]) : null,
      );

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "message": message,
        "data": data?.toJson(),
      };
}

class RideData {
  dynamic requestId;
  int? orderId;
  dynamic cartId;
  String? bookingType;
  String? status;
  String? dataSource;

  String? invoiceUrl;
  TripDetails? tripDetails;
  PaymentDetails? paymentDetails;
  ParcelDetails? parcelDetails;
  Customer? customer;
  Driver? driver;
  Vehicle? vehicle;
  PaymentMethod? paymentMethod;
  MapCoordinates? mapCoordinates;

  RideData({
    this.requestId,
    this.orderId,
    this.bookingType,
    this.status,
    this.dataSource,
    this.invoiceUrl,
    this.tripDetails,
    this.paymentDetails,
    this.parcelDetails,
    this.customer,
    this.driver,
    this.vehicle,
    this.paymentMethod,
    this.cartId,
    this.mapCoordinates,
  });

  factory RideData.fromJson(Map<String, dynamic> json) => RideData(
        requestId: json["request_id"],
        orderId: SafeParser.toInt(json["order_id"]),
        bookingType: SafeParser.toStr(json["booking_type"]),
        cartId: json["cart_id"],
        status: SafeParser.toStr(json["status"]),
        dataSource: SafeParser.toStr(json["data_source"]),
        invoiceUrl: SafeParser.toStr(json["invoice_url"]),
        tripDetails: json["trip_details"] != null
            ? TripDetails.fromJson(json["trip_details"])
            : null,
        paymentDetails: json["payment_details"] != null
            ? PaymentDetails.fromJson(json["payment_details"])
            : null,
        parcelDetails: json["parcel_details"] != null
            ? ParcelDetails.fromJson(json["parcel_details"])
            : null,
        customer: json["customer"] != null
            ? Customer.fromJson(json["customer"])
            : null,
        driver: json["driver"] != null ? Driver.fromJson(json["driver"]) : null,
        vehicle:
            json["vehicle"] != null ? Vehicle.fromJson(json["vehicle"]) : null,
        paymentMethod: json["payment_method"] != null
            ? PaymentMethod.fromJson(json["payment_method"])
            : null,
        mapCoordinates: json["map_coordinates"] != null
            ? MapCoordinates.fromJson(json["map_coordinates"])
            : (json["trip_details"]?["map_coordinates"] != null
                ? MapCoordinates.fromJson(json["trip_details"]["map_coordinates"])
                : null),
      );

  Map<String, dynamic> toJson() => {
        "request_id": requestId,
        "order_id": orderId,
        "cart_id": cartId,
        "booking_type": bookingType,
        "status": status,
        "data_source": dataSource,
        "invoice_url": invoiceUrl,
        "trip_details": tripDetails?.toJson(),
        "payment_details": paymentDetails?.toJson(),
        "parcel_details": parcelDetails?.toJson(),
        "customer": customer?.toJson(),
        "driver": driver?.toJson(),
        "vehicle": vehicle?.toJson(),
        "payment_method": paymentMethod?.toJson(),
        "map_coordinates": mapCoordinates?.toJson(),
      };
}

/// Map coordinates for pickup and drop locations
class MapCoordinates {
  LatLngCoord? pickup;
  LatLngCoord? drop;

  MapCoordinates({this.pickup, this.drop});

  factory MapCoordinates.fromJson(Map<String, dynamic> json) => MapCoordinates(
        pickup: json["pickup"] != null
            ? LatLngCoord.fromJson(json["pickup"])
            : null,
        drop: json["drop"] != null ? LatLngCoord.fromJson(json["drop"]) : null,
      );

  Map<String, dynamic> toJson() => {
        "pickup": pickup?.toJson(),
        "drop": drop?.toJson(),
      };
}

/// Latitude and Longitude coordinates
class LatLngCoord {
  double? lat;
  double? lng;

  LatLngCoord({this.lat, this.lng});

  factory LatLngCoord.fromJson(Map<String, dynamic> json) => LatLngCoord(
        lat: SafeParser.toDouble(json["lat"]),
        lng: SafeParser.toDouble(json["lng"]),
      );

  Map<String, dynamic> toJson() => {
        "lat": lat,
        "lng": lng,
      };
}

class TripDetails {
  double? totalDistanceKm;
  TotalTimeMinutes? totalTimeMinutes;
  String? startTime;
  String? endTime;
  Address? picAddress;
  Address? dropAddress;

  TripDetails({
    this.totalDistanceKm,
    this.totalTimeMinutes,
    this.startTime,
    this.endTime,
    this.picAddress,
    this.dropAddress,
  });

  factory TripDetails.fromJson(Map<String, dynamic> json) => TripDetails(
        totalDistanceKm: SafeParser.toDouble(json["total_distance_km"]),
        totalTimeMinutes: json["total_time_minutes"] != null
            ? TotalTimeMinutes.fromJson(json["total_time_minutes"])
            : null,
        startTime: SafeParser.toStr(json["start_time"]),
        endTime: SafeParser.toStr(json["end_time"]),
        picAddress: json["pic_address"] != null
            ? Address.fromJson(json["pic_address"])
            : null,
        dropAddress: json["drop_address"] != null
            ? Address.fromJson(json["drop_address"])
            : null,
      );

  Map<String, dynamic> toJson() => {
        "total_distance_km": totalDistanceKm,
        "total_time_minutes": totalTimeMinutes?.toJson(),
        "start_time": startTime?.toString(),
        "end_time": endTime?.toString(),
        "pic_address": picAddress?.toJson(),
        "drop_address": dropAddress?.toJson(),
      };
}

class Address {
  String? title;
  String? subtitle;
  double? lat;
  double? lng;

  Address({this.title, this.subtitle, this.lat, this.lng});

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        title: SafeParser.toStr(json["title"]),
        subtitle: SafeParser.toStr(json["subtitle"]),
        lat: SafeParser.toDouble(json["lat"]),
        lng: SafeParser.toDouble(json["lng"]),
      );

  Map<String, dynamic> toJson() => {
        "title": title,
        "subtitle": subtitle,
        "lat": lat,
        "lng": lng,
      };
}

class TotalTimeMinutes {
  int? hours;
  int? minutes;

  TotalTimeMinutes({this.hours, this.minutes});

  factory TotalTimeMinutes.fromJson(Map<String, dynamic> json) =>
      TotalTimeMinutes(
        hours: SafeParser.toInt(json["hours"]),
        minutes: SafeParser.toInt(json["minutes"]),
      );

  Map<String, dynamic> toJson() => {
        "hours": hours,
        "minutes": minutes,
      };
}

class PaymentDetails {
  double? baseFare;
  double? waitTimeFee;
  double? platformFee;
  double? weatherSurcharge;
  double? weightSurcharge;
  double? tip;
  double? couponDiscount;
  double? totalFare;
  double? walletPayment;
  double? finalPaidAmount;
  double? customerPays;
  double? rideGstAmount;
  double? rideGstPercent;
  double? rideCgst;
  double? rideSgst;
  double? userPlatformGstAmount;
  double? userPlatformGstPercent;
  double? userPlatformCgst;
  double? userPlatformSgst;
  // Carried-over cancellation surcharge from a previously cancelled ride.
  double? cancellationChargeApplied;
  DropChangeInfo? dropChangeInfo;

  PaymentDetails({
    this.baseFare,
    this.waitTimeFee,
    this.platformFee,
    this.weatherSurcharge,
    this.weightSurcharge,
    this.tip,
    this.couponDiscount,
    this.totalFare,
    this.walletPayment,
    this.finalPaidAmount,
    this.customerPays,
    this.rideGstAmount,
    this.rideGstPercent,
    this.rideCgst,
    this.rideSgst,
    this.userPlatformGstAmount,
    this.userPlatformGstPercent,
    this.userPlatformCgst,
    this.userPlatformSgst,
    this.cancellationChargeApplied,
    this.dropChangeInfo,
  });

  factory PaymentDetails.fromJson(Map<String, dynamic> json) {
    final cs = json["customer_side"] as Map<String, dynamic>? ?? {};
    return PaymentDetails(
      baseFare: SafeParser.toDouble(json["base_fare"]),
      waitTimeFee: SafeParser.toDouble(json["wait_time_fee"]),
      platformFee: SafeParser.toDouble(cs["platform_fee"]),
      weatherSurcharge: SafeParser.toDouble(json["weather_surcharge"]),
      weightSurcharge: SafeParser.toDouble(json["weight_surcharge"]),
      tip: SafeParser.toDouble(json["tip"]),
      couponDiscount: SafeParser.toDouble(json["coupon_discount"]),
      totalFare: SafeParser.toDouble(json["total_fare"]),
      walletPayment: SafeParser.toDouble(json["wallet_payment"]),
      finalPaidAmount: SafeParser.toDouble(json["final_paid_amount"]),
      customerPays: SafeParser.toDouble(json["customer_pays"]),
      rideGstAmount: SafeParser.toDouble(cs["ride_gst"]),
      rideGstPercent: SafeParser.toDouble(cs["ride_gst_percentage"]),
      rideCgst: SafeParser.toDouble(cs["ride_cgst"]),
      rideSgst: SafeParser.toDouble(cs["ride_sgst"]),
      userPlatformGstAmount: SafeParser.toDouble(cs["user_platform_gst"]),
      userPlatformGstPercent: SafeParser.toDouble(cs["user_platform_gst_percentage"]),
      userPlatformCgst: SafeParser.toDouble(cs["user_platform_cgst"]),
      userPlatformSgst: SafeParser.toDouble(cs["user_platform_sgst"]),
      cancellationChargeApplied:
          SafeParser.toDouble(json["cancellation_charge_applied"]),
      dropChangeInfo: json["drop_change_info"] != null
          ? DropChangeInfo.fromJson(
              json["drop_change_info"] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        "base_fare": baseFare,
        "wait_time_fee": waitTimeFee,
        "platform_fee": platformFee,
        "weather_surcharge": weatherSurcharge,
        "weight_surcharge": weightSurcharge,
        "tip": tip,
        "coupon_discount": couponDiscount,
        "total_fare": totalFare,
        "wallet_payment": walletPayment,
        "final_paid_amount": finalPaidAmount,
        "customer_pays": customerPays,
        "ride_gst": rideGstAmount,
        "ride_gst_percentage": rideGstPercent,
        "ride_cgst": rideCgst,
        "ride_sgst": rideSgst,
        "user_platform_gst": userPlatformGstAmount,
        "user_platform_gst_percentage": userPlatformGstPercent,
        "user_platform_cgst": userPlatformCgst,
        "user_platform_sgst": userPlatformSgst,
        "cancellation_charge_applied": cancellationChargeApplied,
        "drop_change_info": dropChangeInfo?.toJson(),
      };
}

class DropChangeInfo {
  int? dropChanged;
  String? originalDropTitle;
  String? originalDropSubtitle;
  double? originalBaseFare;
  double? originalFinalPrice;
  double? newFinalPrice;
  double? extraFare;
  String? direction;
  int? distanceFromOriginalDropM;
  double? distanceCoveredKm;

  DropChangeInfo({
    this.dropChanged,
    this.originalDropTitle,
    this.originalDropSubtitle,
    this.originalBaseFare,
    this.originalFinalPrice,
    this.newFinalPrice,
    this.extraFare,
    this.direction,
    this.distanceFromOriginalDropM,
    this.distanceCoveredKm,
  });

  factory DropChangeInfo.fromJson(Map<String, dynamic> json) {
    final addr = json["original_drop_address"] as Map<String, dynamic>? ?? {};
    return DropChangeInfo(
      dropChanged: SafeParser.toDouble(json["drop_changed"]).toInt(),
      originalDropTitle: addr["title"]?.toString(),
      originalDropSubtitle: addr["subtitle"]?.toString(),
      originalBaseFare: SafeParser.toDouble(json["original_base_fare"]),
      originalFinalPrice: SafeParser.toDouble(json["original_final_price"]),
      newFinalPrice: SafeParser.toDouble(json["new_final_price"]),
      extraFare: SafeParser.toDouble(json["extra_fare"]),
      direction: json["direction"]?.toString(),
      distanceFromOriginalDropM:
          SafeParser.toDouble(json["distance_from_original_drop_m"]).toInt(),
      distanceCoveredKm: SafeParser.toDouble(json["distance_covered_km"]),
    );
  }

  Map<String, dynamic> toJson() => {
        "drop_changed": dropChanged,
        "original_drop_address": {
          "title": originalDropTitle,
          "subtitle": originalDropSubtitle,
        },
        "original_base_fare": originalBaseFare,
        "original_final_price": originalFinalPrice,
        "new_final_price": newFinalPrice,
        "extra_fare": extraFare,
        "direction": direction,
        "distance_from_original_drop_m": distanceFromOriginalDropM,
        "distance_covered_km": distanceCoveredKm,
      };
}

class ParcelDetails {
  int? declaredWeightKg;
  int? actualWeightKg;
  int? weightDifferenceKg;
  double? weightSurcharge;
  String? description;
  String? receiverName;
  String? receiverPhone;
  String? conditionOnPickup;
  String? conditionOnDelivery;
  String? conditionNotes;

  ParcelDetails({
    this.declaredWeightKg,
    this.actualWeightKg,
    this.weightDifferenceKg,
    this.weightSurcharge,
    this.description,
    this.receiverName,
    this.receiverPhone,
    this.conditionOnPickup,
    this.conditionOnDelivery,
    this.conditionNotes,
  });

  factory ParcelDetails.fromJson(Map<String, dynamic> json) => ParcelDetails(
        declaredWeightKg: SafeParser.toInt(json["declared_weight_kg"]),
        actualWeightKg: SafeParser.toInt(json["actual_weight_kg"]),
        weightDifferenceKg: SafeParser.toInt(json["weight_difference_kg"]),
        weightSurcharge: SafeParser.toDouble(json["weight_surcharge"]),
        description: SafeParser.toStr(json["description"]),
        receiverName: SafeParser.toStr(json["receiver_name"]),
        receiverPhone: SafeParser.toStr(json["receiver_phone"]),
        conditionOnPickup: SafeParser.toStr(json["condition_on_pickup"]),
        conditionOnDelivery: SafeParser.toStr(json["condition_on_delivery"]),
        conditionNotes: SafeParser.toStr(json["condition_notes"]),
      );

  Map<String, dynamic> toJson() => {
        "declared_weight_kg": declaredWeightKg,
        "actual_weight_kg": actualWeightKg,
        "weight_difference_kg": weightDifferenceKg,
        "weight_surcharge": weightSurcharge,
        "description": description,
        "receiver_name": receiverName,
        "receiver_phone": receiverPhone,
        "condition_on_pickup": conditionOnPickup,
        "condition_on_delivery": conditionOnDelivery,
        "condition_notes": conditionNotes,
      };
}

class Customer {
  String? id;
  String? name;
  String? profileImage;

  Customer({this.id, this.name, this.profileImage});

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: SafeParser.toStr(json["id"]),
        name: SafeParser.toStr(json["name"]),
        profileImage: SafeParser.toStr(json["profile_image"]),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "profile_image": profileImage,
      };
}

class Driver {
  String? id;
  String? name;
  String? profileImage;
  double? rating;
  String? phone;

  Driver({this.id, this.name, this.profileImage, this.rating, this.phone});

  factory Driver.fromJson(Map<String, dynamic> json) => Driver(
        id: SafeParser.toStr(json["id"]),
        name: SafeParser.toStr(json["name"]),
        profileImage: SafeParser.toStr(json["profile_image"]),
        rating: SafeParser.toDouble(json["rating"]),
        phone: SafeParser.toStr(json["phone"]),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "profile_image": profileImage,
        "rating": rating,
        "phone": phone,
      };
}

class Vehicle {
  String? id;
  String? name;
  String? image;
  String? number;

  Vehicle({this.id, this.name, this.image, this.number});

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
        id: SafeParser.toStr(json["id"]),
        name: SafeParser.toStr(json["name"]),
        image: SafeParser.toStr(json["image"]),
        number: SafeParser.toStr(json["number"]),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "image": image,
        "number": number,
      };
}

class PaymentMethod {
  String? id;
  String? name;

  PaymentMethod({this.id, this.name});

  factory PaymentMethod.fromJson(Map<String, dynamic> json) => PaymentMethod(
        id: SafeParser.toStr(json["id"]),
        name: SafeParser.toStr(json["name"]),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
      };
}
