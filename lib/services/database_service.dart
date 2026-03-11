import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import 'package:harbor/models/account.dart';
import 'package:harbor/models/org.dart';

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), 'harbor.db');
    return openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        login TEXT NOT NULL,
        name TEXT NOT NULL,
        avatar_url TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE orgs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id TEXT NOT NULL,
        login TEXT NOT NULL,
        name TEXT NOT NULL,
        avatar_url TEXT NOT NULL,
        repo_count INTEGER,
        FOREIGN KEY (account_id) REFERENCES accounts (id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> saveAccount(Account account) async {
    final db = await database;
    await db.insert('accounts', {
      'id': account.id,
      'login': account.login,
      'name': account.name,
      'avatar_url': account.avatarUrl,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    await db.delete('orgs', where: 'account_id = ?', whereArgs: [account.id]);
    for (final org in account.orgs) {
      await db.insert('orgs', {
        'account_id': account.id,
        'login': org.login,
        'name': org.name,
        'avatar_url': org.avatarUrl,
        'repo_count': org.repoCount,
      });
    }
  }

  Future<void> deleteAccount(String accountId) async {
    final db = await database;
    await db.delete('orgs', where: 'account_id = ?', whereArgs: [accountId]);
    await db.delete('accounts', where: 'id = ?', whereArgs: [accountId]);
  }

  Future<List<Account>> getAllAccounts() async {
    final db = await database;
    final accountMaps = await db.query('accounts', orderBy: 'login');

    final accounts = <Account>[];
    for (final accountMap in accountMaps) {
      final orgMaps = await db.query(
        'orgs',
        where: 'account_id = ?',
        whereArgs: [accountMap['id']],
      );

      final orgs = orgMaps
          .map(
            (orgMap) => Org(
              login: orgMap['login'] as String,
              name: orgMap['name'] as String,
              avatarUrl: orgMap['avatar_url'] as String,
              repoCount: orgMap['repo_count'] as int?,
            ),
          )
          .toList();

      accounts.add(
        Account(
          id: accountMap['id'] as String,
          login: accountMap['login'] as String,
          name: accountMap['name'] as String,
          avatarUrl: accountMap['avatar_url'] as String,
          orgs: orgs,
        ),
      );
    }

    return accounts;
  }

  Future<Account?> getAccount(String accountId) async {
    final db = await database;
    final accountMaps = await db.query(
      'accounts',
      where: 'id = ?',
      whereArgs: [accountId],
      limit: 1,
    );

    if (accountMaps.isEmpty) return null;

    final accountMap = accountMaps.first;
    final orgMaps = await db.query(
      'orgs',
      where: 'account_id = ?',
      whereArgs: [accountMap['id']],
    );

    final orgs = orgMaps
        .map(
          (orgMap) => Org(
            login: orgMap['login'] as String,
            name: orgMap['name'] as String,
            avatarUrl: orgMap['avatar_url'] as String,
            repoCount: orgMap['repo_count'] as int?,
          ),
        )
        .toList();

    return Account(
      id: accountMap['id'] as String,
      login: accountMap['login'] as String,
      name: accountMap['name'] as String,
      avatarUrl: accountMap['avatar_url'] as String,
      orgs: orgs,
    );
  }
}
