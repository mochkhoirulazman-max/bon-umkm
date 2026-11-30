class BuildFlags {
  BuildFlags._();

  static const bool isPlayStoreBuild = bool.fromEnvironment(
    'PLAY_STORE_BUILD',
    defaultValue: false,
  );

  static const String ed25519PubKey = String.fromEnvironment(
    'BON_ED25519_PUBKEY',
    defaultValue: '',
  );
}
