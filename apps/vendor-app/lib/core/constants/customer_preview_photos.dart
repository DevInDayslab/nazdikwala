/// Local preview portraits until customer profile APIs are wired.
abstract final class CustomerPreviewPhotos {
  static const rahul = 'assets/images/customers/rahul.png';
  static const priya = 'assets/images/customers/priya.png';
  static const aman = 'assets/images/customers/aman.png';
  static const neha = 'assets/images/customers/neha.png';
  static const vikram = 'assets/images/customers/vikram.png';
  static const sneha = 'assets/images/customers/sneha.png';

  static String? forName(String name) {
    final key = name.trim().toLowerCase();
    return switch (key) {
      'rahul sharma' => rahul,
      'priya nair' => priya,
      'aman verma' => aman,
      'neha gupta' => neha,
      'vikram singh' => vikram,
      'sneha verma' => sneha,
      _ => null,
    };
  }
}
