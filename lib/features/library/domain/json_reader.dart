import 'catalogue_exception.dart';

/// Strict typed access to one JSON object. Every getter throws a
/// [CatalogueFormatException] naming the path when a value is missing or has
/// the wrong type, so a bad catalogue entry fails loudly.
class JsonReader {
  JsonReader(this.path, Object? json) : _map = _asMap(path, json);

  final String path;
  final Map<String, Object?> _map;

  static Map<String, Object?> _asMap(String path, Object? json) {
    if (json is Map<String, Object?>) return json;
    throw CatalogueFormatException(path, 'expected an object');
  }

  String string(String key) {
    final value = _map[key];
    if (value is String && value.trim().isNotEmpty) return value;
    throw CatalogueFormatException('$path.$key', 'expected a non-empty string');
  }

  String? optionalString(String key) {
    final value = _map[key];
    if (value == null) return null;
    return string(key);
  }

  List<String> stringList(String key, {bool allowEmpty = false}) {
    final value = _map[key];
    if (value is! List<Object?>) {
      throw CatalogueFormatException('$path.$key', 'expected a list');
    }
    if (value.isEmpty && !allowEmpty) {
      throw CatalogueFormatException('$path.$key', 'must not be empty');
    }
    return [
      for (final (i, item) in value.indexed)
        if (item is String && item.trim().isNotEmpty)
          item
        else
          throw CatalogueFormatException(
            '$path.$key[$i]',
            'expected a non-empty string',
          ),
    ];
  }

  List<String>? optionalStringList(String key) =>
      _map[key] == null ? null : stringList(key);

  List<JsonReader> objectList(String key, {bool allowEmpty = false}) {
    final value = _map[key];
    if (value is! List<Object?>) {
      throw CatalogueFormatException('$path.$key', 'expected a list');
    }
    if (value.isEmpty && !allowEmpty) {
      throw CatalogueFormatException('$path.$key', 'must not be empty');
    }
    return [
      for (final (i, item) in value.indexed) JsonReader('$path.$key[$i]', item),
    ];
  }

  Map<String, Object?> object(String key) {
    final value = _map[key];
    if (value is Map<String, Object?>) return value;
    throw CatalogueFormatException('$path.$key', 'expected an object');
  }

  /// Parses an enum by its `name`.
  T enumValue<T extends Enum>(String key, List<T> values) {
    final raw = string(key);
    for (final v in values) {
      if (v.name == raw) return v;
    }
    throw CatalogueFormatException(
      '$path.$key',
      'unknown value "$raw", expected one of '
          '${values.map((v) => v.name).join(', ')}',
    );
  }
}
