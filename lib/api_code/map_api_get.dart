import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:poolpal/common_code/config.dart';
import '../api_model/map_api_model.dart';

class MapSuggestGetApiController extends GetxController implements GetxService {
  MapApiModel? mapApiModel;
  bool isLoading = false;
  bool suppressNextSearch = false;

  Future<void> mapApi({
    required String suggestkey,
  }) async {
    if (suppressNextSearch) {
      suppressNextSearch = false;
      return;
    }
    try {
      isLoading = true;
      update();

      final String url =
          "https://maps.googleapis.com/maps/api/place/textsearch/json"
          "?query=${Uri.encodeQueryComponent(suggestkey)}"
          "&key=${Config.mapkey}";

      final response = await http.get(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        print("📍 Google API Status: ${data["status"]}");

        if (data["status"] == "OK") {
          mapApiModel = mapApiModelFromJson(response.body);
        } else {
          print("❌ Google Maps Error: ${data["status"]}");
          mapApiModel = null;
        }
      } else {
        print("❌ HTTP Error: ${response.statusCode}");
        mapApiModel = null;
      }
    } catch (e) {
      print("⚠ Exception in mapApi(): $e");
      mapApiModel = null;
    } finally {
      isLoading = false;
      update();
    }
  }
}
