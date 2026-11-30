/// A platform-neutral description of an Android intent to start.
class IntentSpec {
  const IntentSpec({
    this.action,
    this.package,
    this.component,
    this.data,
    this.mimeType,
    this.extras = const {},
  });

  final String? action;
  final String? package;

  /// `package/class` form.
  final String? component;
  final String? data;
  final String? mimeType;
  final Map<String, String> extras;

  Map<String, Object?> toMap() => {
    'action': action,
    'package': package,
    'component': component,
    'data': data,
    'mimeType': mimeType,
    'extras': extras,
  };

  @override
  bool operator ==(Object other) =>
      other is IntentSpec &&
      other.action == action &&
      other.package == package &&
      other.component == component &&
      other.data == data &&
      other.mimeType == mimeType &&
      _mapEquals(other.extras, extras);

  @override
  int get hashCode =>
      Object.hash(action, package, component, data, mimeType, extras.length);

  @override
  String toString() => 'IntentSpec(${toMap()})';

  static bool _mapEquals(Map<String, String> a, Map<String, String> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}
