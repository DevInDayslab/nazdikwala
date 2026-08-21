class RiderAssignment {
  const RiderAssignment({required this.name, required this.contactNumber});

  final String name;

  /// Digits-only Indian mobile number (10 digits).
  final String contactNumber;

  String get contactLabel {
    if (contactNumber.length != 10) return contactNumber;
    return '${contactNumber.substring(0, 5)} ${contactNumber.substring(5)}';
  }
}
