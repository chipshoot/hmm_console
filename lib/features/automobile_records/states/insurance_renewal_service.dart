import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_mode.dart';
import '../../../core/data/repository_providers.dart';
import '../../calendar/contract/dated_note.dart';
import '../../calendar/contract/i_calendar_repository.dart';
import '../../calendar/domain/calendar_event.dart';
import '../../calendar/linked/linked_dates_sync.dart';
import '../../calendar/states/calendar_providers.dart';
import '../../gas_log/data/repositories/automobile_repository.dart';
import '../../gas_log/domain/entities/automobile.dart';
import '../../gas_log/states/automobiles_state.dart';
import '../data/repositories/insurance_repository.dart';
import '../domain/entities/auto_insurance_policy.dart';
import '../domain/policy_renewal_rules.dart';
import 'insurance_policies_state.dart';

/// What [InsuranceRenewalService.undo] needs to reverse a renewal.
class RenewalUndo {
  const RenewalUndo({
    required this.autoId,
    required this.createdId,
    this.carBefore,
    this.oldBefore,
  });

  final int autoId;
  final int createdId;

  /// The car as it was, when the renewal changed its insurance fields.
  final Automobile? carBefore;

  /// The old policy as it was, when the renewal switched it off (Cloud API).
  final AutoInsurancePolicy? oldBefore;
}

/// The parts of a renewal around creating the new policy: what it carries
/// from the old term's reminder, the car's own insurance fields, and undo.
class InsuranceRenewalService {
  InsuranceRenewalService({
    required IInsuranceRepository Function() insurance,
    required IAutomobileRepository Function() automobiles,
    required ICalendarRepository Function() calendar,
    required bool Function() isCloudApi,
    void Function()? onChanged,
  }) : _insurance = insurance,
       _automobiles = automobiles,
       _calendar = calendar,
       _isCloudApi = isCloudApi,
       _onChanged = onChanged;

  final IInsuranceRepository Function() _insurance;
  final IAutomobileRepository Function() _automobiles;
  final ICalendarRepository Function() _calendar;
  final bool Function() _isCloudApi;
  final void Function()? _onChanged;

  /// The link to [old] plus its calendar entry's reminder settings; null in
  /// Cloud API mode (no calendar, no link) or for a policy without a uuid.
  Future<PolicyRenewal?> carryOver(AutoInsurancePolicy old) async {
    final uuid = old.noteUuid;
    if (_isCloudApi() || uuid == null) return null;
    final CalendarEvent? event;
    try {
      event = await _calendar().getEvent(
        linkedEventId('insurance:$uuid:expiry'),
      );
    } catch (_) {
      // An unreadable entry must not block the renewal: carry the link.
      return PolicyRenewal(fromUuid: uuid);
    }
    if (event == null) return PolicyRenewal(fromUuid: uuid);
    return PolicyRenewal(
      fromUuid: uuid,
      reminderMinutes: [for (final r in event.reminders) r.minutesBefore],
      timeSensitive: event.timeSensitive,
    );
  }

  /// After the new policy is saved: moves the car's insurance fields that
  /// followed the old policy, and in Cloud API mode (no link there) switches
  /// the old policy off.
  Future<RenewalUndo> afterCreate({
    required int autoId,
    required AutoInsurancePolicy old,
    required AutoInsurancePolicy created,
  }) async {
    Automobile? carBefore;
    final car = await _automobiles().getAutomobileById(autoId);
    final u = carInsuranceUpdate(
      carNumber: car.insurancePolicyNumber,
      carExpiry: car.insuranceExpiryDate,
      old: old,
      next: created,
    );
    if (u != null) {
      await _automobiles().updateAutomobile(
        autoId,
        car.withInsurance(policyNumber: u.policyNumber, expiry: u.expiry),
      );
      carBefore = car;
    }
    AutoInsurancePolicy? oldBefore;
    if (_isCloudApi() && old.isActive) {
      await _insurance().updatePolicy(
        autoId,
        old.id,
        old.copyWith(isActive: false),
      );
      oldBefore = old;
    }
    _onChanged?.call();
    return RenewalUndo(
      autoId: autoId,
      createdId: created.id,
      carBefore: carBefore,
      oldBefore: oldBefore,
    );
  }

  /// Deletes the new policy and restores what [afterCreate] changed.
  Future<void> undo(RenewalUndo u) async {
    await _insurance().deletePolicy(u.autoId, u.createdId);
    final car = u.carBefore;
    if (car != null) await _automobiles().updateAutomobile(u.autoId, car);
    final old = u.oldBefore;
    if (old != null) await _insurance().updatePolicy(u.autoId, old.id, old);
    _onChanged?.call();
  }
}

final insuranceRenewalServiceProvider = Provider<InsuranceRenewalService>(
  (ref) => InsuranceRenewalService(
    insurance: () => ref.read(insuranceRepositoryModeProvider),
    automobiles: () => ref.read(automobileRepositoryModeProvider),
    calendar: () => ref.read(calendarRepositoryProvider),
    isCloudApi: () => ref.read(dataModeProvider) == DataMode.cloudApi,
    onChanged: () {
      ref.invalidate(insurancePoliciesStateProvider);
      ref.invalidate(automobilesStateProvider);
      if (ref.read(dataModeProvider) != DataMode.cloudApi) {
        ref.read(linkedDatesSyncProvider).trigger();
      }
    },
  ),
);
