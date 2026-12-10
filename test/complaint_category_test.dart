import 'package:baryolink_auth/services/complaint_category.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final situations = <String, String>{
    'it is very noisy': 'Noise',
    'My neighbor plays karaoke every night.': 'Noise',
    'Maingay ang videoke gabi gabi.': 'Noise',
    'Saba kaayo ang music sa silingan.': 'Noise',
    'Uncollected trash is blocking the drainage.': 'Garbage / Cleanliness',
    'Our neighbor is encroaching across the boundary.': 'Property Disputes',
    'There are exposed wires beside a broken streetlight.': 'Safety',
    'Someone is threatening residents with a weapon.': 'Safety',
    'I need help obtaining a residency certificate.': 'Other',
    'My neighbor needs help with a certificate.': 'Other',
    'The rainbow was beautiful.': 'Other',
    'It is not noisy. I need a certificate.': 'Other',
    'Noise and garbage are separate concerns.': 'Garbage / Cleanliness',
    '': 'Other',
  };
  for (final entry in situations.entries) {
    test('classifies ${entry.key}', () {
      expect(ComplaintCategoryClassifier.classify(entry.key), entry.value);
    });
  }

  test('recent cards normalize old AI labels without showing their details',
      () {
    expect(
      ComplaintCategoryClassifier.resolve(
          'Other: it is very noisy\nFrequency: Every night at 11:00pm'),
      'Noise',
    );
    expect(
      ComplaintCategoryClassifier.resolve('Other: Request for a certificate'),
      'Other',
    );
  });

  test('Other includes incident details but explicit categories are preserved',
      () {
    expect(
        ComplaintCategoryClassifier.resolve('Other',
            description: 'Exposed wires are hanging over the road.'),
        'Safety');
    expect(
        ComplaintCategoryClassifier.resolve('Property Disputes',
            description: 'A noisy argument about our boundary.'),
        'Property Disputes');
  });

  test('legacy safety category keeps its meaning', () {
    expect(ComplaintCategoryClassifier.resolve('Public Safety'), 'Safety');
  });
}
