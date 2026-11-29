import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/automobile_records/data/repositories/insurance_repository.dart';
import 'package:hmm_console/features/automobile_records/domain/entities/auto_insurance_policy.dart';
import 'package:hmm_console/features/automobile_records/states/insurance_renewal_service.dart';
import 'package:hmm_console/features/calendar/contract/dated_note.dart';
import 'package:hmm_console/features/calendar/contract/i_calendar_repository.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/gas_log/data/repositories/automobile_repository.dart';
import 'package:hmm_console/features/gas_log/domain/entities/automobile.dart';

class _Policies implements IInsuranceRepository {
  final Map<int, AutoInsurancePolicy> byId = {};
  final deleted = <int>[];
  @override
  Future<void> updatePolicy(int autoId, int id, AutoInsurancePolicy p) async =>
      byId[id] = p;
  @override
  Future<void> deletePolicy(int autoId, int id) async {
    deleted.add(id);
    byId.remove(id);
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Autos implements IAutomobileRepository {
  _Autos(this.car);
  Automobile car;
  @override
  Future<Automobile> getAutomobileById(int id) async => car;
  @override
  Future<void> updateAutomobile(int id, Automobile a) async => car = a;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Calendar implements ICalendarRepository {
  _Calendar(this.events, {this.broken = false});
  final Map<String, CalendarEvent> events;
  final bool broken;
  @override
  Future<CalendarEvent?> getEvent(String id) async {
    if (broken) throw const FormatException('unreadable');
    return events[id];
  }
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

AutoInsurancePolicy _pol(
  int id,
  String number,
  DateTime expiry, {
  String? uuid,
  bool isActive = true,
}) => AutoInsurancePolicy(
  id: id,
  automobileId: 7,
  provider: 'Maple Mutual',
  policyNumber: number,
  effectiveDate: DateTime.utc(2026, 1, 15),
  expiryDate: expiry,
  premium: 1200,
  noteUuid: uuid,
  isActive: isActive,
);

void main() {
  final old = _pol(10, 'P-1', DateTime(2027, 1, 15).toUtc(), uuid: 'u-old');
  final created = _pol(11, 'P-2', DateTime(2028, 1, 15).toUtc(), uuid: 'u-new');
  final car = Automobile(
    id: 7,
    year: 2019,
    meterReading: 0,
    isActive: true,
    vin: '2T3BFREV5KW123456',
    insurancePolicyNumber: 'P-1',
    insuranceExpiryDate: DateTime(2027, 1, 15),
  );

  InsuranceRenewalService service({
    required _Policies policies,
    required _Autos autos,
    Map<String, CalendarEvent> events = const {},
    bool cloudApi = false,
  }) => InsuranceRenewalService(
    insurance: () => policies,
    automobiles: () => autos,
    calendar: () => _Calendar(events),
    isCloudApi: () => cloudApi,
  );

  group('carryOver', () {
    test("copies the old entry's reminders and Time Sensitive", () async {
      final id = linkedEventId('insurance:u-old:expiry');
      final s = service(
        policies: _Policies(),
        autos: _Autos(car),
        events: {
          id: CalendarEvent(
            id: id,
            title: 't',
            start: const AllDay(2027, 1, 15),
            reminders: const [
              Reminder(minutesBefore: 43200),
              Reminder(minutesBefore: 1440),
            ],
            timeSensitive: false,
            updatedAt: DateTime.utc(2026),
          ),
        },
      );
      final r = (await s.carryOver(old))!;
      expect(r.fromUuid, 'u-old');
      expect(r.reminderMinutes, [43200, 1440]);
      expect(r.timeSensitive, isFalse);
    });

    test('with no calendar entry only the link is carried', () async {
      final r = (await service(
        policies: _Policies(),
        autos: _Autos(car),
      ).carryOver(old))!;
      expect(r.fromUuid, 'u-old');
      expect(r.reminderMinutes, isEmpty);
      expect(r.timeSensitive, isNull);
    });

    test('an unreadable calendar entry still carries the link', () async {
      final s = InsuranceRenewalService(
        insurance: _Policies.new,
        automobiles: () => _Autos(car),
        calendar: () => _Calendar(const {}, broken: true),
        isCloudApi: () => false,
      );
      final r = (await s.carryOver(old))!;
      expect(r.fromUuid, 'u-old');
      expect(r.reminderMinutes, isEmpty);
    });

    test('nothing in Cloud API mode or without a uuid', () async {
      expect(
        await service(
          policies: _Policies(),
          autos: _Autos(car),
          cloudApi: true,
        ).carryOver(old),
        isNull,
      );
      expect(
        await service(
          policies: _Policies(),
          autos: _Autos(car),
        ).carryOver(_pol(10, 'P-1', DateTime.utc(2027))),
        isNull,
      );
    });
  });

  test('afterCreate moves the car fields; undo puts everything back', () async {
    final policies = _Policies()..byId[11] = created;
    final autos = _Autos(car);
    final s = service(policies: policies, autos: autos);

    final u = await s.afterCreate(autoId: 7, old: old, created: created);
    expect(autos.car.insurancePolicyNumber, 'P-2');
    expect(autos.car.insuranceExpiryDate!.toLocal().year, 2028);
    expect(autos.car.vin, '2T3BFREV5KW123456');

    await s.undo(u);
    expect(policies.deleted, [11]);
    expect(autos.car.insurancePolicyNumber, 'P-1');
    expect(autos.car.insuranceExpiryDate!.toLocal().year, 2027);
  });

  test('a car with its own different number is left alone', () async {
    final autos = _Autos(
      Automobile(
        id: 7,
        year: 2019,
        meterReading: 0,
        isActive: true,
        insurancePolicyNumber: 'MINE',
        insuranceExpiryDate: DateTime(2020, 1, 1),
      ),
    );
    await service(
      policies: _Policies(),
      autos: autos,
    ).afterCreate(autoId: 7, old: old, created: created);
    expect(autos.car.insurancePolicyNumber, 'MINE');
  });

  test(
    'in Cloud API mode the old policy is switched off, and back on undo',
    () async {
      final policies = _Policies();
      final s = service(policies: policies, autos: _Autos(car), cloudApi: true);
      final u = await s.afterCreate(autoId: 7, old: old, created: created);
      expect(policies.byId[10]!.isActive, isFalse);
      await s.undo(u);
      expect(policies.byId[10]!.isActive, isTrue);
    },
  );

  test('locally the old policy keeps its flag', () async {
    final policies = _Policies();
    await service(
      policies: policies,
      autos: _Autos(car),
    ).afterCreate(autoId: 7, old: old, created: created);
    expect(policies.byId.containsKey(10), isFalse);
  });
}
