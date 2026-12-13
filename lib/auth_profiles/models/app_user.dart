//Step 1: Define the AppUser class to represent a user in the application, including their profile information and preferences.
class AppUser {
  final String id;
  final String role; // 'customer' or 'owner'
  final String name;
  final String email;
  final String phone;
  final String profilePhotoUrl; // Base64 string or http URL (see ImageHelper)
  final String preferredRoast; // light, medium, dark
  final String preferredBrewStyle; // espresso, v60, cold_brew, ...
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

//Step 2: Implement a factory constructor to create an AppUser instance from a Firestore document snapshot, and a method to convert an AppUser instance to a map for storage in Firestore.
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

//Step 3: copyWith lets the edit screen change some fields. The id, role and email are never edited here.
  AppUser copyWith({
    String? name,
    String? phone,
    String? profilePhotoUrl,
    String? preferredRoast,
    String? preferredBrewStyle,
    List<String>? favoriteDrinkPhotos,
  }) =>
      AppUser(
        id: id,
        role: role,
        email: email,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
        preferredRoast: preferredRoast ?? this.preferredRoast,
        preferredBrewStyle: preferredBrewStyle ?? this.preferredBrewStyle,
        favoriteDrinkPhotos: favoriteDrinkPhotos ?? this.favoriteDrinkPhotos,
      );
}
