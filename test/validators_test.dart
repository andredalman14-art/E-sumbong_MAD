import 'package:baryolink_auth/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Philippine mobile numbers', () {
    test('normalizes common formats to +63', () {
      const expected = '+639171234567';
      expect(Validators.normalizePhilippineMobile('917-123-4567'), expected);
      expect(Validators.normalizePhilippineMobile('09171234567'), expected);
      expect(Validators.normalizePhilippineMobile('0917 123 4567'), expected);
      expect(Validators.normalizePhilippineMobile('+63 917 123 4567'), expected);
      expect(Validators.normalizePhilippineMobile('639171234567'), expected);
    });

    test('rejects invalid numbers', () {
      expect(Validators.mobile(''), Validators.mobileEmpty);
      expect(Validators.mobile('812-345-6789'), Validators.mobileInvalid);
      expect(Validators.mobile('917-123'), Validators.mobileInvalid);
      expect(Validators.mobile('917-123-4567'), isNull);
    });
  });

  group('Names and address', () {
    test('accepts spaces, hyphens and apostrophes', () {
      expect(Validators.firstName("Mary Anne"), isNull);
      expect(Validators.lastName("De la Cruz-O'Neil"), isNull);
    });

    test('rejects empty or numeric names', () {
      expect(Validators.firstName('  '), 'Please enter your first name.');
      expect(Validators.lastName('R2D2'), 'Please enter a valid last name.');
    });

    test('validates address', () {
      expect(Validators.address(''), 'Please enter your complete address.');
      expect(Validators.address('Blk 4, Rizal St., Purok 3'), isNull);
    });
  });

  group('Passwords', () {
    test('requires 8+ characters', () {
      expect(Validators.newPassword('short'), Validators.passwordTooShort);
      expect(Validators.newPassword('longenough'), isNull);
    });

    test('confirm must match', () {
      final check = Validators.confirmPassword(() => 'longenough');
      expect(check(''), Validators.confirmEmpty);
      expect(check('different1'), Validators.passwordMismatch);
      expect(check('longenough'), isNull);
    });
  });
}
