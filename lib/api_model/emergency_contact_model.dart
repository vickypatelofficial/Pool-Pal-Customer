import 'dart:convert';

EmergencyContactModel emergencyContactModelFromJson(String str) =>
    EmergencyContactModel.fromJson(json.decode(str));

String emergencyContactModelToJson(EmergencyContactModel data) =>
    json.encode(data.toJson());

class EmergencyContactModel {
  bool? result;
  String? message;
  List<ContactData>? contacts;

  EmergencyContactModel({
    this.result,
    this.message,
    this.contacts,
  });

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) =>
      EmergencyContactModel(
        result: json["Result"],
        message: json["message"],
        contacts: json["contacts"] == null
            ? []
            : List<ContactData>.from(
                json["contacts"]!.map((x) => ContactData.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "Result": result,
        "message": message,
        "contacts": contacts == null
            ? []
            : List<dynamic>.from(contacts!.map((x) => x.toJson())),
      };
}

class ContactData {
  String? id;
  String? name;
  String? phone;

  ContactData({
    this.id,
    this.name,
    this.phone,
  });

  factory ContactData.fromJson(Map<String, dynamic> json) => ContactData(
        id: json["id"]?.toString(),
        name: json["name"],
        phone: json["phone"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "phone": phone,
      };
}
