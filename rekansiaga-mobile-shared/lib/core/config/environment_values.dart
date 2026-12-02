/// Returns the first non-empty configured value from [names], in order.
///
/// The unprefixed Supabase names are canonical for Flutter. Vite-prefixed
/// aliases support the shared repository's existing local development file.
String? readFirstEnvironmentValue(
  Map<String, String> environment,
  List<String> names,
) {
  for (final name in names) {
    final value = environment[name]?.trim();
    if (value != null && value.isNotEmpty) return value;
  }
  return null;
}
