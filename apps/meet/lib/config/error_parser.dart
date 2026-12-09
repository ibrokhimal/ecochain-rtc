abstract final class ErrorParser {
  static String? message(Object? data) {
    if (data is Map) {
      for (final key in const ['message', 'detail', 'error']) {
        final value = data[key];
        if (value is String && value.isNotEmpty) return value;
        if (value is Map && value['message'] is String) {
          return value['message'] as String;
        }
      }
    }
    if (data is String && data.isNotEmpty && data.length < 200 && !data.trimLeft().startsWith('<')) {
      return data;
    }
    return null;
  }

  static Map<String, List<String>>? fieldErrors(Object? data) {
    if (data is! Map || data['errors'] is! Map) return null;
    return (data['errors'] as Map).map(
      (key, value) => MapEntry('$key', value is List ? value.map((e) => '$e').toList() : ['$value']),
    );
  }
}
