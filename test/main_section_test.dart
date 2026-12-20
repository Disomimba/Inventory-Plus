import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_plus/navigation/main_section.dart';

void main() {
  test('main section paths round-trip', () {
    for (final section in MainSection.values) {
      expect(MainSection.fromPath(section.routePath), section);
    }
    expect(
      MainSection.fromPath('#/main/transactions?source=refresh'),
      MainSection.transactions,
    );
    expect(MainSection.fromPath('/main'), isNull);
    expect(MainSection.fromPath('/main/not-a-page'), isNull);
    // Pages Lite removed are no longer routes.
    for (final gone in ['queue', 'approvals', 'store-map', 'requests']) {
      expect(MainSection.fromPath('/main/$gone'), isNull, reason: gone);
    }
    expect(
      MainSection.fromPath('/classification_test'),
      MainSection.classificationTest,
    );
  });

  test('Lite pages: the owner runs the store, a cashier only sells', () {
    expect(MainSection.forRole('admin'), const <MainSection>[
      MainSection.dashboard,
      MainSection.ordersActivity,
      MainSection.analytics,
      MainSection.pos,
      MainSection.inventory,
      MainSection.performance,
      MainSection.transactions,
      MainSection.systemSettings,
    ]);
    expect(MainSection.forRole('staff'), const <MainSection>[
      MainSection.pos,
      MainSection.history,
    ]);
    expect(MainSection.forRole('cashier'), MainSection.forRole('staff'));
    for (final role in ['admin', 'staff', 'cashier']) {
      for (final section in MainSection.forRole(role)) {
        expect(section.allowsRole(role), isTrue);
      }
    }
  });

  test('only owner and cashier accounts can use Lite', () {
    for (final role in ['admin', 'Admin', 'staff', 'cashier']) {
      expect(MainSection.isLiteRole(role), isTrue, reason: role);
    }
    for (final role in ['helper', 'bodegero', '', null]) {
      expect(MainSection.isLiteRole(role), isFalse, reason: '$role');
    }
  });

  test('forbidden or unknown routes fall back to the role default', () {
    expect(
      MainSection.resolveForRole(MainSection.transactions, 'staff'),
      MainSection.pos,
    );
    expect(
      MainSection.resolveForRole(MainSection.inventory, 'cashier'),
      MainSection.pos,
    );
    expect(MainSection.resolveForRole(null, 'admin'), MainSection.dashboard);
    expect(
      MainSection.resolveForRole(MainSection.inventory, 'admin'),
      MainSection.inventory,
    );
  });
}
