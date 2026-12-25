import 'dart:io';

/// Bir ağ arayüzünden aday gösterilen IPv4 bilgisi.
class CandidateIp {
  final String interfaceName;
  final String address;
  final int priority;

  const CandidateIp({
    required this.interfaceName,
    required this.address,
    required this.priority,
  });

  bool get isHotspotLike => priority >= 90;

  @override
  String toString() => '$address ($interfaceName)';
}

/// Mobil Hotspot (`ap0`, `swlan0`, `wlan1`, `192.168.43.*`, `192.168.49.*`)
/// arayüzlerini ev Wi-Fi (`wlan0`, `192.168.*`) önüne alan, VPN (`tun*`) ve
/// hücresel (`rmnet*`) arayüzlerini eleyen IPv4 seçici.
class LocalIpSelector {
  LocalIpSelector._();

  /// Verilen arayüz adı ve IPv4 adresini puanlar; hariç tutulması gerekiyorsa
  /// `null` döner.
  static int? scoreCandidate(String interfaceName, String address) {
    final name = interfaceName.toLowerCase();
    final ip = address.trim();

    // Hariç tutulanlar: loopback, link-local, VPN, hücresel veri.
    if (name == 'lo' ||
        name.startsWith('tun') ||
        name.startsWith('tap') ||
        name.startsWith('ppp') ||
        name.startsWith('rmnet') ||
        name.startsWith('ccmni') ||
        name.startsWith('pdp') ||
        ip.startsWith('127.') ||
        ip.startsWith('169.254.') ||
        ip == '0.0.0.0') {
      return null;
    }

    // 1) Hotspot / Wi-Fi Direct arayüz ve alt ağları (en yüksek öncelik).
    if (ip.startsWith('192.168.43.') || ip.startsWith('192.168.49.')) {
      return 110;
    }
    if (name.startsWith('ap') ||
        name.startsWith('swlan') ||
        name == 'wlan1' ||
        name.startsWith('p2p')) {
      return 100;
    }

    // 2) Standart Wi-Fi / LAN 192.168.*
    if (name.startsWith('wlan') ||
        name.startsWith('wi-fi') ||
        name.startsWith('wifi')) {
      return ip.startsWith('192.168.') ? 80 : 70;
    }
    if (ip.startsWith('192.168.')) {
      return 65;
    }

    // 3) Ethernet ve diğer özel RFC1918 blokları.
    if (name.startsWith('eth') || name.startsWith('en')) {
      return 60;
    }
    if (_isPrivateIpv4(ip)) {
      return 40;
    }

    return 10;
  }

  static bool _isPrivateIpv4(String ip) {
    if (ip.startsWith('10.')) return true;
    final parts = ip.split('.');
    if (parts.length != 4) return false;
    final first = int.tryParse(parts[0]);
    final second = int.tryParse(parts[1]);
    if (first == 172 && second != null && second >= 16 && second <= 31) {
      return true;
    }
    return false;
  }

  /// Cihazdaki uygun tüm IPv4 adreslerini öncelik sırasıyla döndürür.
  static Future<List<CandidateIp>> listCandidateIps() async {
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

  /// Host QR koduna basılacak en uygun IPv4 adresini seçer.
  static Future<String?> pickBestHostIp() async {
    final list = await listCandidateIps();
    return list.isEmpty ? null : list.first.address;
  }
}
