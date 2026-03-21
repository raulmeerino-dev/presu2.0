import '../models/estimate.dart';
import '../models/treatment.dart';

class TextParserService {
  TextParserService._();

  static final TextParserService instance = TextParserService._();

  static const Set<String> _validFdiToothCodes = {
    '11', '12', '13', '14', '15', '16', '17', '18',
    '21', '22', '23', '24', '25', '26', '27', '28',
    '31', '32', '33', '34', '35', '36', '37', '38',
    '41', '42', '43', '44', '45', '46', '47', '48',
  };

  static const Map<String, String> _spokenFdiToothCode = {
    'once': '11',
    'doce': '12',
    'trece': '13',
    'catorce': '14',
    'quince': '15',
    'dieciseis': '16',
    'diecisiete': '17',
    'dieciocho': '18',
    'veintiuno': '21',
    'veintidos': '22',
    'veintitres': '23',
    'veinticuatro': '24',
    'veinticinco': '25',
    'veintiseis': '26',
    'veintisiete': '27',
    'veintiocho': '28',
    'treinta y uno': '31',
    'treinta y dos': '32',
    'treinta y tres': '33',
    'treinta y cuatro': '34',
    'treinta y cinco': '35',
    'treinta y seis': '36',
    'treinta y siete': '37',
    'treinta y ocho': '38',
    'cuarenta y uno': '41',
    'cuarenta y dos': '42',
    'cuarenta y tres': '43',
    'cuarenta y cuatro': '44',
    'cuarenta y cinco': '45',
    'cuarenta y seis': '46',
    'cuarenta y siete': '47',
    'cuarenta y ocho': '48',
  };

  static const Map<String, int> _wordToNumber = {
    'un': 1,
    'una': 1,
    'uno': 1,
    'dos': 2,
    'tres': 3,
    'cuatro': 4,
    'cinco': 5,
    'seis': 6,
    'siete': 7,
    'ocho': 8,
    'nueve': 9,
    'diez': 10,
  };

  static const Map<String, List<String>> _synonymByCanonical = {
    'implante': ['implante', 'implantes', 'poner implante', 'colocar implante'],
    'limpieza': ['limpieza', 'profilaxis', 'higiene dental'],
    'corona': ['corona', 'coronas', 'funda dental'],
    'obturacion': ['obturacion', 'obturación', 'empaste', 'empastes'],
    'endodoncia': ['endodoncia', 'tratamiento de conducto', 'conducto'],
    'extraccion': ['extraccion', 'extracción', 'sacar muela', 'extraccion dental'],
    'blanqueamiento': ['blanqueamiento', 'blanqueamiento dental'],
    'protesis': ['protesis', 'prótesis', 'dentadura'],
  };

  List<ParsedTreatment> parseTranscription({
    required String transcribedText,
    required List<Treatment> availableTreatments,
  }) {
    final normalizedText = _normalize(transcribedText);
    if (normalizedText.isEmpty) return [];

    final matches = <ParsedTreatment>[];
    final segments = _splitSegments(normalizedText);

    for (final segment in segments) {
      final treatmentMentions = _findTreatmentMentions(segment, availableTreatments);
      if (treatmentMentions.isEmpty) continue;

      final toothMentions = _extractToothMentions(segment);

      for (var i = 0; i < treatmentMentions.length; i++) {
        final mention = treatmentMentions[i];
        final nextStart = i < treatmentMentions.length - 1 ? treatmentMentions[i + 1].start : segment.length;

        final localToothCodes = toothMentions
            .where((tooth) => tooth.position >= mention.start && tooth.position < nextStart)
            .map((tooth) => tooth.code)
            .toSet()
            .toList();

        if (localToothCodes.isEmpty) {
          final nearest = _nearestToothCode(toothMentions, mention.start);
          if (nearest != null) {
            localToothCodes.add(nearest);
          }
        }

        final quantity = _detectQuantity(segment, [mention.alias]) ?? 1;

        if (localToothCodes.isEmpty) {
          matches.add(
            ParsedTreatment(
              treatment: mention.treatment,
              quantity: quantity,
              note: null,
            ),
          );
          continue;
        }

        for (final toothCode in localToothCodes) {
          matches.add(
            ParsedTreatment(
              treatment: mention.treatment,
              quantity: quantity,
              note: 'Pieza $toothCode',
            ),
          );
        }
      }
    }

    return _mergeByTreatment(matches);
  }

  List<String> _splitSegments(String text) {
    return text
        .split(RegExp(r'\s*(?:,|;|luego|mas|ademas)\s*'))
        .where((segment) => segment.trim().isNotEmpty)
        .toList();
  }

  List<_TreatmentMention> _findTreatmentMentions(String segment, List<Treatment> treatments) {
    final mentions = <_TreatmentMention>[];

    for (final treatment in treatments) {
      final canonical = _normalize(treatment.name);
      final aliases = _buildAliases(canonical);

      for (final alias in aliases) {
        final pattern = RegExp('(^|\\s)${RegExp.escape(alias)}(\\s|${r'$'})');
        for (final match in pattern.allMatches(segment)) {
          final start = match.start + (match.group(1)?.length ?? 0);
          mentions.add(
            _TreatmentMention(
              treatment: treatment,
              alias: alias,
              start: start,
              end: start + alias.length,
            ),
          );
        }
      }
    }

    mentions.sort((a, b) {
      final startComparison = a.start.compareTo(b.start);
      if (startComparison != 0) return startComparison;
      return b.alias.length.compareTo(a.alias.length);
    });

    final deduped = <_TreatmentMention>[];
    for (final mention in mentions) {
      final alreadyCovered = deduped.any(
        (existing) =>
            existing.treatment.id == mention.treatment.id &&
            mention.start >= existing.start &&
            mention.end <= existing.end,
      );
      if (!alreadyCovered) {
        deduped.add(mention);
      }
    }

    return deduped;
  }

  List<String> _buildAliases(String canonical) {
    final direct = <String>[canonical];

    final baseParts = canonical.split(' ');
    if (baseParts.isNotEmpty) {
      direct.add(baseParts.first);
      if (baseParts.first.endsWith('es')) {
        direct.add(baseParts.first.substring(0, baseParts.first.length - 2));
      } else if (baseParts.first.endsWith('s') && baseParts.first.length > 3) {
        direct.add(baseParts.first.substring(0, baseParts.first.length - 1));
      }
    }

    final synonymEntry = _synonymByCanonical.entries.firstWhere(
      (entry) => canonical.contains(_normalize(entry.key)) || _normalize(entry.key).contains(canonical),
      orElse: () => const MapEntry('', []),
    );

    final synonyms = synonymEntry.value.map(_normalize).toList();
    return {...direct, ...synonyms}.toList();
  }

  int? _detectQuantity(String text, List<String> aliases) {
    for (final alias in aliases) {
      final escapedAlias = RegExp.escape(alias);

      final withDigit = RegExp('(\\d+)\\s+$escapedAlias');
      final digitMatch = withDigit.firstMatch(text);
      if (digitMatch != null) return int.tryParse(digitMatch.group(1)!);

      final withWord = RegExp('([a-záéíóúñ]+)\\s+$escapedAlias');
      final wordMatch = withWord.firstMatch(text);
      if (wordMatch != null) {
        final word = _normalize(wordMatch.group(1)!);
        if (_wordToNumber.containsKey(word)) return _wordToNumber[word];
      }

      final afterAliasDigit = RegExp('$escapedAlias\\s+(\\d+)');
      final afterDigitMatch = afterAliasDigit.firstMatch(text);
      if (afterDigitMatch != null) return int.tryParse(afterDigitMatch.group(1)!);
    }

    return null;
  }

  List<_ToothMention> _extractToothMentions(String text) {
    final found = <_ToothMention>[];

    final contextualPattern = RegExp(
      r'\b(?:en|pieza|diente|muela)\s*(?:numero|número|num|#)?\s*(?:el|la)?\s*(\d{2})\b',
    );
    for (final match in contextualPattern.allMatches(text)) {
      final code = match.group(1);
      if (code != null && _validFdiToothCodes.contains(code)) {
        found.add(_ToothMention(code: code, position: match.start));
      }
    }

    final standalonePattern = RegExp(r'\b(\d{2})\b');
    for (final match in standalonePattern.allMatches(text)) {
      final code = match.group(1);
      if (code != null && _validFdiToothCodes.contains(code)) {
        found.add(_ToothMention(code: code, position: match.start));
      }
    }

    for (final entry in _spokenFdiToothCode.entries) {
      final pattern = RegExp('(^|\\s)${RegExp.escape(entry.key)}(\\s|${r'$'})');
      for (final match in pattern.allMatches(text)) {
        final start = match.start + (match.group(1)?.length ?? 0);
        found.add(_ToothMention(code: entry.value, position: start));
      }
    }

    found.sort((a, b) => a.position.compareTo(b.position));

    final deduped = <_ToothMention>[];
    for (final mention in found) {
      final exists = deduped.any((item) => item.code == mention.code && item.position == mention.position);
      if (!exists) {
        deduped.add(mention);
      }
    }

    return deduped;
  }

  String? _nearestToothCode(List<_ToothMention> toothMentions, int position) {
    if (toothMentions.isEmpty) return null;

    _ToothMention? best;
    var bestDistance = 1 << 30;

    for (final tooth in toothMentions) {
      final distance = (tooth.position - position).abs();
      if (distance < bestDistance) {
        best = tooth;
        bestDistance = distance;
      }
    }

    return best?.code;
  }

  List<ParsedTreatment> _mergeByTreatment(List<ParsedTreatment> parsed) {
    final map = <String, ParsedTreatment>{};

    for (final item in parsed) {
      final key = '${item.treatment.id ?? -1}|${item.note ?? ''}';
      if (!map.containsKey(key)) {
        map[key] = item;
      } else {
        final existing = map[key]!;
        map[key] = ParsedTreatment(
          treatment: existing.treatment,
          quantity: existing.quantity + item.quantity,
          note: existing.note ?? item.note,
        );
      }
    }

    return map.values.toList();
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll(',', ' ')
        .replaceAll('.', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

class _TreatmentMention {
  final Treatment treatment;
  final String alias;
  final int start;
  final int end;

  const _TreatmentMention({
    required this.treatment,
    required this.alias,
    required this.start,
    required this.end,
  });
}

class _ToothMention {
  final String code;
  final int position;

  const _ToothMention({
    required this.code,
    required this.position,
  });
}



