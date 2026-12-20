enum MainSection {
  dashboard('dashboard', <String>{'admin'}),
  ordersActivity('orders-activity', <String>{'admin'}),
  analytics('analytics', <String>{'admin'}),
  classificationTest('classification-test', <String>{'admin'}),
  pos('pos', <String>{'admin', 'staff', 'cashier'}),
  inventory('inventory', <String>{'admin'}),
  performance('performance', <String>{'admin'}),
  history('history', <String>{'staff', 'cashier'}),
  transactions('transactions', <String>{'admin'}),
  systemSettings('system-settings', <String>{'admin'});

  const MainSection(this.slug, this.allowedRoles);

  final String slug;
  final Set<String> allowedRoles;

  String get routePath => switch (this) {
    classificationTest => '/classification_test',
    _ => '/main/$slug',
  };

  bool allowsRole(String role) => allowedRoles.contains(role.toLowerCase());

  static MainSection? fromPath(String? path) {
    if (path == null || path.isEmpty) return null;
    var normalized = path.trim();
    if (normalized.startsWith('#')) normalized = normalized.substring(1);
    final queryIndex = normalized.indexOf('?');
    if (queryIndex >= 0) normalized = normalized.substring(0, queryIndex);
    normalized = normalized.replaceAll(RegExp(r'/+$'), '');
    if (normalized == '/classification_test') return classificationTest;
    if (!normalized.startsWith('/main/')) return null;
    final slug = normalized.substring('/main/'.length);
    for (final section in MainSection.values) {
      if (section.slug == slug) return section;
    }
    return null;
  }

  /// Lite has two kinds of account: the owner ('admin'), who runs the whole
  /// store, and an optional cashier ('cashier' or 'staff'), who only sells.
  static List<MainSection> forRole(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return const <MainSection>[
          dashboard,
          ordersActivity,
          analytics,
          pos,
          inventory,
          performance,
          transactions,
          systemSettings,
        ];
      default:
        return const <MainSection>[pos, history];
    }
  }

  /// Roles that can sign in to Lite.
  static bool isLiteRole(String? role) => const <String>{
    'admin',
    'staff',
    'cashier',
  }.contains(role?.toLowerCase());

  static MainSection defaultForRole(String role) => forRole(role).first;

  static MainSection resolveForRole(MainSection? requested, String role) {
    final sections = forRole(role);
    return requested != null &&
            requested.allowsRole(role) &&
            sections.contains(requested)
        ? requested
        : sections.first;
  }
}

class AuthenticatedMainRoute {
  const AuthenticatedMainRoute();
}
