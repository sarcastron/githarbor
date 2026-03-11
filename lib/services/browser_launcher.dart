import 'package:url_launcher/url_launcher.dart' as launcher;

abstract class BrowserLauncher {
  Future<bool> launch(String url);
}

class UrlLauncher implements BrowserLauncher {
  @override
  Future<bool> launch(String url) async {
    return launcher.launchUrl(Uri.parse(url));
  }
}
