/// What Foreseerr says a play ticket is for
/// (`POST /api/v1/player/pair-tickets/info`).
///
/// A Jellyfin answer has the server's addresses and the user's id. A Silo
/// answer (`serverType: "silo"`) names the account and the household profile
/// the user acts as: Moonfin's user on Silo is the profile, so [moonfinUserId]
/// is the profile there.
class PairingInfo {
  const PairingInfo({
    required this.serverUrls,
    required this.userId,
    this.silo = false,
    this.profileId,
    this.profileName,
    this.profileHasPin = false,
  });

  /// Where the media server answers, the address to prefer first.
  final List<String> serverUrls;

  /// The Jellyfin user, or the Silo account.
  final String userId;

  final bool silo;
  final String? profileId;
  final String? profileName;
  final bool profileHasPin;

  /// The id Moonfin knows this user by on the server.
  String get moonfinUserId => silo ? profileId! : userId;

  /// Throws a [FormatException] for an answer the player can't act on.
  factory PairingInfo.parse(Map<String, dynamic> json) {
    final urls = json['serverUrls'];
    final serverUrls = urls is List
        ? [
            for (final url in urls)
              if (url is String && url.isNotEmpty) url,
          ]
        : const <String>[];
    final userId = json['userId'];
    if (serverUrls.isEmpty || userId is! String || userId.isEmpty) {
      throw const FormatException('Foreseerr named no server or user');
    }
    final type = json['serverType'];
    if (type == null) {
      return PairingInfo(serverUrls: serverUrls, userId: userId);
    }
    if (type != 'silo') {
      throw FormatException('This player cannot play from "$type" yet');
    }
    final profileId = json['profileId'];
    if (profileId is! String || profileId.isEmpty) {
      throw const FormatException('Foreseerr named no Silo profile');
    }
    final profileName = json['profileName'];
    return PairingInfo(
      serverUrls: serverUrls,
      userId: userId,
      silo: true,
      profileId: profileId,
      profileName: profileName is String && profileName.isNotEmpty
          ? profileName
          : null,
      profileHasPin: json['profileHasPin'] == true,
    );
  }
}

/// What to tell the user for an error [code] of Foreseerr's ticket routes, or
/// null for a code with no text of its own.
String? describePairingError(String code) => switch (code) {
  'silo_sign_in_required' =>
    'Foreseerr has to sign in to Silo for you again. Sign out of Foreseerr, '
        'sign in with Silo, then play.',
  'not_linked' => 'Your Foreseerr account is not linked to a Silo account.',
  'ticket_expired' || 'ticket_used' => 'That play request expired. Try again.',
  'server_unreachable' => 'Foreseerr cannot reach Silo.',
  'rate_limited' => 'Silo is busy. Try again in a moment.',
  'device_request_not_found' ||
  'device_request_not_pending' ||
  'device_request_invalid' ||
  'device_binding_mismatch' ||
  'invalid_user_code' => 'Silo did not accept the sign-in ($code).',
  _ => null,
};
