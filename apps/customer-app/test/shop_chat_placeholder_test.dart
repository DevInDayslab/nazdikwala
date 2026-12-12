import 'package:customer_app/features/messages/data/messages_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shop chat placeholder id round-trips shop id', () {
    const shopId = 'vendor-uuid-123';
    final placeholder = shopChatPlaceholderId(shopId);
    expect(isShopChatPlaceholderId(placeholder), isTrue);
    expect(shopIdFromChatPlaceholder(placeholder), shopId);
  });
}
