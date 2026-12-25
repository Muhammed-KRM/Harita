import 'dart:io';

import 'package:demirbogaz_app/sync/lan/local_ip_selector.dart';

Future<List<CandidateIp>> listCandidateIpsPlatform(
  int? Function(String interfaceName, String address) scoreCandidate,
) async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    final candidates = <CandidateIp>[];
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        final score = scoreCandidate(iface.name, addr.address);
        if (score != null) {
          candidates.add(
            CandidateIp(
              interfaceName: iface.name,
              address: addr.address,
              priority: score,
            ),
          );
        }
      }
    }
    candidates.sort((a, b) => b.priority.compareTo(a.priority));
    return candidates;
  } catch (_) {
    return const [];
  }
}
