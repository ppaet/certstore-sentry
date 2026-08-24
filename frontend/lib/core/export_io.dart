import 'dart:io';

Future<String> exportText(
  String fileName,
  String content,
  String mimeType,
) async {
  final directory = await Directory.systemTemp.createTemp(
    'certstore-sentry-export-',
  );
  final file = File('${directory.path}${Platform.pathSeparator}$fileName');
  await file.writeAsString(content, flush: true);
  return file.path;
}
