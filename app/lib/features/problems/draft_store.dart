import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local autosave of editor contents, keyed by problem slug + language.
/// (Server-side cross-device sync is a later enhancement — a Draft table + API.)
class DraftStore {
  static String _key(String slug, String lang) => 'draft:$slug:$lang';

  Future<void> save(String slug, String lang, String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(slug, lang), code);
  }

  Future<String?> read(String slug, String lang) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key(slug, lang));
  }

  Future<void> clear(String slug, String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(slug, lang));
  }
}

final draftStoreProvider = Provider<DraftStore>((ref) => DraftStore());
