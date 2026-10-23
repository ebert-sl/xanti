import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/medicamento.dart';
import '../models/registro_diario.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._interno();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._interno();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _iniciarBanco();
    return _database!;
  }

  Future<Database> _iniciarBanco() async {
    String caminho = join(await getDatabasesPath(), 'xanti_db.db');
    return await openDatabase(
      caminho,
      version: 4,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE medicamentos(id INTEGER PRIMARY KEY AUTOINCREMENT, nome TEXT, diasSemana TEXT, horario TEXT)',
        );
        await _criarTabelaDiario(db);
        await _criarTabelaHistorico(db);
        await _criarTabelaHistoricoIa(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _criarTabelaDiario(db);
        if (oldVersion < 3) await _criarTabelaHistorico(db);
        if (oldVersion < 4) await _criarTabelaHistoricoIa(db);
      },
    );
  }

  Future<void> _criarTabelaDiario(Database db) => db.execute(
        'CREATE TABLE diario(id INTEGER PRIMARY KEY AUTOINCREMENT, data TEXT NOT NULL, nivelAnsiedade INTEGER NOT NULL, anotacao TEXT NOT NULL)',
      );

  Future<void> _criarTabelaHistorico(Database db) => db.execute(
        'CREATE TABLE historico_medicamentos(id INTEGER PRIMARY KEY AUTOINCREMENT, medicamentoId INTEGER NOT NULL, dataHora TEXT NOT NULL, tomado INTEGER NOT NULL)',
      );

  Future<void> _criarTabelaHistoricoIa(Database db) => db.execute(
        'CREATE TABLE historico_ia(id INTEGER PRIMARY KEY AUTOINCREMENT, diarioId INTEGER NOT NULL, dataAnalise TEXT NOT NULL, textoDiarioBase TEXT NOT NULL, respostaIa TEXT NOT NULL)',
      );

  // --- MEDICAMENTOS ---
  Future<int> inserirMedicamento(Medicamento medicamento) async {
    final db = await database;
    return await db.insert('medicamentos', medicamento.toMap());
  }

  Future<List<Medicamento>> buscarMedicamentos() async {
    final db = await database;
    final List<Map<String, dynamic>> mapas = await db.query('medicamentos');
    return mapas.map((mapa) => Medicamento.fromMap(mapa)).toList();
  }

  Future<int> atualizarMedicamento(Medicamento medicamento) async {
    final db = await database;
    return await db.update(
      'medicamentos',
      medicamento.toMap(),
      where: 'id = ?',
      whereArgs: [medicamento.id],
    );
  }

  Future<int> deletarMedicamento(int id) async {
    final db = await database;
    await db.delete('historico_medicamentos', where: 'medicamentoId = ?', whereArgs: [id]);
    return await db.delete('medicamentos', where: 'id = ?', whereArgs: [id]);
  }

  // --- DIÁRIO ---
  Future<int> inserirRegistroDiario(RegistroDiario registro) async {
    final db = await database;
    return db.insert('diario', registro.toMap());
  }

  Future<List<RegistroDiario>> buscarRegistrosDiario() async {
    final db = await database;
    final registros = await db.query('diario', orderBy: 'data DESC, id DESC');
    return registros.map(RegistroDiario.fromMap).toList();
  }

  Future<int> atualizarRegistroDiario(RegistroDiario registro) async {
    final db = await database;
    return db.update('diario', registro.toMap(), where: 'id = ?', whereArgs: [registro.id]);
  }

  Future<int> deletarRegistroDiario(int id) async {
    final db = await database;
    return db.delete('diario', where: 'id = ?', whereArgs: [id]);
  }

  // --- HISTÓRICO DE CONSUMO ---
  Future<int> registrarDoseTomada(int medicamentoId, DateTime dataHora, String horario, bool tomado) async {
    final db = await database;
    final dataIso = dataHora.toIso8601String().split('T').first;
    final identificador = '$dataIso $horario';
    return db.insert('historico_medicamentos', {
      'medicamentoId': medicamentoId,
      'dataHora': identificador,
      'tomado': tomado ? 1 : 0,
    });
  }

  Future<List<Map<String, dynamic>>> buscarHistoricoDoses() async {
    final db = await database;
    return await db.query('historico_medicamentos', orderBy: 'dataHora DESC');
  }

  Future<void> removerDoseTomada(int medicamentoId, DateTime dataHora, String horario) async {
    final db = await database;
    final dataIso = dataHora.toIso8601String().split('T').first;
    final identificador = '$dataIso $horario';
    await db.delete(
      'historico_medicamentos',
      where: 'medicamentoId = ? AND dataHora = ?',
      whereArgs: [medicamentoId, identificador],
    );
  }

  // --- HISTÓRICO DA IA ---
  Future<int> salvarAnaliseIa({
    required int diarioId,
    required String dataAnalise,
    required String textoDiarioBase,
    required String respostaIa,
  }) async {
    final db = await database;
    return db.insert('historico_ia', {
      'diarioId': diarioId,
      'dataAnalise': dataAnalise,
      'textoDiarioBase': textoDiarioBase,
      'respostaIa': respostaIa,
    });
  }

  Future<List<Map<String, dynamic>>> buscarHistoricoIa() async {
    final db = await database;
    return db.query('historico_ia', orderBy: 'id DESC');
  }

  Future<int> deletarHistoricoIa(int id) async {
    final db = await database;
    return await db.delete('historico_ia', where: 'id = ?', whereArgs: [id]);
  }
}