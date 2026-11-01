import 'dart:io';

import 'package:appwrite/client_io.dart';
import 'package:http/http.dart' as http;

ClientIO createAppwriteClient({bool selfSigned = false}) =>
    PersistentSessionClient(selfSigned: selfSigned);

List<Cookie> parseSessionCookies(
  String header,
  Uri origin,
) => header.split(RegExp(r',(?=[^ ])')).map((value) {
  // The HTTPS proxy can omit Secure; enforce it before Dart validates SameSite.
  return Cookie.fromSetCookieValue(
    origin.scheme == 'https' ? '$value; Secure' : value,
  );
}).toList();

class PersistentSessionClient extends ClientIO {
  PersistentSessionClient({super.selfSigned});

  @override
  Future<http.Response> toResponse(
    http.StreamedResponse streamedResponse,
  ) async {
    final response = await super.toResponse(streamedResponse);
    final header = response.headers[HttpHeaders.setCookieHeader];
    if (header != null) {
      // Appwrite 25.3 starts saving cookies without awaiting them; login must wait.
      await cookieJar.saveFromResponse(
        response.request!.url,
        parseSessionCookies(header, response.request!.url),
      );
    }
    return response;
  }
}
