import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/medicamento.dart';
import '../providers/medicamento_provider.dart';

class AdicionarMedicamentoScreen extends ConsumerStatefulWidget {
  final Medicamento? medicamentoParaEditar;
  const AdicionarMedicamentoScreen({super.key, this.medicamentoParaEditar});

  @override
  ConsumerState<AdicionarMedicamentoScreen> createState() =>
      _AdicionarMedicamentoScreenState();
}

class _AdicionarMedicamentoScreenState
    extends ConsumerState<AdicionarMedicamentoScreen> {
  final _nomeController = TextEditingController();
  final List<String> _todosOsDias = [
    'Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'
  ];
  final List<String> _diasSelecionados = [];
  final List<TimeOfDay> _horariosSelecionados = [];

  @override
  void initState() {
    super.initState();
    if (widget.medicamentoParaEditar != null) {
      final med = widget.medicamentoParaEditar!;
      _nomeController.text = med.nome;

      if (med.diasSemana == 'Todos os dias') {
        _diasSelecionados.addAll(_todosOsDias);
      } else {
        _diasSelecionados.addAll(med.diasSemana.split(', '));
      }

      final horas = med.horario.split(',');
      for (var h in horas) {
        final partes = h.trim().split(':');
        if (partes.length == 2) {
          _horariosSelecionados.add(
            TimeOfDay(hour: int.parse(partes[0]), minute: int.parse(partes[1])),
          );
        }
      }
    }
  }

  Future<void> _adicionarHorario() async {
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (hora != null) {
      setState(() {
        _horariosSelecionados.add(hora);
        _horariosSelecionados.sort((a, b) =>
            (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
      });
    }
  }

  void _salvar() {
    if (_nomeController.text.isEmpty ||
        _diasSelecionados.isEmpty ||
        _horariosSelecionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Preencha o nome, dias e ao menos um horário.')),
      );
      return;
    }

    _horariosSelecionados.sort((a, b) =>
        (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));

    final diasFormatados = _diasSelecionados.length == _todosOsDias.length
        ? 'Todos os dias'
        : _diasSelecionados.join(', ');

    final horariosFormatados = _horariosSelecionados
        .map((h) =>
            '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}')
        .join(', ');

    if (widget.medicamentoParaEditar == null) {
      ref.read(medicamentoProvider.notifier).adicionar(
            _nomeController.text,
            diasFormatados,
            horariosFormatados,
          );
    } else {
      ref.read(medicamentoProvider.notifier).atualizar(
            widget.medicamentoParaEditar!.id!,
            _nomeController.text,
            diasFormatados,
            horariosFormatados,
          );
    }
    Navigator.pop(context);
  }
  
  @override
  Widget build(BuildContext context) {
    final isEditando = widget.medicamentoParaEditar != null;
    return Scaffold(
      appBar: AppBar(
          title: Text(isEditando ? 'Editar Medicamento' : 'Adicionar Medicamento')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nomeController,
                decoration: const InputDecoration(
                  labelText: 'Nome do Medicamento',
                  prefixIcon: Icon(Icons.vaccines),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Dias de Uso:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: _todosOsDias.map((dia) {
                  final selecionado = _diasSelecionados.contains(dia);
                  return FilterChip(
                    label: Text(dia),
                    selected: selecionado,
                    onSelected: (bool isSelected) {
                      setState(() {
                        if (isSelected) {
                          _diasSelecionados.add(dia);
                        } else {
                          _diasSelecionados.remove(dia);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Horários de Notificação:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_alarm, color: Colors.blue),
                    onPressed: _adicionarHorario,
                  )
                ],
              ),
              Wrap(
                spacing: 8.0,
                children: _horariosSelecionados.map((horario) {
                  return Chip(
                    label: Text(horario.format(context)),
                    onDeleted: () {
                      setState(() {
                        _horariosSelecionados.remove(horario);
                      });
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              icon: Icon(isEditando ? Icons.update : Icons.save),
              label: Text(
                isEditando ? 'Atualizar Medicamento' : 'Salvar Medicamento',
                style: const TextStyle(fontSize: 16),
              ),
              onPressed: _salvar,
            ),
          ),
        ),
      ),
    );
  }
}