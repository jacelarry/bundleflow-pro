import 'dart:convert';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';

/// Encodes '#' as %23 for USSD.
String _encodeUssd(String ussd) {
  return ussd.replaceAll('#', '%23');
}

/// Example: sendUssd('*544*4*20#')
Future<void> sendUssd(String code) async {
  final encoded = _encodeUssd(code);
  final uri = Uri.parse('tel:$encoded');
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  } else {
    throw 'Could not launch $uri';
  }
}

Future<void> startCallbackListener() async {
  final server = await HttpServer.bind(InternetAddress.anyIPv4, 8080);
  print('Listening for backend callbacks on :8080');
  await for (HttpRequest req in server) {
    if (req.method == 'POST' && req.uri.path == '/hook') {
      final body = await utf8.decoder.bind(req).join();
      final data = jsonDecode(body);
      final code = data['bundleCode'] as String?;
      if (code != null) {
        await sendUssd(code);
      }
      req.response.statusCode = 200;
      req.response.write('OK');
      await req.response.close();
    } else {
      req.response.statusCode = 404;
      await req.response.close();
    }
  }
}
