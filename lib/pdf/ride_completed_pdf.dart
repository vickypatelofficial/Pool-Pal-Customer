// ignore_for_file: unnecessary_import

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart';
import 'package:pdf/widgets.dart' as pw;
import '../api_code/ride_details_controller.dart';

// Brand colours
const _gold = PdfColor.fromInt(0xFFF6C945);

const _dark = PdfColor.fromInt(0xFF1A1A2E);
const _surface = PdfColor.fromInt(0xFFF8F9FA);
const _border = PdfColor.fromInt(0xFFE9ECEF);
const _textPrimary = PdfColor.fromInt(0xFF212529);
const _textSecondary = PdfColor.fromInt(0xFF6C757D);
const _green = PdfColor.fromInt(0xFF28A745);
const _red = PdfColor.fromInt(0xFFDC3545);
const _discountGreen = PdfColor.fromInt(0xFF198754);

Future<Uint8List> makeRideCompletedPdf() async {
  final orderDetailsController = Get.find<OrderDetailsController>();
  final data = orderDetailsController.rideOrderDetails.value?.data;
  final tripDetails = data?.tripDetails;
  final paymentDetails = data?.paymentDetails;
  final driver = data?.driver;
  final vehicle = data?.vehicle;
  final amountPaid = (paymentDetails?.finalPaidAmount ?? _calculateTotal(paymentDetails)).toStringAsFixed(2);

  final pdf = pw.Document();

  pdf.addPage(
    MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 36),
      header: (_) => _buildHeader(data?.requestId),
      footer: (_) => _buildFooter(data?.paymentMethod?.name),
      build: (context) => [
        pw.SizedBox(height: 20),

        // ── Amount Hero ──────────────────────────────────────────────
        _heroAmount(amountPaid),
        pw.SizedBox(height: 24),

        // ── Route ────────────────────────────────────────────────────
        _sectionCard(
          label: 'ROUTE',
          child: pw.Column(children: [
            _locationRow(
              dotColor: _green,
              tag: 'PICKUP',
              tagColor: _green,
              title: tripDetails?.picAddress?.title ?? 'N/A',
              subtitle: tripDetails?.picAddress?.subtitle,
            ),
            pw.Padding(
              padding: const EdgeInsets.only(left: 5),
              child: pw.Container(
                width: 2,
                height: 20,
                color: _border,
              ),
            ),
            _locationRow(
              dotColor: _red,
              tag: 'DROP-OFF',
              tagColor: _red,
              title: tripDetails?.dropAddress?.title ?? 'N/A',
              subtitle: tripDetails?.dropAddress?.subtitle,
            ),
          ]),
        ),
        pw.SizedBox(height: 16),

        // ── Trip Info ─────────────────────────────────────────────────
        _sectionCard(
          label: 'TRIP INFO',
          child: pw.Column(children: [
            _infoGrid([
              _InfoItem('Date & Time', tripDetails?.startTime ?? 'N/A'),
              _InfoItem('Distance', '${tripDetails?.totalDistanceKm?.toStringAsFixed(1) ?? '0'} km'),
              _InfoItem('Duration', _formatDuration(tripDetails?.totalTimeMinutes)),
              _InfoItem('Vehicle', vehicle?.name ?? 'N/A'),
              _InfoItem('Reg. Number', vehicle?.number ?? 'N/A'),
              _InfoItem('Driver', driver?.name ?? 'N/A'),
            ]),
          ]),
        ),
        pw.SizedBox(height: 16),

        // ── Fare Breakdown ────────────────────────────────────────────
        _sectionCard(
          label: 'FARE BREAKDOWN',
          child: pw.Column(children: [
            _fareRow('Base Fare', paymentDetails?.baseFare?.toStringAsFixed(2) ?? '0.00'),
            if ((paymentDetails?.waitTimeFee ?? 0) > 0)
              _fareRow('Waiting Charges', paymentDetails!.waitTimeFee!.toStringAsFixed(2)),
            _fareRow('Platform Fee', paymentDetails?.platformFee?.toStringAsFixed(2) ?? '0.00'),
            if ((paymentDetails?.rideGstAmount ?? 0) > 0)
              _fareRow(
                (paymentDetails?.rideGstPercent ?? 0) > 0
                    ? 'GST on Ride (${paymentDetails!.rideGstPercent!.toStringAsFixed(0)}%)'
                    : 'GST on Ride',
                paymentDetails!.rideGstAmount!.toStringAsFixed(2),
              ),
            if ((paymentDetails?.rideCgst ?? 0) > 0)
              _fareRow(
                (paymentDetails?.rideGstPercent ?? 0) > 0
                    ? '  CGST (${(paymentDetails!.rideGstPercent! / 2).toStringAsFixed(1)}%)'
                    : '  CGST',
                paymentDetails!.rideCgst!.toStringAsFixed(2),
                isSubRow: true,
              ),
            if ((paymentDetails?.rideSgst ?? 0) > 0)
              _fareRow(
                (paymentDetails?.rideGstPercent ?? 0) > 0
                    ? '  SGST (${(paymentDetails!.rideGstPercent! / 2).toStringAsFixed(1)}%)'
                    : '  SGST',
                paymentDetails!.rideSgst!.toStringAsFixed(2),
                isSubRow: true,
              ),
            if ((paymentDetails?.userPlatformGstAmount ?? 0) > 0)
              _fareRow(
                (paymentDetails?.userPlatformGstPercent ?? 0) > 0
                    ? 'GST on Platform Fee (${paymentDetails!.userPlatformGstPercent!.toStringAsFixed(0)}%)'
                    : 'GST on Platform Fee',
                paymentDetails!.userPlatformGstAmount!.toStringAsFixed(2),
              ),
            if ((paymentDetails?.userPlatformCgst ?? 0) > 0)
              _fareRow(
                (paymentDetails?.userPlatformGstPercent ?? 0) > 0
                    ? '  CGST (${(paymentDetails!.userPlatformGstPercent! / 2).toStringAsFixed(1)}%)'
                    : '  CGST',
                paymentDetails!.userPlatformCgst!.toStringAsFixed(2),
                isSubRow: true,
              ),
            if ((paymentDetails?.userPlatformSgst ?? 0) > 0)
              _fareRow(
                (paymentDetails?.userPlatformGstPercent ?? 0) > 0
                    ? '  SGST (${(paymentDetails!.userPlatformGstPercent! / 2).toStringAsFixed(1)}%)'
                    : '  SGST',
                paymentDetails!.userPlatformSgst!.toStringAsFixed(2),
                isSubRow: true,
              ),
            if ((paymentDetails?.tip ?? 0) > 0)
              _fareRow('Tip', paymentDetails!.tip!.toStringAsFixed(2)),
            if ((paymentDetails?.couponDiscount ?? 0) > 0) ...[
              pw.SizedBox(height: 4),
              _fareRow('Coupon Discount', '-${paymentDetails!.couponDiscount!.toStringAsFixed(2)}', isDiscount: true),
            ],
            if ((paymentDetails?.walletPayment ?? 0) > 0)
              _fareRow('Wallet Used', '-${paymentDetails!.walletPayment!.toStringAsFixed(2)}', isDiscount: true),
            pw.SizedBox(height: 10),
            pw.Divider(color: _border, thickness: 1),
            pw.SizedBox(height: 10),
            _totalRow(amountPaid),
          ]),
        ),
        pw.SizedBox(height: 24),
      ],
    ),
  );

  return pdf.save();
}

// ── Header ──────────────────────────────────────────────────────────────────

pw.Widget _buildHeader(dynamic requestId) {
  return pw.Container(
    padding: const EdgeInsets.only(bottom: 16),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: _border, width: 1.5)),
    ),
    child: pw.Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        pw.Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          pw.Text(
            'PoolPal',
            style: pw.TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _dark),
          ),
          pw.Text(
            'Ride Receipt',
            style: const pw.TextStyle(fontSize: 12, color: _textSecondary),
          ),
        ]),
        pw.Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: pw.BoxDecoration(
            color: _gold,
            borderRadius: BorderRadius.circular(20),
          ),
          child: pw.Text(
            '#PL${requestId ?? 'N/A'}',
            style: pw.TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _dark),
          ),
        ),
      ],
    ),
  );
}

// ── Footer ───────────────────────────────────────────────────────────────────

pw.Widget _buildFooter(String? paymentMethod) {
  return pw.Container(
    padding: const EdgeInsets.only(top: 12),
    decoration: const pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: _border, width: 1)),
    ),
    child: pw.Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          'Paid via ${paymentMethod ?? 'Cash'}',
          style: pw.TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _textSecondary),
        ),
        pw.Text(
          'Thank you for riding with PoolPal!',
          style: const pw.TextStyle(fontSize: 11, color: _textSecondary),
        ),
      ],
    ),
  );
}

// ── Hero amount ──────────────────────────────────────────────────────────────

pw.Widget _heroAmount(String amount) {
  return pw.Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
    decoration: pw.BoxDecoration(
      gradient: const pw.LinearGradient(
        colors: [_dark, PdfColor.fromInt(0xFF16213E)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(12),
    ),
    child: pw.Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
      pw.Text(
        'AMOUNT PAID',
        style: const pw.TextStyle(fontSize: 11, color: _gold, letterSpacing: 2),
      ),
      pw.SizedBox(height: 8),
      pw.Text(
        '₹$amount',
        style: pw.TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: PdfColors.white),
      ),
    ]),
  );
}

// ── Section card ──────────────────────────────────────────────────────────────

pw.Widget _sectionCard({required String label, required pw.Widget child}) {
  return pw.Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    pw.Row(children: [
      pw.Container(width: 3, height: 14, color: _gold),
      pw.SizedBox(width: 8),
      pw.Text(
        label,
        style: pw.TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _textSecondary, letterSpacing: 1.2),
      ),
    ]),
    pw.SizedBox(height: 8),
    pw.Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(10),
        border: pw.Border.all(color: _border),
      ),
      child: child,
    ),
  ]);
}

// ── Location row ─────────────────────────────────────────────────────────────

pw.Widget _locationRow({
  required PdfColor dotColor,
  required String tag,
  required PdfColor tagColor,
  required String title,
  String? subtitle,
}) {
  return pw.Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    pw.Container(
      margin: const EdgeInsets.only(top: 3),
      width: 10,
      height: 10,
      decoration: pw.BoxDecoration(color: dotColor, shape: BoxShape.circle),
    ),
    pw.SizedBox(width: 12),
    pw.Expanded(
      child: pw.Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        pw.Text(tag, style: pw.TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: tagColor, letterSpacing: 0.8)),
        pw.SizedBox(height: 2),
        pw.Text(title, style: pw.TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _textPrimary)),
        if (subtitle != null && subtitle.isNotEmpty)
          pw.Text(subtitle, style: const pw.TextStyle(fontSize: 11, color: _textSecondary)),
      ]),
    ),
  ]);
}

// ── Info grid (2-column) ──────────────────────────────────────────────────────

class _InfoItem {
  final String label;
  final String value;
  const _InfoItem(this.label, this.value);
}

pw.Widget _infoGrid(List<_InfoItem> items) {
  final rows = <pw.Widget>[];
  for (int i = 0; i < items.length; i += 2) {
    final left = items[i];
    final right = i + 1 < items.length ? items[i + 1] : null;
    rows.add(
      pw.Row(children: [
        pw.Expanded(child: _infoCell(left.label, left.value)),
        if (right != null) pw.Expanded(child: _infoCell(right.label, right.value)),
      ]),
    );
    if (i + 2 < items.length) rows.add(pw.SizedBox(height: 10));
  }
  return pw.Column(children: rows);
}

pw.Widget _infoCell(String label, String value) {
  return pw.Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: _textSecondary)),
    pw.SizedBox(height: 2),
    pw.Text(value, style: pw.TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _textPrimary)),
  ]);
}

// ── Fare rows ─────────────────────────────────────────────────────────────────

pw.Widget _fareRow(String label, String value,
    {bool isDiscount = false, bool isSubRow = false}) {
  return pw.Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: pw.Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      pw.Text(
        label,
        style: pw.TextStyle(
          fontSize: isSubRow ? 10 : 12,
          color: isSubRow ? _textSecondary : _textSecondary,
        ),
      ),
      pw.Text(
        value,
        style: pw.TextStyle(
          fontSize: isSubRow ? 10 : 12,
          fontWeight: isSubRow ? null : FontWeight.bold,
          color: isDiscount
              ? _discountGreen
              : isSubRow
                  ? _textSecondary
                  : _textPrimary,
        ),
      ),
    ]),
  );
}

pw.Widget _totalRow(String amount) {
  return pw.Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: pw.BoxDecoration(
      color: _gold,
      borderRadius: BorderRadius.circular(8),
    ),
    child: pw.Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      pw.Text('You Paid', style: pw.TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _dark)),
      pw.Text('₹$amount', style: pw.TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _dark)),
    ]),
  );
}

// ── Helpers ───────────────────────────────────────────────────────────────────

String _formatDuration(dynamic totalTimeMinutes) {
  if (totalTimeMinutes == null) return '0 min';
  final hours = totalTimeMinutes.hours ?? 0;
  final minutes = totalTimeMinutes.minutes ?? 0;
  if (hours > 0) return '${hours}h ${minutes}min';
  return '$minutes min';
}

double _calculateTotal(dynamic paymentDetails) {
  if (paymentDetails == null) return 0;
  return (paymentDetails.baseFare ?? 0) +
      (paymentDetails.waitTimeFee ?? 0) +
      (paymentDetails.platformFee ?? 0) +
      (paymentDetails.rideGstAmount ?? 0) +
      (paymentDetails.userPlatformGstAmount ?? 0) +
      (paymentDetails.tip ?? 0) -
      (paymentDetails.couponDiscount ?? 0) -
      (paymentDetails.walletPayment ?? 0);
}
