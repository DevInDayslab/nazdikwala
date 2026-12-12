/// A UPI ID is `name@handle`. The handle is a bank or app code (`okaxis`,
/// `ybl`, `paytm`) with no dots, which is what separates it from an email.
final _upiId = RegExp(r'^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z][a-zA-Z0-9]{1,63}$');

bool isValidUpiId(String value) => _upiId.hasMatch(value.trim());
