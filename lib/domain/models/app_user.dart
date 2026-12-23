/// Authenticated user summary used by the UI and sync layer.
class AppUser {
  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    this.providerIds = const [],
  });

  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final List<String> providerIds;

  String get bestName {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final mail = email;
    if (mail != null && mail.contains('@')) return mail.split('@').first;
    return 'MobiMind user';
  }

  String get initials {
    final parts = bestName
        .split(RegExp(r'[\s._-]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'M';
    if (parts.length == 1) {
      final p = parts.first;
      return (p.length >= 2 ? p.substring(0, 2) : p).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  String get providerLabel {
    if (providerIds.contains('google.com')) return 'Google';
    if (providerIds.contains('password')) return 'Email & password';
    return 'MobiMind account';
  }
}
