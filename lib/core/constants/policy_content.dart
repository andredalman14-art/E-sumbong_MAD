enum PolicyType { terms, privacy }

class PolicySection {
  const PolicySection(this.heading, this.body);

  final String heading;
  final String body;
}

/// Draft policy copy. Barangay legal and privacy reviewers must approve it
/// before the app is used with residents.
class PolicyContent {
  PolicyContent._();

  static const String placeholderNotice =
      'Draft policy text. Please confirm the official terms and privacy details with the barangay.';

  static String title(PolicyType type) {
    switch (type) {
      case PolicyType.terms:
        return 'Terms and Agreement';
      case PolicyType.privacy:
        return 'Privacy Policy';
    }
  }

  static List<PolicySection> sections(PolicyType type) {
    switch (type) {
      case PolicyType.terms:
        return _terms;
      case PolicyType.privacy:
        return _privacy;
    }
  }

  static const List<PolicySection> _terms = [
    PolicySection(
      '1. Purpose of the app',
      'BaryoLink lets residents of Barangay Poblacion, Valencia City submit '
          'and track barangay concerns.',
    ),
    PolicySection(
      '2. Accurate information',
      'You agree to provide accurate and current details when creating your '
          'resident profile.',
    ),
    PolicySection(
      '3. Registration review',
      'Submitting a registration does not by itself confirm your identity or '
          'residency. Barangay personnel may review or request additional '
          'details.',
    ),
    PolicySection(
      '4. Responsible use',
      'Use the app only for genuine barangay concerns. False or abusive '
          'reports may be removed.',
    ),
    PolicySection(
      '5. Changes',
      'These terms may be updated. Continued use of the app means you accept '
          'the updated terms.',
    ),
  ];

  static const List<PolicySection> _privacy = [
    PolicySection(
      '1. Information we collect',
      'Your name, mobile number, and complete address, plus the concerns you '
          'submit through the app.',
    ),
    PolicySection(
      '2. How it is used',
      'To create your resident profile, route your concerns to the proper '
          'barangay office, and send updates about them.',
    ),
    PolicySection(
      '3. Sharing',
      'Information is shared only with authorized barangay personnel who '
          'need it to act on your concerns.',
    ),
    PolicySection(
      '4. Security',
      'Reasonable safeguards are used to protect your information. Passwords '
          'must never be stored in plain text.',
    ),
    PolicySection(
      '5. Your choices',
      'You may ask the barangay office to correct or remove your information.',
    ),
  ];
}
