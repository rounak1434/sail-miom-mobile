class LocationRef {
  LocationRef({required this.id, required this.name, required this.code});
  final int id;
  final String name;
  final String code;
  factory LocationRef.fromJson(Map<String, dynamic> j) => LocationRef(
        id: (j['id'] as num).toInt(),
        name: j['name'] as String? ?? '',
        code: j['code'] as String? ?? '',
      );
}

class InstallationTypeRef {
  InstallationTypeRef({required this.id, required this.name});
  final int id;
  final String name;
  factory InstallationTypeRef.fromJson(Map<String, dynamic> j) =>
      InstallationTypeRef(
        id: (j['id'] as num).toInt(),
        name: j['name'] as String? ?? '',
      );
}

class InstallationRef {
  InstallationRef({
    required this.id,
    required this.name,
    required this.locationId,
    required this.typeId,
    this.assetId,
  });
  final int id;
  final String name;
  final int locationId;
  final int typeId;
  final String? assetId;
  factory InstallationRef.fromJson(Map<String, dynamic> j) => InstallationRef(
        id: (j['id'] as num).toInt(),
        name: j['name'] as String? ?? '',
        locationId: (j['locationId'] as num?)?.toInt() ?? 0,
        typeId: (j['installationTypeId'] as num?)?.toInt() ?? 0,
        assetId: j['assetId'] as String?,
      );
}
