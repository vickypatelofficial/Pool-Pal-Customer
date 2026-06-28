// To parse this JSON data, do
//
//     final modualCalculateApiModel = modualCalculateApiModelFromJson(jsonString);

import 'dart:convert';

ModualCalculateApiModel modualCalculateApiModelFromJson(String str) =>
    ModualCalculateApiModel.fromJson(json.decode(str));

String modualCalculateApiModelToJson(ModualCalculateApiModel data) =>
    json.encode(data.toJson());

class ModualCalculateApiModel {
  int? responseCode;
  bool? result;
  String? message;
  List<Caldriver>? caldriver;
  // Carried-over surcharge from a previously cancelled ride. Already baked
  // into each Caldriver's customer_total/final_fare; surfaced separately so
  // the UI can show a "Previous Cancellation" line.
  double? cancellationPenalty;

  ModualCalculateApiModel({
    this.responseCode,
    this.result,
    this.message,
    this.caldriver,
    this.cancellationPenalty,
  });

  factory ModualCalculateApiModel.fromJson(Map<String, dynamic> json) =>
      ModualCalculateApiModel(
        responseCode: json["ResponseCode"],
        result: json["Result"],
        message: json["message"],
        caldriver: json["caldriver"] == null
            ? []
            : List<Caldriver>.from(
                json["caldriver"].map((x) => Caldriver.fromJson(x))),
        cancellationPenalty: json["cancellation_penalty"] == null
            ? 0.0
            : (json["cancellation_penalty"] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "message": message,
        "caldriver": caldriver == null
            ? []
            : List<dynamic>.from(caldriver!.map((x) => x.toJson())),
        "cancellation_penalty": cancellationPenalty,
      };
}

class Caldriver {
  int? id;
  String? image;
  String? mapImg;
  String? name;
  String? vehicleBrand;
  String? vehicleModel;
  String? description;
  String? minKmDistance;
  String? minKmPrice;
  String? afterKmPrice;
  String? comissionRate;
  String? comissionType;
  String? extraCharge;
  String? passengerCapacity;
  String? bidding;
  String? whetherCharge;
  String? status;
  String? minimumFare;
  String? maximumFare;
  String? maxWeightKg;
  String? serviceCategory;
  dynamic driPicTime;
  String? driPicDrop;
  num? dropPrice;
  num? finalPrice;
  num? dropHour;
  num? dropTime;
  num? dropKm;
  int? availableVehicles;
  num? surgeMultiplier;
  String? surgeReason;
  bool? isSurgeActive;
  bool? isAvailable;
  num? customerTotal;
  num? baseFare;
  num? platformFee;
  num? rideGstAmount;
  num? rideGstPercentage;
  num? userPlatformGstAmount;
  num? userPlatformGstPercentage;
  FareBreakdown? fareBreakdown;
  WalletPromotion? walletPromotion;
  // Priority/Quickest sibling card fields. When `isPriority == true` the
  // UI hides the hardcoded Fastest/Popular tag and renders the Quickest
  // pill instead. `parentVehicleId` and `vehicleHelperId` let the booking
  // call know it's accepting a Priority child card, not the parent.
  bool? isPriority;
  String? priorityLabel;
  num? priorityPercentage;
  int? parentVehicleId;
  int? vehicleHelperId;

  Caldriver({
    this.id,
    this.image,
    this.mapImg,
    this.name,
    this.vehicleBrand,
    this.vehicleModel,
    this.description,
    this.minKmDistance,
    this.minKmPrice,
    this.afterKmPrice,
    this.comissionRate,
    this.comissionType,
    this.extraCharge,
    this.passengerCapacity,
    this.bidding,
    this.whetherCharge,
    this.status,
    this.minimumFare,
    this.maximumFare,
    this.maxWeightKg,
    this.serviceCategory,
    this.driPicTime,
    this.driPicDrop,
    this.dropPrice,
    this.finalPrice,
    this.dropHour,
    this.dropTime,
    this.dropKm,
    this.availableVehicles,
    this.surgeMultiplier,
    this.surgeReason,
    this.isSurgeActive,
    this.isAvailable,
    this.customerTotal,
    this.baseFare,
    this.platformFee,
    this.rideGstAmount,
    this.rideGstPercentage,
    this.userPlatformGstAmount,
    this.userPlatformGstPercentage,
    this.fareBreakdown,
    this.walletPromotion,
    this.isPriority,
    this.priorityLabel,
    this.priorityPercentage,
    this.parentVehicleId,
    this.vehicleHelperId,
  });

  factory Caldriver.fromJson(Map<String, dynamic> json) => Caldriver(
        id: json["id"],
        image: json["image"],
        mapImg: json["map_img"],
        name: json["name"],
        vehicleBrand: json["vehicle_brand"],
        vehicleModel: json["vehicle_model"],
        description: json["description"],
        minKmDistance: json["min_km_distance"]?.toString(),
        minKmPrice: json["min_km_price"]?.toString(),
        afterKmPrice: json["after_km_price"]?.toString(),
        comissionRate: json["comission_rate"]?.toString(),
        comissionType: json["comission_type"],
        extraCharge: json["extra_charge"]?.toString(),
        passengerCapacity: json["passenger_capacity"]?.toString(),
        bidding: json["bidding"]?.toString(),
        whetherCharge: json["whether_charge"]?.toString(),
        status: json["status"]?.toString(),
        minimumFare: json["minimum_fare"]?.toString(),
        maximumFare: json["maximum_fare"]?.toString(),
        maxWeightKg: json["max_weight_kg"]?.toString(),
        serviceCategory: json["service_category"],
        driPicTime: json["dri_pic_time"],
        driPicDrop: json["dri_pic_drop"],
        dropPrice: _toNum(json["drop_price"]),
        finalPrice: _toNum(json["final_fare"]),
        dropHour: _toNum(json["drop_hour"]),
        dropTime: _toNum(json["drop_time"]),
        dropKm: _toNum(json["drop_km"]),
        availableVehicles: json["available_drivers"],
        surgeMultiplier: _toNum(json["surge_multiplier"]),
        surgeReason: json["surge_reason"]?.toString(),
        isSurgeActive: json["is_surge_active"] == true,
        isAvailable: json["is_available"] != false,
        customerTotal: _toNum(json["customer_total"]),
        baseFare: _toNum(json["base_fare"]),
        platformFee: _toNum(json["platform_fee"]),
        rideGstAmount: _toNum(json["ride_gst_amount"]),
        rideGstPercentage: _toNum(json["ride_gst_percentage"]),
        userPlatformGstAmount: _toNum(json["user_platform_gst_amount"]),
        userPlatformGstPercentage: _toNum(json["user_platform_gst_percentage"]),
        fareBreakdown: json["fare_breakdown"] != null
            ? FareBreakdown.fromJson(json["fare_breakdown"] as Map<String, dynamic>)
            : null,
        walletPromotion: json["wallet_promotion"] != null
            ? WalletPromotion.fromJson(json["wallet_promotion"] as Map<String, dynamic>)
            : null,
        isPriority: json["is_priority"] == true,
        priorityLabel: json["priority_label"]?.toString(),
        priorityPercentage: _toNum(json["priority_percentage"]),
        parentVehicleId: json["parent_vehicle_id"] is int
            ? json["parent_vehicle_id"] as int
            : int.tryParse(json["parent_vehicle_id"]?.toString() ?? ''),
        vehicleHelperId: json["vehicle_helper_id"] is int
            ? json["vehicle_helper_id"] as int
            : int.tryParse(json["vehicle_helper_id"]?.toString() ?? ''),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "image": image,
        "map_img": mapImg,
        "name": name,
        "vehicle_brand": vehicleBrand,
        "vehicle_model": vehicleModel,
        "description": description,
        "min_km_distance": minKmDistance,
        "min_km_price": minKmPrice,
        "after_km_price": afterKmPrice,
        "comission_rate": comissionRate,
        "comission_type": comissionType,
        "extra_charge": extraCharge,
        "passenger_capacity": passengerCapacity,
        "bidding": bidding,
        "whether_charge": whetherCharge,
        "status": status,
        "minimum_fare": minimumFare,
        "maximum_fare": maximumFare,
        "max_weight_kg": maxWeightKg,
        "service_category": serviceCategory,
        "dri_pic_time": driPicTime,
        "dri_pic_drop": driPicDrop,
        "drop_price": dropPrice,
        "final_fare": finalPrice,
        "drop_hour": dropHour,
        "drop_time": dropTime,
        "drop_km": dropKm,
        "available_drivers": availableVehicles,
        "surge_multiplier": surgeMultiplier,
        "surge_reason": surgeReason,
        "is_surge_active": isSurgeActive,
        "is_available": isAvailable,
        "customer_total": customerTotal,
        "base_fare": baseFare,
        "platform_fee": platformFee,
        "ride_gst_amount": rideGstAmount,
        "ride_gst_percentage": rideGstPercentage,
        "user_platform_gst_amount": userPlatformGstAmount,
        "user_platform_gst_percentage": userPlatformGstPercentage,
        "fare_breakdown": fareBreakdown?.toJson(),
        "wallet_promotion": walletPromotion?.toJson(),
        "is_priority": isPriority,
        "priority_label": priorityLabel,
        "priority_percentage": priorityPercentage,
        "parent_vehicle_id": parentVehicleId,
        "vehicle_helper_id": vehicleHelperId,
      };

  static num? _toNum(dynamic value) {
    if (value == null || value == "" || value == "undefined") return 0;
    if (value is num) return value;
    return num.tryParse(value.toString()) ?? 0;
  }
}

class FareBreakdown {
  num? baseFare;
  num? surgeFare;
  num? platformFee;
  num? rideGst;
  num? userPlatformGst;
  num? customerPays;
  num? totalFare;

  FareBreakdown({
    this.baseFare,
    this.surgeFare,
    this.platformFee,
    this.rideGst,
    this.userPlatformGst,
    this.customerPays,
    this.totalFare,
  });

  factory FareBreakdown.fromJson(Map<String, dynamic> json) => FareBreakdown(
        baseFare: Caldriver._toNum(json["base_fare"]),
        surgeFare: Caldriver._toNum(json["surge_fare"]),
        platformFee: Caldriver._toNum(json["platform_fee"]),
        rideGst: Caldriver._toNum(json["ride_gst"]),
        userPlatformGst: Caldriver._toNum(json["user_platform_gst"]),
        customerPays: Caldriver._toNum(json["customer_pays"]),
        totalFare: Caldriver._toNum(json["total_fare"]),
      );

  Map<String, dynamic> toJson() => {
        "base_fare": baseFare,
        "surge_fare": surgeFare,
        "platform_fee": platformFee,
        "ride_gst": rideGst,
        "user_platform_gst": userPlatformGst,
        "customer_pays": customerPays,
        "total_fare": totalFare,
      };
}

class WalletPromotion {
  num? walletFare;       // discounted fare when paying with wallet
  num? discount;         // amount saved
  String? label;         // e.g. "10% off with Wallet" / "₹15 off with Wallet"
  String? promoType;     // "DISCOUNT" or "CASHBACK"
  num? cashbackAmount;   // only set when promoType == "CASHBACK"

  WalletPromotion({
    this.walletFare,
    this.discount,
    this.label,
    this.promoType,
    this.cashbackAmount,
  });

  factory WalletPromotion.fromJson(Map<String, dynamic> json) => WalletPromotion(
        walletFare: Caldriver._toNum(json["wallet_fare"]),
        discount: Caldriver._toNum(json["discount"]),
        label: json["label"]?.toString(),
        promoType: json["promo_type"]?.toString(),
        cashbackAmount: Caldriver._toNum(json["cashback_amount"]),
      );

  Map<String, dynamic> toJson() => {
        "wallet_fare": walletFare,
        "discount": discount,
        "label": label,
        "promo_type": promoType,
        "cashback_amount": cashbackAmount,
      };
}
