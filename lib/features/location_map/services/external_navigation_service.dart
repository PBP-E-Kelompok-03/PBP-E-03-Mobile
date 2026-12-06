import 'package:url_launcher/url_launcher.dart';

import '../models/restaurant_location.dart';

typedef ExternalUrlLauncher = Future<bool> Function(Uri uri);

class ExternalNavigationService {
  ExternalNavigationService({ExternalUrlLauncher? launcher})
    : _launcher = launcher ?? _launchExternally;

  final ExternalUrlLauncher _launcher;

  static Future<bool> _launchExternally(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  Uri directionsFor(RestaurantLocation restaurant) {
    final supplied = restaurant.directionsUrl;
    // The verified backend emits HTTPS Google Maps directions links.
    if (supplied != null &&
        supplied.scheme == 'https' &&
        supplied.host == 'www.google.com' &&
        supplied.path == '/maps/dir/' &&
        supplied.queryParameters['api'] == '1' &&
        supplied.queryParameters['destination']?.isNotEmpty == true) {
      return supplied;
    }
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${restaurant.latitude},${restaurant.longitude}',
      'dir_action': 'navigate',
    });
  }

  Future<bool> openDirections(RestaurantLocation restaurant) =>
      _open(directionsFor(restaurant));

  Future<bool> openAttribution() =>
      _open(Uri.https('www.openstreetmap.org', '/copyright'));

  Future<bool> _open(Uri uri) async {
    try {
      return await _launcher(uri);
    } catch (_) {
      return false;
    }
  }
}
