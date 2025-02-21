import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class AttendanceDatabase {
  static final AttendanceDatabase instance = AttendanceDatabase._init();
  static Database? _database;

  AttendanceDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await initDB();
    return _database!;
  }

  Future<Database> initDB() async {
    String path = join(await getDatabasesPath(), 'attendance.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE attendance (
            id TEXT PRIMARY KEY,
            name TEXT,
            clockInTime TEXT,
            clockOutTime TEXT,
            isLate INTEGER,
            isEarlyClockOut INTEGER,
            isAbsent INTEGER DEFAULT 0,
            absentRemark TEXT
          )
        ''');
      },
    );
  }

  Future<List<Map<String, dynamic>>> fetchAttendance() async {
    final db = await database;
    return await db.query('attendance');
  }

  Future<void> addOrUpdateAttendance(Map<String, dynamic> data) async {
    final db = await database;
    await db.insert('attendance', data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteAttendance(String id) async {
    final db = await database;
    await db.delete('attendance', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
    }
  }
}
