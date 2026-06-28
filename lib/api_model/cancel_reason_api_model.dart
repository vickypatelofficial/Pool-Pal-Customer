// To parse this JSON data, do
//
//     final cancelReasonModel = cancelReasonModelFromJson(jsonString);

import 'dart:convert';

CancelReasonModel cancelReasonModelFromJson(String str) => CancelReasonModel.fromJson(json.decode(str));

String cancelReasonModelToJson(CancelReasonModel data) => json.encode(data.toJson());

class CancelReasonModel {
  int? responseCode;
  bool? result;
  String? message;
  List<RideCancelList>? rideCancelList;
  String cancellationWarning;
  String cancellationCharge;
  String chargeDescription;

  CancelReasonModel({
    this.responseCode,
    this.result,
    this.message,
    this.rideCancelList,
    this.cancellationWarning = '',
    this.cancellationCharge = '0',
    this.chargeDescription = '',
  });

  factory CancelReasonModel.fromJson(Map<String, dynamic> json) => CancelReasonModel(
    responseCode: json["ResponseCode"],
    result: json["Result"],
    message: json["message"],
    rideCancelList: json["ride_cancel_list"] is List ? List<RideCancelList>.from((json["ride_cancel_list"] as List).map((x) => RideCancelList.fromJson(x))) : [],
    cancellationWarning: json["cancellation_warning"]?.toString() ?? '',
    cancellationCharge: json["cancellation_charge"]?.toString() ?? '0',
    chargeDescription: json["charge_description"]?.toString() ?? '',
  );

  Map<String, dynamic> toJson() => {
    "ResponseCode": responseCode,
    "Result": result,
    "message": message,
    "ride_cancel_list": rideCancelList == null ? [] : List<dynamic>.from(rideCancelList!.map((x) => x.toJson())),
    "cancellation_warning": cancellationWarning,
    "cancellation_charge": cancellationCharge,
    "charge_description": chargeDescription,
  };
}

class RideCancelList {
  int? id;
  String? title;

  RideCancelList({
    this.id,
    this.title,
  });

  factory RideCancelList.fromJson(Map<String, dynamic> json) => RideCancelList(
    id: json["id"],
    title: json["title"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "title": title,
  };
}
