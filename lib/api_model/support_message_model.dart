class SupportMessage {
  final int id;
  final String ticketId;
  final String senderType;
  final String senderId;
  final String senderName;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  SupportMessage({
    required this.id,
    required this.ticketId,
    required this.senderType,
    required this.senderId,
    required this.senderName,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  factory SupportMessage.fromJson(Map<String, dynamic> json) {
    return SupportMessage(
      id: json['id'] ?? 0,
      ticketId: json['ticket_id'] ?? '',
      senderType: json['sender_type'] ?? 'customer',
      senderId: json['sender_id']?.toString() ?? '',
      senderName: json['sender_name'] ?? '',
      message: json['message'] ?? '',
      isRead: json['is_read'] == 1 || json['is_read'] == true,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }

  bool get isFromCustomer => senderType == 'customer';
  bool get isFromAdmin => senderType == 'admin';
}
