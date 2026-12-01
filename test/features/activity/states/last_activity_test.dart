import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/activity/domain/activity.dart';
import 'package:hmm_console/features/activity/domain/offset_date_time.dart';
import 'package:hmm_console/features/activity/states/activity_providers.dart';
import 'package:hmm_console/features/activity/states/last_activity.dart';

import '../support/fake_activity_repository.dart';

void main() {
  test('an activity added while the hub is open shows on the tile', () async {
    final repo = FakeActivityRepository();
    final c = ProviderContainer(
      overrides: [activityRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    final sub = c.listen(lastActivityProvider, (_, _) {});
    addTearDown(sub.close);
    expect(await c.read(lastActivityProvider.future), isNull);

    await repo.saveActivity(
      Activity(
        id: 'a1',
        kind: 'health.walk',
        start: OffsetDateTime.fromLocal(
          DateTime.now().subtract(const Duration(hours: 1)),
        ),
        durationMinutes: 32,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect((await c.read(lastActivityProvider.future))?.id, 'a1');
  });
}
