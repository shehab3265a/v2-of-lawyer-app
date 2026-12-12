class LawyerProfile {
  final int id;
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String? officeName;
  final String? address;
  final bool appointmentAlerts;
  final bool caseAlerts;
  final int reminderDaysAhead;

  const LawyerProfile({
    required this.id,
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phone,
    this.officeName,
    this.address,
    required this.appointmentAlerts,
    required this.caseAlerts,
    required this.reminderDaysAhead,
  });

  factory LawyerProfile.fromJson(Map<String, dynamic> j) {
    return LawyerProfile(
      id: (j['id'] as num?)?.toInt() ?? 0,
      uid: (j['uid'] ?? '').toString(),
      fullName: (j['fullName'] ?? '').toString(),
      email: (j['email'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      officeName: j['officeName']?.toString(),
      address: j['address']?.toString(),
      appointmentAlerts: j['appointmentAlerts'] as bool? ?? true,
      caseAlerts: j['caseAlerts'] as bool? ?? true,
      reminderDaysAhead: (j['reminderDaysAhead'] as num?)?.toInt() ?? 14,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'officeName': officeName,
        'address': address,
        'appointmentAlerts': appointmentAlerts,
        'caseAlerts': caseAlerts,
        'reminderDaysAhead': reminderDaysAhead,
      };
}

class ClientItem {
  final int id;
  final String fullName;
  final String phone;
  final String email;
  final String address;
  final String notes;

  const ClientItem({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.address,
    required this.notes,
  });

  factory ClientItem.fromJson(Map<String, dynamic> j) => ClientItem(
        id: (j['id'] as num?)?.toInt() ?? 0,
        fullName: (j['fullName'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        email: (j['email'] ?? '').toString(),
        address: (j['address'] ?? '').toString(),
        notes: (j['notes'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'phone': phone,
        'email': email,
        'address': address,
        'notes': notes,
      };
}

class CaseItem {
  final int id;
  final String caseNumber;
  final String title;
  final String courtName;
  final String? caseType;
  final String status;
  final String? startDate;
  final String? nextHearingDate;
  final String notes;
  final String description;
  final int? clientId;
  final String? clientName;

  const CaseItem({
    required this.id,
    required this.caseNumber,
    required this.title,
    required this.courtName,
    this.caseType,
    required this.status,
    this.startDate,
    this.nextHearingDate,
    required this.notes,
    required this.description,
    this.clientId,
    this.clientName,
  });

  factory CaseItem.fromJson(Map<String, dynamic> j) {
    final c = j['client'];
    return CaseItem(
      id: (j['id'] as num?)?.toInt() ?? 0,
      caseNumber: (j['caseNumber'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      courtName: (j['courtName'] ?? '').toString(),
      caseType: j['caseType']?.toString(),
      status: (j['status'] ?? 'OPEN').toString(),
      startDate: j['startDate']?.toString(),
      nextHearingDate: j['nextHearingDate']?.toString(),
      notes: (j['notes'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      clientId: c is Map ? (c['id'] as num?)?.toInt() : null,
      clientName: c is Map ? c['fullName']?.toString() : null,
    );
  }
}

class AppointmentItem {
  final int id;
  final String description;
  final String appointmentDate;
  final String appointmentTime;
  final String? location;
  final String status;
  final int? caseId;
  final String? caseNumber;
  final String? caseTitle;

  const AppointmentItem({
    required this.id,
    required this.description,
    required this.appointmentDate,
    required this.appointmentTime,
    this.location,
    required this.status,
    this.caseId,
    this.caseNumber,
    this.caseTitle,
  });

  factory AppointmentItem.fromJson(Map<String, dynamic> j) {
    final lc = j['legalCase'];
    return AppointmentItem(
      id: (j['id'] as num?)?.toInt() ?? 0,
      description: (j['description'] ?? '').toString(),
      appointmentDate: (j['appointmentDate'] ?? '').toString(),
      appointmentTime: (j['appointmentTime'] ?? '').toString(),
      location: j['location']?.toString(),
      status: (j['status'] ?? 'SCHEDULED').toString(),
      caseId: lc is Map ? (lc['id'] as num?)?.toInt() : null,
      caseNumber: lc is Map ? lc['caseNumber']?.toString() : null,
      caseTitle: lc is Map ? lc['title']?.toString() : null,
    );
  }
}

class AppAlertItem {
  final String key;
  final String kind;
  final String title;
  final String subtitle;
  final String whenText;
  final int urgencyDays;
  final int? caseId;
  final bool read;

  const AppAlertItem({
    required this.key,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.whenText,
    required this.urgencyDays,
    this.caseId,
    required this.read,
  });
}

String caseStatusArabic(String status) {
  switch (status.toUpperCase()) {
    case 'IN_PROGRESS':
      return 'قيد النظر';
    case 'ON_HOLD':
      return 'مؤجلة';
    case 'CLOSED':
      return 'منتهية';
    default:
      return 'جديدة';
  }
}

String appointmentStatusArabic(String status) {
  switch (status.toUpperCase()) {
    case 'COMPLETED':
      return 'تم';
    case 'CANCELLED':
      return 'ملغي';
    default:
      return 'مجدول';
  }
}

String daysRemainingArabic(int days) {
  if (days == 0) return 'اليوم';
  if (days == 1) return 'غدًا';
  if (days == 2) return 'بعد يومين';
  if (days <= 10) return 'بعد $days أيام';
  return 'بعد $days يومًا';
}
