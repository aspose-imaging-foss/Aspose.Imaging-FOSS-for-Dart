import 'dart:convert';

import 'package:aspose_imaging_foss/aspose_imaging_foss.dart';

Future<void> main() async {
  final bytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
    '+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  );
  final info = ImageProbe.probe(bytes);
  print('${info.format.name} ${info.width}x${info.height}'); // png 1x1

  final stream = Stream<List<int>>.value(bytes);
  final signature = await ImageProbe.detectFormatStream(stream);
  print(signature.name); // png
}
