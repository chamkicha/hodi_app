enum UnitStatus { occupied, vacant }

class Unit {
  final String id;
  final String number;
  final double rentAmount;
  final UnitStatus status;
  final String? tenantName;

  Unit(
      this.id,
      this.number,
      this.rentAmount,
      this.status,
      this.tenantName,
      );
}