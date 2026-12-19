import 'package:run4share/features/analytics/analytics.dart';

/// Records what the app reports, whether or not it's enabled (the real
/// service drops events while disabled; tests check what was asked).
class FakeAnalytics implements Analytics {
  bool? enabled;
  final events = <(AnalyticsEvent, Map<String, Object>)>[];
  final screens = <String>[];
  final properties = <String, String?>{};
  final errors = <Object>[];

  Iterable<AnalyticsEvent> get names => events.map((e) => e.$1);

  Map<String, Object> last(AnalyticsEvent event) =>
      events.lastWhere((e) => e.$1 == event).$2;

  @override
  Future<void> setEnabled({required bool enabled}) async =>
      this.enabled = enabled;

  /// Every parameter the app may send. Anything else fails the test: a
  /// guard against workout values (distance, pace, heart rate, names)
  /// ever reaching analytics.
  static const allowedParameters = {
    'action',
    'answer',
    'effect',
    'extras_count',
    'feature',
    'format',
    'from',
    'hide',
    'icon',
    'item_id',
    'kind',
    'mode',
    'page',
    'picked',
    'pro',
    'reason',
    'replay',
    'source',
    'sport',
    'tab',
    'template_id',
    'theme_id',
    'value',
    'what',
    'which',
  };

  @override
  void event(AnalyticsEvent event, [Map<String, Object>? parameters]) {
    final unknown = (parameters ?? const {}).keys.toSet()
      ..removeAll(allowedParameters);
    if (unknown.isNotEmpty) {
      throw StateError('${event.id} sends unexpected $unknown');
    }
    events.add((event, parameters ?? const {}));
  }

  @override
  void screen(String name) => screens.add(name);

  @override
  void userProperty(String name, String? value) => properties[name] = value;

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) =>
      errors.add(error);
}
