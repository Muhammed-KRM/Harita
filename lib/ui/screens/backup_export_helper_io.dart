import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> shareBackupJson(String campaignId, String jsonContent) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/demirbogaz_yedek_$campaignId.json');
  await file.writeAsString(jsonContent, flush: true);

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path)],
      subject: 'Demirboğaz v2 Yedek ($campaignId)',
    ),
  );
}
