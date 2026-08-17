abstract final class CheckoutMockData {
  static const tokenAmount = 500;

  static String sellerUpiId(String sellerId) {
    return switch (sellerId) {
      'shiv-electronics' => 'shiv.electronics@upi',
      'ravi-electronics' => 'ravi.electronics@upi',
      _ => 'seller.$sellerId@upi',
    };
  }

  static String sellerBankAccount(String sellerId) {
    return switch (sellerId) {
      'shiv-electronics' => 'HDFC Bank · A/C ****4821',
      'ravi-electronics' => 'ICICI Bank · A/C ****9034',
      _ => 'Bank transfer details shared by seller',
    };
  }
}

enum SellerTokenPaymentTab { upi, qrCode, bankTransfer }

String formatClockTime(DateTime time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
