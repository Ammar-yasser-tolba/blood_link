import 'package:blood_link/models/user_model.dart';
import 'package:blood_link/services/assistant_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AssistantPersonalContext', () {
    test('is built from the current user only', () {
      const UserModel me = UserModel(
        name: 'Sara',
        bloodGroup: 'O+',
        city: 'Cairo',
      );
      const UserModel other = UserModel(
        name: 'Other',
        bloodGroup: 'AB-',
        city: 'Giza',
      );

      final AssistantPersonalContext ctx =
          AssistantPersonalContext.fromUser(
        me,
        lastDonation: DateTime.utc(2026, 1, 10),
        openPledges: 2,
        language: 'ar',
      );

      final Map<String, Object?> json = ctx.toJson();

      // Only MY data may appear — never another user's fields.
      expect(json['bloodGroup'], 'O+');
      expect(json['lastDonation'], '2026-01-10T00:00:00.000Z');
      expect(json['openPledges'], 2);
      expect(json['language'], 'ar');
      expect(json['bloodGroup'], isNot(other.bloodGroup));
      expect(json.containsKey('name'), isFalse);
      expect(json.containsKey('city'), isFalse);
      expect(json.containsKey('mobile'), isFalse);
    });

    test('empty fields are omitted from the wire payload', () {
      const UserModel me = UserModel(name: 'Sara'); // no blood group
      final Map<String, Object?> json =
          AssistantPersonalContext.fromUser(me).toJson();
      expect(json, isEmpty);
    });

    test('blank blood group is treated as absent', () {
      const UserModel me = UserModel(name: 'Sara', bloodGroup: '   ');
      final Map<String, Object?> json =
          AssistantPersonalContext.fromUser(me, language: 'en').toJson();
      expect(json.containsKey('bloodGroup'), isFalse);
      expect(json['language'], 'en');
    });
  });
}
