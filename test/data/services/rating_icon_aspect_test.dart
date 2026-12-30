import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/data/services/rating_icon_provider.dart';

void main() {
  test('every rating icon is laid out at its own shape', () {
    final icons = Directory('assets/icons/ratings')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.png'));
    expect(icons, isNotEmpty);
    for (final icon in icons) {
      final header = ByteData.sublistView(icon.readAsBytesSync(), 16, 24);
      final actual = header.getUint32(0) / header.getUint32(4);
      final name = icon.uri.pathSegments.last;
      for (final path in {
        icon.path,
        'assets/icons/ratings/$name',
        'assets\\icons\\ratings\\$name',
        'assets/icons/ratings\\$name',
        name,
      }) {
        expect(
          RatingIconProvider.aspectRatio(path),
          closeTo(actual, 0.05),
          reason: path,
        );
      }
    }
  });
}
