// To parse this JSON data, do:
//
// final addParcelVehicleModel = addParcelVehicleModelFromJson(jsonString);

import 'dart:convert';

AddParcelVehicleModel addParcelVehicleModelFromJson(String str) =>
    AddParcelVehicleModel.fromJson(json.decode(str));

String addParcelVehicleModelToJson(AddParcelVehicleModel data) =>
    json.encode(data.toJson());

class AddParcelVehicleModel {
  int? responseCode;
  bool? result;
  String? message;
  int? id;
  SocketData? socketData;

  AddParcelVehicleModel({
    this.responseCode,
    this.result,
    this.message,
    this.id,
    this.socketData,
  });

  factory AddParcelVehicleModel.fromJson(Map<String, dynamic> json) =>
      AddParcelVehicleModel(
        responseCode: json["ResponseCode"],
        result: json["Result"],
        message: json["message"],
        id: json["id"],
        socketData: json["socket_data"] == null
            ? null
            : SocketData.fromJson(json["socket_data"]),
      );

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "message": message,
        "id": id,
        "socket_data": socketData?.toJson(),
      };
}

class SocketData {
  int? id;
  String? uid;
  List<dynamic>? driverid;
  String? vehicleId;
  String? price;
  double? totKm;
  String? totHour;
  String? totMinute;
  String? pickup;
  String? drop;
  int? parcelWeight;
  String? parcelDescription;
  String? receiverName;
  String? receiverPhone;
  int? tip;
  String? bookingType;

  SocketData({
    this.id,
    this.uid,
    this.driverid,
    this.vehicleId,
    this.price,
    this.totKm,
    this.totHour,
    this.totMinute,
    this.pickup,
    this.drop,
    this.parcelWeight,
    this.parcelDescription,
    this.receiverName,
    this.receiverPhone,
    this.tip,
    this.bookingType,
  });

  factory SocketData.fromJson(Map<String, dynamic> json) => SocketData(
        id: json["id"],
        uid: json["uid"],
        driverid: json["driverid"] == null
            ? []
            : List<dynamic>.from(json["driverid"].map((x) => x)),
        vehicleId: json["vehicle_id"],
        price: json["price"],
        totKm: json["tot_km"]?.toDouble(),
        totHour: json["tot_hour"],
        totMinute: json["tot_minute"],
        pickup: json["pickup"],
        drop: json["drop"],
        parcelWeight: json["parcel_weight"],
        parcelDescription: json["parcel_description"],
        receiverName: json["receiver_name"],
        receiverPhone: json["receiver_phone"],
        tip: json["tip"],
        bookingType: json["booking_type"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "uid": uid,
        "driverid":
            driverid == null ? [] : List<dynamic>.from(driverid!.map((x) => x)),
        "vehicle_id": vehicleId,
        "price": price,
        "tot_km": totKm,
        "tot_hour": totHour,
        "tot_minute": totMinute,
        "pickup": pickup,
        "drop": drop,
        "parcel_weight": parcelWeight,
        "parcel_description": parcelDescription,
        "receiver_name": receiverName,
        "receiver_phone": receiverPhone,
        "tip": tip,
        "booking_type": bookingType,
      };
}
