class MwenyenyumbaSession {
  final int userId;
  final String userName;
  final int accountId;
  final String accountUuid;
  final String accountName;
  final String role;
  final bool isOwner;
  final Map<String, bool> permissions;

  const MwenyenyumbaSession({
    required this.userId,
    required this.userName,
    required this.accountId,
    required this.accountUuid,
    required this.accountName,
    required this.role,
    required this.isOwner,
    required this.permissions,
  });

  factory MwenyenyumbaSession.fromResponse(Map<String, dynamic> response) {
    final data = response['data'];
    if (response['success'] != true || data is! Map || data['platform_id'] != 2) {
      throw const FormatException('Invalid Mwenyenyumba session.');
    }
    final user = data['user'];
    final account = data['account'];
    final membership = data['membership'];
    final permissions = data['permissions'];
    if (user is! Map || account is! Map || membership is! Map || permissions is! Map ||
        user['id'] is! int || user['id'] <= 0 || user['name'] is! String ||
        account['id'] is! int || account['id'] <= 0 ||
        account['uuid'] is! String || (account['uuid'] as String).isEmpty ||
        account['name'] is! String || membership['role'] is! String ||
        (membership['role'] as String).trim().isEmpty || membership['is_owner'] is! bool ||
        permissions.entries.any((e) => e.key is! String || e.value is! bool)) {
      throw const FormatException('Incomplete Mwenyenyumba session.');
    }
    return MwenyenyumbaSession(
      userId: user['id'] as int,
      userName: user['name'] as String,
      accountId: account['id'] as int,
      accountUuid: account['uuid'] as String,
      accountName: account['name'] as String,
      role: membership['role'] as String,
      isOwner: membership['is_owner'] as bool,
      permissions: Map<String, bool>.unmodifiable(Map<String, bool>.from(permissions)),
    );
  }

  bool can(String permission) => permissions[permission] == true;
}
