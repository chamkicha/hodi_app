enum LeaseStatus { active, inactive }

class Lease {
  final String id;
  final String tenantName;
  final String unitNumber;
  final DateTime startDate;
  final DateTime endDate;
  final double monthlyRent;
  final LeaseStatus status;

  Lease(
      this.id,
      this.tenantName,
      this.unitNumber,
      this.startDate,
      this.endDate,
      this.monthlyRent,
      this.status,
      );
}