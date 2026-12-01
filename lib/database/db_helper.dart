import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  Database? _customDatabase;

  DatabaseHelper._init();

  /// Construtor para injeção de dependência em testes com SQLite em memória.
  DatabaseHelper.withDatabase(Database db) : _customDatabase = db;

  static void resetForTests() {
    _database = null;
  }

  Future<Database> get database async {
    if (_customDatabase != null) return _customDatabase!;
    if (_database != null) return _database!;
    _database = await _initDB('gym_saiyajin.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 7,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: _createDB,
      onUpgrade: _onUpgradeDB,
    );
  }

  Future _onUpgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE sessoes ADD COLUMN duracao_segundos INTEGER DEFAULT 0;',
      );
      await db.execute(
        'ALTER TABLE sessoes ADD COLUMN descanso_total_segundos INTEGER DEFAULT 0;',
      );
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS fichas (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nome TEXT NOT NULL,
          descricao TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS ficha_exercicios (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          ficha_id INTEGER NOT NULL,
          nome TEXT NOT NULL,
          grupo TEXT NOT NULL,
          ordem INTEGER NOT NULL DEFAULT 0,
          series_padrao INTEGER NOT NULL DEFAULT 3,
          FOREIGN KEY (ficha_id) REFERENCES fichas (id) ON DELETE CASCADE
        )
      ''');

      await db.execute('CREATE INDEX IF NOT EXISTS idx_ficha_exercicios_ficha_id ON ficha_exercicios (ficha_id)');
    }
    if (oldVersion < 4) {
      final tableInfo = await db.rawQuery('PRAGMA table_info(series);');
      final colNames = tableInfo
          .map((c) => (c['name'] as String? ?? '').toLowerCase())
          .toSet();
      if (!colNames.contains('tipo')) {
        await db.execute(
          "ALTER TABLE series ADD COLUMN tipo TEXT NOT NULL DEFAULT 'normal';",
        );
      }
      if (!colNames.contains('rir')) {
        await db.execute(
          'ALTER TABLE series ADD COLUMN rir INTEGER;',
        );
      }
    }
    if (oldVersion < 5 && newVersion >= 5) {
      final sessoesInfo = await db.rawQuery('PRAGMA table_info(sessoes);');
      final sessoesCols = sessoesInfo
          .map((c) => (c['name'] as String? ?? '').toLowerCase())
          .toSet();
      if (sessoesInfo.isNotEmpty && !sessoesCols.contains('hora_registrada')) {
        await db.execute(
          'ALTER TABLE sessoes ADD COLUMN hora_registrada INTEGER NOT NULL DEFAULT 0;',
        );
      }

      final exerciciosInfo = await db.rawQuery('PRAGMA table_info(exercicios);');
      final exerciciosCols = exerciciosInfo
          .map((c) => (c['name'] as String? ?? '').toLowerCase())
          .toSet();
      if (exerciciosInfo.isNotEmpty && !exerciciosCols.contains('tipo_metrica')) {
        await db.execute(
          "ALTER TABLE exercicios ADD COLUMN tipo_metrica TEXT NOT NULL DEFAULT 'peso_reps';",
        );
      }

      final fichaExInfo =
          await db.rawQuery('PRAGMA table_info(ficha_exercicios);');
      final fichaExCols = fichaExInfo
          .map((c) => (c['name'] as String? ?? '').toLowerCase())
          .toSet();
      if (fichaExInfo.isNotEmpty && !fichaExCols.contains('tipo_metrica')) {
        await db.execute(
          "ALTER TABLE ficha_exercicios ADD COLUMN tipo_metrica TEXT NOT NULL DEFAULT 'peso_reps';",
        );
      }

      final seriesInfo = await db.rawQuery('PRAGMA table_info(series);');
      final seriesCols = seriesInfo
          .map((c) => (c['name'] as String? ?? '').toLowerCase())
          .toSet();
      if (seriesInfo.isNotEmpty && !seriesCols.contains('duracao_segundos')) {
        await db.execute(
          'ALTER TABLE series ADD COLUMN duracao_segundos INTEGER;',
        );
      }
    }
    if (oldVersion < 6 && newVersion >= 6) {
      final sessoesInfo = await db.rawQuery('PRAGMA table_info(sessoes);');
      final sessoesCols = sessoesInfo
          .map((c) => (c['name'] as String? ?? '').toLowerCase())
          .toSet();
      if (sessoesInfo.isNotEmpty && !sessoesCols.contains('nota')) {
        await db.execute('ALTER TABLE sessoes ADD COLUMN nota TEXT;');
      }

      await db.execute('''
        CREATE TABLE IF NOT EXISTS exercicio_configs (
          nome_normalizado TEXT PRIMARY KEY,
          nota_fixa TEXT,
          descanso_padrao_segundos INTEGER
        )
      ''');
    }
    if (oldVersion < 7 && newVersion >= 7) {
      final exInfo = await db.rawQuery('PRAGMA table_info(exercicios);');
      final exCols = exInfo
          .map((c) => (c['name'] as String? ?? '').toLowerCase())
          .toSet();
      if (exInfo.isNotEmpty && !exCols.contains('superset_grupo')) {
        await db.execute('ALTER TABLE exercicios ADD COLUMN superset_grupo TEXT;');
      }

      final fichaExInfo =
          await db.rawQuery('PRAGMA table_info(ficha_exercicios);');
      final fichaExCols = fichaExInfo
          .map((c) => (c['name'] as String? ?? '').toLowerCase())
          .toSet();
      if (fichaExInfo.isNotEmpty && !fichaExCols.contains('superset_grupo')) {
        await db.execute(
          'ALTER TABLE ficha_exercicios ADD COLUMN superset_grupo TEXT;',
        );
      }

      await db.execute('''
        CREATE TABLE IF NOT EXISTS medidas_corporais (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          data TEXT NOT NULL,
          peso_kg REAL,
          gordura_pct REAL,
          braco_cm REAL,
          cintura_cm REAL,
          coxa_cm REAL,
          peito_cm REAL
        )
      ''');
    }
  }

  /// Cria todo o schema de tabelas e índices em uma instância de Database (útil para testes unitários).
  static Future<void> createSchema(Database db) async {
    await instance._createDB(db, 7);
  }

  /// Executa a migração incremental em uma instância de Database (útil para testes unitários).
  static Future<void> upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    await instance._onUpgradeDB(db, oldVersion, newVersion);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE sessoes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        data TEXT NOT NULL,
        hora_registrada INTEGER NOT NULL DEFAULT 0,
        nome_treino TEXT,
        nota TEXT,
        duracao_segundos INTEGER DEFAULT 0,
        descanso_total_segundos INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE exercicios (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sessao_id INTEGER NOT NULL,
        nome TEXT NOT NULL,
        grupo TEXT NOT NULL,
        tipo_metrica TEXT NOT NULL DEFAULT 'peso_reps',
        superset_grupo TEXT,
        FOREIGN KEY (sessao_id) REFERENCES sessoes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE series (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        exercicio_id INTEGER NOT NULL,
        peso REAL NOT NULL,
        reps INTEGER NOT NULL,
        duracao_segundos INTEGER,
        concluida INTEGER NOT NULL,
        tipo TEXT NOT NULL DEFAULT 'normal',
        rir INTEGER,
        FOREIGN KEY (exercicio_id) REFERENCES exercicios (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE fichas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        descricao TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE ficha_exercicios (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ficha_id INTEGER NOT NULL,
        nome TEXT NOT NULL,
        grupo TEXT NOT NULL,
        ordem INTEGER NOT NULL DEFAULT 0,
        series_padrao INTEGER NOT NULL DEFAULT 3,
        tipo_metrica TEXT NOT NULL DEFAULT 'peso_reps',
        superset_grupo TEXT,
        FOREIGN KEY (ficha_id) REFERENCES fichas (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE exercicio_configs (
        nome_normalizado TEXT PRIMARY KEY,
        nota_fixa TEXT,
        descanso_padrao_segundos INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE medidas_corporais (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        data TEXT NOT NULL,
        peso_kg REAL,
        gordura_pct REAL,
        braco_cm REAL,
        cintura_cm REAL,
        coxa_cm REAL,
        peito_cm REAL
      )
    ''');

    // Criação de índices para otimizar buscas e o ON DELETE CASCADE
    await db.execute('CREATE INDEX idx_exercicios_sessao_id ON exercicios (sessao_id)');
    await db.execute('CREATE INDEX idx_series_exercicio_id ON series (exercicio_id)');
    await db.execute('CREATE INDEX idx_ficha_exercicios_ficha_id ON ficha_exercicios (ficha_id)');
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
