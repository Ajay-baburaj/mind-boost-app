import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/profile.dart';

abstract interface class ProfileStore {
  Future<Profile> load();
  Future<void> save(Profile profile);
}

class LocalProfileStore implements ProfileStore {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  static const _key = 'mindboost.profile.v1';
  @override
  Future<Profile> load() async {
    final raw = await _prefs.getString(_key);
    return raw == null ? Profile() : Profile.fromJson(jsonDecode(raw) as Json);
  }

  @override
  Future<void> save(Profile profile) =>
      _prefs.setString(_key, jsonEncode(profile.toJson()));
}
