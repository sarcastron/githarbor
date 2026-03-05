import 'package:harbor/models/org.dart';

sealed class DashboardContext {
  const DashboardContext();

  String get displayName;
  String get subtitle;
  String get avatarLabel;
}

class PersonalContext extends DashboardContext {
  const PersonalContext();

  @override
  String get displayName => 'Personal';

  @override
  String get subtitle => 'Your repositories';

  @override
  String get avatarLabel => 'ME';
}

class OrgContext extends DashboardContext {
  final Org org;

  const OrgContext(this.org);

  @override
  String get displayName => org.login;

  @override
  String get subtitle {
    if (org.repoCount != null) {
      return 'Organization · ${org.repoCount} repositories';
    }
    return 'Organization';
  }

  @override
  String get avatarLabel => org.initials;
}
