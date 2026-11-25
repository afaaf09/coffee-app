class AppUser {
  final String id;
  final String role; // 'customer' or 'owner'
  final String name;
  final String email;
  final String phone;
  final String profilePhotoUrl;
  final String preferredRoast;
  final String preferredBrewStyle;
  final List<String> favoriteDrinkPhotos;

  AppUser({
    required this.id,
    required this.role,
    this.name = '',
    this.email = '',
    this.phone = '',
    this.profilePhotoUrl = '',
    this.preferredRoast = '',
    this.preferredBrewStyle = '',
    this.favoriteDrinkPhotos = const [],
  });

  bool get isOwner => role == 'owner';

  factory AppUser.fromMap(String id, Map<String, dynamic> m) => AppUser(
        id: id,
        role: m['role'] ?? 'customer',
        name: m['name'] ?? '',
        email: m['email'] ?? '',
        phone: m['phone'] ?? '',
        profilePhotoUrl: m['profilePhotoUrl'] ?? '',
        preferredRoast: m['preferredRoast'] ?? '',
        preferredBrewStyle: m['preferredBrewStyle'] ?? '',
        favoriteDrinkPhotos: List<String>.from(m['favoriteDrinkPhotos'] ?? []),
      );

  Map<String, dynamic> toMap() => {
        'role': role,
        'name': name,
        'email': email,
        'phone': phone,
        'profilePhotoUrl': profilePhotoUrl,
        'preferredRoast': preferredRoast,
        'preferredBrewStyle': preferredBrewStyle,
        'favoriteDrinkPhotos': favoriteDrinkPhotos,
      };
}
