class MwenyenyumbaPage<T> {
  final List<T> items;
  final int currentPage, perPage, total, lastPage;
  const MwenyenyumbaPage(this.items, this.currentPage, this.perPage, this.total, this.lastPage);
  bool get hasNext => currentPage < lastPage;

  factory MwenyenyumbaPage.fromJson(dynamic json, T Function(Map<String, dynamic>) decode) {
    if (json is! Map || json['data'] is! List || json['meta'] is! Map) {
      throw const FormatException('Invalid paginated response');
    }
    final meta = json['meta'] as Map;
    int number(String key, int min) {
      final value = meta[key];
      if (value is! int || value < min) throw const FormatException('Invalid pagination metadata');
      return value;
    }
    return MwenyenyumbaPage<T>(List<T>.unmodifiable((json['data'] as List).map((row) => decode(Map<String, dynamic>.from(row as Map)))), number('current_page', 1), number('per_page', 1), number('total', 0), number('last_page', 1));
  }
}
