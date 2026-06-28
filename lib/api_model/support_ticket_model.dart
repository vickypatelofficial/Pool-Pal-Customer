class SupportTicket {
  final String ticketId;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final String supportType;
  final String subject;
  final String status;
  final String priority;
  final int unreadCount;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? assignedAdminId;

  SupportTicket({
    required this.ticketId,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.customerEmail,
    required this.supportType,
    required this.subject,
    required this.status,
    required this.priority,
    this.unreadCount = 0,
    required this.createdAt,
    this.updatedAt,
    this.assignedAdminId,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      ticketId: json['ticket_id'] ?? '',
      customerId: json['customer_id']?.toString() ?? '',
      customerName: json['customer_name'] ?? '',
      customerPhone: json['customer_phone'] ?? '',
      customerEmail: json['customer_email'] ?? '',
      supportType: json['support_type'] ?? 'chat',
      subject: json['subject'] ?? '',
      status: json['status'] ?? 'open',
      priority: json['priority'] ?? 'medium',
      unreadCount: json['unread_count'] ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'])
          : null,
      assignedAdminId: json['assigned_admin_id']?.toString(),
    );
  }
}
