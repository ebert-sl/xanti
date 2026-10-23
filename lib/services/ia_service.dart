import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/registro_diario.dart';

class IaService {
  Future<String> analisarDiario(RegistroDiario registro) async {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    
    if (apiKey == null || apiKey.isEmpty) {
      return "Erro: Chave da API não configurada.";
    }

    final instrucaoSistema = Content.system(
      'Você é um assistente virtual empático, acolhedor e focado no bem-estar. '
      'Sua função é ler o ÚLTIMO registro de diário do usuário e oferecer uma reflexão gentil '
      'e 3 dicas práticas para melhorar o próximo dia. '
      'REGRAS ÉTICAS ABSOLUTAS: '
      '1. NUNCA forneça diagnósticos médicos, psicológicos ou psiquiátricos. '
      '2. Se notar sinais de sofrimento extremo, sugira gentilmente que o usuário procure apoio profissional (terapia ou médicos). '
      '3. Use um tom encorajador, não julgador e valide os sentimentos do usuário. '
      '4. Seja conciso, usando tópicos para facilitar a leitura.'
    );

    String textoDiario = "Data: ${registro.data} - Relato: ${registro.anotacao}";
    final prompt = 'Aqui está meu último registro do diário. Por favor, analise e me dê dicas para o meu próximo dia:\n\n$textoDiario';

    final modelosDisponiveis = [
      'gemini-flash-latest',
      'gemini-flash-lite-latest',
      'gemini-3.8-flash',
      'gemini-3.6-flash',
      'gemini-3.5-flash-lite'
    ];

    String? ultimoErro;

    for (String nomeModelo in modelosDisponiveis) {
      try {
        final model = GenerativeModel(
          model: nomeModelo,
          apiKey: apiKey,
          systemInstruction: instrucaoSistema,
        );

        final response = await model.generateContent([Content.text(prompt)]);
        
        if (response.text != null && response.text!.isNotEmpty) {
          return response.text!;
        }
      } catch (e) {
        ultimoErro = e.toString();
      }
    }

    return "Não foi possível conectar aos servidores da IA.\n\nDetalhe técnico: $ultimoErro";
  }
}