import '../data/smart_data.dart';

class SmartParserService {
  
  static String? getGroupForText(String text) {
    final lowercaseText = text.toLowerCase();
    for (var entry in SmartData.keywordToGroup.entries) {
      if (lowercaseText.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  static String? getEmojiForText(String text) {
    final lowercaseText = text.toLowerCase();
    
    // 1. Try direct keyword search in the large dictionary
    for (var entry in SmartData.keywordToEmoji.entries) {
      if (lowercaseText.contains(entry.key)) {
        return entry.value;
      }
    }

    // 2. Try group fallback if no specific emoji found
    final group = getGroupForText(text);
    if (group != null) {
      return _groupToEmojiFallback[group];
    }
    
    return null;
  }

  static const Map<String, String> _groupToEmojiFallback = {
    'transport': '🚗',
    'food': '🍕',
    'shopping': '🛍️',
    'home': '🏠',
    'fun': '🎮',
    'salary': '💰',
    'health': '🏥',
  };

  static List<String> getSuggestionsForCategory(String text) {
    final lowercaseText = text.toLowerCase();
    final Map<String, List<String>> groupSuggestions = {
      'love': ['❤️', '💖', '😍', '🌹', '👩‍❤️‍👨'],
      'family': ['👨‍👩‍👧', '🏠', '👶', '👪', '👵'],
      'food': ['🍎', '🍔', '🍕', '🍣', '🥗'],
      'travel': ['✈️', '🌍', '🏖️', '⛰️', '🏨'],
      'health': ['🏥', '💊', '🏥', '🥗', '🩹'],
      'fun': ['🎮', '🎬', '🎯', '🎨', '🎪'],
      'work': ['💼', '💻', '📈', '🖊️', '🏢'],
    };

    for (var entry in groupSuggestions.entries) {
      if (lowercaseText.contains(entry.key)) {
        return entry.value;
      }
    }
    return ['📁', '🏷️', '📦', '✨', '🔥'];
  }

  static ParsedTransactionResult parseNaturalLanguage(String input) {
    final lowercaseText = input.toLowerCase();
    
    // 1. Extract Amount
    double? extractedAmount;
    // Matches something like 1500, 15.50, 15,50
    final RegExp amountRegExp = RegExp(r'\b\d+([.,]\d{1,2})?\b');
    final Iterable<RegExpMatch> matches = amountRegExp.allMatches(lowercaseText);
    if (matches.isNotEmpty) {
      // Find the largest number or the first one. Let's take the first matching number for now,
      // avoiding pure years like "2026" if possible unless it's the only one.
      for (var match in matches) {
        final numStr = match.group(0)!.replaceAll(',', '.');
        final val = double.tryParse(numStr);
        if (val != null) {
          extractedAmount = val;
          break; // take first number found as amount
        }
      }
    }

    // 2. Extract Date (simple heuristic)
    DateTime? extractedDate;
    final now = DateTime.now();
    if (lowercaseText.contains('hier') || lowercaseText.contains('yesterday')) {
      extractedDate = now.subtract(const Duration(days: 1));
    } else if (lowercaseText.contains('avant-hier')) {
      extractedDate = now.subtract(const Duration(days: 2));
    } else {
      // "Aujourd'hui" / "Ce matin" / "A l'instant" = default to now
      extractedDate = now;
    }

    // 3. Extract Category Info
    String? emoji = getEmojiForText(input);
    String? group = getGroupForText(input);

    return ParsedTransactionResult(
      amount: extractedAmount,
      title: input, // We just pass the raw input, the UI can clean it if needed
      suggestedEmoji: emoji,
      suggestedGroup: group,
      date: extractedDate,
    );
  }
}

class ParsedTransactionResult {
  final double? amount;
  final String title;
  final String? suggestedEmoji;
  final String? suggestedGroup;
  final DateTime? date;

  ParsedTransactionResult({
    this.amount,
    required this.title,
    this.suggestedEmoji,
    this.suggestedGroup,
    this.date,
  });
}
