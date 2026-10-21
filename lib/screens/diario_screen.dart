import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/diario_provider.dart';
import '../services/notification_service.dart';
import 'adicionar_diario_screen.dart';

class DiarioScreen extends ConsumerStatefulWidget {
  const DiarioScreen({super.key});

  @override
  ConsumerState<DiarioScreen> createState() => _DiarioScreenState();
}

class _DiarioScreenState extends ConsumerState<DiarioScreen> {
  static const _niveis = [
    'Não ansioso',
    'Levemente ansioso',
    'Ansioso',
    'Muito ansioso',
    'Extremamente ansioso',
  ];

  Future<void> _abrirConfiguracaoLembrete() async {
    final config = await NotificationService.instance.obterConfigLembreteDiario();
    bool lembreteAtivo = config['ativo'];
    TimeOfDay horarioSelecionado = TimeOfDay(
      hour: config['hora'],
      minute: config['minuto'],
    );

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.alarm, color: Colors.blue),
                  SizedBox(width: 8),
                  Text('Lembrete Diário'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    title: const Text('Ativar Lembrete'),
                    subtitle: Text(
                      lembreteAtivo
                          ? 'Notificação diária ligada'
                          : 'Notificação diária desligada',
                    ),
                    value: lembreteAtivo,
                    onChanged: (val) async {
                      setDialogState(() {
                        lembreteAtivo = val;
                      });
                      if (val) {
                        await NotificationService.instance.agendarLembreteDiario(
                          horarioSelecionado.hour,
                          horarioSelecionado.minute,
                        );
                      } else {
                        await NotificationService.instance.cancelLembreteDiario();
                      }
                    },
                  ),
                  if (lembreteAtivo) ...[
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.access_time),
                      title: const Text('Horário da Notificação'),
                      trailing: Text(
                        horarioSelecionado.format(context),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.blue,
                        ),
                      ),
                      onTap: () async {
                        final novoHorario = await showTimePicker(
                          context: context,
                          initialTime: horarioSelecionado,
                        );
                        if (novoHorario != null) {
                          setDialogState(() {
                            horarioSelecionado = novoHorario;
                          });
                          await NotificationService.instance.agendarLembreteDiario(
                            novoHorario.hour,
                            novoHorario.minute,
                          );
                        }
                      },
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Concluído'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final registros = ref.watch(diarioProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diário'),
        actions: [
          IconButton(
            icon: const Icon(Icons.alarm),
            tooltip: 'Configurar Lembrete Diário',
            onPressed: _abrirConfiguracaoLembrete,
          ),
        ],
      ),
      body: registros.isEmpty
          ? const Center(child: Text('Nenhum registro no diário ainda.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: registros.length,
              itemBuilder: (context, index) {
                final registro = registros[index];
                final data = DateTime.parse(registro.data);
                final nivel = registro.nivelAnsiedade.clamp(1, 5);
                final cor = nivel <= 2
                    ? Colors.green
                    : nivel <= 3
                        ? Colors.orange
                        : Colors.red;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    titleAlignment: ListTileTitleAlignment.center,
                    leading: const Icon(Icons.menu_book_outlined,
                        size: 40, color: Colors.blue),
                    title: Text(
                        '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_niveis[nivel - 1],
                            style: TextStyle(
                                color: cor, fontWeight: FontWeight.w600)),
                        if (registro.anotacao.isEmpty)
                          const Text('Sem anotações')
                        else
                          Text(registro.anotacao,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                      ],
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AdicionarDiarioScreen(
                                registroParaEditar: registro,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            final confirmar = await showDialog<bool>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: const Text('Excluir registro'),
                                content: const Text(
                                    'Deseja realmente excluir este registro do diário?'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, false),
                                    child: const Text('Cancelar'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, true),
                                    child: const Text('Excluir',
                                        style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            );
                            if (confirmar == true) {
                              await ref
                                  .read(diarioProvider.notifier)
                                  .deletar(registro.id!);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdicionarDiarioScreen(),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar registro',
                  style: TextStyle(fontSize: 16)),
            ),
          ),
        ),
      ),
    );
  }
}