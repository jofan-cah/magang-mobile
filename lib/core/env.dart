class Env {
  static const apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://magang-api.rasibintang.id/api/v1',
  );

  static const belastUrl = String.fromEnvironment(
    'BELAST_URL',
    defaultValue: 'https://belast.rasibintang.net.id/api/v1',
  );
}
