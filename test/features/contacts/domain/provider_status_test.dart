import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/contacts/domain/contact_groups.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/domain/provider_status.dart';
import 'package:hmm_console/features/contacts/states/contacts_state.dart';

import '../data/contact_repository_fakes.dart';

final today = DateTime(2026, 12, 1);

Contact _p(String id, RelationshipCategory cat, {bool? current, bool? onHub}) =>
    Contact(
      id: id,
      contactType: ContactType.person,
      firstName: id,
      relationship: ContactRelationship(
        category: cat,
        healthCurrent: current,
        showOnHealthHub: onHub,
      ),
    );

void main() {
  test('single-holder swap: the new one is current, the old one former', () {
    final li = _p('li', RelationshipCategory.doctor);
    final chen = _p('chen', RelationshipCategory.doctor, current: false);
    final changed = makeCurrent(chen, [li, chen], today);
    expect(changed, hasLength(2));
    final newChen = changed.firstWhere((c) => c.id == 'chen');
    final oldLi = changed.firstWhere((c) => c.id == 'li');
    expect(isCurrentProvider(newChen), isTrue);
    expect(newChen.relationship.showOnHealthHub, isTrue);
    expect(newChen.relationship.healthStatusSince, today);
    expect(isCurrentProvider(oldLi), isFalse);
    expect(oldLi.relationship.showOnHealthHub, isFalse);
    expect(oldLi.relationship.healthStatusSince, today);
  });

  test('two current holders of a single role both become former', () {
    final li = _p('li', RelationshipCategory.doctor);
    final wu = _p('wu', RelationshipCategory.doctor);
    final chen = _p('chen', RelationshipCategory.doctor, current: false);
    final changed = makeCurrent(chen, [li, wu, chen], today);
    expect(changed.map((c) => c.id).toSet(), {'li', 'wu', 'chen'});
    expect(
      changed.where((c) => c.id != 'chen').every((c) => !isCurrentProvider(c)),
      isTrue,
    );
  });

  test('a multi-holder role leaves the other current ones alone', () {
    final a = _p('a', RelationshipCategory.specialist);
    final b = _p('b', RelationshipCategory.specialist, current: false);
    final changed = makeCurrent(b, [a, b], today);
    expect(changed.single.id, 'b');
    expect(isCurrentProvider(changed.single), isTrue);
  });

  test('markFormer and setShowOnHub', () {
    final li = _p('li', RelationshipCategory.doctor);
    final former = markFormer(li, today);
    expect(isCurrentProvider(former), isFalse);
    expect(former.relationship.showOnHealthHub, isFalse);
    expect(former.relationship.healthStatusSince, today);
    expect(setShowOnHub(li, false).relationship.showOnHealthHub, isFalse);
    expect(showsOnHealthHub(setShowOnHub(li, false)), isFalse);
  });

  test(
    'ContactsState.makeCurrent saves all and restoreProviders undoes',
    () async {
      final repo = InMemoryContactRepository()
        ..seed(_p('li', RelationshipCategory.doctor))
        ..seed(_p('wu', RelationshipCategory.doctor))
        ..seed(_p('chen', RelationshipCategory.doctor, current: false));
      final c = ProviderContainer(
        overrides: [contactRepositoryModeProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await c.read(contactsStateProvider.future);
      final previous = await c
          .read(contactsStateProvider.notifier)
          .makeCurrent('chen');
      expect(previous.map((p) => p.id).toSet(), {'li', 'wu', 'chen'});
      expect(isCurrentProvider((await repo.getContact('li'))!), isFalse);
      expect(isCurrentProvider((await repo.getContact('wu'))!), isFalse);
      expect(isCurrentProvider((await repo.getContact('chen'))!), isTrue);

      await c.read(contactsStateProvider.notifier).restoreProviders(previous);
      expect(isCurrentProvider((await repo.getContact('li'))!), isTrue);
      expect(isCurrentProvider((await repo.getContact('wu'))!), isTrue);
      expect(isCurrentProvider((await repo.getContact('chen'))!), isFalse);
    },
  );

  test('ContactsState.setShowOnHub writes false', () async {
    final repo = InMemoryContactRepository()
      ..seed(_p('li', RelationshipCategory.doctor));
    final c = ProviderContainer(
      overrides: [contactRepositoryModeProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    await c.read(contactsStateProvider.future);
    await c.read(contactsStateProvider.notifier).setShowOnHub('li', false);
    expect(
      (await repo.getContact('li'))!.relationship.showOnHealthHub,
      isFalse,
    );
  });
}
