import 'dart:convert';

import '../models/exercicio.dart';
import '../models/ficha_treino.dart';
import 'preferences_service.dart';

/// Snapshot serializável da sessão de treino em andamento para recuperação após fechamento do app.
class TreinoRascunho {
  final DateTime dataSessao;
  final bool horaSessaoEditadaManualmente;
  final String? nomeTreino;
  final String? notaSessao;
  final DateTime? inicioTreino;
  final bool treinoPausado;
  final DateTime? inicioPausaAtual;
  final int tempoPausadoTotalMs;
  final int descansoTotalSegundos;
  final Exercicio? exercicioAtual;
  final List<Exercicio> supersetParceiros;
  final List<Exercicio> exerciciosConcluidosHoje;
  final List<FichaExercicioItem> exerciciosFichaPendentes;

  const TreinoRascunho({
    required this.dataSessao,
    required this.horaSessaoEditadaManualmente,
    this.nomeTreino,
    this.notaSessao,
    this.inicioTreino,
    required this.treinoPausado,
    this.inicioPausaAtual,
    required this.tempoPausadoTotalMs,
    required this.descansoTotalSegundos,
    this.exercicioAtual,
    this.supersetParceiros = const [],
    required this.exerciciosConcluidosHoje,
    required this.exerciciosFichaPendentes,
  });

  bool get temConteudoAtivo =>
      inicioTreino != null ||
      exercicioAtual != null ||
      exerciciosConcluidosHoje.isNotEmpty ||
      exerciciosFichaPendentes.isNotEmpty;

  Map<String, dynamic> toJson() {
    return {
      'dataSessao': dataSessao.toIso8601String(),
      'horaSessaoEditadaManualmente': horaSessaoEditadaManualmente,
      if (nomeTreino != null) 'nomeTreino': nomeTreino,
      if (notaSessao != null) 'notaSessao': notaSessao,
      if (inicioTreino != null) 'inicioTreino': inicioTreino!.toIso8601String(),
      'treinoPausado': treinoPausado,
      if (inicioPausaAtual != null)
        'inicioPausaAtual': inicioPausaAtual!.toIso8601String(),
      'tempoPausadoTotalMs': tempoPausadoTotalMs,
      'descansoTotalSegundos': descansoTotalSegundos,
      if (exercicioAtual != null) 'exercicioAtual': exercicioAtual!.toJson(),
      if (supersetParceiros.isNotEmpty)
        'supersetParceiros': supersetParceiros.map((e) => e.toJson()).toList(),
      'exerciciosConcluidosHoje':
          exerciciosConcluidosHoje.map((e) => e.toJson()).toList(),
      'exerciciosFichaPendentes':
          exerciciosFichaPendentes.map((e) => e.toJson()).toList(),
    };
  }

  factory TreinoRascunho.fromJson(Map<String, dynamic> json) {
    final concluidosRaw =
        (json['exerciciosConcluidosHoje'] as List<dynamic>?) ?? const [];
    final pendentesRaw =
        (json['exerciciosFichaPendentes'] as List<dynamic>?) ?? const [];
    final parceirosRaw =
        (json['supersetParceiros'] as List<dynamic>?) ?? const [];
    final atualRaw = json['exercicioAtual'] as Map<String, dynamic>?;

    return TreinoRascunho(
      dataSessao: DateTime.tryParse(json['dataSessao'] as String? ?? '') ??
          DateTime.now(),
      horaSessaoEditadaManualmente:
          (json['horaSessaoEditadaManualmente'] as bool?) ?? false,
      nomeTreino: json['nomeTreino'] as String?,
      notaSessao: json['notaSessao'] as String?,
      inicioTreino: json['inicioTreino'] != null
          ? DateTime.tryParse(json['inicioTreino'] as String)
          : null,
      treinoPausado: (json['treinoPausado'] as bool?) ?? false,
      inicioPausaAtual: json['inicioPausaAtual'] != null
          ? DateTime.tryParse(json['inicioPausaAtual'] as String)
          : null,
      tempoPausadoTotalMs:
          (json['tempoPausadoTotalMs'] as num?)?.toInt() ?? 0,
      descansoTotalSegundos:
          (json['descansoTotalSegundos'] as num?)?.toInt() ?? 0,
      exercicioAtual: atualRaw != null ? Exercicio.fromJson(atualRaw) : null,
      supersetParceiros: parceirosRaw
          .whereType<Map<String, dynamic>>()
          .map(Exercicio.fromJson)
          .toList(),
      exerciciosConcluidosHoje: concluidosRaw
          .whereType<Map<String, dynamic>>()
          .map(Exercicio.fromJson)
          .toList(),
      exerciciosFichaPendentes: pendentesRaw
          .whereType<Map<String, dynamic>>()
          .map(FichaExercicioItem.fromJson)
          .toList(),
    );
  }
}

/// Serviço leve de auto-save e restauração do treino em andamento (Crash / Kill Recovery).
class TreinoRascunhoService {
  final PreferencesService _preferencesService;

  TreinoRascunhoService({PreferencesService? preferencesService})
      : _preferencesService = preferencesService ?? PreferencesService();

  Future<void> salvarRascunho(TreinoRascunho rascunho) async {
    try {
      if (!rascunho.temConteudoAtivo) {
        await limparRascunho();
        return;
      }
      await _preferencesService.salvarString(
        PreferencesService.keyTreinoRascunho,
        jsonEncode(rascunho.toJson()),
      );
    } catch (_) {}
  }

  Future<TreinoRascunho?> carregarRascunho() async {
    try {
      final raw = await _preferencesService.lerString(
        PreferencesService.keyTreinoRascunho,
      );
      if (raw == null || raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final rascunho = TreinoRascunho.fromJson(decoded);
      return rascunho.temConteudoAtivo ? rascunho : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> limparRascunho() async {
    try {
      await _preferencesService.remover(PreferencesService.keyTreinoRascunho);
    } catch (_) {}
  }
}
