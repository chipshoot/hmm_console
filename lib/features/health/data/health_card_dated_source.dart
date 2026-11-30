import '../../calendar/contract/dated_note.dart';
import '../../calendar/domain/calendar_event.dart';
import '../../calendar/domain/event_time.dart';
import '../domain/health_card.dart';
import 'i_health_card_repository.dart';

const _kHealthCardKey = 'healthCard:expiry';
const _kHealthCardSelf = 'self';

/// Adapter so the health card stays free of calendar types.
class HealthCardDatedNote implements DatedNote {
  const HealthCardDatedNote(this.card);

  final HealthCard card;

  @override
  List<DatedItem> get dates {
    final e = card.expiryDate;
    if (e == null) return const [];
    return [
      DatedItem(
        key: _kHealthCardKey,
        kind: LinkedKind.healthCardExpiry,
        args: const {},
        date: AllDay(e.year, e.month, e.day),
        owner: const EventOwner(
          subsystem: kLinkedSubsystemHealthCard,
          noteUuid: _kHealthCardSelf,
        ),
      ),
    ];
  }
}

/// Supplies the health card expiry to the linked-dates matcher. The
/// repository is read lazily because its provider throws in Cloud API mode.
class HealthCardDatedSource implements DatedNoteSource {
  HealthCardDatedSource(this._repo);

  final IHealthCardRepository Function() _repo;

  @override
  Set<String> get subsystems => const {kLinkedSubsystemHealthCard};

  @override
  Future<List<DatedNote>> datedNotes() async {
    final card = await _repo().getCard();
    return card == null ? const [] : [HealthCardDatedNote(card)];
  }

  @override
  Future<String?> locationOf(EventOwner owner) async {
    if (owner.subsystem != kLinkedSubsystemHealthCard) return null;
    return await _repo().getCard() == null ? null : '/health/card';
  }
}
