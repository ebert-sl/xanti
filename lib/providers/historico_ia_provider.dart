import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/db_helper.dart';

class ItemHistoricoIa {
  final int? id;
  final int diarioId;
  final String dataAnalise;
  final String textoDiarioBase;
  final String respostaIa;

  ItemHistoricoIa({
    this.id,
    required this.diarioId,
    required this.dataAnalise,
    required this.textoDiarioBase,
    required this.respostaIa,
  });

  factory ItemHistoricoIa.fromMap(Map<String, dynamic> map) {
    return ItemHistoricoIa(
      id: map['id'],
      diarioId: map['diarioId'],
      dataAnalise: map['dataAnalise'],
      textoDiarioBase: map['textoDiarioBase'],
      respostaIa: map['respostaIa'],
    );
  }
}

class HistoricoIaNotifier extends Notifier<List<ItemHistoricoIa>> {
  final _dbHelper = DatabaseHelper();

  @override
  List<ItemHistoricoIa> build() {
    carregarHistorico();
    return [];
  }

  Future<void> carregarHistorico() async {
    final dados = await _dbHelper.buscarHistoricoIa();
    state = dados.map((map) => ItemHistoricoIa.fromMap(map)).toList();
  }

  Future<void> salvarAnalise({
    required int diarioId,
    required String textoDiarioBase,
    required String respostaIa,
  }) async {
    final dataHoje = DateTime.now().toIso8601String().split('T').first;
    await _dbHelper.salvarAnaliseIa(
      diarioId: diarioId,
      dataAnalise: dataHoje,
      textoDiarioBase: textoDiarioBase,
      respostaIa: respostaIa,
    );
    await carregarHistorico();
  }

  Future<void> deletarAnalise(int id) async {
    await _dbHelper.deletarHistoricoIa(id);
    await carregarHistorico();
  }
}

final historicoIaProvider =
    NotifierProvider<HistoricoIaNotifier, List<ItemHistoricoIa>>(
        HistoricoIaNotifier.new);