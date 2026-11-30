const bool kIsPlayStoreBuild = bool.fromEnvironment(
  'PLAY_STORE_BUILD',
  defaultValue: false,
);

const String kSupabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: '',
);

const String kSupabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: '',
);

const String kBonEd25519PubKey = String.fromEnvironment(
  'BON_ED25519_PUBKEY',
  defaultValue: '11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo=',
);

class BuildFlags {
  BuildFlags._();

  static const bool isPlayStoreBuild = kIsPlayStoreBuild;
  static const String ed25519PubKey = kBonEd25519PubKey;
  static const String supabaseUrl = kSupabaseUrl;
  static const String supabaseAnonKey = kSupabaseAnonKey;
}
