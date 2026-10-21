import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/medicamentos_screen.dart';
import 'screens/diario_screen.dart';
import 'screens/analise_ia_screen.dart';
import 'services/notification_service.dart';
import 'providers/historico_medicamento_provider.dart';

class IndiceNavegacaoNotifier extends Notifier<int> {
  @override
  int build() {
    return 0;
  }

  void alterarAba(int novoIndice) {
    state = novoIndice;
  }
}

final indiceNavegacaoProvider =
    NotifierProvider<IndiceNavegacaoNotifier, int>(() {
  return IndiceNavegacaoNotifier();
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.initialize();
  await dotenv.load(fileName: ".env");
  runApp(const ProviderScope(child: XantiApp()));
}

class XantiApp extends StatelessWidget {
  const XantiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Xanti',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('pt', 'BR'),
      ],
      locale: const Locale('pt', 'BR'),

      home: const NavegacaoPrincipal(),
    );
  }
}

class NavegacaoPrincipal extends ConsumerStatefulWidget {
  const NavegacaoPrincipal({super.key});

  @override
  ConsumerState<NavegacaoPrincipal> createState() => _NavegacaoPrincipalState();
}

class _NavegacaoPrincipalState extends ConsumerState<NavegacaoPrincipal> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(historicoProvider.notifier).carregarHistorico();
    });
  }

  @override
  Widget build(BuildContext context) {
    final indiceAtual = ref.watch(indiceNavegacaoProvider);
    final telas = const [
      MedicamentosScreen(),
      DiarioScreen(),
      AnaliseIAScreen(),
    ];
    return Scaffold(
      body: telas[indiceAtual],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: indiceAtual,
        onTap: (index) {
          ref.read(indiceNavegacaoProvider.notifier).alterarAba(index);
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.medication),
            label: 'Medicamentos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: 'Diário',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: 'Análise IA',
          ),
        ],
      ),
    );
  }
}