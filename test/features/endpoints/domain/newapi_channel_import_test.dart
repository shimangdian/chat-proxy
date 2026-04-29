import 'package:chat_proxy/features/endpoints/domain/newapi_channel_import.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses a newapi channel connection and derives endpoint metadata', () {
    const rawJson =
        '{"_type":"newapi_channel_conn","key":"sk-test","url":"https://api.apibox.cc"}';

    final imported = NewApiChannelImport.parse(rawJson);

    expect(imported.apiKey, 'sk-test');
    expect(imported.endpointName, 'apibox.cc');
    expect(imported.endpointBaseUrl.toString(), 'https://api.apibox.cc/v1');
  });

  test('keeps an explicit path when importing', () {
    const rawJson =
        '{"_type":"newapi_channel_conn","key":"sk-test","url":"https://proxy.example.com/custom/v1"}';

    final imported = NewApiChannelImport.parse(rawJson);

    expect(imported.endpointName, 'example.com');
    expect(
      imported.endpointBaseUrl.toString(),
      'https://proxy.example.com/custom/v1',
    );
  });

  test('rejects unsupported import types', () {
    const rawJson =
        '{"_type":"other","key":"sk-test","url":"https://api.apibox.cc"}';

    expect(
      () => NewApiChannelImport.parse(rawJson),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('newapi_channel_conn'),
        ),
      ),
    );
  });

  test('rejects invalid urls', () {
    const rawJson =
        '{"_type":"newapi_channel_conn","key":"sk-test","url":"not-a-url"}';

    expect(
      () => NewApiChannelImport.parse(rawJson),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('HTTP'),
        ),
      ),
    );
  });
}
