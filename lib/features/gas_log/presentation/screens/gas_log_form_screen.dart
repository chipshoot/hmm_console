import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/attachments/attachment_providers.dart';
import '../../../../core/data/attachments/attachment_ref.dart';
import '../../../../core/data/attachments/open_attachment.dart';
import '../../../../core/data/attachments/picker/file_byte_source.dart';
import '../../../../core/data/attachments/picker/image_attachment_picker.dart';
import '../../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../../core/data/attachments/resolver/attachment_resolver.dart';
import '../../../../core/data/attachments/widgets/attachments_section.dart';
import '../../../../core/data/data_mode.dart';
import '../../../../core/llm/engines/llm_engine_registry.dart';
import '../../../../core/widgets/button.dart';
import '../../../../core/widgets/gaps.dart';
import '../../../../core/widgets/numeric_input.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../core/widgets/text_field.dart';
import '../../domain/entities/automobile.dart';
import '../../domain/entities/gas_log.dart';
import '../../domain/entities/gas_station.dart';
import '../../domain/services/unit_converter.dart';
import '../../domain/validators/gas_log_validator.dart';
import '../../../doc_scan/data/fuel_learning_service.dart';
import '../../../doc_scan/domain/doc_ai_policy.dart';
import '../../../doc_scan/domain/profiles/scan_profile.dart';
import '../../../doc_scan/domain/receipts/fuel/apply_fuel_draft.dart';
import '../../../doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';
import '../../../doc_scan/domain/receipts/fuel/fuel_saved_values.dart';
import '../../../doc_scan/domain/receipts/service/receipt_draft.dart';
import '../../../doc_scan/domain/scan_input.dart';
import '../../../doc_scan/domain/scan_outcome.dart';
import '../../../doc_scan/presentation/run_scan_with_consent.dart';
import '../../../doc_scan/presentation/scan_source_sheet.dart';
import '../../../doc_scan/providers/doc_scan_providers.dart';
import '../../../doc_scan/providers/keep_receipt_provider.dart';
import '../../../doc_scan/providers/receipt_extractor_providers.dart';
import '../../../settings/domain/gas_log_units.dart';
import '../../../settings/providers/gas_log_settings_provider.dart';
import '../../providers/selected_automobile_provider.dart';
import '../../states/automobiles_state.dart';
import '../../states/gas_logs_state.dart';
import '../../states/gas_stations_state.dart';
import '../../states/save_gas_log_state.dart';
import '../widgets/date_picker_field.dart';
import '../widgets/fuel_grade_dropdown.dart';
import '../widgets/station_dropdown.dart';

class GasLogFormScreen extends ConsumerStatefulWidget {
  final int? gasLogId;

  const GasLogFormScreen({super.key, this.gasLogId});

  @override
  ConsumerState<GasLogFormScreen> createState() => _GasLogFormScreenState();
}

class _GasLogFormScreenState extends ConsumerState<GasLogFormScreen>
    with GasLogValidator {
  final _formKey = GlobalKey<FormState>();
  final _odometerCtrl = TextEditingController();
  final _distanceCtrl = TextEditingController();
  final _fuelCtrl = TextEditingController();
  final _totalPriceCtrl = TextEditingController();
  final _unitPriceCtrl = TextEditingController();
  final _commentCtrl = TextEditingController();
  final _receiptNumberCtrl = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String _fuelGrade = 'Regular';
  bool _isFullTank = true;
  GasStation? _selectedStation;
  String? _initialStationName;
  bool _totalPriceManuallyEdited = false;
  bool _odometerManuallyEdited = false;
  bool _distanceManuallyEdited = false;
  bool _isUpdatingOdometer = false;
  bool _isUpdatingDistance = false;
  bool _isHistorical = false;
  String? _odometerGapWarning;

  /// Fields the user edited; a scan never overwrites them on a new log.
  final Set<FuelField> _touched = {};

  /// True while code (not the user) writes a controller.
  bool _writing = false;

  /// The loaded log's attachments (edit), and the refs still kept / removed.
  NoteAttachments _loadedAttachments = NoteAttachments.empty;
  List<VaultRef> _retained = [];
  final List<VaultRef> _removed = [];

  /// The one receipt picked for this log (a [PickedImageBytes] or a
  /// [PickedFileBytes]); a new pick replaces it.
  Object? _pendingReceipt;
  FuelScanMemo? _memo;
  bool _scanning = false;

  /// Fields the last scan filled, and the discount line it appended. A new
  /// scan first resets those the user has not edited since.
  final Set<FuelField> _scanFilled = {};
  String? _scanDiscountLine;

  /// What a reset restores: today / the loaded log's values.
  late _FormBase _base;

  /// Bumped when a scan changes the grade or station, so their widgets
  /// (which read their initial value once) rebuild with the new value.
  int _scanSeed = 0;

  bool get _isEditing => widget.gasLogId != null;

  Automobile? get _selectedAutomobile {
    final autoId = ref.read(selectedAutomobileIdProvider);
    final autos = ref.read(automobilesStateProvider).value;
    if (autoId == null || autos == null) return null;
    return autos.where((a) => a.id == autoId).firstOrNull;
  }

  @override
  void initState() {
    super.initState();
    _fuelCtrl.addListener(_autoCalculateTotalPrice);
    _unitPriceCtrl.addListener(_autoCalculateTotalPrice);
    _totalPriceCtrl.addListener(_onTotalPriceChanged);
    _odometerCtrl.addListener(_updateOdometerGapWarning);
    _distanceCtrl.addListener(_updateOdometerGapWarning);
    _odometerCtrl.addListener(_onOdometerChanged);
    _distanceCtrl.addListener(_onDistanceChanged);
    _fuelCtrl.addListener(_onFuelEdited);
    _unitPriceCtrl.addListener(_onUnitPriceEdited);
    _receiptNumberCtrl.addListener(_onReceiptNumberEdited);
    if (_isEditing) _populateForm();
    _base = _FormBase(
      date: _selectedDate,
      fuel: _fuelCtrl.text,
      unitPrice: _unitPriceCtrl.text,
      total: _totalPriceCtrl.text,
      grade: _fuelGrade,
      receiptNumber: _receiptNumberCtrl.text,
      station: _selectedStation,
    );
    if (!_isEditing) {
      // Default is real-time; pre-fill odometer from selected automobile
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final auto = _selectedAutomobile;
        if (auto != null && !_isHistorical) {
          _setOdometerWithoutNotify(auto.meterReading.toString());
          _odometerManuallyEdited = true;
        }
      });
    }
  }

  void _autoCalculateTotalPrice() {
    if (_totalPriceManuallyEdited) return;

    final fuel = double.tryParse(_fuelCtrl.text);
    final unitPrice = double.tryParse(_unitPriceCtrl.text);

    if (fuel == null && unitPrice == null) {
      _setTotalPriceWithoutNotify('0.00');
      return;
    }

    if (fuel != null && unitPrice != null) {
      _setTotalPriceWithoutNotify((fuel * unitPrice).toStringAsFixed(2));
    }
  }

  void _onTotalPriceChanged() {
    // Only mark as manually edited if the change came from user interaction,
    // not from our programmatic update via _setTotalPriceWithoutNotify.
    if (!_isUpdatingTotalPrice && !_writing) {
      _totalPriceManuallyEdited = true;
      _touched.add(FuelField.total);
    }
  }

  void _onFuelEdited() {
    if (!_writing) _touched.add(FuelField.volume);
  }

  void _onUnitPriceEdited() {
    if (!_writing) _touched.add(FuelField.unitPrice);
  }

  void _onReceiptNumberEdited() {
    if (!_writing) _touched.add(FuelField.receiptNumber);
  }

  /// Writes [ctrl] without counting it as a user edit.
  void _write(TextEditingController ctrl, String value) {
    _writing = true;
    ctrl.text = value;
    _writing = false;
  }

  bool _isUpdatingTotalPrice = false;

  void _setTotalPriceWithoutNotify(String value) {
    _isUpdatingTotalPrice = true;
    _totalPriceCtrl.text = value;
    _isUpdatingTotalPrice = false;
  }

  void _updateOdometerGapWarning() {
    if (_isHistorical || _isEditing) {
      if (_odometerGapWarning != null) {
        setState(() => _odometerGapWarning = null);
      }
      return;
    }
    final auto = _selectedAutomobile;
    if (auto == null) return;
    final warning = warnOdometerGap(
      _odometerCtrl.text,
      _distanceCtrl.text,
      auto.meterReading,
      AppLocalizations.of(context),
    );
    if (warning != _odometerGapWarning) {
      setState(() => _odometerGapWarning = warning);
    }
  }

  void _onOdometerChanged() {
    if (_isUpdatingOdometer) return;
    _odometerManuallyEdited = true;
    if (_distanceManuallyEdited) return;

    final auto = _selectedAutomobile;
    if (auto == null) return;
    final odometer = double.tryParse(_odometerCtrl.text);
    if (odometer == null) return;

    final distance = odometer - auto.meterReading;
    if (distance >= 0) {
      _setDistanceWithoutNotify(distance.toStringAsFixed(1));
    }
  }

  void _onDistanceChanged() {
    if (_isUpdatingDistance) return;
    _distanceManuallyEdited = true;
    if (_odometerManuallyEdited) return;

    final auto = _selectedAutomobile;
    if (auto == null) return;
    final distance = double.tryParse(_distanceCtrl.text);
    if (distance == null || distance < 0) return;

    final odometer = auto.meterReading + distance;
    _setOdometerWithoutNotify(odometer.toStringAsFixed(0));
  }

  void _setOdometerWithoutNotify(String value) {
    _isUpdatingOdometer = true;
    _odometerCtrl.text = value;
    _isUpdatingOdometer = false;
  }

  void _setDistanceWithoutNotify(String value) {
    _isUpdatingDistance = true;
    _distanceCtrl.text = value;
    _isUpdatingDistance = false;
  }

  void _populateForm() {
    final data = ref.read(gasLogsStateProvider).value;
    if (data == null) return;

    final gasLog = data.items
        .where((g) => g.id == widget.gasLogId)
        .firstOrNull;
    if (gasLog == null) return;

    final s = ref.read(gasLogSettingsProvider);
    final targetDist = s.distanceUnit.apiValue;
    final targetFuel = s.fuelUnit.apiValue;

    final odometer = UnitConverter.convertDistance(
        gasLog.odometer, gasLog.odometerUnit, targetDist);
    final distance = UnitConverter.convertDistance(
        gasLog.distance, gasLog.distanceUnit, targetDist);
    final fuel = UnitConverter.convertVolume(
        gasLog.fuel, gasLog.fuelUnit, targetFuel);

    // Mark as manually edited before populating so auto-calc doesn't
    // overwrite the stored values during form pre-fill.
    _totalPriceManuallyEdited = true;
    _odometerManuallyEdited = true;
    _distanceManuallyEdited = true;

    _odometerCtrl.text = odometer.toStringAsFixed(0);
    _distanceCtrl.text = distance.toStringAsFixed(1);
    _write(_fuelCtrl, fuel.toStringAsFixed(1));
    _write(_totalPriceCtrl, gasLog.totalPrice.toStringAsFixed(2));
    _write(_unitPriceCtrl, gasLog.unitPrice.toStringAsFixed(2));
    _commentCtrl.text = gasLog.comment ?? '';
    _write(_receiptNumberCtrl, gasLog.receiptNumber ?? '');
    _loadedAttachments = gasLog.attachments;
    _retained = [
      ...gasLog.attachments.images.whereType<VaultRef>(),
      ...gasLog.attachments.files.whereType<VaultRef>(),
    ];
    _selectedDate = gasLog.date;
    _fuelGrade = gasLog.fuelGrade;
    _isFullTank = gasLog.isFullTank;
    _initialStationName = gasLog.stationName;
    if (gasLog.stationName != null) {
      _selectedStation = GasStation(
        id: gasLog.stationId,
        name: gasLog.stationName!,
      );
    }
  }

  @override
  void dispose() {
    _fuelCtrl.removeListener(_autoCalculateTotalPrice);
    _unitPriceCtrl.removeListener(_autoCalculateTotalPrice);
    _totalPriceCtrl.removeListener(_onTotalPriceChanged);
    _odometerCtrl.removeListener(_updateOdometerGapWarning);
    _distanceCtrl.removeListener(_updateOdometerGapWarning);
    _odometerCtrl.removeListener(_onOdometerChanged);
    _distanceCtrl.removeListener(_onDistanceChanged);
    _fuelCtrl.removeListener(_onFuelEdited);
    _unitPriceCtrl.removeListener(_onUnitPriceEdited);
    _receiptNumberCtrl.removeListener(_onReceiptNumberEdited);
    _odometerCtrl.dispose();
    _distanceCtrl.dispose();
    _fuelCtrl.dispose();
    _totalPriceCtrl.dispose();
    _unitPriceCtrl.dispose();
    _commentCtrl.dispose();
    _receiptNumberCtrl.dispose();
    super.dispose();
  }

  Widget _buildHistoricalToggle(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor =
        _isHistorical ? Colors.amber : Colors.green;
    final bgColor = isDark
        ? accentColor.withValues(alpha: 0.15)
        : (_isHistorical ? Colors.amber.shade50 : Colors.green.shade50);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.4)),
      ),
      child: SwitchListTile(
        secondary: Icon(
          _isHistorical ? Icons.history : Icons.update,
          color: accentColor.shade700,
        ),
        title: Text(
          _isHistorical ? 'Historical Entry' : 'Live Entry',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: accentColor.shade700,
          ),
        ),
        subtitle: Text(
          _isHistorical
              ? 'Backfilling a past fill-up (won\'t update odometer)'
              : 'Recording a current fill-up (updates odometer)',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        activeThumbColor: Colors.amber,
        inactiveThumbColor: Colors.green,
        value: _isHistorical,
        onChanged: (v) {
          setState(() {
            _isHistorical = v;
            _odometerManuallyEdited = false;
            _distanceManuallyEdited = false;
            if (!v) {
              final auto = _selectedAutomobile;
              if (auto != null) {
                _setOdometerWithoutNotify(auto.meterReading.toString());
                _odometerManuallyEdited = true;
              }
            } else {
              _setOdometerWithoutNotify('');
              _setDistanceWithoutNotify('');
              _odometerGapWarning = null;
            }
          });
        },
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isLoading = ref.watch(saveGasLogStateProvider).isLoading;
    final isCloudApi = ref.watch(dataModeProvider) == DataMode.cloudApi;

    ref.listen<AsyncValue<GasLog?>>(saveGasLogStateProvider, (_, next) {
      if (!mounted) return;
      if (next.hasValue && next.value != null) {
        _learnAfterSave();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? l.gasLogUpdated : l.gasLogCreated),
          ),
        );
        context.pop();
      }
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.commonError('${next.error}')),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    final settings = ref.watch(gasLogSettingsProvider);
    final distLabel = settings.distanceUnit.label;
    final fuelLabel = settings.fuelUnit.label;
    final currSymbol = settings.currency.symbol;

    return CommonScreenScaffold(
      title: _isEditing ? 'Edit Gas Log' : 'New Gas Log',
      // Tap anywhere outside a field to dismiss the keyboard. Important
      // because the iOS number pad has no Done/Return key — without this
      // there's no obvious way to close it after typing odometer/fuel/etc.
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ScanReceiptCard(
                mode: ref.watch(receiptExtractorModeProvider),
                pdfEnabled: fuelPdfSupported(
                  ref.watch(receiptExtractorModeProvider),
                  ref.watch(llmEngineSettingsProvider),
                ),
                scanning: _scanning,
                onTap: _scanning ? null : _showScanSheet,
              ),
              GapWidgets.h16,
              DatePickerField(
                selectedDate: _selectedDate,
                onDateChanged: (d) => setState(() {
                  _selectedDate = d;
                  _touched.add(FuelField.date);
                }),
              ),
              if (!_isEditing) ...[
                GapWidgets.h8,
                _buildHistoricalToggle(context),
              ],
              GapWidgets.h16,
              AppTextFormField(
                fieldController: _odometerCtrl,
                fieldValidator: (value) {
                  if (!_isHistorical && !_isEditing) {
                    final auto = _selectedAutomobile;
                    if (auto != null) {
                      return validateOdometerAgainstMeter(
                          value, auto.meterReading, l);
                    }
                  }
                  return validateOdometer(value, l);
                },
                label: l.gasLogOdometer(distLabel),
                keyboardType: NumericInput.decimal.keyboardType,
                inputFormatters: NumericInput.decimal.formatters,
              ),
              if (_odometerGapWarning != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 12),
                  child: Text(
                    _odometerGapWarning!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.amber.shade700,
                        ),
                  ),
                ),
              GapWidgets.h16,
              AppTextFormField(
                fieldController: _distanceCtrl,
                fieldValidator: (v) => validateDistance(v, l),
                label: l.gasLogDistance(distLabel),
                keyboardType: NumericInput.decimal.keyboardType,
                inputFormatters: NumericInput.decimal.formatters,
              ),
              GapWidgets.h16,
              AppTextFormField(
                fieldController: _fuelCtrl,
                fieldValidator: (v) => validateFuel(v, l),
                label: l.gasLogFuel(fuelLabel),
                keyboardType: NumericInput.decimal.keyboardType,
                inputFormatters: NumericInput.decimal.formatters,
              ),
              GapWidgets.h16,
              FuelGradeDropdown(
                key: ValueKey('grade-$_scanSeed'),
                value: _fuelGrade,
                onChanged: (v) => setState(() {
                  _fuelGrade = v ?? 'Regular';
                  _touched.add(FuelField.grade);
                }),
              ),
              GapWidgets.h16,
              Row(
                children: [
                  Expanded(
                    child: AppTextFormField(
                      fieldController: _unitPriceCtrl,
                      fieldValidator: (v) => validatePrice(v, l),
                      label: l.gasLogUnitPrice(currSymbol, fuelLabel),
                      keyboardType: NumericInput.decimal.keyboardType,
                      inputFormatters: NumericInput.decimal.formatters,
                    ),
                  ),
                  GapWidgets.w16,
                  Expanded(
                    child: AppTextFormField(
                      fieldController: _totalPriceCtrl,
                      fieldValidator: (v) => validatePrice(v, l),
                      label: l.gasLogTotalPrice(currSymbol),
                      keyboardType: NumericInput.decimal.keyboardType,
                      inputFormatters: NumericInput.decimal.formatters,
                    ),
                  ),
                ],
              ),
              GapWidgets.h16,
              SwitchListTile(
                title: Text(l.gasLogFullTank),
                value: _isFullTank,
                onChanged: (v) => setState(() => _isFullTank = v),
                contentPadding: EdgeInsets.zero,
              ),
              GapWidgets.h8,
              StationDropdown(
                key: ValueKey('station-$_scanSeed'),
                initialValue: _scanSeed == 0
                    ? _initialStationName
                    : _selectedStation?.name,
                onStationChanged: (station) {
                  _selectedStation = station;
                  _touched.add(FuelField.stationName);
                },
              ),
              GapWidgets.h16,
              AppTextFormField(
                fieldController: _receiptNumberCtrl,
                fieldValidator: (_) => null,
                label: l.gasLogReceiptNumber,
              ),
              GapWidgets.h16,
              AppTextFormField(
                fieldController: _commentCtrl,
                fieldValidator: (_) => null,
                label: l.gasLogComment,
              ),
              if (!isCloudApi && _pendingReceipt != null)
                SwitchListTile.adaptive(
                  title: Text(l.docScanKeepReceipt),
                  value: ref.watch(keepReceiptProvider),
                  onChanged: (v) =>
                      ref.read(keepReceiptProvider.notifier).set(v),
                  contentPadding: EdgeInsets.zero,
                ),
              if (!isCloudApi) ...[
                GapWidgets.h16,
                AttachmentsSection(
                  items: _attachmentItems,
                  resolver: ref.watch(attachmentResolverProvider).value ??
                      const _NullResolver(),
                  // View/remove only: the kept receipt comes from a scan.
                  editable: true,
                  onRemove: _removeItem,
                  onTap: _openItem,
                ),
              ],
              GapWidgets.h24,
              HighlightButton(
                text: isLoading
                    ? 'Saving...'
                    : (_isEditing ? 'Update' : 'Create'),
                onPressed: isLoading ? () {} : _submit,
              ),
              GapWidgets.h24,
            ],
          ),
        ),
        ),
      ),
    );
  }

  void _submit() {
    final l = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;

    if (_selectedStation == null &&
        (_initialStationName == null || _initialStationName!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.gasLogSelectStation),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    final autoId = ref.read(selectedAutomobileIdProvider);
    if (autoId == null) return;

    final s = ref.read(gasLogSettingsProvider);
    final isCloudApi = ref.read(dataModeProvider) == DataMode.cloudApi;
    final gasLog = GasLog(
      id: widget.gasLogId,
      date: _selectedDate,
      automobileId: autoId,
      odometer: double.parse(_odometerCtrl.text),
      odometerUnit: s.distanceUnit.apiValue,
      distance: double.tryParse(_distanceCtrl.text) ?? 0,
      distanceUnit: s.distanceUnit.apiValue,
      fuel: double.parse(_fuelCtrl.text),
      fuelUnit: s.fuelUnit.apiValue,
      fuelGrade: _fuelGrade,
      isFullTank: _isFullTank,
      totalPrice: double.parse(_totalPriceCtrl.text),
      unitPrice: double.parse(_unitPriceCtrl.text),
      currency: s.currency.apiValue,
      // No station selected → both null: a bare name would auto-create one.
      stationId: _selectedStation?.id,
      stationName: _selectedStation?.name,
      receiptNumber: _blankToNull(_receiptNumberCtrl.text),
      comment: _commentCtrl.text.isNotEmpty ? _commentCtrl.text : null,
      attachments: _loadedAttachments,
    );

    final pending = ref.read(keepReceiptProvider) && !isCloudApi
        ? _pendingReceipt
        : null;
    ref.read(saveGasLogStateProvider.notifier).save(
          autoId: autoId,
          gasLog: gasLog,
          editingId: widget.gasLogId,
          isHistorical: _isHistorical,
          pendingImages: [if (pending is PickedImageBytes) pending],
          pendingFiles: [if (pending is PickedFileBytes) pending],
          retained: _retained,
          removed: _removed,
        );
  }

  static String? _blankToNull(String s) => s.trim().isEmpty ? null : s.trim();

  /// Up to [decimals] places, trailing zeros dropped (40.000 → 40).
  static String _num(double v, int decimals) {
    final s = v.toStringAsFixed(decimals);
    if (!s.contains('.')) return s;
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  // ---------------------------------------------------------- attachments --

  List<AttachmentItem> get _attachmentItems {
    final p = _pendingReceipt;
    return [
      if (p is PickedImageBytes) PendingImageItem(p),
      for (final r in _retained)
        if (r.contentType.startsWith('image/')) SavedAttachmentItem(r),
      if (p is PickedFileBytes) PendingFileItem(p),
      for (final r in _retained)
        if (!r.contentType.startsWith('image/')) SavedAttachmentItem(r),
    ];
  }

  void _removeItem(AttachmentItem item) {
    setState(() {
      switch (item) {
        case PendingImageItem() || PendingFileItem():
          _pendingReceipt = null;
        case SavedAttachmentItem(:final ref):
          _retained.remove(ref);
          _removed.add(ref);
      }
    });
  }

  Future<void> _openItem(AttachmentItem item) async {
    // Pending items have no vault path yet — openable after save.
    if (item is! SavedAttachmentItem) return;
    final err = await openAttachment(ref, item.ref);
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  // ----------------------------------------------------------------- scan --

  Future<void> _showScanSheet() async {
    // The stored engines may still be loading on a cold start.
    await ref.read(llmEngineSettingsProvider.notifier).ready;
    if (!mounted) return;
    final pdfOk = fuelPdfSupported(
      ref.read(receiptExtractorModeProvider),
      ref.read(llmEngineSettingsProvider),
    );
    final source = await showScanSourceSheet(context, pdfEnabled: pdfOk);
    if (source != null && mounted) await _scanReceipt(source);
  }

  Future<void> _scanReceipt(ScanSource source) async {
    // Fuel never calls the Hmm API, so no Hmm sign-in is needed.
    final Uint8List bytes;
    final String contentType;
    if (source == ScanSource.pdf) {
      final pick = await ref.read(fileByteSourceProvider).pickPdf();
      if (pick == null || !mounted) return;
      setState(() => _pendingReceipt = pick);
      bytes = pick.bytes;
      contentType = pick.contentType ?? 'application/pdf';
    } else {
      final pick = await ref.read(imageByteSourceProvider).pick(
            source == ScanSource.camera
                ? AttachmentPickSource.camera
                : AttachmentPickSource.gallery,
          );
      if (pick == null || !mounted) return;
      setState(() => _pendingReceipt = pick);
      bytes = pick.bytes;
      contentType = pick.contentType ?? 'image/jpeg';
    }

    // A new receipt replaces the old one, and so does its learning memo.
    _memo = null;
    setState(() => _scanning = true);
    try {
      await _readReceipt(bytes, contentType);
    } catch (e, st) {
      // Never end a scan silently: show what went wrong.
      debugPrint('fuel scan failed: $e\n$st');
      if (!mounted) return;
      setState(() => _scanning = false);
      _snack('Could not scan the receipt: $e');
    }
  }

  Future<void> _readReceipt(Uint8List bytes, String contentType) async {
    final pipeline = ref.read(scanPipelineProvider);
    final fuelType = ref.read(fuelReceiptTypeProvider);
    final result = await runScanWithConsent<FuelReceiptDraft>(
      context,
      ref,
      () => pipeline.run(
        fuelType,
        ScanInput(bytes: bytes, contentType: contentType),
      ),
    );
    if (!mounted) return;
    if (result == null) {
      setState(() => _scanning = false);
      return;
    }
    switch (result) {
      case ScanAttemptMessage<FuelReceiptDraft>(:final message):
        setState(() => _scanning = false);
        _snack(message);
      case ScanAttemptOutcome<FuelReceiptDraft>(:final outcome):
        try {
          final learning = await ref.read(fuelLearningServiceProvider.future);
          _memo = await learning.afterScan(outcome);
        } catch (e) {
          debugPrint('fuel scan learning failed: $e');
        }
        if (!mounted) return;
        setState(() {
          _scanning = false;
          _resetScanFilled();
        });
        _applyOutcome(outcome);
    }
  }

  /// Undoes the previous scan's fills the user has not edited since, so a
  /// new receipt never mixes with the old one's values.
  void _resetScanFilled() {
    final reset = _scanFilled.difference(_touched);
    for (final f in reset) {
      switch (f) {
        case FuelField.date:
          _selectedDate = _base.date;
        case FuelField.volume:
          _write(_fuelCtrl, _base.fuel);
        case FuelField.unitPrice:
          _write(_unitPriceCtrl, _base.unitPrice);
        case FuelField.receiptNumber:
          _write(_receiptNumberCtrl, _base.receiptNumber);
        case FuelField.grade:
          _fuelGrade = _base.grade;
          _scanSeed++;
        case FuelField.stationName:
          _selectedStation = _base.station;
          _scanSeed++;
        case FuelField.total || FuelField.subtotal || FuelField.stationAddress:
          break;
      }
    }
    if (reset.contains(FuelField.total)) {
      _write(_totalPriceCtrl, _base.total);
      // A new log goes back to the fuel x price auto-calculation.
      if (!_isEditing) {
        _totalPriceManuallyEdited = false;
        _autoCalculateTotalPrice();
      }
    }
    final line = _scanDiscountLine;
    if (line != null) {
      final c = _commentCtrl.text;
      if (c == line) {
        _commentCtrl.text = '';
      } else if (c.contains('\n$line')) {
        _commentCtrl.text = c.replaceFirst('\n$line', '');
      }
    }
    _scanFilled.clear();
    _scanDiscountLine = null;
  }

  void _applyOutcome(ScanOutcome<FuelReceiptDraft> outcome) {
    final l = AppLocalizations.of(context);
    final FuelReceiptDraft draft;
    final ScanProfile? profile;
    final bool checked;
    switch (outcome) {
      case ScanEmpty():
        _snack(l.docScanNothingFound);
        return;
      case ScanChecked(draft: final d, profile: final p):
        (draft, profile, checked) = (d, p, true);
      case ScanUnchecked(:final bestPartial, profile: final p):
        (draft, profile, checked) = (bestPartial, p, false);
    }

    final settings = ref.read(gasLogSettingsProvider);
    final stations = (ref.read(gasStationsStateProvider).value ?? const [])
        .where((s) => s.isActive)
        .toList();
    final applied = applyFuelDraft(
      _formValues(),
      draft,
      FuelApplyContext(
        fuelUnit: settings.fuelUnit,
        currency: settings.currency,
        stations: stations,
        gradeOptions: FuelGradeDropdown.grades,
        profile: profile,
      ),
    );
    final v = applied.values;
    final before = _formValues();
    setState(() {
      _scanFilled.addAll({
        if (v.date != before.date) FuelField.date,
        if (v.fuel != null && before.fuel == null) FuelField.volume,
        if (v.unitPrice != null && before.unitPrice == null)
          FuelField.unitPrice,
        if (applied.totalSetManually) FuelField.total,
        if (v.grade != before.grade) FuelField.grade,
        if (v.receiptNumber != before.receiptNumber) FuelField.receiptNumber,
        if (v.station != null && v.station != before.station)
          FuelField.stationName,
      });
      // The scan's values are not the user's: a later edit marks them again.
      _touched.removeAll(_scanFilled);
      _scanDiscountLine = applied.discountLine;
      _selectedDate = v.date;
      if (applied.totalSetManually) _totalPriceManuallyEdited = true;
      if (v.totalPrice != null) {
        _setTotalPriceWithoutNotify(_num(v.totalPrice!, 2));
      }
      if (v.fuel != null) _write(_fuelCtrl, _num(v.fuel!, 3));
      if (v.unitPrice != null) _write(_unitPriceCtrl, _num(v.unitPrice!, 3));
      _write(_receiptNumberCtrl, v.receiptNumber ?? '');
      if (v.comment != null) _commentCtrl.text = v.comment!;
      final gradeChanged = v.grade != _fuelGrade;
      _fuelGrade = v.grade;
      // applyFuelDraft only ever picks a station from [stations].
      final stationChanged = v.station != null && v.station != _selectedStation;
      if (stationChanged) _selectedStation = v.station;
      if (gradeChanged || stationChanged) _scanSeed++;
    });

    final lines = [
      l.docScanFilledFields(applied.filledCount),
      if (!checked) l.docScanUnchecked,
      if (profile != null &&
          profile.status == ProfileStatus.draft &&
          draft.source == DraftSource.profile)
        l.docScanNewProfile,
      if (applied.unmatchedStationName != null)
        l.docScanStationUnmatched(applied.unmatchedStationName!),
      if (applied.currencyMismatch && draft.currency != null)
        l.docScanCurrencyMismatch(draft.currency!.toUpperCase()),
    ];
    _snack(lines.join('\n'));
  }

  FuelFormValues _formValues() => FuelFormValues(
        date: _selectedDate,
        fuel: double.tryParse(_fuelCtrl.text),
        unitPrice: double.tryParse(_unitPriceCtrl.text),
        totalPrice: double.tryParse(_totalPriceCtrl.text),
        grade: _fuelGrade,
        receiptNumber: _blankToNull(_receiptNumberCtrl.text),
        comment: _commentCtrl.text.isEmpty ? null : _commentCtrl.text,
        station: _selectedStation,
        touched: {..._touched},
        isNew: !_isEditing,
      );

  /// Save-time learning. Runs after a successful save; a failure is logged
  /// and never reported as a failed save.
  void _learnAfterSave() {
    final memo = _memo;
    if (memo == null) return;
    final formUnit = ref.read(gasLogSettingsProvider).fuelUnit;
    final saved = FuelSavedValues.fromForm(
      _formValues(),
      receiptUnit: memo.draft.volumeUnit ??
          (formUnit == FuelUnit.liter ? VolumeUnit.litre : VolumeUnit.gallon),
      formUnit: formUnit,
    );
    _memo = null;
    ref.read(fuelLearningServiceProvider.future).then(
          (learning) => learning.afterSave(memo, saved),
        ).catchError((Object e) {
      debugPrint('fuel save learning failed: $e');
    });
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

/// The form's values before any scan: today and defaults for a new log, the
/// loaded values when editing.
class _FormBase {
  const _FormBase({
    required this.date,
    required this.fuel,
    required this.unitPrice,
    required this.total,
    required this.grade,
    required this.receiptNumber,
    required this.station,
  });

  final DateTime date;
  final String fuel;
  final String unitPrice;
  final String total;
  final String grade;
  final String receiptNumber;
  final GasStation? station;
}

/// Fallback resolver used only while [attachmentResolverProvider] is still
/// loading — renders every ref as its placeholder.
class _NullResolver implements IAttachmentResolver {
  const _NullResolver();
  @override
  Future<Uint8List?> resolve(AttachmentRef ref) async => null;
}

/// "Scan a receipt to fill the form" card at the top of the form; same look
/// as the service-record form's.
class _ScanReceiptCard extends StatelessWidget {
  const _ScanReceiptCard({
    required this.mode,
    required this.pdfEnabled,
    required this.scanning,
    required this.onTap,
  });

  final ReceiptExtractorMode mode;
  final bool pdfEnabled;
  final bool scanning;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cloud = mode == ReceiptExtractorMode.cloudAi;
    final provider = mode == ReceiptExtractorMode.provider;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.document_scanner_outlined),
        title: Text(l.recordsScanReceipt),
        subtitle: Text(
          scanning
              ? 'Reading receipt…'
              : 'Auto-fill from a photo${pdfEnabled ? ' or PDF' : ''} · '
                  '${cloud ? l.receiptCloudAi : provider ? l.receiptProvider : 'On-device'}',
        ),
        trailing: scanning
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator.adaptive(strokeWidth: 2),
              )
            : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
