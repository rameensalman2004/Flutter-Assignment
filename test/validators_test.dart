import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/utils/validators.dart';

void main() {
  group('Validators.validateEmail', () {
    test('rejects empty email', () {
      expect(Validators.validateEmail(''), isNotNull);
    });

    test('rejects malformed email', () {
      expect(Validators.validateEmail('not-an-email'), isNotNull);
    });

    test('accepts a well-formed email', () {
      expect(Validators.validateEmail('student@example.com'), isNull);
    });
  });

  group('Validators.validatePassword', () {
    test('rejects passwords shorter than 6 characters', () {
      expect(Validators.validatePassword('Ab1!'), isNotNull);
    });

    test('rejects passwords without an uppercase letter', () {
      expect(Validators.validatePassword('abcdef!'), isNotNull);
    });

    test('rejects passwords without a special character', () {
      expect(Validators.validatePassword('Abcdef1'), isNotNull);
    });

    test('accepts a valid password', () {
      expect(Validators.validatePassword('Abcdef!'), isNull);
    });
  });

  group('Validators.validateConfirmPassword', () {
    test('rejects mismatched passwords', () {
      expect(
        Validators.validateConfirmPassword('Abcdef!', 'Different1!'),
        isNotNull,
      );
    });

    test('accepts matching passwords', () {
      expect(Validators.validateConfirmPassword('Abcdef!', 'Abcdef!'), isNull);
    });
  });
}
