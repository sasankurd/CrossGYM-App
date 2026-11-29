import 'dart:typed_data';

import 'route_video.dart';

/// Whether this build can make videos.
bool get canRenderVideo => false;

Future<RouteVideo> renderRouteVideo(RouteVideoSpec spec) =>
    Future.error(UnsupportedError('Video export needs the web app.'));

/// Shares text with the system share sheet where there is one.
Future<ShareOutcome> shareText(String title, String text) async =>
    ShareOutcome.unsupported;

/// Opens [url] in a new tab (web only).
bool openUrl(String url) => false;

/// Saves bytes as a download (web only).
bool saveBytes(String fileName, Uint8List bytes, String mime) => false;
