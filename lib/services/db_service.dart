import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DbService {
  static Database? _db;

  static Future<Database> get _database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final path = join(docsDir.path, 'visitor_counter.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE visit_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            timestamp TEXT NOT NULL,
            direction TEXT NOT NULL
          )
        ''');
      },
    );
  }

  /// Dipanggil setiap kali ada pengunjung melintasi garis (deteksi)
  static Future<void> insertVisitLog({
    required DateTime time,
    required String direction, // 'in' / 'out' (kalau nanti mau dua arah)
  }) async {
    final db = await _database;

    await db.insert(
      'visit_logs',
      {
        'timestamp': time.toIso8601String(),
        'direction': direction,
      },
    );

    // Simpan juga ke Firestore (cloud)
    await FirebaseFirestore.instance.collection('visits').add({
      'timestamp': Timestamp.fromDate(time),
      'direction': direction,
      'date': '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}',
      'deviceId': 'pintu_1', // nanti bisa di-set dari pengaturan
    });
  }

  /// Hitung jumlah pengunjung hari ini (lokal)
  static Future<int> getTodayCount() async {
    final db = await _database;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) as total
      FROM visit_logs
      WHERE timestamp >= ? AND timestamp < ?
        AND direction = 'in'
      ''',
      [
        start.toIso8601String(),
        end.toIso8601String(),
      ],
    );

    final total = Sqflite.firstIntValue(result) ?? 0;
    return total;
  }

  /// Data per jam untuk hari ini (buat laporan)
  static Future<List<Map<String, dynamic>>> getTodayHourly() async {
    final db = await _database;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));

    final result = await db.rawQuery(
      '''
      SELECT 
        strftime('%H', timestamp) AS hour,
        COUNT(*) AS total
      FROM visit_logs
      WHERE timestamp >= ? AND timestamp < ?
        AND direction = 'in'
      GROUP BY hour
      ORDER BY hour
      ''',
      [
        start.toIso8601String(),
        end.toIso8601String(),
      ],
    );

    return result;
  }
}
