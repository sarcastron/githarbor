class Org {
  final String login;
  final String name;
  final String avatarUrl;
  final int? repoCount;

  const Org({
    required this.login,
    required this.name,
    required this.avatarUrl,
    this.repoCount,
  });

  String get initials {
    if (login.length >= 2) return login.substring(0, 2).toUpperCase();
    return login.toUpperCase();
  }

  Org copyWith({
    String? login,
    String? name,
    String? avatarUrl,
    int? repoCount,
  }) {
    return Org(
      login: login ?? this.login,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      repoCount: repoCount ?? this.repoCount,
    );
  }
}
