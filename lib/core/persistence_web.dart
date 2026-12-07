import 'package:shared_preferences/shared_preferences.dart';

const _vaultKey = 'tarataram.vault.v1';

Future<String?> readVault() => SharedPreferencesAsync().getString(_vaultKey);

Future<void> writeVault(String contents) =>
    SharedPreferencesAsync().setString(_vaultKey, contents);
