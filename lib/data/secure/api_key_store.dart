import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final apiKeyStoreProvider = Provider<ApiKeyStore>((ref) => ApiKeyStore());

class ApiKeyStore {
  ApiKeyStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  String keyForEndpoint(String endpointId) => 'endpoint_api_key_$endpointId';

  Future<void> writeApiKey(String endpointId, String value) {
    return _storage.write(key: keyForEndpoint(endpointId), value: value);
  }

  Future<String?> readApiKey(String endpointId) {
    return _storage.read(key: keyForEndpoint(endpointId));
  }

  Future<void> deleteApiKey(String endpointId) {
    return _storage.delete(key: keyForEndpoint(endpointId));
  }
}
