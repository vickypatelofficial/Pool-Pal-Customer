class PreviousHistoryModel {
  final int id;
  final int cId;
  final String subtitle;
  final String dropLon;
  final String dropLat;
  final String dropAddress;
  final String type;

  PreviousHistoryModel({
    required this.id,
    required this.cId,
    required this.subtitle,
    required this.dropLon,
    required this.dropLat,
    required this.dropAddress,
    required this.type,
  });

  factory PreviousHistoryModel.fromJson(Map<String, dynamic> json) {
    return PreviousHistoryModel(
      id: json['id'] ?? 0,
      cId: json['c_id'] ?? 0,
      subtitle: json['subtitle'] ?? "",
      dropLon: json['drop_lon'] ?? "",
      dropLat: json['drop_lat'] ?? "",
      dropAddress: json['drop_address'] ?? "",
      type: json['type'] ?? "",
    );
  }
}
