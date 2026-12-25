import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/data/data_sources_impl/local/sqlite_songs_db_impl.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/domain/model/songs/song_model.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

class _Cache extends Fake implements LocalCache {}

// Run the production index refresh against SQLite without an Android channel.
class _Store extends SqliteSongsDbImpl {
  _Store(this.database) : super(localCache: _Cache());
  final Database database;
  @override
  Future<Database> db() async => database;
}

class _Database extends Fake implements Database, Transaction {
  final sql = sqlite.sqlite3.openInMemory();

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction) action,
      {bool? exclusive}) async {
    sql.execute('BEGIN');
    try {
      final result = await action(this);
      sql.execute('COMMIT');
      return result;
    } catch (_) {
      sql.execute('ROLLBACK');
      rethrow;
    }
  }

  @override
  Future<int> delete(String table,
      {String? where, List<Object?>? whereArgs}) async {
    sql.execute('DELETE FROM $table');
    return sql.updatedRows;
  }

  @override
  Future<int> insert(String table, Map<String, Object?> values,
      {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) async {
    final columns = values.keys.join(',');
    final markers = List.filled(values.length, '?').join(',');
    sql.execute('INSERT INTO $table ($columns) VALUES ($markers)',
        values.values.toList());
    return sql.lastInsertRowId;
  }
}

void main() {
  test('failed index refresh preserves songs and favorites and can be retried',
      () async {
    final db = _Database();
    addTearDown(db.sql.dispose);
    db.sql.execute("""
      CREATE TABLE songs (id_song INTEGER, title TEXT, text TEXT, lang TEXT);
      CREATE TABLE favorites (id_song INTEGER);
      INSERT INTO songs (id_song) VALUES (10);
      INSERT INTO favorites VALUES (10);
      CREATE TRIGGER fail_write BEFORE INSERT ON songs WHEN NEW.id_song=12
        BEGIN SELECT RAISE(ABORT, 'write failed'); END;
    """);
    final store = _Store(db);
    final songs = [
      for (final id in [11, 12])
        SongModel(id: id, songVersions: [
          SongVersion(id: id, lang: Languages.en, title: 'Song', text: 'words')
        ])
    ];
    List<int> ids(String table) => db.sql
        .select('SELECT id_song FROM $table ORDER BY id_song')
        .map((r) => r['id_song'] as int)
        .toList();
    await expectLater(
        store.insertAllSongs(songs), throwsA(isA<sqlite.SqliteException>()));
    expect(ids('songs'), [10]);
    expect(ids('favorites'), [10]);
    db.sql.execute('DROP TRIGGER fail_write');
    expect(await store.insertAllSongs(songs), isTrue);
    expect(ids('songs'), [11, 12]);
    expect(ids('favorites'), [10]);
  });
}
