import 'dart:convert';
import 'dart:typed_data';

class CountryOption {
  final String name;
  final String flag;

  const CountryOption({required this.name, required this.flag});
}

const List<CountryOption> kCountries = [
  CountryOption(name: 'Pakistan', flag: '🇵🇰'),
  CountryOption(name: 'India', flag: '🇮🇳'),
  CountryOption(name: 'Saudi Arabia', flag: '🇸🇦'),
  CountryOption(name: 'United Arab Emirates', flag: '🇦🇪'),
  CountryOption(name: 'Bangladesh', flag: '🇧🇩'),
  CountryOption(name: 'Turkey', flag: '🇹🇷'),
  CountryOption(name: 'Indonesia', flag: '🇮🇩'),
  CountryOption(name: 'Malaysia', flag: '🇲🇾'),
  CountryOption(name: 'Egypt', flag: '🇪🇬'),
  CountryOption(name: 'Iran', flag: '🇮🇷'),
  CountryOption(name: 'Morocco', flag: '🇲🇦'),
  CountryOption(name: 'Nigeria', flag: '🇳🇬'),
  CountryOption(name: 'United Kingdom', flag: '🇬🇧'),
  CountryOption(name: 'United States', flag: '🇺🇸'),
  CountryOption(name: 'Canada', flag: '🇨🇦'),
  CountryOption(name: 'Australia', flag: '🇦🇺'),
  CountryOption(name: 'Spain', flag: '🇪🇸'),
  CountryOption(name: 'France', flag: '🇫🇷'),
  CountryOption(name: 'Germany', flag: '🇩🇪'),
  CountryOption(name: 'Brazil', flag: '🇧🇷'),
  CountryOption(name: 'Russia', flag: '🇷🇺'),
  CountryOption(name: 'Other', flag: '🌍'),
];

class FarmUser {
  final String objectId;
  final String name;
  final String email;
  final String country;
  final String sessionToken;
  final String profileImageBase64;

  /// Cached once at construction so Flutter never re-decodes / flickers the avatar.
  final Uint8List? profileImageBytes;

  FarmUser({
    required this.objectId,
    required this.name,
    required this.email,
    required this.country,
    required this.sessionToken,
    this.profileImageBase64 = '',
  }) : profileImageBytes = _decodeBase64Safe(profileImageBase64);

  static Uint8List? _decodeBase64Safe(String raw) {
    if (raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  String get countryFlag {
    final match = kCountries.firstWhere(
      (c) => c.name.toLowerCase() == country.toLowerCase(),
      orElse: () => const CountryOption(name: 'Other', flag: '🌍'),
    );
    return match.flag;
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'F';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  FarmUser copyWith({
    String? name,
    String? email,
    String? country,
    String? sessionToken,
    String? profileImageBase64,
  }) {
    return FarmUser(
      objectId: objectId,
      name: name ?? this.name,
      email: email ?? this.email,
      country: country ?? this.country,
      sessionToken: sessionToken ?? this.sessionToken,
      profileImageBase64: profileImageBase64 ?? this.profileImageBase64,
    );
  }

  Map<String, dynamic> toJson() => {
        'objectId': objectId,
        'username': name,
        'email': email,
        'country': country,
        'sessionToken': sessionToken,
        'profilePicBase64': profileImageBase64,
      };

  factory FarmUser.fromJson(
    Map<String, dynamic> json, {
    String fallbackSessionToken = '',
  }) {
    return FarmUser(
      objectId: (json['objectId'] as String?) ?? '',
      name: (json['username'] as String?) ?? (json['name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      country: (json['country'] as String?) ?? 'Pakistan',
      sessionToken: (json['sessionToken'] as String?) ?? fallbackSessionToken,
      profileImageBase64: (json['profilePicBase64'] as String?) ?? '',
    );
  }
}
