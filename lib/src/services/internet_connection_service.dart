import '../imports/imports.dart';

class InternetConnectionService {
  static final InternetConnectionService _instance = InternetConnectionService._internal();
  factory InternetConnectionService() => _instance;
  InternetConnectionService._internal();

  final InternetConnection internetConnection = InternetConnection();

  Future<bool> hasConnection() async {
    try {
      return await internetConnection.hasInternetAccess.timeout(
        const Duration(seconds: 2),
        onTimeout: () => true,
      );
    } catch (_) {
      return true;
    }
  }
}
