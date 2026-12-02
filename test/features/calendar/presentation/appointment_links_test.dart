import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/presentation/appointment_links.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact_field.dart';

Contact _contact(String id, String name, {String? phone}) => Contact(
  id: id,
  contactType: ContactType.person,
  firstName: name,
  phones: [if (phone != null) ContactPhone(label: 'work', number: phone)],
);

void main() {
  test('mapsUri encodes the whole text', () {
    const s = 'Unit #4, 1 King & Queen St, 多伦多';
    final ios = mapsUri(s, TargetPlatform.iOS);
    expect(ios.host, 'maps.apple.com');
    expect(ios.queryParameters['q'], s);
    expect(mapsUri(s, TargetPlatform.macOS).host, 'maps.apple.com');
    final android = mapsUri(s, TargetPlatform.android);
    expect(android.scheme, 'geo');
    expect(Uri.decodeComponent(android.toString().split('?q=').last), s);
  });

  test('telUri keeps dialable characters', () {
    expect(telUri('(416) 555-0199 ext. 2').toString(), 'tel:4165550199');
    expect(telUri('416-555-0199 x12').toString(), 'tel:4165550199');
    expect(telUri('416 555 0199, 3').toString(), 'tel:4165550199');
    expect(smsUri('416 555 0199 EXT 4').toString(), 'sms:4165550199');
    expect(telUri('+1 416 555 0199').toString(), 'tel:+14165550199');
    expect(telUri(''), isNull);
    expect(telUri(null), isNull);
    expect(telUri('ext.'), isNull);
    expect(smsUri('+1 416').toString(), 'sms:+1416');
    expect(smsUri(null), isNull);
  });

  test('resolveAppointmentContact uses the current contact', () {
    const c = AppointmentContact(contactId: 'c1', name: 'Old', phone: '1');
    final r = resolveAppointmentContact(c, [
      _contact('c1', 'Dr Lee', phone: '555'),
    ]);
    expect((r.name, r.phone), ('Dr Lee', '555'));
  });

  test('a current contact without phones keeps the stored phone', () {
    const c = AppointmentContact(contactId: 'c1', name: 'Old', phone: '1');
    final r = resolveAppointmentContact(c, [_contact('c1', 'Dr Lee')]);
    expect((r.name, r.phone), ('Dr Lee', '1'));
  });

  test('resolveAppointmentContact falls back to the stored copy', () {
    const c = AppointmentContact(
      contactId: 'gone',
      name: 'Dr Lee',
      phone: '555',
    );
    expect(resolveAppointmentContact(c, const []), c);
    expect(resolveAppointmentContact(c, null), c);
  });

  test('a link to a merged contact shows the kept contact (I5)', () {
    final kept = _contact('k', 'Amy', phone: '416-555-0100');
    const stored = AppointmentContact(contactId: 'old', name: 'Amy (old)');
    final r = resolveAppointmentContact(stored, [kept], aliases: {'old': 'k'});
    expect(r.name, 'Amy');
    expect(r.phone, '416-555-0100');
  });
}
