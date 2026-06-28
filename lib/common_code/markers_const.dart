import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

BitmapDescriptor? currentIconDescriptor;
BitmapDescriptor? dropIconDescriptor;
BitmapDescriptor? pickupIconDescriptor;


Future<void> initMarkersIcons() async {
  currentIconDescriptor = BitmapDescriptor.fromBytes(
    await _getBytesFromAsset('assets/images/green_marker.png', 34),
  );

  dropIconDescriptor = BitmapDescriptor.fromBytes(
    await _getBytesFromAsset('assets/images/red_marker.png', 64),
  );

  pickupIconDescriptor = BitmapDescriptor.fromBytes(
    await _getBytesFromAsset('assets/images/green_marker.png', 64),
  );


}

Future<Uint8List> _getBytesFromAsset(String path, int width) async {
  ByteData data = await rootBundle.load(path);
  ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List(),
      targetWidth: width);
  ui.FrameInfo fi = await codec.getNextFrame();
  return (await fi.image.toByteData(format: ui.ImageByteFormat.png))!
      .buffer
      .asUint8List();
}
