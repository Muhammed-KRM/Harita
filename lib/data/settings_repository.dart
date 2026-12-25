import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `SharedPreferences` tabanlı kalıcı uygulama ayarları deposu.
class SettingsRepository {
  static const _kEditLocked = 'settings_edit_locked';
  static const _kTheme = 'settings_theme';
  static const _kRememberGm = 'settings_remember_gm_session';
  static const _kCustomGmHash = 'settings_custom_gm_hash';
  static const _kCustomGmSalt = 'settings_custom_gm_salt';
  static const _kAllowLootLocked = 'settings_allow_loot_locked';
  static const _kShowMetro = 'settings_show_metro';
  static const _kShowGrid = 'settings_show_grid_5x5';
  static const _kShowHalos = 'settings_show_faction_halos';
  static const _kShowPartyToken = 'settings_show_party_token';
  static const _kCampaignId = 'settings_active_campaign_id';
  static const _kDisplayName = 'settings_device_display_name';
  static const _kPreferredTransport = 'settings_preferred_transport';

  final SharedPreferences? _prefs;

  const SettingsRepository([this._prefs]);

  Future<SharedPreferences> _store() async =>
      _prefs ?? await SharedPreferences.getInstance();

  Future<AppSettings> load() async {
    final prefs = await _store();
    return AppSettings(
      // Güvenli varsayılan: uygulama her zaman kilitli başlar.
      editLocked: prefs.getBool(_kEditLocked) ?? true,
      theme: MapTheme.fromName(prefs.getString(_kTheme)),
      rememberGmSession: prefs.getBool(_kRememberGm) ?? false,
      customGmPasswordHash: prefs.getString(_kCustomGmHash),
      customGmPasswordSalt: prefs.getString(_kCustomGmSalt),
      allowLootToggleWhileLocked: prefs.getBool(_kAllowLootLocked) ?? false,
      showMetro: prefs.getBool(_kShowMetro) ?? true,
      showGrid5x5: prefs.getBool(_kShowGrid) ?? false,
      showFactionHalos: prefs.getBool(_kShowHalos) ?? true,
      showPartyToken: prefs.getBool(_kShowPartyToken) ?? true,
      activeCampaignId:
          prefs.getString(_kCampaignId) ?? MapConstants.defaultCampaignId,
      deviceDisplayName: prefs.getString(_kDisplayName) ?? 'Oyuncu',
      preferredTransport: prefs.getString(_kPreferredTransport) ?? 'lan_ws',
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await _store();
    await prefs.setBool(_kEditLocked, settings.editLocked);
    await prefs.setString(_kTheme, settings.theme.name);
    await prefs.setBool(_kRememberGm, settings.rememberGmSession);
    if (settings.customGmPasswordHash != null) {
      await prefs.setString(_kCustomGmHash, settings.customGmPasswordHash!);
    } else {
      await prefs.remove(_kCustomGmHash);
    }
    if (settings.customGmPasswordSalt != null) {
      await prefs.setString(_kCustomGmSalt, settings.customGmPasswordSalt!);
    } else {
      await prefs.remove(_kCustomGmSalt);
    }
    await prefs.setBool(_kAllowLootLocked, settings.allowLootToggleWhileLocked);
    await prefs.setBool(_kShowMetro, settings.showMetro);
    await prefs.setBool(_kShowGrid, settings.showGrid5x5);
    await prefs.setBool(_kShowHalos, settings.showFactionHalos);
    await prefs.setBool(_kShowPartyToken, settings.showPartyToken);
    await prefs.setString(_kCampaignId, settings.activeCampaignId);
    await prefs.setString(_kDisplayName, settings.deviceDisplayName);
    await prefs.setString(_kPreferredTransport, settings.preferredTransport);
  }
}
