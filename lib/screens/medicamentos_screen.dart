import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../providers/medicamento_provider.dart';
import '../providers/historico_medicamento_provider.dart';
import '../services/notification_service.dart';
import 'adicionar_medicamento_screen.dart';
import 'calendario_medicamentos_screen.dart';

class MedicamentosScreen extends ConsumerStatefulWidget {
  const MedicamentosScreen({super.key});

  @override
  ConsumerState<MedicamentosScreen> createState() => _MedicamentosScreenState();
}

class _MedicamentosScreenState extends ConsumerState<MedicamentosScreen>
    with WidgetsBindingObserver {
  bool _permissoesConcedidas = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _verificarPermissoes();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _verificarPermissoes();
    }
  }

  Future<void> _verificarPermissoes() async {
    final concedidas =
        await NotificationService.instance.verificarPermissoesConcedidas();
    if (mounted) {
      setState(() {
        _permissoesConcedidas = concedidas;
      });
    }
  }

  Future<void> _solicitarOuAbrirConfiguracoes() async {
    final ativou = await NotificationService.instance.solicitarPermissoes();
    if (!ativou) {
      await openAppSettings();
    }
    _verificarPermissoes();
  }

  @override
  Widget build(BuildContext context) {
    final listaMedicamentos = ref.watch(medicamentoProvider);
    final historico = ref.watch(historicoProvider);
    final hojeIso = DateTime.now().toIso8601String().split('T').first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicamentos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month, size: 28),
            tooltip: 'Calendário de Registro',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CalendarioMedicamentosScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (!_permissoesConcedidas)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16.0),
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade400),
              ),
              child: Row(
                children: [
                  Icon(Icons.notifications_off_outlined,
                      color: Colors.amber.shade900, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Notificações Desativadas',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Ative as permissões para receber alertas nos horários dos seus remédios.',
                          style: TextStyle(fontSize: 12, color: Colors.black87),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _solicitarOuAbrirConfiguracoes,
                    child: const Text('ATIVAR',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

          Expanded(
            child: listaMedicamentos.isEmpty
                ? const Center(child: Text('Nenhum medicamento cadastrado.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16.0),
                    itemCount: listaMedicamentos.length,
                    itemBuilder: (context, index) {
                      final med = listaMedicamentos[index];

                      final listaHorarios = med.horario
                          .split(',')
                          .map((h) => h.trim())
                          .where((h) => h.isNotEmpty)
                          .toList();

                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.medication,
                                    size: 40, color: Colors.blue),
                                title: Text(med.nome,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(Icons.calendar_today,
                                            size: 16, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Expanded(child: Text(med.diasSemana)),
                                      ],
                                    ),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Colors.blue),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                AdicionarMedicamentoScreen(
                                                    medicamentoParaEditar: med),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: const Text(
                                                'Excluir Medicamento'),
                                            content: Text(
                                                'Deseja realmente excluir "${med.nome}"?'),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx),
                                                child: const Text('Cancelar'),
                                              ),
                                              TextButton(
                                                onPressed: () {
                                                  ref
                                                      .read(medicamentoProvider
                                                          .notifier)
                                                      .deletar(med.id!);
                                                  Navigator.pop(ctx);
                                                },
                                                child: const Text('Excluir',
                                                    style: TextStyle(
                                                        color: Colors.red)),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(),
                              Row(
                                children: const [
                                  Icon(Icons.touch_app_outlined,
                                      size: 16, color: Colors.blue),
                                  SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Toque no horário para confirmar que tomou a dose:',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8.0,
                                runSpacing: 8.0,
                                children: listaHorarios.map((horario) {
                                  final identificadorDose = '$hojeIso $horario';
                                  final jaTomou = historico.any((h) =>
                                      h.medicamentoId == med.id &&
                                      h.identificadorDose == identificadorDose &&
                                      h.tomado);

                                  return FilterChip(
                                    avatar: Icon(
                                      jaTomou
                                          ? Icons.check_circle
                                          : Icons.access_time,
                                      color: jaTomou ? Colors.white : Colors.blue,
                                    ),
                                    label: Text(
                                      jaTomou ? '$horario (Tomado)' : horario,
                                      style: TextStyle(
                                        color: jaTomou
                                            ? Colors.white
                                            : Colors.black87,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    selected: jaTomou,
                                    selectedColor: Colors.green,
                                    checkmarkColor: Colors.white,
                                    onSelected: (_) async {
                                      if (med.id != null) {
                                        await ref
                                            .read(historicoProvider.notifier)
                                            .alternarDose(
                                              medicamentoId: med.id!,
                                              data: DateTime.now(),
                                              horario: horario,
                                              estaTomado: jaTomou,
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
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text(
                'Adicionar Medicamento',
                style: TextStyle(fontSize: 16),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) =>
                          const AdicionarMedicamentoScreen()),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}