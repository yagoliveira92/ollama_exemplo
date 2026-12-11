import 'dart:convert';
import '../../domain/contracts/i_agent_provider.dart';
import '../../domain/models/agent_result.dart';
import '../../domain/models/incident_analysis.dart';
import '../services/mediapipe_llm_service.dart';
import '../services/model_manager_service.dart';

/// Provedor On-Device baseado na Google MediaPipe LLM Inference API executando Gemma 2B.
class MediaPipeOnDeviceProvider implements IAgentProvider {
  final MediaPipeLlmService llmService;
  final ModelManagerService modelManager;
  final String modelName;

  MediaPipeOnDeviceProvider({
    MediaPipeLlmService? llmService,
    ModelManagerService? modelManager,
    this.modelName = ModelManagerService.defaultGemmaModelName,
  })  : llmService = llmService ?? MediaPipeLlmService(),
        modelManager = modelManager ?? ModelManagerService();

  @override
  String get providerName => 'ON-DEVICE: FlutterEdgeAI (Gemma 2B)';

  /// Garante que o modelo está carregado na VRAM/NPU
  Future<bool> ensureInitialized() async {
    if (llmService.isReady) return true;

    final path = await modelManager.getModelPath(filename: modelName);
    return await llmService.initialize(
      modelPath: path,
      maxTokens: 1024,
      temperature: 0.2, // Baixa temperatura para extração determinística
      topK: 40,
    );
  }

  @override
  Future<AgentExecutionResult> processIncident(String rawText) async {
    final stopwatch = Stopwatch()..start();

    // 1. Garante que o modelo está inicializado
    final isReady = await ensureInitialized();
    if (!isReady) {
      throw StateError(
        'Modelo On-Device não pôde ser carregado. '
        'Verifique se o arquivo "$modelName" está disponível no armazenamento local. '
        'Detalhes: ${llmService.lastError ?? "Erro desconhecido"}',
      );
    }

    // =========================================================================
    // [WORKSHOP - PARTE 3.2] DISPARAR INFERÊNCIA E MONTAR RESULTADO
    // =========================================================================
    // 2. Monta o prompt formatado com as tags oficiais do Gemma 2 Instruct
    // ignore: unused_local_variable
    final formattedPrompt = _buildGemmaPrompt(rawText);

    try {
      // TODO: [WORKSHOP - PARTE 3.2] Executar a inferência e tratar a resposta estruturada
      // 1. Invocar a geração nativa e parar o cronômetro:
      // final rawOutput = await llmService.generateResponse(formattedPrompt);
      // stopwatch.stop();
      //
      // 2. Fazer o parse do JSON estruturado usando _cleanAndParseJson e IncidentAnalysis.fromJson:
      // final parsedJson = _cleanAndParseJson(rawOutput);
      // final analysis = IncidentAnalysis.fromJson(parsedJson);
      //
      // 3. Retornar o AgentExecutionResult com analysis, providerName, routeTarget: RouteTarget.localOllama,
      //    latencyMs: stopwatch.elapsedMilliseconds, costUsd: 0.00, isCacheHit: false,
      //    privacyReport: PrivacyReport.clean(rawText), routeReason e rawJson: rawOutput.

      stopwatch.stop();
      return AgentExecutionResult(
        analysis: const IncidentAnalysis(
          incidentType: 'Workshop - Parte 3.2',
          severity: IncidentSeverity.baixa,
          recommendedAction: 'Complete o TODO [WORKSHOP - PARTE 3.2] em MediaPipeOnDeviceProvider.processIncident.',
          executionTasks: ['Chamar llmService.generateResponse(formattedPrompt)', 'Fazer parse com _cleanAndParseJson e IncidentAnalysis.fromJson'],
          summary: 'Inferência On-Device aguardando implementação (TODO 3.2).',
        ),
        providerName: providerName,
        routeTarget: RouteTarget.localOllama,
        latencyMs: stopwatch.elapsedMilliseconds,
        costUsd: 0.00,
        isCacheHit: false,
        privacyReport: PrivacyReport.clean(rawText),
        routeReason: 'Placeholder do Workshop: complete o TODO 3.2',
        rawJson: '{}',
      );
    } catch (e) {
      stopwatch.stop();
      rethrow;
    }
  }

  /// =========================================================================
  /// [WORKSHOP - PARTE 3.1] PROMPT ENGINEERING PARA MODELOS NA BORDA
  /// =========================================================================
  /// Constrói o prompt com o template padrão do Gemma 2 (`<start_of_turn>` / `<end_of_turn>`)
  /// Modelos leves de Edge AI necessitam de instruções e limites de formato claros (JSON estrito).
  String _buildGemmaPrompt(String incidentText) {
    // TODO: [WORKSHOP - PARTE 3.1] Escrever o template de prompt do Gemma
    // Dica de formato:
    // '''<start_of_turn>user
    // Você é um Engenheiro de Confiabilidade de Sistemas (SRE) especializado em triagem de incidentes.
    // Retorne EXCLUSIVAMENTE um JSON válido com: incident_type, severity, recommended_action, execution_tasks, summary.
    // Incidente: $incidentText<end_of_turn>
    // <start_of_turn>model
    // '''
    return incidentText;
  }

  /// Limpa e extrai JSON de eventuais blocos de código markdown ou texto livre
  // ignore: unused_element
  Map<String, dynamic> _cleanAndParseJson(String raw) {
    String cleaned = raw.trim();

    // Remove tags de turn do Gemma caso o modelo as repita
    cleaned = cleaned
        .replaceAll('<start_of_turn>model', '')
        .replaceAll('<end_of_turn>', '')
        .trim();

    // Se estiver envelopado em markdown ```json ... ```
    if (cleaned.startsWith('```json')) {
      cleaned = cleaned.substring(7);
    } else if (cleaned.startsWith('```')) {
      cleaned = cleaned.substring(3);
    }

    if (cleaned.endsWith('```')) {
      cleaned = cleaned.substring(0, cleaned.length - 3);
    }

    cleaned = cleaned.trim();

    // Busca pelo primeiro '{' e último '}'
    final startIdx = cleaned.indexOf('{');
    final endIdx = cleaned.lastIndexOf('}');

    if (startIdx != -1 && endIdx != -1 && endIdx > startIdx) {
      cleaned = cleaned.substring(startIdx, endIdx + 1);
    }

    try {
      return jsonDecode(cleaned) as Map<String, dynamic>;
    } catch (_) {
      // Fallback resiliente
      return {
        'incident_type': 'Diagnóstico Edge Gemma 2B',
        'severity': 'Média',
        'recommended_action':
            'Processado com sucesso pelo modelo On-Device. Resposta original: $cleaned',
        'execution_tasks': [
          'Verificar telemetria do dispositivo',
          'Validar resposta estruturada gerada pelo Gemma',
          'Confirmar conformidade de privacidade'
        ],
        'summary': 'Incidente avaliado localmente via Google MediaPipe GenAI.',
      };
    }
  }
}
