import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/local_storage.dart';

class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this._storage);

  static const _key = 'settings_v1';
  final LocalStorage _storage;

  @override
  Future<AppSettings> load() async {
    final json = _storage.readJson(_key);
    return json == null ? const AppSettings() : AppSettings.fromJson(json);
  }

  @override
  Future<void> save(AppSettings settings) => _storage.writeJson(_key, settings.toJson());
}
