class GuestData {
  final int id;
  final String name;
  final String phoneNo;
  final GuestCard? card;
  // 🔥 NEW: Explicitly capture the creation date timestamp
  final DateTime createdAt;

  GuestData({
    required this.id,
    required this.name,
    required this.phoneNo,
    this.card,
    required this.createdAt,
  });

  factory GuestData.fromJson(Map<String, dynamic> json) {
    return GuestData(
      id: json['id'] ?? 0,
      name: json['name'] ?? 'Unknown Guest',
      phoneNo: json['phoneNo'] ?? '',
      card: json['card'] != null ? GuestCard.fromJson(json['card']) : null,
      // Parses 'created_at' from the API. Falls back to unix epoch 0 if completely absent.
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class GuestCard {
  final int id;
  final String cardNo;
  final int statusId;
  final int isAttendee;
  final String? whatsappStatus;
  final String? cardTypeName;
  final String fallbackStatusName;

  GuestCard({
    required this.id,
    required this.cardNo,
    required this.statusId,
    required this.isAttendee,
    this.whatsappStatus,
    this.cardTypeName,
    required this.fallbackStatusName,
  });

  factory GuestCard.fromJson(Map<String, dynamic> json) {
    return GuestCard(
      id: json['id'] ?? 0,
      cardNo: json['card_no'] ?? '',
      statusId: int.tryParse(json['status_id']?.toString() ?? '1') ?? 1,
      isAttendee: int.tryParse(json['is_attendee']?.toString() ?? '0') ?? 0,
      whatsappStatus: json['whatsapp_status'],
      cardTypeName: json['card_type']?['name'],
      fallbackStatusName: json['participation_statuses']?['name'] ?? 'Pending',
    );
  }
}