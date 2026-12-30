import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jellyfin_preference/jellyfin_preference.dart';
import 'package:moonfin/preference/user_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PreferenceStore store;
  late UserPreferences settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = PreferenceStore();
    await store.init();
    settings = UserPreferences(store);
    await settings.flushPendingWrites();
  });

  test('restores switches, numbers, strings and lists without coercion', () async {
    final values = <String, Object>{
      UserPreferences.desktopWindowAutoScale.key: false,
      UserPreferences.autoExpandSidebarOnHover.key: true,
      'count': 0,
      'scale': 1.25,
      'theme': '夜间',
      'empty': '',
      'rows': ['a', 'b'],
      'hidden': <String>[],
      'favorites_last_tab_server_user': 'series',
    };
    await settings.importPreferencesJson(jsonEncode(values));
    final backup = settings.exportPreferencesJson();
    await store.clear();
    var notifications = 0;
    settings.addListener(() => notifications++);
    await settings.importPreferencesJson(backup);
    for (final entry in values.entries) {
      expect(store.getRaw(entry.key), entry.value, reason: entry.key);
    }
    expect(store.getInt('count'), 0);
    expect(store.getDouble('scale'), 1.25);
    expect(store.getStringList('hidden'), isEmpty);
    expect(notifications, 1);
  });

  test('both backup formats leave local credentials and state alone', () async {
    const keys = [
      'authentication_store_json',
      'server_token_1',
      'seerr_api_key_user',
      'tmdbApiKey',
      'mdblistApiKey',
      'client_cert_example',
      'user_pin_hash_1',
      'device_id',
      'last_playback_session',
      'pending_crash_reports',
      'pref_last_user_id',
    ];
    for (final key in keys) {
      await store.setString(key, 'local-only');
    }
    expect(settings.exportPreferencesJson(), isNot(contains('local-only')));
    final incoming = {for (final key in keys) key: 'replacement'};
    for (final json in [
      incoming,
      {'app': 'Moonfin', 'version': '1.0', 'preferences': incoming},
    ]) {
      expect(await settings.importPreferencesJson(jsonEncode(json)), 0);
      for (final key in keys) {
        expect(store.getString(key), 'local-only', reason: key);
      }
    }
  });

  test('rejects malformed envelopes and ignores unsupported values', () async {
    for (final invalid in ['[]', '{"preferences":null,"app":"Moonfin"}']) {
      await expectLater(
        settings.importPreferencesJson(invalid),
        throwsFormatException,
      );
    }
    expect(store.containsKey('app'), isFalse);
    expect(
      await settings.importPreferencesJson(
        '{"preferences":{"bad":[1,"2"],"null":null,"map":{},"ok":true}}',
      ),
      1,
    );
    expect(store.containsKey('bad'), isFalse);
    expect(store.getBool('ok'), isTrue);
  });
}
