import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/calendar/contract/dated_note.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/domain/linked_event.dart';
import 'package:hmm_console/features/calendar/presentation/linked_event_title.dart';
import 'package:hmm_console/features/health/data/health_card_dated_source.dart';
import 'package:hmm_console/features/health/data/i_health_card_repository.dart';
import 'package:hmm_console/features/health/domain/health_card.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _Repo implements IHealthCardRepository {
  _Repo(this.card);
  final HealthCard? card;
  @override
  Future<HealthCard?> getCard() async => card;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

Future<List<DatedItem>> _items(HealthCard? card) async {
  final src = HealthCardDatedSource(() => _Repo(card));
  return [for (final n in await src.datedNotes()) ...n.dates];
}

void main() {
  test('the expiry becomes one calendar date', () async {
    final items = await _items(HealthCard(expiryDate: DateTime(2029, 5, 12)));
    final item = items.single;
    expect(item.key, 'healthCard:expiry');
    expect(item.kind, LinkedKind.healthCardExpiry);
    expect(item.date, const AllDay(2029, 5, 12));
    expect(item.owner.subsystem, kLinkedSubsystemHealthCard);
  });

  test('no expiry or no card gives nothing', () async {
    expect(await _items(const HealthCard(number: '1')), isEmpty);
    expect(await _items(null), isEmpty);
  });

  test('the entry opens the card screen', () async {
    final src = HealthCardDatedSource(
      () => _Repo(HealthCard(expiryDate: DateTime(2029))),
    );
    expect(
      await src.locationOf(
        const EventOwner(subsystem: 'healthCard', noteUuid: 'self'),
      ),
      '/health/card',
    );
  });

  test('the title reads "Health card expires"', () {
    final l = lookupAppLocalizations(const Locale('en'));
    expect(
      linkedTitle(const LinkedInfo(LinkedKind.healthCardExpiry, {}), l),
      'Health card expires',
    );
  });
}
