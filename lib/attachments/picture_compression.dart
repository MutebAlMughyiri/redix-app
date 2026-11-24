// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'dart:typed_data';

import 'package:image/image.dart' as img;

const _longestSide = 2000;
const _qualities = [85, 70, 55, 40];

/// [picture] made smaller than [limitBytes], the API's pictureLimitBytes (NFR-06, redix-api #97 D2), keeping its text readable: as it is if it already is, or when no
/// limit is known yet (zero), otherwise a JPEG at most 2000 pixels long, at the best quality that fits, and only then with fewer pixels.
/// Throws a [FormatException] for what is not a picture.
Uint8List compressedPicture(Uint8List picture, int limitBytes) {
  if (limitBytes == 0 || picture.length < limitBytes) {
    return picture;
  }
  final decoded = img.decodeImage(picture);
  if (decoded == null) {
    throw const FormatException('Not a picture');
  }
  var image = img.bakeOrientation(decoded);
  if (image.width > _longestSide || image.height > _longestSide) {
    image = image.width > image.height ? img.copyResize(image, width: _longestSide) : img.copyResize(image, height: _longestSide);
  }
  while (true) {
    for (final quality in _qualities) {
      final compressed = img.encodeJpg(image, quality: quality);
      if (compressed.length < limitBytes) {
        return compressed;
      }
    }
    image = img.copyResize(image, width: image.width * 3 ~/ 4);
  }
}
