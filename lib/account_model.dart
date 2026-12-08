class AccountModel {
  final String id;
  final String name;
  final String email;
  final String role;
  final bool isActive;
  final bool transactionNotifications;
  final bool monthlySummaryNotifications;
  final int? createdAt;

  const AccountModel({
    required this.id,
    required this.name,
    required this.email,
    this.role = 'user',
    this.isActive = true,
    required this.transactionNotifications,
    required this.monthlySummaryNotifications,
    this.createdAt,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';

  String get roleLabel => isAdmin ? 'Admin' : 'Pengguna';

  AccountModel copyWith({
    String? name,
    String? email,
    String? role,
    bool? isActive,
    bool? transactionNotifications,
    bool? monthlySummaryNotifications,
    int? createdAt,
  }) {
    return AccountModel(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      transactionNotifications:
          transactionNotifications ?? this.transactionNotifications,
      monthlySummaryNotifications:
          monthlySummaryNotifications ?? this.monthlySummaryNotifications,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
