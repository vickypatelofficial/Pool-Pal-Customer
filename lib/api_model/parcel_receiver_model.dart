// To parse this JSON data, do:
//
//     final previousReceiverModel = previousReceiverModelFromJson(jsonString);

import 'dart:convert';

PreviousReceiverModel previousReceiverModelFromJson(String str) =>
    PreviousReceiverModel.fromJson(json.decode(str));

String previousReceiverModelToJson(PreviousReceiverModel data) =>
    json.encode(data.toJson());

class PreviousReceiverModel {
  int? responseCode;
  bool? result;
  String? message;
  ReceiverData? data;

  PreviousReceiverModel({
    this.responseCode,
    this.result,
    this.message,
    this.data,
  });

  factory PreviousReceiverModel.fromJson(Map<String, dynamic> json) =>
      PreviousReceiverModel(
        responseCode: json["ResponseCode"],
        result: json["Result"],
        message: json["message"],
        data: json["data"] == null ? null : ReceiverData.fromJson(json["data"]),
      );

  Map<String, dynamic> toJson() => {
        "ResponseCode": responseCode,
        "Result": result,
        "message": message,
        "data": data?.toJson(),
      };
}

class ReceiverData {
  String? parcelDescription;
  String? receiverName;
  String? receiverPhone;
  String? receiverCountryCode;

  ReceiverData({
    this.parcelDescription,
    this.receiverName,
    this.receiverPhone,
    this.receiverCountryCode,
  });

  factory ReceiverData.fromJson(Map<String, dynamic> json) => ReceiverData(
        parcelDescription: json["parcel_description"],
        receiverName: json["receiver_name"],
        receiverPhone: json["receiver_phone"],
        receiverCountryCode: json["receiver_country_code"],
      );

  Map<String, dynamic> toJson() => {
        "parcel_description": parcelDescription,
        "receiver_name": receiverName,
        "receiver_phone": receiverPhone,
        "receiver_country_code": receiverCountryCode,
      };
}
