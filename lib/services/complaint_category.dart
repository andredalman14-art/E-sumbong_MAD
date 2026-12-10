/// Shared, offline category matching for manual and guided complaints.
class ComplaintCategoryClassifier {
  static const other = 'Other';

  static final _rules = <String, List<String>>{
    'Noise': [
      r'noise|noisy|loud|music|karaoke|videoke|shouting|barking',
      r'ingay|maingay|malakas na tugtog|kasaba|saba|banha',
    ],
    'Garbage / Cleanliness': [
      r'garbage|rubbish|trash|waste|litter|dumping|sewage|sanitation',
      r'drain|drains|drainage|sewer|sewers|uncollected|basura|kanal',
    ],
    'Property Disputes': [
      r'boundary|boundaries|encroachment|encroaching|encroached|trespassing',
      r'property dispute|land dispute|ownership dispute|right of way|fence dispute',
      r'property damage|damaged my property|damaged our property',
      r'fence|land ownership|blocked access|disputed lot|disputed land',
      r'hangganan|lupa|bakod|yuta|koral',
    ],
    'Safety': [
      r'unsafe|hazard|hazards|danger|dangerous|threat|threats|threatening',
      r'violence|assault|weapon|weapons|fire|streetlight|streetlights',
      r'theft|stealing|robbery|harassment|attacking|attack',
      r'exposed wire|exposed wires|live wire|broken glass|open manhole',
      r'panganib|delikado|hulga|sunog',
    ],
  };

  static String classify(String situation) {
    final text = situation
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final scores = <String, int>{};
    for (final rule in _rules.entries) {
      var score = 0;
      for (final alternatives in rule.value) {
        final matches = RegExp('\\b(?:$alternatives)\\b').allMatches(text);
        for (final match in matches) {
          final prefix = text.substring(0, match.start);
          if (RegExp(r'\b(?:not|no|without|hindi|walang|dili)\s+(?:very\s+)?$')
              .hasMatch(prefix)) {
            continue;
          }
          score++;
        }
      }
      if (score > 0) scores[rule.key] = score;
    }
    if (scores.isEmpty) return other;
    final best = scores.values.reduce((a, b) => a > b ? a : b);
    // Prefer immediate safety and specific disputes when multiple issues tie.
    return ['Safety', 'Property Disputes', 'Garbage / Cleanliness', 'Noise']
        .firstWhere((category) => scores[category] == best);
  }

  /// Removes legacy description-bearing labels without changing saved records.
  static String resolve(String category, {String description = ''}) {
    final label = category.trim();
    if (label.toLowerCase() == 'public safety') {
      return 'Safety';
    }
    if (label.toLowerCase() == 'other' ||
        label.toLowerCase().startsWith('other:')) {
      final original =
          label.contains(':') ? label.substring(label.indexOf(':') + 1) : '';
      return classify('$original\n$description');
    }
    return _rules.keys.firstWhere(
      (known) => known.toLowerCase() == label.toLowerCase(),
      orElse: () =>
          label.toLowerCase() == 'garbage' ? 'Garbage / Cleanliness' : other,
    );
  }
}
