import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../providers/diario_provider.dart';
import '../providers/historico_ia_provider.dart';
import '../services/ia_service.dart';

class AnaliseIAScreen extends ConsumerStatefulWidget {
  const AnaliseIAScreen({super.key});

  @override
  ConsumerState<AnaliseIAScreen> createState() => _AnaliseIAScreenState();
}

class _AnaliseIAScreenState extends ConsumerState<AnaliseIAScreen> {
  final IaService _iaService = IaService();
  bool _isLoading = false;

  Future<void> _gerarAnalise() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await ref.read(diarioProvider.notifier).carregarRegistros();
      final todosRegistros = ref.read(diarioProvider);

      if (todosRegistros.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não há registros no seu diário para analisar.'),
            ),
          );
        }
        return;
      }

      final ultimoRegistro = todosRegistros.first;
      final historico = ref.read(historicoIaProvider);

      final jaFoiAnalisado = historico.any((h) =>
          h.diarioId == ultimoRegistro.id &&
          h.textoDiarioBase == ultimoRegistro.anotacao &&
          !h.respostaIa.contains("Não foi possível conectar"));

      if (jaFoiAnalisado) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Este registro do diário já possui uma análise salva. Se desejar refazer, exclua a análise atual abaixo.',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        }
        return;
      }

      final resultado = await _iaService.analisarDiario(ultimoRegistro);

      if (ultimoRegistro.id != null) {
        await ref.read(historicoIaProvider.notifier).salvarAnalise(
              diarioId: ultimoRegistro.id!,
              textoDiarioBase: ultimoRegistro.anotacao,
              respostaIa: resultado,
            );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Sem conexão com a internet ou erro no servidor. Verifique sua rede e tente novamente.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final historicoIa = ref.watch(historicoIaProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conselheiro Virtual (IA)'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Gere reflexões baseadas no seu último registro.',
              style: TextStyle(fontSize: 15, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined,
                      color: Colors.blue.shade700, size: 22),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'O texto do seu último registro será enviado anonimamente para os servidores do Google/IA para gerar a análise, mas não será salvo por eles.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.auto_awesome),
              label: const Text(
                'Analisar Último Registro',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isLoading ? null : _gerarAnalise,
            ),
            const SizedBox(height: 16),
            const Text(
              'Histórico de Análises',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : historicoIa.isEmpty
                      ? const Center(
                          child: Text(
                            'Nenhuma análise gerada ainda.\nToque no botão acima para começar.',
                            style:
                                TextStyle(fontSize: 14, color: Colors.black54),
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.builder(
                          itemCount: historicoIa.length,
                          itemBuilder: (context, index) {
                            final item = historicoIa[index];
                            final dataFormatada = item.dataAnalise
                                .split('-')
                                .reversed
                                .join('/');

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: Colors.grey.shade300),
                              ),
                              color: Colors.white,
                              child: ExpansionTile(
                                leading: const Icon(Icons.psychology,
                                    color: Colors.blue, size: 32),
                                title: Text(
                                  'Análise em $dataFormatada',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                subtitle: Text(
                                  'Baseado no registro: "${item.textoDiarioBase}"',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text(
                                              'Resposta do Conselheiro:',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black54,
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.delete,
                                                  color: Colors.red),
                                              tooltip: 'Excluir Análise',
                                              onPressed: () async {
                                                final confirmar =
                                                    await showDialog<bool>(
                                                  context: context,
                                                  builder: (ctx) => AlertDialog(
                                                    title: const Text(
                                                        'Excluir Análise'),
                                                    content: const Text(
                                                        'Deseja realmente remover esta resposta do histórico?'),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                                ctx, false),
                                                        child: const Text(
                                                            'Cancelar'),
                                                      ),
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                                ctx, true),
                                                        child: const Text(
                                                            'Excluir',
                                                            style: TextStyle(
                                                                color: Colors
                                                                    .red)),
                                                      ),
                                                    ],
                                                  ),
                                                );

                                                if (confirmar == true &&
                                                    item.id != null) {
                                                  await ref
                                                      .read(historicoIaProvider
                                                          .notifier)
                                                      .deletarAnalise(item.id!);
                                                }
                                              },
                                            ),
                                          ],
                                        ),
                                        const Divider(),
                                        MarkdownBody(
                                          data: item.respostaIa,
                                          styleSheet: MarkdownStyleSheet(
                                            p: const TextStyle(
                                                fontSize: 14,
                                                height: 1.5,
                                                color: Colors.black87),
                                            h1: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.blue),
                                            h2: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.blue),
                                            listBullet: const TextStyle(
                                                fontSize: 14,
                                                color: Colors.blue),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}