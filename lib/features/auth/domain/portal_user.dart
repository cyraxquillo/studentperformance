enum UserRole {
  admin('Administrator', 'admin'),
  teacher('Teacher', 'teacher'),
  student('Student', 'student'),
  parent('Parent / Guardian', 'parent');

  const UserRole(this.label, this.routeSegment);

  final String label;
  final String routeSegment;

  String get routePath => '/dashboard/$routeSegment';

  static UserRole fromValue(Object? value) {
    return UserRole.values.firstWhere(
      (role) => role.routeSegment == value,
      orElse: () => throw FormatException('Unknown user role: $value'),
    );
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    this.isActive = true,
    this.childIds = const [],
    this.classIds = const [],
  });

  final String id;
  final String email;
  final String displayName;
  final UserRole role;
  final bool isActive;
  final List<String> childIds;
  final List<String> classIds;

  factory AppUser.fromMap(String id, Map<String, Object?> data) {
    return AppUser(
      id: id,
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String? ?? '',
      role: UserRole.fromValue(data['role']),
      isActive: data['isActive'] as bool? ?? true,
      childIds: List<String>.from(data['childIds'] as List? ?? const []),
      classIds: List<String>.from(data['classIds'] as List? ?? const []),
    );
  }

  Map<String, Object?> toMap() => {
    'email': email,
    'displayName': displayName,
    'role': role.routeSegment,
    'isActive': isActive,
    'childIds': childIds,
    'classIds': classIds,
  };

  AppUser copyWith({
    String? id,
    String? email,
    String? displayName,
    UserRole? role,
    bool? isActive,
    List<String>? childIds,
    List<String>? classIds,
  }) => AppUser(
    id: id ?? this.id,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
    role: role ?? this.role,
    isActive: isActive ?? this.isActive,
    childIds: childIds ?? this.childIds,
    classIds: classIds ?? this.classIds,
  );
}

typedef PortalUser = AppUser;
