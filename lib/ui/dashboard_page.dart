import 'dart:async';

import 'package:flutter/material.dart';

import '../data/inventory.dart';
import '../logic/inventory_controller.dart';
import '../services/staff_presence_service.dart';
import '../services/store_access_service.dart' show StoreAccessSettings;
import 'widgets/operations_overview.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.controller,
    required this.onViewTransactions,
    required this.onViewActivity,
    required this.onOpenInventory,
    required this.onOpenStaff,
    required this.isActive,
    this.staffPresence,
    this.storeHoursSettings,
  });

  final InventoryController controller;
  final VoidCallback onViewTransactions;
  final VoidCallback onViewActivity;
  final VoidCallback onOpenInventory;
  final VoidCallback onOpenStaff;
  final StaffPresenceService? staffPresence;
  final bool isActive;

  /// Store hours from System Settings; the hourly sales chart spans them.
  final StoreAccessSettings? storeHoursSettings;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<CustomerOrder> _orders = const [];
  List<InventoryItem> _items = const [];
  StreamSubscription<List<CustomerOrder>>? _ordersSubscription;
  StreamSubscription<List<InventoryItem>>? _inventorySubscription;

  @override
  void initState() {
    super.initState();
    _bindController();
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerChanged = oldWidget.controller != widget.controller;
    if (controllerChanged) {
      _unbindController();
      _bindController();
    }
  }

  void _bindController() {
    _orders = widget.controller.currentOrders;
    _items = widget.controller.allItems;
    _ordersSubscription = widget.controller.orderSnapshots.listen((orders) {
      if (mounted) setState(() => _orders = orders);
    });
    _inventorySubscription = widget.controller.inventorySnapshots.listen((_) {
      if (mounted) setState(() => _items = widget.controller.allItems);
    });
  }

  void _unbindController() {
    unawaited(_ordersSubscription?.cancel());
    unawaited(_inventorySubscription?.cancel());
    _ordersSubscription = null;
    _inventorySubscription = null;
  }

  @override
  void dispose() {
    _unbindController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OperationsOverview(
    name: widget.controller.currentUserName ?? 'Admin',
    orders: _orders,
    orderUpdates: widget.controller.orderSnapshots,
    loadLoadingProof: widget.controller.getOrderLoadingProof,
    items: _items,
    presence: widget.staffPresence,
    onInventory: widget.onOpenInventory,
    onStaff: widget.onOpenStaff,
    onPayments: widget.onViewTransactions,
    stockStatusFor: widget.controller.stockStatusFor,
    storeHoursSettings: widget.storeHoursSettings,
  );
}
