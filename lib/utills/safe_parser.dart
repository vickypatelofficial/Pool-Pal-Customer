/// Universal Safe Parser Utility
/// Safely transforms any data type to the desired data type without throwing exceptions
library safe_parser;

class SafeParser {
  /// Safely parse to String
  /// Returns empty string if null or conversion fails
  static String toStr(dynamic value, {String defaultValue = ''}) {
    if (value == null) return defaultValue;
    return value.toString();
  }

  /// Safely parse to int
  /// Returns defaultValue (0) if null or conversion fails
  static int toInt(dynamic value, {int defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      return int.tryParse(value) ?? defaultValue;
    }
    if (value is bool) return value ? 1 : 0;
    return defaultValue;
  }

  /// Safely parse to double
  /// Returns defaultValue (0.0) if null or conversion fails
  static double toDouble(dynamic value, {double defaultValue = 0.0}) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? defaultValue;
    }
    return defaultValue;
  }

  /// Safely parse to bool
  /// Returns defaultValue (false) if null or conversion fails
  static bool toBool(dynamic value, {bool defaultValue = false}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      final lower = value.toLowerCase();
      if (lower == 'true' || lower == '1' || lower == 'yes') return true;
      if (lower == 'false' || lower == '0' || lower == 'no') return false;
    }
    return defaultValue;
  }

  /// Safely parse to DateTime
  /// Returns null if conversion fails
  static DateTime? toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return null;
      }
    }
    if (value is int) {
      // Assume milliseconds since epoch
      try {
        return DateTime.fromMillisecondsSinceEpoch(value);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Safely parse to List
  /// Returns empty list if null or not a list
  static List<T> toList<T>(dynamic value, {List<T>? defaultValue}) {
    if (value == null) return defaultValue ?? <T>[];
    if (value is List) {
      try {
        return List<T>.from(value);
      } catch (_) {
        return defaultValue ?? <T>[];
      }
    }
    return defaultValue ?? <T>[];
  }

  /// Safely parse to Map
  /// Returns empty map if null or not a map
  static Map<K, V> toMap<K, V>(dynamic value, {Map<K, V>? defaultValue}) {
    if (value == null) return defaultValue ?? <K, V>{};
    if (value is Map) {
      try {
        return Map<K, V>.from(value);
      } catch (_) {
        return defaultValue ?? <K, V>{};
      }
    }
    return defaultValue ?? <K, V>{};
  }

  /// Safely get a value from a Map with type conversion
  static T? getFromMap<T>(Map<String, dynamic>? map, String key, {T? defaultValue}) {
    if (map == null || !map.containsKey(key)) return defaultValue;
    final value = map[key];
    if (value == null) return defaultValue;

    // Type-specific handling
    if (T == String) {
      return toStr(value) as T;
    } else if (T == int) {
      return toInt(value) as T;
    } else if (T == double) {
      return toDouble(value) as T;
    } else if (T == bool) {
      return toBool(value) as T;
    } else if (T == DateTime) {
      return toDateTime(value) as T?;
    }

    // Direct cast attempt
    if (value is T) return value;
    return defaultValue;
  }

  /// Safely parse phone number - removes spaces and non-numeric characters except +
  static String toPhoneNumber(dynamic value, {String defaultValue = ''}) {
    if (value == null) return defaultValue;
    final str = value.toString();
    // Keep only digits and leading +
    final cleaned = str.replaceAll(RegExp(r'[^\d+]'), '');
    return cleaned.isEmpty ? defaultValue : cleaned;
  }

  /// Safely parse to a numeric string (for display)
  /// Formats number with specified decimal places
  static String toNumericString(dynamic value, {int decimalPlaces = 2, String defaultValue = '0'}) {
    final num = toDouble(value);
    if (num == 0 && value == null) return defaultValue;
    return num.toStringAsFixed(decimalPlaces);
  }
}
