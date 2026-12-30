class Tenant {
  final String id;
  final String fullName;
  final String phone;
  final String email;
  final String? unitId;

  Tenant(this.id, this.fullName, this.phone, this.email, this.unitId);

  String? get unitLabel {
    if (unitId == null) return null;
    return "Unit $unitId";
  }
}