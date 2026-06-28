// To parse this JSON data:
//
//     final parcelModualCalculateApiModel = parcelModualCalculateApiModelFromJson(jsonString);

import 'dart:convert';

ParcelModualCalculateApiModel parcelModualCalculateApiModelFromJson(
        String str) =>
    ParcelModualCalculateApiModel.fromJson(json.decode(str));

String parcelModualCalculateApiModelToJson(
        ParcelModualCalculateApiModel data) =>
    json.encode(data.toJson());

// -----------------------------------------------------
// MAIN MODEL
// -----------------------------------------------------
class ParcelModualCalculateApiModel {
  int? responseCode;
  bool? result;
  String? message;
  List<CalDriver>? calDriver;

  ParcelModualCalculateApiModel({
    this.responseCode,
    this.result,
    this.message,
    this.calDriver,
  });

  factory ParcelModualCalculateApiModel.fromJson(Map<String, dynamic> json) =>
      ParcelModualCalculateApiModel(
        responseCode: json["ResponseCode"],
        result: json["Result"],
        message: json["message"],
        calDriver: json["caldriver"] == null
            ? []
            : List<CalDriver>.from(
                json["caldriver"].map((x) => CalDriver.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "message": message,
        "caldriver": calDriver == null
            ? []
            : List<dynamic>.from(calDriver!.map((x) => x.toJson())),
      };
}

// -----------------------------------------------------
// DRIVER DATA MODEL
// -----------------------------------------------------
class CalDriver {
  int? id;
  String? image;
  String? name;
  String? description;

  // Basic fields
  String? maxWeightKg;
  String? minKmDistance;
  String? minKmPrice;
  String? afterKmPrice;

  // New API fields
  String? minimumFare;
  String? maximumFare;
  String? bidding;
  String? weightSurchargeEnabled;
  String? baseWeightThreshold;
  String? weightIncrement;
  String? surchargeRate;
  String? mapImg;
  String? vehicleBrand;
  String? vehicleModel;
  String? commissionRate;
  String? commissionType;
  String? extraCharge;
  String? passengerCapacity;
  String? whetherCharge;
  String? status;
  String? createdAt;
  int? driverPickupTime;
  String? driverPickupDrop;

  // Numbers
  double? dropPrice;
  double? dropKm;
  double? dropHour;
  double? dropTime;

  // list & count
  List<int>? driverId;
  int? availableVehicles;

  CalDriver({
    this.id,
    this.image,
    this.name,
    this.description,
    this.maxWeightKg,
    this.minKmDistance,
    this.minKmPrice,
    this.afterKmPrice,
    this.minimumFare,
    this.maximumFare,
    this.bidding,
    this.weightSurchargeEnabled,
    this.baseWeightThreshold,
    this.weightIncrement,
    this.surchargeRate,
    this.mapImg,
    this.vehicleBrand,
    this.vehicleModel,
    this.commissionRate,
    this.commissionType,
    this.extraCharge,
    this.passengerCapacity,
    this.whetherCharge,
    this.status,
    this.createdAt,
    this.driverPickupTime,
    this.driverPickupDrop,
    this.dropPrice,
    this.dropKm,
    this.dropHour,
    this.dropTime,
    this.driverId,
    this.availableVehicles,
  });

  factory CalDriver.fromJson(Map<String, dynamic> json) => CalDriver(
        id: json["id"],
        image: json["image"],
        name: json["name"],
        description: json["description"],

        maxWeightKg: json["max_weight_kg"],
        minKmDistance: json["min_km_distance"],
        minKmPrice: json["min_km_price"],
        afterKmPrice: json["after_km_price"],

        // Newly added JSON fields
        minimumFare: json["minimum_fare"],
        maximumFare: json["maximum_fare"],
        bidding: json["bidding"],
        weightSurchargeEnabled: json["weight_surcharge_enabled"],
        baseWeightThreshold: json["base_weight_threshold"],
        weightIncrement: json["weight_increment"],
        surchargeRate: json["surcharge_rate"],
        mapImg: json["map_img"],
        vehicleBrand: json["vehicle_brand"],
        vehicleModel: json["vehicle_model"],
        commissionRate: json["comission_rate"],
        commissionType: json["comission_type"],
        extraCharge: json["extra_charge"],
        passengerCapacity: json["passenger_capacity"],
        whetherCharge: json["whether_charge"],
        status: json["status"],
        createdAt: json["created_at"],
        driverPickupTime: _toInt(json["dri_pic_time"]),
        driverPickupDrop: json["dri_pic_drop"],

        dropPrice: _toDouble(json["drop_price"]),
        dropKm: _toDouble(json["drop_km"]),
        dropHour: _toDouble(json["drop_hour"]),
        dropTime: _toDouble(json["drop_time"]),

        driverId: json["driver_id"] == null
            ? []
            : List<int>.from(json["driver_id"].map((x) => x)),

        availableVehicles: json["available_drivers"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "image": image,
        "name": name,
        "description": description,
        "max_weight_kg": maxWeightKg,
        "min_km_distance": minKmDistance,
        "min_km_price": minKmPrice,
        "after_km_price": afterKmPrice,
        "minimum_fare": minimumFare,
        "maximum_fare": maximumFare,
        "bidding": bidding,
        "weight_surcharge_enabled": weightSurchargeEnabled,
        "base_weight_threshold": baseWeightThreshold,
        "weight_increment": weightIncrement,
        "surcharge_rate": surchargeRate,
        "map_img": mapImg,
        "vehicle_brand": vehicleBrand,
        "vehicle_model": vehicleModel,
        "comission_rate": commissionRate,
        "comission_type": commissionType,
        "extra_charge": extraCharge,
        "passenger_capacity": passengerCapacity,
        "whether_charge": whetherCharge,
        "status": status,
        "created_at": createdAt,
        "dri_pic_time": driverPickupTime,
        "dri_pic_drop": driverPickupDrop,
        "drop_price": dropPrice,
        "drop_km": dropKm,
        "drop_hour": dropHour,
        "drop_time": dropTime,
        "driver_id":
            driverId == null ? [] : List<dynamic>.from(driverId!.map((x) => x)),
        "available_drivers": availableVehicles,
      };
}

// -----------------------------------------------------
// SAFE DOUBLE PARSER
// -----------------------------------------------------
double _toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}

int _toInt(dynamic value) {
  if (value == null) return 0;

  if (value is int) return value;

  if (value is double) return value.toInt();

  return int.tryParse(value.toString()) ?? 0;
}
