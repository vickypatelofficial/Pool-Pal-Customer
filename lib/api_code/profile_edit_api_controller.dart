import 'dart:convert';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:path_provider/path_provider.dart';
import 'package:poolpal/api_model/profile_update_model.dart';
import 'package:poolpal/utills/token_manager.dart';
import '../common_code/config.dart';

class ProfileeditApiController extends GetxController implements GetxService {
  bool isLoading = false;

  File? profileImage;
  XFile? xFileImageProfile;

  // ==========================================================
  // 🔥 FIXED IMAGE COMPRESSION (PNG/JPG/WEBP)
  // ==========================================================
  Future<File?> alwaysCompressImage(File file) async {
    try {
      final dir = await getTemporaryDirectory();
      File currentFile = file;

      int fileSize = await currentFile.length();

      // Detect extension from original file
      String ext = file.path.split('.').last.toLowerCase();

      // Ensure correct format for compression
      CompressFormat format = CompressFormat.jpeg;

      if (ext == 'png') {
        format = CompressFormat.png;
      } else if (ext == 'webp') {
        format = CompressFormat.webp;
      }

      print("==== COMPRESSION START ====");
      print("Original Size: ${fileSize / 1024} KB");
      print("Format: $ext");

      int targetSize = 800 * 1024; // 800KB max
      int quality = 90;

      while (fileSize > targetSize && quality >= 40) {
        String targetPath =
            "${dir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.$ext";

        XFile? compressed = await FlutterImageCompress.compressAndGetFile(
          currentFile.path,
          targetPath,
          quality: quality,
          minWidth: 800,
          minHeight: 800,
          format: format,
        );

        if (compressed == null) break;

        currentFile = File(compressed.path);
        fileSize = await currentFile.length();

        print("Compressed size @quality($quality): ${fileSize / 1024} KB");

        quality -= 10;
      }

      print("Final size: ${fileSize / 1024} KB");
      print("==== COMPRESSION DONE ====");

      return currentFile;
    } catch (e) {
      print("Compression Error: $e");
      return file;
    }
  }

  // ==========================================================
  // 🔥 FINAL WORKING API CALL (MATCHES POSTMAN)
  // ==========================================================
  Future<ProfileUpdateModel?> prifileediteApi({
    required String id,
    required String name,
    required String email,
    required String password,
    required String profile_img,
  }) async {
    isLoading = true;
    update();

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(Config.baseurl + Config.editprofile),
      );

      // Add auth token
      final token = await TokenManager.getAccessToken();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      File? finalImageFile;

      // Compress only if user selected image
      if (xFileImageProfile != null) {
        final originalFile = File(xFileImageProfile!.path);
        finalImageFile = await alwaysCompressImage(originalFile);
      }

      // === SAME FIELDS AS POSTMAN ===
      request.fields['id'] = id;
      request.fields['name'] = name;
      request.fields['email'] = email;
      request.fields['password'] = password;

      // -------------------------------
      // 🔥 FIX: Proper File Upload with MIME TYPE
      // -------------------------------
      if (finalImageFile != null) {
        String ext = finalImageFile.path.split('.').last.toLowerCase();

        String mimeType = "jpeg";
        if (ext == "png") mimeType = "png";
        if (ext == "webp") mimeType = "webp";

        request.files.add(
          http.MultipartFile(
            'profile_img',
            finalImageFile.openRead(),
            await finalImageFile.length(),
            filename: finalImageFile.path.split('/').last,
            contentType: MediaType('image', mimeType),
          ),
        );
      }

      http.StreamedResponse response = await request.send();
      String resString = await response.stream.bytesToString();

      print("PROFILE UPDATE RESP: $resString");

      Map<String, dynamic> jsonData = jsonDecode(resString);

      ProfileUpdateModel model = ProfileUpdateModel.fromJson(jsonData);

      Fluttertoast.showToast(msg: model.message ?? "");

      isLoading = false;
      update();

      return model;
    } catch (e, s) {
      print("ERROR: $e");
      print("STACK: $s");

      Fluttertoast.showToast(msg: "Failed to update profile");

      isLoading = false;
      update();
      return null;
    }
  }
}
