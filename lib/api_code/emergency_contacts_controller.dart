import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/api_model/emergency_contact_model.dart';
import '../common_code/common_button.dart';

class EmergencyContactsController extends GetxController {
  var isLoading = false.obs;
  var contacts = <ContactData>[].obs;

  Future<void> fetchContacts(dynamic uid, {required dynamic context}) async {
    isLoading.value = true;
    try {
      Map body = {"uid": uid};
      final response = await ApiHandler.post(
        Config.baseurl + Config.emergencycontacts,
        body: jsonEncode(body),
        headers: {
          "Content-type": "application/json",
          "Accept": "application/json"
        },
        context: context,
      );

      if (response.success && response.data != null) {
        var data = EmergencyContactModel.fromJson(response.data);
        if (data.result == true) {
          contacts.value = data.contacts ?? [];
        }
      }
    } catch (e) {
      print("Error fetching emergency contacts: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> addEmergencyContact({
    required dynamic uid,
    required String name,
    required String phone,
    required dynamic context,
  }) async {
    isLoading.value = true;
    try {
      Map body = {
        "uid": uid,
        "name": name,
        "phone": phone,
      };
      
      final response = await ApiHandler.post(
        Config.baseurl + Config.emergencycontacts,
        body: jsonEncode(body),
        headers: {
          "Content-type": "application/json",
          "Accept": "application/json"
        },
        context: context,
      );

      if (response.success && response.data != null) {
        if (response.data["Result"] == true || response.data["ResponseCode"] == 200) {
          await fetchContacts(uid, context: context);
          snackbar(context: context, text: response.data["message"] ?? "Contact added successfully");
          return true;
        } else {
          snackbar(context: context, text: response.data["message"] ?? "Failed to add contact");
        }
      }
    } catch (e) {
      print("Error adding emergency contact: $e");
      snackbar(context: context, text: "Error: $e");
    } finally {
      isLoading.value = false;
    }
    return false;
  }

  Future<bool> deleteEmergencyContact({
    required dynamic uid,
    required String contactId,
    required dynamic context,
  }) async {
    isLoading.value = true;
    try {
      Map body = {
        "uid": uid,
        "id": contactId,
      };

      final response = await ApiHandler.post(
        Config.baseurl + Config.emergencycontactdelete,
        body: jsonEncode(body),
        headers: {
          "Content-type": "application/json",
          "Accept": "application/json"
        },
        context: context,
      );

      if (response.success && response.data != null) {
        if (response.data["Result"] == true) {
          await fetchContacts(uid, context: context);
          snackbar(context: context, text: response.data["message"] ?? "Contact deleted successfully");
          return true;
        } else {
          snackbar(context: context, text: response.data["message"] ?? "Failed to delete contact");
        }
      }
    } catch (e) {
      print("Error deleting emergency contact: $e");
      snackbar(context: context, text: "Something went wrong");
    } finally {
      isLoading.value = false;
    }
    return false;
  }
}
