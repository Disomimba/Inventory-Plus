import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../logic/inventory_controller.dart';
import '../logic/ph_mobile_number.dart';
import '../services/store_access_service.dart';
import 'widgets/app_toast.dart';
import 'widgets/app_dialog.dart';
import 'widgets/square_image_crop_dialog.dart';
import 'package:image_picker/image_picker.dart';
import '../services/app_error_mapper.dart';
import '../services/app_logger.dart';

part 'system_settings_dashboard.dart';

const Color _accentOrange = Color(0xFFC94008);
const String _fontFam = 'Hellix';

// Data Models
class MeasurementUnit {
  String id;
  String name;
  String symbol;

  MeasurementUnit({required this.id, required this.name, required this.symbol});
}

class SystemSettingsPage extends StatefulWidget {
  final InventoryController controller;
  final StoreAccessService storeAccessService;
  const SystemSettingsPage({
    super.key,
    required this.controller,
    required this.storeAccessService,
  });

  @override
  State<SystemSettingsPage> createState() => _SystemSettingsPageState();
}

class _SystemSettingsPageState extends State<SystemSettingsPage> {
  _SettingsSection _selectedSettingsSection = _SettingsSection.stock;
  Map<int, StoreDayHours> _weeklyHoursDraft = {};
  final Map<int, TextEditingController> _closedReasonCtrls = {
    for (var day = 1; day <= 7; day++) day: TextEditingController(),
  };
  final _maxApprovedDiscountCtrl = TextEditingController(text: '25');
  final _gcashAccountCtrl = TextEditingController();
  final _gcashNumberCtrl = TextEditingController();
  final _alternateGcashAccountCtrl = TextEditingController();
  final _alternateGcashNumberCtrl = TextEditingController();
  int _selectedGcashSettingsPage = 0;
  Uint8List? _pendingAlternateGcashQrBytes;
  String? _pendingAlternateGcashQrOperationId;
  String? _pendingAlternateGcashQrFingerprint;
  _DashboardExtrasBaseline? _dashboardExtrasBaseline;
  bool _isLoadingDashboardExtras = true;
  bool _isSavingDashboard = false;
  String? _dashboardError;

  // Global Settings State
  bool _isLoadingSettings = true;
  List<MeasurementUnit> _measurements = [];

  // Staff State
  StreamSubscription<InventoryRuntimeSettingsSnapshot>?
  _runtimeSettingsSubscription;
  StreamSubscription<StoreAccessSettings>? _storeAccessSubscription;

  // Store Hours & Staff Access State
  bool _isLoadingStoreAccess = true;
  bool _isSavingStoreAccess = false;
  TimeOfDay _openingTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _closingTime = const TimeOfDay(hour: 21, minute: 0);
  final TextEditingController _beforeMinutesCtrl = TextEditingController(
    text: '30',
  );
  final TextEditingController _afterMinutesCtrl = TextEditingController(
    text: '30',
  );
  bool _restrictStaffLogin = true;
  bool _allowAdminAnytime = true;
  String? _storeAccessError;
  StoreAccessSettings? _storeAccessBaseline;
  bool _storeAccessConflictNotified = false;

  // Global Threshold State

  // Cashier discount approval threshold state.
  final TextEditingController _discountLimitCtrl = TextEditingController();
  double? _discountLimitBaseline;
  String? _discountLimitError;
  bool _isSavingDiscountLimit = false;
  bool _discountLimitConflictNotified = false;

  //QR Uploader
  bool _isUploadingQr = false;
  Uint8List? _pendingGcashQrBytes;
  String? _pendingGcashQrOperationId;
  String? _pendingGcashQrFingerprint;

  @override
  void initState() {
    super.initState();
    _runtimeSettingsSubscription = widget.controller
        .streamRuntimeSettings()
        .listen(_handleRuntimeSettingsSnapshot);
    _storeAccessSubscription = widget.storeAccessService
        .streamSettings()
        .listen(_handleStoreAccessSnapshot);
    _fetchSettings();
    _fetchStoreAccessSettings();
    _loadDashboardExtras();
  }

  @override
  void dispose() {
    unawaited(_runtimeSettingsSubscription?.cancel());
    unawaited(_storeAccessSubscription?.cancel());
    _beforeMinutesCtrl.dispose();
    _afterMinutesCtrl.dispose();
    for (final controller in _closedReasonCtrls.values) {
      controller.dispose();
    }
    _discountLimitCtrl.dispose();
    _maxApprovedDiscountCtrl.dispose();
    _gcashAccountCtrl.dispose();
    _gcashNumberCtrl.dispose();
    _alternateGcashAccountCtrl.dispose();
    _alternateGcashNumberCtrl.dispose();
    super.dispose();
  }

  String _formatPct(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  List<MeasurementUnit> _measurementsFromController() {
    return widget.controller.availableMeasurements
        .map(
          (m) => MeasurementUnit(
            id: m['id'].toString(),
            name: m['name'] as String,
            symbol: m['symbol'] as String,
          ),
        )
        .toList();
  }

  bool get _discountLimitDraftDirty {
    final baseline = _discountLimitBaseline;
    if (baseline == null) return false;
    return double.tryParse(_discountLimitCtrl.text) != baseline;
  }

  bool get _storeAccessDraftDirty {
    final baseline = _storeAccessBaseline;
    if (baseline == null) return false;
    return _formatClockTime(_openingTime) != baseline.openingTime ||
        _formatClockTime(_closingTime) != baseline.closingTime ||
        int.tryParse(_beforeMinutesCtrl.text) !=
            baseline.staffAccessBeforeMinutes ||
        int.tryParse(_afterMinutesCtrl.text) !=
            baseline.staffAccessAfterMinutes ||
        _restrictStaffLogin != baseline.restrictStaffLogin ||
        _allowAdminAnytime != baseline.allowAdminAnytime ||
        _weeklyHoursDraft.entries.any((entry) {
          final previous = baseline.hoursForWeekday(entry.key);
          return entry.value.openingTime != previous.openingTime ||
              entry.value.closingTime != previous.closingTime ||
              entry.value.closed != previous.closed ||
              entry.value.closedReason.trim() != previous.closedReason.trim();
        });
  }

  bool _sameStoreAccess(StoreAccessSettings left, StoreAccessSettings right) {
    return left.locationId == right.locationId &&
        left.openingTime == right.openingTime &&
        left.closingTime == right.closingTime &&
        left.staffAccessBeforeMinutes == right.staffAccessBeforeMinutes &&
        left.staffAccessAfterMinutes == right.staffAccessAfterMinutes &&
        left.restrictStaffLogin == right.restrictStaffLogin &&
        left.allowAdminAnytime == right.allowAdminAnytime &&
        List.generate(7, (index) => index + 1).every((day) {
          final a = left.hoursForWeekday(day);
          final b = right.hoursForWeekday(day);
          return a.openingTime == b.openingTime &&
              a.closingTime == b.closingTime &&
              a.closed == b.closed &&
              a.closedReason.trim() == b.closedReason.trim();
        });
  }

  // Lite: no store-wide stock thresholds (each product has its own warning).
  void _handleRuntimeSettingsSnapshot(
    InventoryRuntimeSettingsSnapshot snapshot,
  ) {
    if (!mounted) return;
    _applyDiscountLimitSnapshot(snapshot);
    setState(() {
      if (snapshot.measurementsLoaded) {
        _measurements = _measurementsFromController();
      }
      _isLoadingSettings = !snapshot.measurementsLoaded;
    });
  }

  void _applyDiscountLimitSnapshot(InventoryRuntimeSettingsSnapshot snapshot) {
    if (!snapshot.paymentLoaded) return;
    final incoming = snapshot.cashierAutoApprovedDiscountLimitPct;
    final changed =
        _discountLimitBaseline != null && _discountLimitBaseline != incoming;
    final incomingMatchesDraft =
        double.tryParse(_discountLimitCtrl.text) == incoming;
    final protectDraft =
        _discountLimitDraftDirty &&
        !(_isSavingDiscountLimit && incomingMatchesDraft);
    setState(() {
      if (!protectDraft) {
        _discountLimitCtrl.text = _formatPct(incoming);
        _discountLimitBaseline = incoming;
        _discountLimitConflictNotified = false;
      }
    });
    if (protectDraft && changed && !_discountLimitConflictNotified) {
      _discountLimitConflictNotified = true;
      _showConflictToast(
        'The cashier discount limit changed elsewhere. '
        'Your unsaved value was kept.',
      );
    }
  }

  void _handleStoreAccessSnapshot(StoreAccessSettings settings) {
    if (!mounted || settings.locationId != widget.controller.activeLocationId) {
      return;
    }
    final changed =
        _storeAccessBaseline != null &&
        !_sameStoreAccess(_storeAccessBaseline!, settings);
    final incomingMatchesDraft =
        _formatClockTime(_openingTime) == settings.openingTime &&
        _formatClockTime(_closingTime) == settings.closingTime &&
        int.tryParse(_beforeMinutesCtrl.text) ==
            settings.staffAccessBeforeMinutes &&
        int.tryParse(_afterMinutesCtrl.text) ==
            settings.staffAccessAfterMinutes &&
        _restrictStaffLogin == settings.restrictStaffLogin &&
        _allowAdminAnytime == settings.allowAdminAnytime;
    final incomingWeeklyMatchesDraft = List.generate(7, (index) => index + 1)
        .every((day) {
          final incoming = settings.hoursForWeekday(day);
          final draft = _weeklyHoursDraft[day];
          return draft != null &&
              incoming.openingTime == draft.openingTime &&
              incoming.closingTime == draft.closingTime &&
              incoming.closed == draft.closed &&
              incoming.closedReason.trim() == draft.closedReason.trim();
        });
    final protectDraft =
        _storeAccessDraftDirty &&
        !(_isSavingStoreAccess && incomingMatchesDraft && incomingWeeklyMatchesDraft);
    if (protectDraft) {
      if (changed) {
        if (!_storeAccessConflictNotified) {
          _storeAccessConflictNotified = true;
          _showConflictToast(
            'Store access settings changed elsewhere. Your unsaved values were kept.',
          );
        }
      }
      return;
    }
    _applyStoreAccessToForm(settings);
  }

  void _applyStoreAccessToForm(StoreAccessSettings settings) {
    if (!mounted) return;
    setState(() {
      _storeAccessBaseline = settings;
      _openingTime = _parseClockTime(settings.openingTime);
      _closingTime = _parseClockTime(settings.closingTime);
      _weeklyHoursDraft = {
        for (var day = 1; day <= 7; day++) day: settings.hoursForWeekday(day),
      };
      for (var day = 1; day <= 7; day++) {
        _closedReasonCtrls[day]!.text = settings.hoursForWeekday(day).closedReason;
      }
      _beforeMinutesCtrl.text = settings.staffAccessBeforeMinutes.toString();
      _afterMinutesCtrl.text = settings.staffAccessAfterMinutes.toString();
      _restrictStaffLogin = settings.restrictStaffLogin;
      _allowAdminAnytime = settings.allowAdminAnytime;
      _storeAccessConflictNotified = false;
      _isLoadingStoreAccess = false;
      _storeAccessError = null;
    });
  }

  void _showConflictToast(String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppToast.error(context, message);
    });
  }

  Future<void> _fetchSettings() async {
    try {
      await widget.controller.loadSystemSettings();
      if (!mounted) return;
    } catch (e, stackTrace) {
      AppLogger.error(
        'System settings load failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() => _isLoadingSettings = false);
        _showToast(
          AppErrorMapper.message(e, fallback: AppErrorCategory.dataLoad),
          isError: true,
        );
      }
    }
  }

  void _showToast(String message, {bool isError = false}) {
    if (!mounted) return;
    isError
        ? AppToast.error(context, message)
        : AppToast.success(context, message);
  }

  // ─── STORE HOURS & STAFF ACCESS ─────────────────────────────────────────────
  Future<void> _fetchStoreAccessSettings() async {
    final locationId = widget.controller.activeLocationId;

    if (locationId == null || locationId.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoadingStoreAccess = false;
          _storeAccessError = 'No active store location found.';
        });
      }
      return;
    }

    try {
      final settings = widget.storeAccessService.currentSettings ??
          await widget.storeAccessService.refreshSettings();

      if (!mounted) return;
      if (_storeAccessBaseline == null) _applyStoreAccessToForm(settings);
    } catch (e, stackTrace) {
      AppLogger.error(
        'Store access settings load failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (!mounted) return;

      setState(() {
        _isLoadingStoreAccess = false;
        _storeAccessError = AppErrorMapper.message(
          e,
          fallback: AppErrorCategory.dataLoad,
        );
      });
    }
  }

  Future<void> _saveStoreAccessSettings() async {
    final locationId = widget.controller.activeLocationId;

    if (locationId == null || locationId.isEmpty) {
      _showToast('No active store location found.', isError: true);
      return;
    }

    final beforeMinutes = int.tryParse(_beforeMinutesCtrl.text.trim());
    final afterMinutes = int.tryParse(_afterMinutesCtrl.text.trim());

    if (beforeMinutes == null || afterMinutes == null) {
      setState(() {
        _storeAccessError = 'Allowance minutes must be valid whole numbers.';
      });
      return;
    }

    if (beforeMinutes < 0 ||
        beforeMinutes > 240 ||
        afterMinutes < 0 ||
        afterMinutes > 240) {
      setState(() {
        _storeAccessError = 'Allowance must be between 0 and 240 minutes.';
      });
      return;
    }

    if (_weeklyHoursDraft.values.every((day) => day.closed)) {
      setState(() => _storeAccessError = 'Keep at least one day open.');
      return;
    }

    final missingReasonDay = _weeklyHoursDraft.entries
        .where((entry) => entry.value.closed && entry.value.closedReason.trim().isEmpty)
        .map((entry) => entry.key)
        .firstOrNull;
    if (missingReasonDay != null) {
      const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
      setState(() => _storeAccessError =
          'Add a reason for closing ${dayNames[missingReasonDay - 1]}.');
      return;
    }

    final settings = StoreAccessSettings(
        locationId: locationId,
        openingTime: _formatClockTime(_openingTime),
        closingTime: _formatClockTime(_closingTime),
        staffAccessBeforeMinutes: beforeMinutes,
        staffAccessAfterMinutes: afterMinutes,
        restrictStaffLogin: _restrictStaffLogin,
        allowAdminAnytime: _allowAdminAnytime,
        weeklyHours: _weeklyHoursDraft,
    );
    final invalidDay = settings.firstInvalidHoursDay;
    if (invalidDay != null) {
      const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
      setState(() => _storeAccessError =
          '${dayNames[invalidDay - 1]} has invalid hours. A closing time earlier than opening means the next day; keep open hours within 18 hours.');
      return;
    }

    setState(() {
      _isSavingStoreAccess = true;
      _storeAccessError = null;
    });

    try {

      final latest = await widget.storeAccessService.refreshSettings();
      if (_storeAccessBaseline != null &&
          !_sameStoreAccess(_storeAccessBaseline!, latest)) {
        await _showStoreAccessConflict(latest);
        if (mounted) setState(() => _isSavingStoreAccess = false);
        return;
      }

      final saved = await widget.storeAccessService.saveSettings(
        settings,
        sessionToken: widget.controller.currentSessionToken,
      );

      if (!mounted) return;

      setState(() {
        _storeAccessBaseline = saved;
        _storeAccessConflictNotified = false;
        _isSavingStoreAccess = false;
      });

      _showToast('Store hours and access settings updated.');
    } catch (e, stackTrace) {
      AppLogger.error(
        'Store access settings save failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (!mounted) return;

      setState(() {
        _isSavingStoreAccess = false;
        _storeAccessError = AppErrorMapper.message(
          e,
          fallback: AppErrorCategory.dataSave,
        );
      });
    }
  }

  Future<void> _showStoreAccessConflict(StoreAccessSettings latest) async {
    final reload = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        icon: LucideIcons.triangleAlert,
        color: Colors.orange,
        title: 'Store access settings changed',
        subtitle: 'Another client saved a newer version.',
        child: const Text(
          'Your unsaved values are still intact. Reload the latest saved '
          'settings, or keep editing without overwriting them.',
          style: TextStyle(fontFamily: _fontFam),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Editing'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reload Latest'),
          ),
        ],
      ),
    );
    if (reload == true && mounted) _applyStoreAccessToForm(latest);
  }

  TimeOfDay _parseClockTime(String value) {
    final parts = value.split(':');

    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 8,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  String _formatClockTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:00';
  }

  String _formatDisplayTime(TimeOfDay time) {
    final suffix = time.hour >= 12 ? 'PM' : 'AM';
    final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '$hour12:${time.minute.toString().padLeft(2, '0')} $suffix';
  }

  // ─── THRESHOLD MANAGEMENT ──────────────────────────────────────────────────
  // ─── MEASUREMENT MANAGEMENT ────────────────────────────────────────────────
  void _showMeasurementModal([MeasurementUnit? existing]) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final symbolCtrl = TextEditingController(text: existing?.symbol ?? '');
    String? nameError;
    String? symbolError;
    bool saving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) {
          Future<void> validateAndSave() async {
            final name = nameCtrl.text.trim();
            final symbol = symbolCtrl.text.trim();

            // Test case SET-006: adding "Pieces"/"pcs" again created a second
            // identical unit. Block names or symbols already in use
            // (ignoring case and the unit being edited).
            bool taken(String value, String Function(MeasurementUnit) field) =>
                _measurements.any(
                  (unit) =>
                      unit.id != existing?.id &&
                      field(unit).trim().toLowerCase() == value.toLowerCase(),
                );
            final nameTaken = name.isNotEmpty && taken(name, (u) => u.name);
            final symbolTaken =
                symbol.isNotEmpty && taken(symbol, (u) => u.symbol);

            setModalState(() {
              nameError = name.isEmpty
                  ? "Measurement name is required"
                  : nameTaken
                  ? "A measurement with this name already exists"
                  : null;
              symbolError = symbol.isEmpty
                  ? "Symbol/Unit is required"
                  : symbolTaken
                  ? "This symbol is already used by another measurement"
                  : null;
            });
            if (name.isEmpty || symbol.isEmpty || nameTaken || symbolTaken) {
              return;
            }

            setModalState(() => saving = true);
            try {
              if (existing == null) {
                await widget.controller.addMeasurement(name, symbol);
                _showToast("Measurement added successfully");
              } else {
                final latest = await widget.controller.fetchMeasurement(
                  existing.id,
                );
                if (latest == null) {
                  setModalState(() => saving = false);
                  _showToast(
                    'This measurement was deleted elsewhere.',
                    isError: true,
                  );
                  return;
                }
                final latestName = latest['name']?.toString() ?? '';
                final latestSymbol = latest['symbol']?.toString() ?? '';
                if (latestName != existing.name ||
                    latestSymbol != existing.symbol) {
                  if (!dialogContext.mounted) return;
                  final reload = await showDialog<bool>(
                    context: dialogContext,
                    builder: (conflictContext) => AppDialog(
                      icon: LucideIcons.triangleAlert,
                      color: Colors.orange,
                      title: 'Measurement changed',
                      subtitle: 'A newer saved value is available.',
                      child: const Text(
                        'Your unsaved values were kept. Reload the latest '
                        'measurement, or keep editing.',
                        style: TextStyle(fontFamily: _fontFam),
                      ),
                      actions: [
                        OutlinedButton(
                          onPressed: () =>
                              Navigator.pop(conflictContext, false),
                          child: const Text('Keep Editing'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(conflictContext, true),
                          child: const Text('Reload Latest'),
                        ),
                      ],
                    ),
                  );
                  if (reload == true) {
                    existing.name = latestName;
                    existing.symbol = latestSymbol;
                    nameCtrl.text = latestName;
                    symbolCtrl.text = latestSymbol;
                  }
                  if (dialogContext.mounted) {
                    setModalState(() => saving = false);
                  }
                  return;
                }
                await widget.controller.updateMeasurement(
                  existing.id,
                  name,
                  symbol,
                );
                _showToast("Measurement updated successfully");
              }

              if (mounted) {
                setState(() => _measurements = _measurementsFromController());
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            } catch (e, stackTrace) {
              AppLogger.error(
                'Measurement save failed',
                error: e,
                stackTrace: stackTrace,
              );
              setModalState(() => saving = false);
              _showToast(
                AppErrorMapper.message(
                  e,
                  fallback: AppErrorCategory.dataSave,
                ),
                isError: true,
              );
            }
          }

          InputDecoration deco(String label, String? error) => InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(fontFamily: _fontFam),
            errorText: error,
            errorStyle: const TextStyle(fontFamily: _fontFam),
            filled: true,
            fillColor: const Color(0xFFFAF8F6),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _accentOrange, width: 2),
            ),
          );

          return AppDialog(
            icon: LucideIcons.ruler,
            color: _accentOrange,
            title: existing == null ? "Add Measurement" : "Edit Measurement",
            subtitle: existing?.name,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(fontFamily: _fontFam),
                  decoration: deco("Measurement Name (e.g. Pieces)", nameError),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: symbolCtrl,
                  style: const TextStyle(fontFamily: _fontFam),
                  decoration: deco("Symbol / Unit (e.g. pcs)", symbolError),
                ),
              ],
            ),
            actions: [
              OutlinedButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.black87,
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  "Cancel",
                  style: TextStyle(fontFamily: _fontFam),
                ),
              ),
              ElevatedButton(
                onPressed: saving ? null : validateAndSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accentOrange,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        "Save",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontFamily: _fontFam,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteMeasurement(MeasurementUnit item) {
    showDialog(
      context: context,
      builder: (ctx) => AppDialog(
        icon: LucideIcons.trash2,
        color: Colors.red.shade600,
        title: "Delete Measurement?",
        subtitle: item.name,
        child: Text(
          "Are you sure you want to remove '${item.name}'? Existing inventory using this unit will not be altered.",
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 13,
            fontFamily: _fontFam,
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.black87,
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text("Cancel", style: TextStyle(fontFamily: _fontFam)),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await widget.controller.deleteMeasurement(item.id);
                if (mounted) {
                  setState(() => _measurements = _measurementsFromController());
                }
                if (ctx.mounted) Navigator.pop(ctx);
                _showToast("Measurement deleted");
              } catch (e, stackTrace) {
                AppLogger.error(
                  'Measurement delete failed',
                  error: e,
                  stackTrace: stackTrace,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _showToast(
                  AppErrorMapper.message(
                    e,
                    fallback: AppErrorCategory.dataSave,
                  ),
                  isError: true,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text(
              "Delete",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontFamily: _fontFam,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── STAFF MANAGEMENT ──────────────────────────────────────────────────────

  // ─── UI BUILDER ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) => _buildSettingsDashboard(context);

}
