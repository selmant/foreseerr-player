import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/foreseerr/pairing_info.dart';

void main() {
  test('a Jellyfin ticket names the server and the user', () {
    final info = PairingInfo.parse({
      'serverUrls': ['https://jellyfin.example', 'http://10.0.0.2:8096'],
      'userId': 'abc',
    });
    expect(info.silo, isFalse);
    expect(info.serverUrls, [
      'https://jellyfin.example',
      'http://10.0.0.2:8096',
    ]);
    expect(info.moonfinUserId, 'abc');
  });

  test('a Silo ticket acts as the profile, not the account', () {
    final info = PairingInfo.parse({
      'serverType': 'silo',
      'serverUrls': ['https://silo.example'],
      'serverId': 'server',
      'userId': '3',
      'username': 'someone',
      'profileId': 'profile-1',
      'profileName': 'Someone',
      'profileHasPin': true,
    });
    expect(info.silo, isTrue);
    expect(info.userId, '3');
    expect(info.moonfinUserId, 'profile-1');
    expect(info.profileName, 'Someone');
    expect(info.profileHasPin, isTrue);
  });

  test('answers the player cannot act on are refused', () {
    expect(
      () => PairingInfo.parse({'serverUrls': <String>[], 'userId': 'abc'}),
      throwsFormatException,
    );
    expect(
      () => PairingInfo.parse({
        'serverUrls': ['https://jellyfin.example'],
      }),
      throwsFormatException,
    );
    expect(
      () => PairingInfo.parse({
        'serverType': 'silo',
        'serverUrls': ['https://silo.example'],
        'userId': '3',
      }),
      throwsFormatException,
    );
    expect(
      () => PairingInfo.parse({
        'serverType': 'plex',
        'serverUrls': ['https://plex.example'],
        'userId': '3',
      }),
      throwsFormatException,
    );
  });

  test('ticket errors read as sentences, unknown ones stay codes', () {
    expect(describePairingError('silo_sign_in_required'), contains('sign in'));
    expect(describePairingError('ticket_used'), contains('expired'));
    expect(
      describePairingError('device_binding_mismatch'),
      contains('device_binding_mismatch'),
    );
    expect(describePairingError('unsupported_media_server'), isNull);
  });
}
