import 'package:demirbogaz_app/app.dart';
import 'package:demirbogaz_app/core/utils/id_generator.dart';
import 'package:demirbogaz_app/data/base_db_loader.dart';
import 'package:demirbogaz_app/data/local_storage_service.dart';
import 'package:demirbogaz_app/data/map_repository.dart';
import 'package:demirbogaz_app/data/settings_repository.dart';
import 'package:demirbogaz_app/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final settingsRepo = SettingsRepository(prefs);
  final initialSettings = await settingsRepo.load();
  final actorId = await IdGenerator.getOrCreateActorId(prefs);

  const baseDbLoader = BaseDbLoader();
  final storageService = LocalStorageService();
  final mapRepo = MapRepository(
    baseDbLoader: baseDbLoader,
    storageService: storageService,
  );

  final baseData = await baseDbLoader.loadFromAssets();
  final initialWorldState = await mapRepo.hydrateFromBase(
    baseData,
    campaignId: initialSettings.activeCampaignId,
  );

  // Sıkıştırma eşiği aşıldıysa başlangıçta sessizce snapshot üret.
  await mapRepo.compactIfNeeded(
    initialWorldState,
    campaignId: initialSettings.activeCampaignId,
  );

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        actorIdProvider.overrideWithValue(actorId),
        initialAppSettingsProvider.overrideWithValue(initialSettings),
        initialWorldStateProvider.overrideWithValue(initialWorldState),
        baseMapDataProvider.overrideWith((ref) async => baseData),
        localStorageServiceProvider.overrideWithValue(storageService),
      ],
      child: const DemirbogazApp(),
    ),
  );
}
