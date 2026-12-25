import 'dart:convert';

import 'package:share_plus/share_plus.dart';

Future<void> shareBackupJson(String campaignId, String jsonContent) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          utf8.encode(jsonContent),
          mimeType: 'application/json',
          name: 'demirbogaz_yedek_$campaignId.json',
        ),
      ],
      subject: 'Demirboğaz v2 Yedek ($campaignId)',
    ),
  );
}
