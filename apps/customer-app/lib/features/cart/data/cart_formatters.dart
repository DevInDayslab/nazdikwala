abstract final class CartFormatters {
  static String inr(int amount) {
    final text = amount.toString();
    final buffer = StringBuffer('₹');
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(text[i]);
    }
    return buffer.toString();
  }

  static int parseInr(String price) {
    final digits = price.replaceAll(RegExp(r'[^\d]'), '');
    return int.parse(digits);
  }
}
