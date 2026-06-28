import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:poolpal/api_code/all_request_data_api_controller.dart';
import 'package:poolpal/api_code/support_chat_controller.dart';
import 'package:poolpal/api_model/all_request_api_model.dart';
import 'package:poolpal/api_model/support_ticket_model.dart';
import 'package:poolpal/app_screen/support_chat_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  late final AllRequestDataApiController _ridesCtrl;
  late final SupportChatController _chatCtrl;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _ridesCtrl = Get.isRegistered<AllRequestDataApiController>()
        ? Get.find<AllRequestDataApiController>()
        : Get.put(AllRequestDataApiController());
    _chatCtrl = Get.isRegistered<SupportChatController>()
        ? Get.find<SupportChatController>()
        : Get.put(SupportChatController());
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('userLogin');
    if (uid == null) return;
    final decoded = jsonDecode(uid);
    _userId = decoded['id']?.toString();
    if (_userId == null) return;

    _ridesCtrl.fetchRecentRides(uid: _userId!);
    _chatCtrl.fetchSupportChatHistory(uid: _userId!);
    _chatCtrl.fetchMyTickets(uid: _userId!);
    _chatCtrl.fetchContactInfo(uid: _userId!);
  }

  Future<void> _callSupport() async {
    final contact = _chatCtrl.supportContact;
    if (contact != null && contact['phone'] != null) {
      final uri = Uri.parse('tel:${contact['phone']}');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open phone dialer')),
          );
        }
      }
    } else {
      if (_userId != null) {
        await _chatCtrl.fetchContactInfo(uid: _userId!);
        final c = _chatCtrl.supportContact;
        if (c != null && c['phone'] != null) {
          final uri = Uri.parse('tel:${c['phone']}');
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri);
            return;
          }
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Support contact not available. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _startNewChat({String? prefilledSubject}) {
    if (_userId == null) return;
    final subjectCtrl = TextEditingController(text: prefilledSubject ?? '');
    final messageCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "Start Chat Support",
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Describe your issue to start a conversation",
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: subjectCtrl,
                decoration: InputDecoration(
                  labelText: "Subject",
                  hintText: "Brief description of your issue",
                  labelStyle: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    color: Colors.grey.shade500,
                  ),
                  hintStyle: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    color: Colors.grey.shade400,
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: theamcolor, width: 1.5),
                  ),
                  prefixIcon: Icon(Icons.subject, color: Colors.grey.shade400),
                ),
                style: const TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  color: Color(0xFF1A1A1A),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Please enter a subject' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: messageCtrl,
                decoration: InputDecoration(
                  labelText: "Message",
                  hintText: "Describe your issue in detail",
                  labelStyle: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    color: Colors.grey.shade500,
                  ),
                  hintStyle: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    color: Colors.grey.shade400,
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: theamcolor, width: 1.5),
                  ),
                  prefixIcon: Icon(Icons.message_outlined, color: Colors.grey.shade400),
                ),
                style: const TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  color: Color(0xFF1A1A1A),
                ),
                maxLines: 3,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Please enter a message' : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => _createAndOpenTicket(
                    ctx: ctx,
                    formKey: formKey,
                    subject: subjectCtrl.text.trim(),
                    message: messageCtrl.text.trim(),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theamcolor,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    "Start Chat",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createAndOpenTicket({
    required BuildContext ctx,
    required GlobalKey<FormState> formKey,
    required String subject,
    required String message,
  }) async {
    if (!formKey.currentState!.validate()) return;

    Navigator.pop(ctx);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: theamcolor),
              const SizedBox(height: 16),
              const Text(
                "Creating ticket...",
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 14,
                  decoration: TextDecoration.none,
                  color: Color(0xFF1A1A1A),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final result = await _chatCtrl.createTicket(
      uid: _userId!,
      supportType: 'chat',
      subject: subject,
      initialMessage: message,
    );

    if (!mounted) return;
    Navigator.pop(context);

    if (result != null && result['ticket_id'] != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SupportChatScreen(
            ticketId: result['ticket_id'],
            subject: subject,
          ),
        ),
      ).then((_) {
        if (_userId != null) _chatCtrl.fetchMyTickets(uid: _userId!);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to create support ticket. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _openExistingTicket(SupportTicket ticket) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SupportChatScreen(
          ticketId: ticket.ticketId,
          subject: ticket.subject,
        ),
      ),
    ).then((_) {
      if (_userId != null) _chatCtrl.fetchMyTickets(uid: _userId!);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: Color(0xFF1A1A1A)),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: const Text(
          "Support",
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A1A1A),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),

            // ── Support action buttons ──
            GetBuilder<SupportChatController>(
              builder: (ctrl) {
                final contact = ctrl.supportContact;
                final name = contact?['name'] ?? 'Speak with our team';
                final hours = contact?['available_hours'];
                final subtitle = hours != null ? '$name ($hours)' : name;

                return Row(
                  children: [
                    Expanded(
                      child: _supportOptionCard(
                        icon: Icons.phone_rounded,
                        title: "Call Support",
                        subtitle: subtitle,
                        onTap: _callSupport,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _supportOptionCard(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: "Chat Support",
                        subtitle: "Get instant help",
                        onTap: () => _startNewChat(),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            // ── Active conversations ──
            GetBuilder<SupportChatController>(
              builder: (ctrl) {
                if (ctrl.isTicketsLoading) return const SizedBox.shrink();

                final openTickets = ctrl.tickets.where(
                    (t) => t.status == 'open' || t.status == 'in_progress');

                if (openTickets.isEmpty && !ctrl.hasPreviousChat) {
                  return const SizedBox.shrink();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Active conversations",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 10),

                    ...openTickets.map((ticket) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ticketCard(ticket),
                        )),

                    if (openTickets.isEmpty && ctrl.hasPreviousChat)
                      _previousChatCard(ctrl),

                    const SizedBox(height: 20),
                  ],
                );
              },
            ),

            // ── Recent rides ──
            const Text(
              "Choose a ride to get help with:",
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 12),

            GetBuilder<AllRequestDataApiController>(
              builder: (ctrl) {
                if (ctrl.recentRidesLoading) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: CircularProgressIndicator(color: theamcolor),
                    ),
                  );
                }

                if (ctrl.recentRides.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Icon(
                            Icons.directions_car_outlined,
                            size: 24,
                            color: Colors.grey.shade400,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "No recent rides found",
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            color: Colors.grey.shade500,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ctrl.recentRides.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _rideCard(ctrl.recentRides[index]);
                  },
                );
              },
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _previousChatCard(SupportChatController ctrl) {
    return GestureDetector(
      onTap: () => _startNewChat(),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Icon(
                Icons.support_agent_rounded,
                color: theamcolor,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Support",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ctrl.lastMessagePreview,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _ticketCard(SupportTicket ticket) {
    final statusColor = ticket.status == 'open'
        ? Colors.blue
        : ticket.status == 'in_progress'
            ? Colors.orange
            : Colors.green;

    return GestureDetector(
      onTap: () => _openExistingTicket(ticket),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Icon(
                Icons.chat_bubble_rounded,
                color: theamcolor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ticket.subject,
                    style: const TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        ticket.status.replaceAll('_', ' ').toUpperCase(),
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                      if (ticket.unreadCount > 0) ...[
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${ticket.unreadCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _rideCard(ReuqestList ride) {
    final statusText = _statusLabel(ride.status);
    final statusColor = _statusColor(ride.status);
    final from = ride.pickup?.title ?? ride.pickup?.subtitle ?? '—';
    final to = ride.drop?.title ?? ride.drop?.subtitle ?? '—';
    final pickupSubtitle = ride.pickup?.subtitle ?? '';
    final dropSubtitle = ride.drop?.subtitle ?? '';
    final vehicle = ride.vehicleName ?? ride.pName ?? 'Ride';
    final date = ride.startTime ?? '';

    return GestureDetector(
      onTap: () => _startNewChat(
        prefilledSubject: "Help with $vehicle ride${date.isNotEmpty ? ' on $date' : ''}",
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header: vehicle + name + date + status ──
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    padding: const EdgeInsets.all(6),
                    child: Image.network(
                      ride.vehicleImage ?? '',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.directions_car_rounded,
                        color: theamcolor,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vehicle,
                          style: const TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        if (date.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            date,
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Route card ──
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Column(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: theamcolor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Container(
                          width: 1.5,
                          height: 30,
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          color: Colors.grey.shade300,
                        ),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          from,
                          style: const TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        if (pickupSubtitle.isNotEmpty)
                          Text(
                            pickupSubtitle,
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        const SizedBox(height: 14),
                        Text(
                          to,
                          style: const TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        if (dropSubtitle.isNotEmpty)
                          Text(
                            dropSubtitle,
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Get Help button ──
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: SizedBox(
                width: double.infinity,
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: () => _startNewChat(
                    prefilledSubject: "Help with $vehicle ride${date.isNotEmpty ? ' on $date' : ''}",
                  ),
                  icon: Icon(Icons.headset_mic_rounded, size: 16, color: theamcolor),
                  label: Text(
                    'Get help with this ride',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theamcolor,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _supportOptionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Icon(icon, color: theamcolor, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 11,
                color: Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(String? status) {
    final s = status?.toLowerCase() ?? '';
    if (s == 'complete' || s == 'completed') return 'Completed';
    if (s == 'cancel' || s == 'cancelled') return 'Cancelled';
    final n = int.tryParse(s) ?? -1;
    if (n == 1) return 'Searching';
    if (n == 2) return 'Driver Arriving';
    if (n == 3) return 'OTP';
    if (n == 4) return 'Cancelled';
    if (n == 5 || n == 6) return 'On Ride';
    if (n == 7) return 'Payment Pending';
    if (n == 8) return 'Completed';
    return 'In Progress';
  }

  Color _statusColor(String? status) {
    final s = status?.toLowerCase() ?? '';
    if (s == 'complete' || s == 'completed') return Colors.green;
    if (s == 'cancel' || s == 'cancelled') return Colors.red;
    final n = int.tryParse(s) ?? -1;
    if (n == 7) return Colors.orange;
    if (n >= 1) return Colors.blue;
    return Colors.grey;
  }
}
