// To parse this JSON data, do:
//
//     final parcelCalculateModel = parcelCalculateModelFromJson(jsonString);

import 'dart:convert';

ParcelCalculateModel parcelCalculateModelFromJson(String str) =>
    ParcelCalculateModel.fromJson(json.decode(str));

String parcelCalculateModelToJson(ParcelCalculateModel data) =>
    json.encode(data.toJson());

class ParcelCalculateModel {
  int? responseCode;
  bool? result;
  String? message;
  int? offerExpireTime;
  double? totKm;
  double? dropPrice;
  double? weightSurcharge;
  int? totHour;
  int? totMinute;
  List<int>? driverId;
  List<CalDriver>? calDriver;

  ParcelCalculateModel({
    this.responseCode,
    this.result,
    this.message,
    this.offerExpireTime,
    this.totKm,
    this.dropPrice,
    this.weightSurcharge,
    this.totHour,
    this.totMinute,
    this.driverId,
    this.calDriver,
  });

  factory ParcelCalculateModel.fromJson(Map<String, dynamic> json) =>
      ParcelCalculateModel(
        responseCode: json["ResponseCode"],
        result: json["Result"],
        message: json["message"],
        offerExpireTime: json["offer_expire_time"],
        totKm: (json["tot_km"] != null) ? json["tot_km"].toDouble() : 0.0,
        dropPrice:
            (json["drop_price"] != null) ? json["drop_price"].toDouble() : 0.0,
        weightSurcharge: (json["weight_surcharge"] != null)
            ? json["weight_surcharge"].toDouble()
            : 0.0,
        totHour: json["tot_hour"],
        totMinute: json["tot_minute"],
        driverId: json["driver_id"] == null
            ? []
            : List<int>.from(json["driver_id"].map((x) => x)),
        calDriver: json["caldriver"] == null
            ? []
            : List<CalDriver>.from(
                json["caldriver"].map((x) => CalDriver.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "message": message,
        "offer_expire_time": offerExpireTime,
        "tot_km": totKm,
        "drop_price": dropPrice,
        "weight_surcharge": weightSurcharge,
        "tot_hour": totHour,
        "tot_minute": totMinute,
        "driver_id":
            driverId == null ? [] : List<dynamic>.from(driverId!.map((x) => x)),
        "caldriver": calDriver == null
            ? []
            : List<dynamic>.from(calDriver!.map((x) => x.toJson())),
      };
}

class CalDriver {
  int? id;
  String? image;
  String? name;
  String? description;
  String? latitude;
  String? longitude;
  int? vehicleId;
  String? mapImg;
  String? vehicleBrand;
  String? vehicleModel;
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
  String? serviceCategory;
  String? minimumFare;
  String? maximumFare;
  String? createdAt;
  String? maxWeightKg;

  CalDriver({
    this.id,
    this.image,
    this.name,
    this.description,
    this.latitude,
    this.longitude,
    this.vehicleId,
    this.mapImg,
    this.vehicleBrand,
    this.vehicleModel,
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
    this.serviceCategory,
    this.minimumFare,
    this.maximumFare,
    this.createdAt,
    this.maxWeightKg,
  });

  factory CalDriver.fromJson(Map<String, dynamic> json) => CalDriver(
        id: json["id"],
        image: json["image"],
        name: json["name"],
        description: json["description"],
        latitude: json["latitude"],
        longitude: json["longitude"],
        vehicleId: json["vehicle_id"],
        mapImg: json["map_img"],
        vehicleBrand: json["vehicle_brand"],
        vehicleModel: json["vehicle_model"],
        minKmDistance: json["min_km_distance"],
        minKmPrice: json["min_km_price"],
        afterKmPrice: json["after_km_price"],
        comissionRate: json["comission_rate"],
        comissionType: json["comission_type"],
        extraCharge: json["extra_charge"],
        passengerCapacity: json["passenger_capacity"],
        bidding: json["bidding"],
        whetherCharge: json["whether_charge"],
        status: json["status"],
        serviceCategory: json["service_category"],
        minimumFare: json["minimum_fare"],
        maximumFare: json["maximum_fare"],
        createdAt: json["created_at"],
        maxWeightKg: json["max_weight_kg"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "image": image,
        "name": name,
        "description": description,
        "latitude": latitude,
        "longitude": longitude,
        "vehicle_id": vehicleId,
        "map_img": mapImg,
        "vehicle_brand": vehicleBrand,
        "vehicle_model": vehicleModel,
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
        "service_category": serviceCategory,
        "minimum_fare": minimumFare,
        "maximum_fare": maximumFare,
        "created_at": createdAt,
        "max_weight_kg": maxWeightKg,
      };
}
