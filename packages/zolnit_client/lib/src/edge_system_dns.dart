import 'dart:io';

bool isZolnitApiUri(Uri uri) =>
    uri.scheme == 'https' &&
    uri.host == 'link.zolmid.com' &&
    uri.port == 443 &&
    uri.userInfo.isEmpty &&
    !uri.hasFragment &&
    uri.path.startsWith('/api/');

final _cloudflareNetworks = [
  // https://www.cloudflare.com/ips/
  ('103.21.244.0', 22),
  ('103.22.200.0', 22),
  ('103.31.4.0', 22),
  ('104.16.0.0', 13),
  ('104.24.0.0', 14),
  ('108.162.192.0', 18),
  ('131.0.72.0', 22),
  ('141.101.64.0', 18),
  ('162.158.0.0', 15),
  ('172.64.0.0', 13),
  ('173.245.48.0', 20),
  ('188.114.96.0', 20),
  ('190.93.240.0', 20),
  ('197.234.240.0', 22),
  ('198.41.128.0', 17),
  ('2400:cb00::', 32),
  ('2405:8100::', 32),
  ('2405:b500::', 32),
  ('2606:4700::', 32),
  ('2803:f800::', 32),
  ('2a06:98c0::', 29),
  ('2c0f:f248::', 32),
].map((range) => (InternetAddress(range.$1).rawAddress, range.$2)).toList();

bool isCloudflareEdgeAddress(InternetAddress address) {
  final bytes = address.rawAddress;
  return _cloudflareNetworks.any((range) {
    final (network, prefix) = range;
    if (network.length != bytes.length) return false;
    final whole = prefix ~/ 8;
    for (var i = 0; i < whole; i++) {
      if (network[i] != bytes[i]) return false;
    }
    final remaining = prefix % 8;
    return remaining == 0 ||
        (network[whole] ^ bytes[whole]) >> (8 - remaining) == 0;
  });
}
