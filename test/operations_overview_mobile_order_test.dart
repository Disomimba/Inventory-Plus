import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_plus/data/inventory.dart';
import 'package:inventory_plus/ui/widgets/operations_overview.dart';

void main() {
  testWidgets('mobile puts attention panel immediately after sales graph', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OperationsOverview(
            name: 'Admin',
            orders: const [],
            items: const [],
            presence: null,
            onInventory: () {},
            onStaff: () {},
            onPayments: () {},
          ),
        ),
      ),
    );

    final salesY = tester.getTopLeft(find.text('Sales today')).dy;
    final attentionY = tester.getTopLeft(find.text('Needs your attention')).dy;
    final activityY = tester
        .getTopLeft(find.text('Recent POS activity'))
        .dy;
    expect(salesY, lessThan(attentionY));
    expect(attentionY, lessThan(activityY));
    expect(find.text('Order queue'), findsNothing);
    expect(find.textContaining('Approvals'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sales card labels hourly cash and GCash bars without hovering', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final orders = [
      CustomerOrder(
        id: 'early',
        items: const [],
        status: 'completed',
        createdAt: DateTime(now.year, now.month, now.day),
        totalAmount: 50,
      ),
      CustomerOrder(
        id: 'latest',
        items: const [],
        status: 'completed',
        createdAt: DateTime(now.year, now.month, now.day, now.hour),
        totalAmount: 123.45,
        paymentMode: 'gcash',
      ),
      CustomerOrder(
        id: 'latest-cash',
        items: const [],
        status: 'completed',
        createdAt: DateTime(now.year, now.month, now.day, now.hour),
        totalAmount: 20,
        paymentMode: 'cash',
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OperationsOverview(
            name: 'Admin',
            orders: orders,
            items: const [],
            presence: null,
            onInventory: () {},
            onStaff: () {},
            onPayments: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('hourly-sales-bars')), findsOneWidget);
    expect(
      find.byKey(ValueKey('hourly-sales-cash-${now.hour}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey('hourly-sales-gcash-${now.hour}')),
      findsOneWidget,
    );
    final label = tester.widget<Text>(
      find.byKey(ValueKey('hourly-sales-value-${now.hour}')),
    );
    expect(label.data, now.hour == 0 ? '₱193.45' : '₱143.45');

    // Y axis: round labels, and the bar's base sits on the ₱0 line.
    final axis = find.byKey(const ValueKey('hourly-sales-y-axis'));
    expect(axis, findsOneWidget);
    final zero = find.descendant(
      of: axis,
      matching: find.byKey(const ValueKey('y-axis-label-0.0')),
    );
    expect(zero, findsOneWidget);
    expect(
      find.descendant(
        of: axis,
        matching: find.text(now.hour == 0 ? '₱200' : '₱150'),
      ),
      findsOneWidget,
    );
    final barBottom = tester
        .getBottomLeft(find.byKey(ValueKey('hourly-sales-cash-${now.hour}')))
        .dy;
    expect(barBottom, closeTo(tester.getTopLeft(zero).dy + 7, 0.5));
    if (now.hour > 0) {
      // The 12 AM bar's own value label (₱50 can also be an axis label).
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('hourly-sales-bars')),
          matching: find.text('₱50'),
        ),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });
}
