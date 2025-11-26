
import 'dart:io';
import 'dart:convert';

Future<void> startServer() async {
  final server = await HttpServer.bind(InternetAddress.anyIPv4, 8080);
  print("Flutter callback listening on port 8080");

  await for (HttpRequest req in server) {
    if (req.method == "POST" && req.uri.path == "/hook") {
      final data = await utf8.decoder.bind(req).join();
      print("Incoming request: $data");

      req.response.statusCode = 200;
      req.response.write("OK");
      await req.response.close();
    }
  }
}
