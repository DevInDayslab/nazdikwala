class TableBooking {
  const TableBooking({
    required this.id,
    required this.vendorId,
    required this.bookingDate,
    required this.bookingTime,
    required this.guestCount,
    required this.status,
    this.vendorName,
    this.notes,
    this.createdAt,
  });

  factory TableBooking.fromJson(Map<String, dynamic> json) {
    return TableBooking(
      id: json['id'] as String,
      vendorId: json['vendorId'] as String,
      bookingDate: json['bookingDate'] as String? ?? '',
      bookingTime: json['bookingTime'] as String? ?? '',
      guestCount: json['guestCount'] as int? ?? 1,
      status: json['status'] as String? ?? 'REQUESTED',
      vendorName: json['vendorName'] as String? ?? json['shopName'] as String?,
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  final String id;
  final String vendorId;
  final String bookingDate;
  final String bookingTime;
  final int guestCount;
  final String status;
  final String? vendorName;
  final String? notes;
  final String? createdAt;

  bool get canCancel => status == 'REQUESTED' || status == 'CONFIRMED';
}

class ServiceBooking {
  const ServiceBooking({
    required this.id,
    required this.serviceId,
    required this.vendorId,
    required this.bookingDate,
    required this.bookingTime,
    required this.status,
    this.serviceName,
    this.vendorName,
    this.createdAt,
  });

  factory ServiceBooking.fromJson(Map<String, dynamic> json) {
    return ServiceBooking(
      id: json['id'] as String,
      serviceId: json['serviceId'] as String,
      vendorId: json['vendorId'] as String,
      bookingDate: json['bookingDate'] as String? ?? '',
      bookingTime: json['bookingTime'] as String? ?? '',
      status: json['status'] as String? ?? 'REQUESTED',
      serviceName: json['serviceName'] as String?,
      vendorName: json['vendorName'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  final String id;
  final String serviceId;
  final String vendorId;
  final String bookingDate;
  final String bookingTime;
  final String status;
  final String? serviceName;
  final String? vendorName;
  final String? createdAt;

  bool get canCancel =>
      status == 'REQUESTED' || status == 'CONFIRMED' || status == 'SCHEDULED';
}
