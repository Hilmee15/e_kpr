/// Alamat server API, bisa diganti saat build:
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8080`
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8080',
);
