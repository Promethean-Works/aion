/// Parser for Valve's text KeyValues format (`.vdf`, `.acf`), as used by
/// Steam's `libraryfolders.vdf` and `appmanifest_*.acf`.
///
/// Returns nested `Map<String, Object>` where a value is either a `String`
/// or another map. Lookups are case-insensitive in Steam, so keys are kept as
/// written and [vdfGet] compares ignoring case.
Map<String, Object> parseVdf(String text) {
  final tokens = _tokenize(text);
  var i = 0;

  Map<String, Object> readMap(bool topLevel) {
    final map = <String, Object>{};
    while (i < tokens.length) {
      final key = tokens[i];
      if (key == '}') {
        if (topLevel) throw const FormatException('Unmatched "}"');
        i++;
        return map;
      }
      if (key == '{') throw const FormatException('Unexpected "{"');
      i++;
      if (i >= tokens.length) throw const FormatException('Missing value');
      final next = tokens[i];
      if (next == '{') {
        i++;
        map[_unquote(key)] = readMap(false);
      } else if (next == '}') {
        throw const FormatException('Key without value');
      } else {
        i++;
        map[_unquote(key)] = _unquote(next);
      }
    }
    if (!topLevel) throw const FormatException('Missing "}"');
    return map;
  }

  return readMap(true);
}

/// Case-insensitive lookup of [key] in [map].
Object? vdfGet(Map<String, Object> map, String key) {
  final lower = key.toLowerCase();
  for (final e in map.entries) {
    if (e.key.toLowerCase() == lower) return e.value;
  }
  return null;
}

String? vdfString(Map<String, Object> map, String key) {
  final v = vdfGet(map, key);
  return v is String ? v : null;
}

Map<String, Object>? vdfMap(Map<String, Object> map, String key) {
  final v = vdfGet(map, key);
  return v is Map<String, Object> ? v : null;
}

// Quoted strings keep their quotes through tokenizing so `"{"` as a value is
// not mistaken for a brace; [_unquote] strips and unescapes them.
List<String> _tokenize(String text) {
  final out = <String>[];
  var i = 0;
  while (i < text.length) {
    final c = text[i];
    if (c == ' ' || c == '\t' || c == '\r' || c == '\n') {
      i++;
    } else if (c == '/' && i + 1 < text.length && text[i + 1] == '/') {
      while (i < text.length && text[i] != '\n') {
        i++;
      }
    } else if (c == '{' || c == '}') {
      out.add(c);
      i++;
    } else if (c == '"') {
      final start = i;
      i++;
      while (i < text.length && text[i] != '"') {
        if (text[i] == r'\' && i + 1 < text.length) i++;
        i++;
      }
      if (i >= text.length) throw const FormatException('Unterminated string');
      i++;
      out.add(text.substring(start, i));
    } else {
      final start = i;
      while (i < text.length && !' \t\r\n{}"'.contains(text[i])) {
        i++;
      }
      out.add(text.substring(start, i));
    }
  }
  return out;
}

String _unquote(String token) {
  if (token.length < 2 || !token.startsWith('"')) return token;
  final inner = token.substring(1, token.length - 1);
  final buf = StringBuffer();
  for (var i = 0; i < inner.length; i++) {
    final c = inner[i];
    if (c == r'\' && i + 1 < inner.length) {
      i++;
      switch (inner[i]) {
        case 'n':
          buf.write('\n');
        case 't':
          buf.write('\t');
        case r'\':
          buf.write(r'\');
        case '"':
          buf.write('"');
        default:
          buf.write('\\${inner[i]}');
      }
    } else {
      buf.write(c);
    }
  }
  return buf.toString();
}
