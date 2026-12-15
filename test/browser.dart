import 'reference_test.dart' as reference;
import 'stream_test.dart' as stream;

Future<void> main() async {
  reference.main();
  await stream.main();
  print('Browser checks passed.');
}
