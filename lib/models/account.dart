import 'package:harbor/models/org.dart';

class Account {
  final String id;
  final String login;
  final String name;
  final String avatarUrl;
  final List<Org> orgs;

  const Account({
    required this.id,
    required this.login,
    required this.name,
    required this.avatarUrl,
    required this.orgs,
  });

  String get initials {
    if (login.length >= 2) return login.substring(0, 2).toUpperCase();
    return login.toUpperCase();
  }

  Account copyWith({
    String? id,
    String? login,
    String? name,
    String? avatarUrl,
    List<Org>? orgs,
  }) {
    return Account(
      id: id ?? this.id,
      login: login ?? this.login,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      orgs: orgs ?? this.orgs,
    );
  }
}
