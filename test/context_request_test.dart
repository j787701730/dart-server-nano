import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:server_nano/server_nano.dart';
import 'package:test/test.dart';

void main() {
  test('multipart text file is returned as a file upload', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final client = HttpClient();
    final result = Completer<Map?>();
    const boundary = 'upload-boundary';
    const fileContents = 'plain text file contents';

    server.listen((request) async {
      try {
        result.complete(
          await ContextRequest(request, Method.post, {}).payload(),
        );
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      } finally {
        await request.response.close();
      }
    });

    try {
      final request = await client.postUrl(
        Uri(
          host: InternetAddress.loopbackIPv4.address,
          port: server.port,
          scheme: 'http',
        ),
      );
      request.headers.contentType = ContentType(
        'multipart',
        'form-data',
        parameters: {'boundary': boundary},
      );
      request.write(
        '--$boundary\r\n'
        'Content-Disposition: form-data; name="upload"; filename="notes.txt"\r\n'
        'Content-Type: text/plain\r\n'
        '\r\n'
        '$fileContents\r\n'
        '--$boundary--\r\n',
      );
      final response = await request.close();
      await response.drain<void>();

      final payload = await result.future;
      final upload = payload!['upload'] as MultipartUpload;
      expect(upload.name, 'notes.txt');
      expect(upload.mimeType, 'text/plain');
      expect(upload.bytes, utf8.encode(fileContents));
    } finally {
      client.close(force: true);
      await server.close(force: true);
    }
  });
}
