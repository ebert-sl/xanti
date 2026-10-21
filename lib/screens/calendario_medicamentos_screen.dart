import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/medicamento_provider.dart';
import '../providers/historico_medicamento_provider.dart';

class CalendarioMedicamentosScreen extends ConsumerStatefulWidget {
  const CalendarioMedicamentosScreen({super.key});

  @override
  ConsumerState<CalendarioMedicamentosScreen> createState() =>
      _CalendarioMedicamentosScreenState();
}

class _CalendarioMedicamentosScreenState
    extends ConsumerState<CalendarioMedicamentosScreen> {
  DateTime _diaSelecionado = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final medicamentos = ref.watch(medicamentoProvider);
    final historico = ref.watch(historicoProvider);

    final dataIso = _diaSelecionado.toIso8601String().split('T').first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendário de Doses'),
      ),
      body: Column(
        children: [
          CalendarDatePicker(
            initialDate: _diaSelecionado,
            firstDate: DateTime(2023),
            lastDate: DateTime.now(),
            onDateChanged: (data) {
              setState(() {
                _diaSelecionado = data;
              });
            },
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Medicamentos em ${dataIso.split('-').reversed.join('/')}:',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: medicamentos.isEmpty
                ? const Center(child: Text('Nenhum medicamento cadastrado.'))
                : ListView.builder(
                    itemCount: medicamentos.length,
                    itemBuilder: (context, index) {
                      final med = medicamentos[index];
                      final listaHorarios = med.horario
                          .split(',')
                          .map((h) => h.trim())
                          .where((h) => h.isNotEmpty)
                          .toList();

                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(med.nome,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8.0,
                                children: listaHorarios.map((horario) {
                                  final identificadorDose = '$dataIso $horario';
                                  final tomado = historico.any((h) =>
                                      h.medicamentoId == med.id &&
                                      h.identificadorDose == identificadorDose &&
                                      h.tomado);

                                  return FilterChip(
                                    label: Text(
                                      tomado ? '$horario (Tomado)' : horario,
                                    ),
                                    selected: tomado,
                                    selectedColor: Colors.green,
                                    checkmarkColor: Colors.white,
                                    labelStyle: TextStyle(
                                      color: tomado ? Colors.white : Colors.black87,
                                    ),
                                    onSelected: (_) async {
                                      if (med.id != null) {
                                        await ref
                                            .read(historicoProvider.notifier)
                                            .alternarDose(
                                              medicamentoId: med.id!,
                                              data: _diaSelecionado,
                                              horario: horario,
                                              estaTomado: tomado,
                                            );
                                      }
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}