class UserModel {
  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.employeeId,
    required this.role,
    this.department,
    this.phone,
    this.phoneNumber,
    this.locationId,
    this.locationName,
    this.profilePicUrl,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String email;
  final String employeeId;
  final String role; // SUPERADMIN / ADMIN / ENGINEER / CONTRACTOR
  final String? department;
  final String? phone;
  final String? phoneNumber; // login identifier (PUBLIC civilians)
  final int? locationId;
  final String? locationName;
  final String? profilePicUrl;
  final bool isActive;

  factory UserModel.fromJson(Map<String, dynamic> j) {
    final loc = j['location'];
    return UserModel(
      id: (j['id'] as num).toInt(),
      name: j['name'] as String? ?? '',
      email: j['email'] as String? ?? '',
      employeeId: j['employeeId'] as String? ?? '',
      role: j['role'] as String? ?? 'ENGINEER',
      department: j['department'] as String?,
      phone: j['phone'] as String?,
      phoneNumber: j['phoneNumber'] as String?,
      locationId: j['locationId'] is num ? (j['locationId'] as num).toInt() : null,
      locationName: loc is Map ? loc['name'] as String? : null,
      profilePicUrl: j['profilePicUrl'] as String?,
      isActive: j['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'employeeId': employeeId,
        'role': role,
        'department': department,
        'phone': phone,
        'phoneNumber': phoneNumber,
        'locationId': locationId,
        'locationName': locationName,
        'profilePicUrl': profilePicUrl,
        'isActive': isActive,
      };

  UserModel copyWith({String? name, String? phone}) => UserModel(
        id: id,
        name: name ?? this.name,
        email: email,
        employeeId: employeeId,
        role: role,
        department: department,
        phone: phone ?? this.phone,
        locationId: locationId,
        locationName: locationName,
        profilePicUrl: profilePicUrl,
        isActive: isActive,
      );
}
