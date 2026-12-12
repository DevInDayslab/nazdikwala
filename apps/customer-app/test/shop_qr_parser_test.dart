import 'dart:io';

import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/features/discovery/data/discovery_models.dart';
import 'package:customer_app/features/discovery/repository/discovery_repository.dart';
import 'package:customer_app/features/search/data/shop_qr_lookup.dart';
import 'package:customer_app/features/search/data/shop_qr_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shop QR scanner has no fake 700ms success delay', () {
    final source = File(
      'lib/features/search/presentation/shop_qr_scanner_modal.dart',
    ).readAsStringSync();
    expect(source.contains('Duration(milliseconds: 700)'), isFalse);
  });

  test('reads a plain shop id from a QR payload', () {
    expect(shopIdFromQrPayload('shiv-electronics'), 'shiv-electronics');
  });

  test('reads a shop id from a Gloxal shop URL', () {
    expect(
      shopIdFromQrPayload('https://gloxal.app/home/shops/shiv-electronics'),
      'shiv-electronics',
    );
  });

  test('reads a public Gloxal code from a vendor QR URL', () {
    expect(
      shopIdFromQrPayload('https://gloxal.app/home/shops/NW-SE-3310'),
      'NW-SE-3310',
    );
  });

  test('still reads legacy Nazdikwala QR shop URLs', () {
    expect(
      shopIdFromQrPayload('https://nazdikwala.app/home/shops/NW-SE-3310'),
      'NW-SE-3310',
    );
  });

  test('ignores blank payloads', () {
    expect(shopIdFromQrPayload('   '), isNull);
  });

  test('API lookup resolves a vendor UUID via getVendor', () async {
    final fake = _FakeDiscoveryRepository();
    final shop = await resolveShopFromQrId(
      shopId: '11111111-1111-1111-1111-111111111111',
      useApi: true,
      repository: fake,
    );
    expect(shop?.id, '11111111-1111-1111-1111-111111111111');
    expect(shop?.name, 'Shiv Electronics');
    expect(fake.vendorIds, ['11111111-1111-1111-1111-111111111111']);
    expect(fake.codes, isEmpty);
  });

  test('API lookup resolves a Gloxal shop code via getVendorByCode', () async {
    final fake = _FakeDiscoveryRepository();
    final shop = await resolveShopFromQrId(
      shopId: 'NW-SE-3310',
      useApi: true,
      repository: fake,
    );
    expect(shop?.id, '11111111-1111-1111-1111-111111111111');
    expect(shop?.nazdikwalaId, 'NW-SE-3310');
    expect(fake.codes, ['NW-SE-3310']);
    expect(fake.vendorIds, isEmpty);
  });

  test('mock lookup resolves a public shop code', () async {
    final shop = await resolveShopFromQrId(
      shopId: 'NW-SE-3310',
      useApi: false,
      repository: _FakeDiscoveryRepository(),
    );
    expect(shop?.id, 'shiv-electronics');
    expect(shop?.nazdikwalaId, 'NW-SE-3310');
  });

  test('API lookup returns null for unknown shops', () async {
    final shop = await resolveShopFromQrId(
      shopId: 'unknown-shop',
      useApi: true,
      repository: _FakeDiscoveryRepository(),
    );
    expect(shop, isNull);
  });
}

class _FakeDiscoveryRepository implements DiscoveryRepository {
  final vendorIds = <String>[];
  final codes = <String>[];

  @override
  Future<DiscoveryVendor> getVendor(
    String vendorId, {
    double? lat,
    double? lng,
  }) async {
    vendorIds.add(vendorId);
    if (vendorId == '11111111-1111-1111-1111-111111111111') {
      return const DiscoveryVendor(
        id: '11111111-1111-1111-1111-111111111111',
        name: 'Shiv Electronics',
        nazdikwalaId: 'NW-SE-3310',
      );
    }
    throw ApiException('Vendor not found', statusCode: 404);
  }

  @override
  Future<DiscoveryVendor> getVendorByCode(
    String nazdikwalaId, {
    double? lat,
    double? lng,
  }) async {
    codes.add(nazdikwalaId);
    if (nazdikwalaId == 'NW-SE-3310') {
      return const DiscoveryVendor(
        id: '11111111-1111-1111-1111-111111111111',
        name: 'Shiv Electronics',
        nazdikwalaId: 'NW-SE-3310',
      );
    }
    throw ApiException('Vendor not found', statusCode: 404);
  }

  @override
  Future<DiscoveryResult> discover(DiscoveryQuery query) {
    throw UnimplementedError();
  }

  @override
  Future<List<DiscoveryCategory>> listCategories({String? vendorKind}) {
    throw UnimplementedError();
  }

  @override
  Future<List<DiscoveryProduct>> getVendorProducts(
    String vendorId, {
    int? limit,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<SearchResult> search(
    String query, {
    int limit = 100,
    double? lat,
    double? lng,
    int radiusMeters = 5000,
    String? surface,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<DiscoveryTrendingTag>> trending({
    required double lat,
    required double lng,
    int radiusMeters = 5000,
  }) {
    throw UnimplementedError();
  }
}
