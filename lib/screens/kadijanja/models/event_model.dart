class EventModel {
  final int id; // Added numerical identity parameter
  final String code;
  final String name;
  final String? date;
  final String? eventTime; // Added eventTime property
  final String? venue;

  EventModel({
    required this.id,
    required this.code,
    required this.name,
    this.date,
    this.eventTime, // Added to constructor parameters
    this.venue,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id'] ?? 0, // Maps the target data key parsed from the API
      code: json['event_code'] ?? '',
      name: json['event_name'] ?? '',
      date: json['event_date'],
      eventTime: json['event_time'], // Maps the event_time key from your API response
      venue: json['venue'],
    );
  }

  // Updates display to gracefully include the time context if it exists
  String get display {
    if (eventTime != null && eventTime!.isNotEmpty) {
      return "$code - $name ($eventTime)";
    }
    return "$code - $name";
  }
}