import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'recipe_url.dart';

const _redirectCodes = {301, 302, 303, 307, 308};
const _maxRedirects = 5;
const _maxBytes = 2 * 1024 * 1024;
const _networkBudget = Duration(seconds: 18);

Future<String> loadRecipePage(Uri link) async {
  link = link.removeFragment();
  final clock = Stopwatch()..start();
  try {
    for (var redirect = 0; redirect <= _maxRedirects; redirect++) {
      validateRecipeUri(link);
      final remaining = _networkBudget - clock.elapsed;
      if (remaining <= Duration.zero) break;
      final response = await _loadHop(link, remaining);
      if (response is String) return response;
      link = response as Uri;
    }
  } on RecipeImportException {
    rethrow;
  } on Exception {
    throw const RecipeImportException(RecipeImportFailure.unreachable);
  }
  throw const RecipeImportException(RecipeImportFailure.unreachable);
}

Future<Object> _loadHop(Uri link, Duration budget) async {
  final client = HttpClient()
    ..connectionTimeout = budget
    ..findProxy = (_) => 'DIRECT';
  try {
    return await _request(link, client).timeout(budget);
  } finally {
    client.close(force: true);
  }
}

Future<Object> _request(Uri link, HttpClient client) async {
  final addresses = await InternetAddress.lookup(link.host);
  if (addresses.isEmpty || addresses.any((ip) => !isPublicRecipeAddress(ip))) {
    throw const RecipeImportException(RecipeImportFailure.privateAddress);
  }

  // The custom connection supplies its own TLS socket. The original hostname
  // is used for SNI and certificate validation. Each redirect has its own lookup.
  client.connectionFactory = (url, proxyHost, proxyPort) {
    if (proxyHost != null || url != link) {
      throw const RecipeImportException(RecipeImportFailure.privateAddress);
    }
    return _connectTls(addresses.first, link);
  };
  final request = await client.getUrl(link);
  request.followRedirects = false;
  request.headers.set(
    HttpHeaders.acceptHeader,
    'text/html, application/xhtml+xml, application/ld+json, text/plain;q=0.9',
  );
  final response = await request.close();
  if (_redirectCodes.contains(response.statusCode)) {
    final destination = response.headers.value(HttpHeaders.locationHeader);
    if (destination == null || destination.trim().isEmpty) {
      throw const RecipeImportException(RecipeImportFailure.unreachable);
    }
    return link.resolve(destination.trim()).removeFragment();
  }
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw const RecipeImportException(RecipeImportFailure.unreachable);
  }
  final mime = response.headers.contentType?.mimeType;
  if ((mime != null &&
          !{
            'text/html',
            'application/xhtml+xml',
            'application/ld+json',
            'application/json',
            'text/plain',
          }.contains(mime)) ||
      response.contentLength > _maxBytes) {
    throw const RecipeImportException(RecipeImportFailure.invalidPage);
  }

  final body = BytesBuilder(copy: false);
  await for (final part in response) {
    if (body.length + part.length > _maxBytes) {
      throw const RecipeImportException(RecipeImportFailure.invalidPage);
    }
    body.add(part);
  }
  return utf8.decode(body.takeBytes(), allowMalformed: true);
}

Future<ConnectionTask<Socket>> _connectTls(InternetAddress ip, Uri link) async {
  final tcp = await Socket.startConnect(ip, link.port);
  Socket? raw;
  SecureSocket? secure;
  var cancelled = false;
  final socket = tcp.socket.then((connection) async {
    raw = connection;
    if (cancelled) {
      connection.destroy();
      throw const SocketException('Recipe import cancelled');
    }
    try {
      final encrypted = await SecureSocket.secure(connection, host: link.host);
      secure = encrypted;
      if (cancelled) {
        encrypted.destroy();
        throw const SocketException('Recipe import cancelled');
      }
      return encrypted;
    } catch (_) {
      connection.destroy();
      rethrow;
    }
  });
  return ConnectionTask.fromSocket(socket, () {
    cancelled = true;
    tcp.cancel();
    secure?.destroy();
    raw?.destroy();
  });
}

void validateRecipeUri(Uri link) {
  if (link.scheme != 'https' ||
      !link.hasAuthority ||
      link.port < 1 ||
      link.port > 65535 ||
      link.userInfo.isNotEmpty ||
      link.authority.contains('@') ||
      link.host.isEmpty) {
    throw const RecipeImportException(RecipeImportFailure.invalidAddress);
  }
  final host = link.host.toLowerCase().replaceFirst(RegExp(r'\.$'), '');
  final literal = InternetAddress.tryParse(host);
  if (literal != null) {
    if (isPublicRecipeAddress(literal)) return;
    throw const RecipeImportException(RecipeImportFailure.privateAddress);
  }
  if (!host.contains('.') ||
      host.endsWith('.local') ||
      host.endsWith('.localhost') ||
      host.endsWith('.internal') ||
      host.endsWith('.lan') ||
      host == 'home.arpa' ||
      host.endsWith('.home.arpa')) {
    throw const RecipeImportException(RecipeImportFailure.privateAddress);
  }
  final label = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$');
  if (host.length > 253 ||
      host.split('.').any((part) => !label.hasMatch(part))) {
    throw const RecipeImportException(RecipeImportFailure.invalidAddress);
  }
}

bool isPublicRecipeAddress(InternetAddress address) {
  final raw = address.rawAddress;
  if (address.type == InternetAddressType.IPv4) {
    final [a, b, c, _] = raw;
    return a != 0 &&
        a != 10 &&
        a != 127 &&
        a < 224 &&
        !(a == 100 && b >= 64 && b <= 127) &&
        !(a == 169 && b == 254) &&
        !(a == 172 && b >= 16 && b <= 31) &&
        !(a == 192 && b == 168) &&
        !(a == 192 && b == 0 && (c == 0 || c == 2)) &&
        !(a == 192 && b == 88 && c == 99) &&
        !(a == 198 && (b == 18 || b == 19 || (b == 51 && c == 100))) &&
        !(a == 203 && b == 0 && c == 113);
  }
  // Limit IPv6 to ordinary global unicast. Translation, local, and mapped
  // address families fall outside this allocation.
  return (raw[0] & 0xe0) == 0x20 &&
      !(raw[0] == 0x20 && raw[1] == 0x01 && raw[2] < 0x02) &&
      !(raw[0] == 0x20 && raw[1] == 0x01 && raw[2] == 0x0d && raw[3] == 0xb8) &&
      !(raw[0] == 0x20 && raw[1] == 0x02) &&
      !(raw[0] == 0x3f && raw[1] == 0xff && raw[2] < 0x10);
}
