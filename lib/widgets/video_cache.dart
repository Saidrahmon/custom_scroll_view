import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/cupertino.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

final _loading = <String, Future<String>>{};

Future<String> cachedVideoPath(String url) => _loading[url] ??= _fetch(url).whenComplete(() {
  _loading.remove(url);
});

Future<String> _fetch(String url) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/${sha1.convert(utf8.encode(url))}');
  debugPrint(file.path);
  if (await file.exists()) return file.path;

  final tmp = File('${file.path}.part');
  final client = http.Client();
  try {
    final res = await client.send(http.Request('GET', Uri.parse(url)));
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    await res.stream.pipe(tmp.openWrite());
    await tmp.rename(file.path);
    return file.path;
  } catch (_) {
    if (await tmp.exists()) await tmp.delete();
    rethrow;
  } finally {
    client.close();
  }
}
