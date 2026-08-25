Uri buildUpiPayUri({
  required String vendorUpiId,
  required String vendorName,
  required String amountMajor,
  required String orderNumber,
}) {
  return Uri(
    scheme: 'upi',
    host: 'pay',
    queryParameters: {
      'pa': vendorUpiId,
      'pn': vendorName,
      'am': amountMajor,
      'tn': 'Order-$orderNumber',
      'cu': 'INR',
    },
  );
}

String amountMajorFromMinor(int amountMinor) {
  return (amountMinor / 100).toStringAsFixed(2);
}
