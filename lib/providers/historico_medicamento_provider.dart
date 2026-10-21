import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/db_helper.dart';

class HistoricoDose {
  final int? id;
  final int medicamentoId;
  final String identificadorDose; // Exemplo: "2026-03-29 08:00"
  final bool tomado;

  HistoricoDose({
    this.id,
    required this.medicamentoId,
    required this.identificadorDose,
    required this.tomado,
  });

  factory HistoricoDose.fromMap(Map<String, dynamic> map) {
    return HistoricoDose(
      id: map['id'],
      medicamentoId: map['medicamentoId'],
      identificadorDose: map['dataHora'],
      tomado: map['tomado'] == 1,
    );
  }
}

class HistoricoNotifier extends Notifier<List<HistoricoDose>> {
  final _dbHelper = DatabaseHelper();

  @override
  List<HistoricoDose> build() {
    carregarHistorico();
    return [];
  }

  Future<void> carregarHistorico() async {
    final dados = await _dbHelper.buscarHistoricoDoses();
    state = dados.map((map) => HistoricoDose.fromMap(map)).toList();
  }

  Future<void> alternarDose({
    required int medicamentoId,
    required DateTime data,
    required String horario,
    required bool estaTomado,
  }) async {
    if (estaTomado) {
      await _dbHelper.removerDoseTomada(medicamentoId, data, horario);
    } else {
      await _dbHelper.registrarDoseTomada(medicamentoId, data, horario, true);
    }
    await carregarHistorico();
  }
}

final historicoProvider =
    NotifierProvider<HistoricoNotifier, List<HistoricoDose>>(HistoricoNotifier.new);