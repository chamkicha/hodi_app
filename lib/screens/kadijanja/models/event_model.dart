class EventModel {
  final int id; // Added numerical identity parameter
  final String code;
  final String name;
  final String? date;
  final String? eventTime; // Added eventTime property
  final String? venue;
  final bool canManage;

  EventModel({
    required this.id,
    required this.code,
    required this.name,
    this.date,
    this.eventTime, // Added to constructor parameters
    this.venue,
    this.canManage = false,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: int.tryParse(json['id'].toString()) ?? 0, // Maps the target data key parsed from the API
      code: json['event_code'] ?? '',
      name: json['event_name'] ?? '',
      date: json['event_date'],
      eventTime: json['event_time'], // Maps the event_time key from your API response
      venue: json['venue']?.toString(),
      canManage: json['can_manage'] == true || json['can_manage'] == 1,
    );
  }

  bool matches(String query) {
    final term = query.trim().toLowerCase();
    return [name, code, venue ?? "", date ?? ""].any((value) => value.toLowerCase().contains(term));
  }

  // Updates display to gracefully include the time context if it exists
  String get display {
    if (eventTime != null && eventTime!.isNotEmpty) {
      return "$code - $name ($eventTime)";
    }
    return "$code - $name";
  }
}
