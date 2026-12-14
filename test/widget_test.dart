import 'package:flutter_test/flutter_test.dart';
import 'package:servis_pro/main.dart';

void main() {
  group('Yönetici kayıt doğrulaması', () {
    test('geçersiz e-postayı reddeder', () {
      expect(validateEmail('yonetici'), isNotNull);
      expect(validateEmail('yonetici@example.com'), isNull);
    });

    test('zayıf şifreyi reddeder', () {
      expect(validatePassword('12345678'), isNotNull);
      expect(validatePassword('Guclu123'), isNull);
    });

    test('zorunlu alanları kontrol eder', () {
      expect(requiredField('  '), isNotNull);
      expect(requiredField('Örnek Restoran'), isNull);
    });
  });
}
