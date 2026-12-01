import 'package:url_launcher/url_launcher.dart';

/// Yayımlanan gizlilik politikası (`docs/gizlilik-politikasi.md`).
final Uri privacyPolicyUrl = Uri.parse(
  'https://github.com/ismaildraco/c-zdan/blob/main/docs/gizlilik-politikasi.md',
);

/// Bir web adresini açar; açamazsa `false` döner. Testler sahtesini verir.
typedef LinkOpener = Future<bool> Function(Uri url);

/// Adresi telefonun tarayıcısında açar.
Future<bool> openInBrowser(Uri url) =>
    launchUrl(url, mode: LaunchMode.externalApplication);
