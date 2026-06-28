import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:poolpal/api_code/emergency_contacts_controller.dart';
import 'package:poolpal/api_model/emergency_contact_model.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() => _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  final EmergencyContactsController _controller = Get.put(EmergencyContactsController());
  var userid;
  String? _sosNumber;
  String? _sosName;

  @override
  void initState() {
    super.initState();
    _getUserData();
  }

  _getUserData() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    if (uid != null) {
      var decodeUid = jsonDecode(uid);
      userid = decodeUid["id"];
      _controller.fetchContacts(userid, context: context);
      _loadSOSNumber();
    }
  }

  _loadSOSNumber() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    setState(() {
      _sosNumber = preferences.getString("sos_number");
      _sosName = preferences.getString("sos_name");
    });
  }

  _setSOSNumber(ContactData contact) async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setString("sos_number", contact.phone ?? "");
    await preferences.setString("sos_name", contact.name ?? "");
    _loadSOSNumber();
    snackbar(context: context, text: "${contact.name} set as emergency SOS contact");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Emergency Contacts",
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1A1A1A),
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: Obx(() {
        if (_controller.isLoading.value && _controller.contacts.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (_controller.contacts.isEmpty) {
          return Column(
            children: [
              if (_sosNumber != null) _buildSOSSection(),
              Expanded(child: _buildEmptyState()),
            ],
          );
        }

        return SingleChildScrollView(
          child: Column(
            children: [
              if (_sosNumber != null) _buildSOSSection(),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                itemCount: _controller.contacts.length,
                itemBuilder: (context, index) {
                  final contact = _controller.contacts[index];
                  return _buildContactTile(contact);
                },
              ),
            ],
          ),
        );
      }),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: () => _showAddContactSheet(),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.black87,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                'Add Emergency Contact',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  fontFamily: AppFonts.fontFamily,
                  letterSpacing: -0.3,
                  color: const Color(0xFF1A1A1A),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSOSSection() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.red.shade600, Colors.red.shade800],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.flash_on_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Active SOS Contact",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _sosName ?? "Unknown",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  _sosNumber ?? "",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              launchUrl(Uri.parse("tel:$_sosNumber"));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.red.shade700,
              shape: const CircleBorder(),
              padding: const EdgeInsets.all(12),
              elevation: 0,
            ),
            child: const Icon(Icons.phone_enabled_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.emergency_outlined, size: 64, color: Colors.red.shade400),
          ),
          const SizedBox(height: 24),
          Text(
            "No emergency contacts yet",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              fontFamily: AppFonts.fontFamily,
              color: const Color(0xFF1A1A1A),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              "Add people you trust to notify in case of an emergency.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
                fontFamily: AppFonts.fontFamily,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactTile(ContactData contact) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              contact.name?.isNotEmpty == true ? contact.name![0].toUpperCase() : "?",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: primaryColor,
                fontFamily: AppFonts.fontFamily,
              ),
            ),
          ),
        ),
        title: Text(
          contact.name ?? "Unknown",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFamily: AppFonts.fontFamily,
            color: const Color(0xFF1A1A1A),
          ),
        ),
        subtitle: Text(
          contact.phone ?? "",
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade500,
            fontFamily: AppFonts.fontFamily,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_sosNumber == contact.phone)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "SOS",
                  style: TextStyle(
                    color: Colors.red.shade700,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              )
            else
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.star_border_rounded, color: Colors.amber.shade700, size: 22),
                onPressed: () => _setSOSNumber(contact),
                tooltip: "Set as SOS",
              ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.delete_outline_rounded, color: Colors.red.shade400, size: 22),
              onPressed: () => _confirmDelete(contact),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(ContactData contact) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Remove Contact", style: TextStyle(fontFamily: AppFonts.fontFamily, fontWeight: FontWeight.w800)),
        content: Text("Are you sure you want to remove ${contact.name} from emergency contacts?", style: TextStyle(fontFamily: AppFonts.fontFamily)),
        actions: [
          TextButton(
            child: Text("Cancel", style: TextStyle(color: Colors.grey, fontFamily: AppFonts.fontFamily)),
            onPressed: () => Navigator.pop(ctx),
          ),
          TextButton(
            child: const Text("Remove", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.pop(ctx);
              _controller.deleteEmergencyContact(
                uid: userid.toString(),
                contactId: contact.id!,
                context: context,
              );
            },
          ),
        ],
      ),
    );
  }

  void _showAddContactSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddContactBottomSheet(
        onAdd: (name, phone) async {
          final success = await _controller.addEmergencyContact(
            uid: userid,
            name: name,
            phone: phone,
            context: context,
          );
          if (success) Navigator.pop(ctx);
        },
      ),
    );
  }
}

class _AddContactBottomSheet extends StatefulWidget {
  final Function(String, String) onAdd;
  const _AddContactBottomSheet({required this.onAdd});

  @override
  State<_AddContactBottomSheet> createState() => _AddContactBottomSheetState();
}

class _AddContactBottomSheetState extends State<_AddContactBottomSheet> {
  final EmergencyContactsController _controller = Get.find<EmergencyContactsController>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  Future<void> _pickFromContacts() async {
    if (await Permission.contacts.request().isGranted) {
      final contactId = await FlutterContacts.native.showPicker();
      if (contactId != null) {
        final contact = await FlutterContacts.get(contactId, properties: {ContactProperty.phone});
        if (contact != null) {
          setState(() {
            _nameController.text = contact.displayName ?? "";
            if (contact.phones.isNotEmpty) {
              _phoneController.text = contact.phones.first.number.replaceAll(RegExp(r'[^0-9]'), '');
            }
          });
        }
      }
    } else {
      snackbar(context: context, text: "Contact permission is required to pick from contacts");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Add Contact",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    fontFamily: AppFonts.fontFamily,
                    color: const Color(0xFF1A1A1A),
                    letterSpacing: -0.5,
                  ),
                ),
                TextButton.icon(
                  onPressed: _pickFromContacts,
                  icon: const Icon(Icons.contacts_rounded, size: 18),
                  label: Text("Pick Contact", style: TextStyle(fontFamily: AppFonts.fontFamily, fontWeight: FontWeight.w700)),
                  style: TextButton.styleFrom(foregroundColor: primaryColor),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildLabel("Full Name"),
            const SizedBox(height: 8),
            _buildField(
              controller: _nameController,
              hint: "Enter contact name",
              icon: Icons.person_outline_rounded,
              keyboardType: TextInputType.name,
            ),
            const SizedBox(height: 20),
            _buildLabel("Mobile Number"),
            const SizedBox(height: 8),
            _buildField(
              controller: _phoneController,
              hint: "Enter mobile number",
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: Obx(() => ElevatedButton(
                onPressed: _controller.isLoading.value 
                  ? null 
                  : () {
                    if (_nameController.text.trim().isEmpty || _phoneController.text.trim().isEmpty) {
                      snackbar(context: context, text: "Please enter name and phone number");
                      return;
                    }
                    widget.onAdd(_nameController.text.trim(), _phoneController.text.trim());
                  },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.black87,
                  elevation: 0,
                  disabledBackgroundColor: primaryColor.withOpacity(0.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _controller.isLoading.value
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black87,
                      ),
                    )
                  : Text(
                      'Save Contact',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFamily: AppFonts.fontFamily,
                        letterSpacing: -0.3,
                        color: const Color(0xFF1A1A1A),
                      ),
                    ),
              )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: const Color(0xFF1A1A1A),
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.fontFamily,
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          fontFamily: AppFonts.fontFamily,
          color: const Color(0xFF1A1A1A),
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: Icon(icon, color: Colors.grey.shade500, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        ),
      ),
    );
  }
}
