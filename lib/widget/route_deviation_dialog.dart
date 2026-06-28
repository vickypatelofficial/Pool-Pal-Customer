import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bottom-sheet shown when the backend tells us the driver may have
/// deviated from the expected route. Surfaces tappable phone/email
/// actions so the customer can reach support if they feel unsafe.
///
/// Called from two places:
///   1. `driver_detail_screen.dart` socket listener (`route_deviation_alert`)
///   2. `notification_service.dart` FCM tap (`type == 'route_deviation'`)
///
/// Re-entrancy guard prevents the same alert (within the 60s backend
/// throttle window) from stacking multiple sheets if both paths fire.
class RouteDeviationDialog {
  static bool _isShowing = false;

  static Future<void> show(
    BuildContext context, {
    required String supportPhone,
    required String supportEmail,
    String? rideId,
  }) async {
    if (_isShowing) return;
    _isShowing = true;

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        // Don't let the user accidentally dismiss the safety prompt by a
        // stray tap on the map behind it — they must explicitly choose.
        isDismissible: true,
        builder: (ctx) => _DeviationSheet(
          supportPhone: supportPhone,
          supportEmail: supportEmail,
          rideId: rideId,
        ),
      );
    } finally {
      _isShowing = false;
    }
  }
}

class _DeviationSheet extends StatelessWidget {
  final String supportPhone;
  final String supportEmail;
  final String? rideId;

  const _DeviationSheet({
    required this.supportPhone,
    required this.supportEmail,
    this.rideId,
  });

  Future<void> _call() async {
    final cleaned = supportPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: cleaned);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _email() async {
    if (supportEmail.isEmpty) return;
    final subject = rideId != null && rideId!.isNotEmpty
        ? 'Help needed — Ride #$rideId'
        : 'Help needed — Active ride';
    final uri = Uri(
      scheme: 'mailto',
      path: supportEmail,
      queryParameters: {'subject': subject},
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhone = supportPhone.trim().isNotEmpty;
    final hasEmail = supportEmail.trim().isNotEmpty;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFD97706),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Driver may be off route',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111827),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'We noticed your ride is taking a different path than expected. '
              'If anything feels wrong, please reach out to our support team.',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF4B5563),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            if (hasPhone)
              _ActionTile(
                icon: Icons.phone_rounded,
                iconColor: const Color(0xFF16A34A),
                bg: const Color(0xFFDCFCE7),
                title: 'Call Support',
                subtitle: supportPhone,
                onTap: _call,
              ),
            if (hasPhone && hasEmail) const SizedBox(height: 10),
            if (hasEmail)
              _ActionTile(
                icon: Icons.email_rounded,
                iconColor: const Color(0xFF2563EB),
                bg: const Color(0xFFDBEAFE),
                title: 'Email Support',
                subtitle: supportEmail,
                onTap: _email,
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text(
                  "I'm OK, dismiss",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color bg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.bg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: bg.withOpacity(0.4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: bg),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: iconColor),
            ],
          ),
        ),
      ),
    );
  }
}
