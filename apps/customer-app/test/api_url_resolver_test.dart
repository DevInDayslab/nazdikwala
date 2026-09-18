import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/network/api_url_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('prefixes API-relative media paths with the device API base', () {
    expect(
      ApiUrlResolver.resolve('/v1/media/abc/content'),
      '${AppConfig.apiBaseUrl}/v1/media/abc/content',
    );
  });

  test('keeps absolute http(s) URLs unchanged', () {
    expect(
      ApiUrlResolver.resolve('https://cdn.example.com/shop.jpg'),
      'https://cdn.example.com/shop.jpg',
    );
    expect(
      ApiUrlResolver.resolve('http://192.168.1.41:8080/v1/media/abc/content'),
      'http://192.168.1.41:8080/v1/media/abc/content',
    );
  });

  test('returns null for empty values', () {
    expect(ApiUrlResolver.resolve(null), isNull);
    expect(ApiUrlResolver.resolve(''), isNull);
    expect(ApiUrlResolver.resolve('   '), isNull);
  });

  test('leaves Flutter asset paths unchanged', () {
    expect(
      ApiUrlResolver.resolve('assets/images/home/seller_tailor.jpg'),
      'assets/images/home/seller_tailor.jpg',
    );
  });
}
