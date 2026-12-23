import 'package:url_launcher/url_launcher.dart';

/// Opens an http(s) URL in the device browser. Returns false for unsupported
/// or malformed URLs instead of throwing.
Future<bool> openExternalUrl(String url) async {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
    return false;
  }
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
