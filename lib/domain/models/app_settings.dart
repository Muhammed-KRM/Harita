import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';

/// Kalıcı kullanıcı tercihleri (`SharedPreferences`).
class AppSettings {
  final bool editLocked;
  final MapTheme theme;
  final bool rememberGmSession;
  final String? customGmPasswordHash;
  final String? customGmPasswordSalt;
  final bool allowLootToggleWhileLocked;
  final bool showMetro;
  final bool showGrid5x5;
  final bool showFactionHalos;
  final bool showPartyToken;
  final String activeCampaignId;
  final String deviceDisplayName;
  final String preferredTransport;

  const AppSettings({
    this.editLocked = true,
    this.theme = MapTheme.color,
    this.rememberGmSession = false,
    this.customGmPasswordHash,
    this.customGmPasswordSalt,
    this.allowLootToggleWhileLocked = false,
    this.showMetro = true,
    this.showGrid5x5 = false,
    this.showFactionHalos = true,
    this.showPartyToken = true,
    this.activeCampaignId = MapConstants.defaultCampaignId,
    this.deviceDisplayName = 'Oyuncu',
    this.preferredTransport = 'lan_ws',
  });

  /// Açılışta varsayılan rol (`rememberGmSession == false` ise daima `player`).
  RoleMode get initialRoleMode =>
      rememberGmSession ? RoleMode.gm : RoleMode.player;

  AppSettings copyWith({
    bool? editLocked,
    MapTheme? theme,
    bool? rememberGmSession,
    Object? customGmPasswordHash = _unset,
    Object? customGmPasswordSalt = _unset,
    bool? allowLootToggleWhileLocked,
    bool? showMetro,
    bool? showGrid5x5,
    bool? showFactionHalos,
    bool? showPartyToken,
    String? activeCampaignId,
    String? deviceDisplayName,
    String? preferredTransport,
  }) {
    return AppSettings(
      editLocked: editLocked ?? this.editLocked,
      theme: theme ?? this.theme,
      rememberGmSession: rememberGmSession ?? this.rememberGmSession,
      customGmPasswordHash: customGmPasswordHash == _unset
          ? this.customGmPasswordHash
          : customGmPasswordHash as String?,
      customGmPasswordSalt: customGmPasswordSalt == _unset
          ? this.customGmPasswordSalt
          : customGmPasswordSalt as String?,
      allowLootToggleWhileLocked:
          allowLootToggleWhileLocked ?? this.allowLootToggleWhileLocked,
      showMetro: showMetro ?? this.showMetro,
      showGrid5x5: showGrid5x5 ?? this.showGrid5x5,
      showFactionHalos: showFactionHalos ?? this.showFactionHalos,
      showPartyToken: showPartyToken ?? this.showPartyToken,
      activeCampaignId: activeCampaignId ?? this.activeCampaignId,
      deviceDisplayName: deviceDisplayName ?? this.deviceDisplayName,
      preferredTransport: preferredTransport ?? this.preferredTransport,
    );
  }
}

const Object _unset = Object();
