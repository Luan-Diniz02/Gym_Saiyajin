import 'exercicio.dart';
import 'serie.dart';

/// Entidade de domínio para Recorde Pessoal (PR) de um exercício.
class RecordePessoal {
  final String exercicioNome;
  final String grupo;
  final TipoMetricaExercicio tipoMetrica;
  final double cargaMaxima;
  final int repsCargaMaxima;
  final double umRepMaxEstimado;
  final double peso1RM;
  final int reps1RM;
  final int duracaoMaximaSegundos;
  final double pesoDuracaoMaxima;
  final DateTime? dataRecorde;
  final int? sessaoId;

  const RecordePessoal({
    required this.exercicioNome,
    required this.grupo,
    this.tipoMetrica = TipoMetricaExercicio.pesoReps,
    required this.cargaMaxima,
    required this.repsCargaMaxima,
    required this.umRepMaxEstimado,
    required this.peso1RM,
    required this.reps1RM,
    this.duracaoMaximaSegundos = 0,
    this.pesoDuracaoMaxima = 0.0,
    this.dataRecorde,
    this.sessaoId,
  });

  /// Calcula o 1RM estimado através da fórmula refinada de Epley.
  ///
  /// Para 1 repetição, o 1RM real é 100% da carga levantada.
  /// Para > 1 repetições, aplica-se peso * (1 + reps/30), com teto
  /// de segurança em 15 reps para evitar extrapolações distorcidas.
  static double calcular1RM(double peso, int reps) {
    if (peso <= 0 || reps <= 0) return 0.0;
    if (reps == 1) return peso;

    final repsLimitadas = reps > 15 ? 15 : reps;
    final valor = peso * (1.0 + (repsLimitadas / 30.0));
    // Arredonda para 1 casa decimal
    return (valor * 10).round() / 10.0;
  }

  /// Formata peso para exibição limpa (ex: '100' ou '102.5')
  static String formatarPeso(double peso) {
    if (peso % 1 == 0) {
      return peso.toInt().toString();
    }
    return peso.toStringAsFixed(1);
  }

  /// Verifica se uma combinação de peso e reps supera uma carga base (peso maior ou mesmo peso com mais reps).
  static bool bateuCarga({
    required double peso,
    required int reps,
    required double baseCarga,
    required int baseReps,
  }) {
    if (peso <= 0 || reps <= 0) return false;
    return peso > baseCarga || (peso == baseCarga && reps > baseReps);
  }

  /// Verifica se uma combinação de peso e reps supera um 1RM estimado base.
  static bool bateu1RM({
    required double peso,
    required int reps,
    required double base1RM,
  }) {
    if (peso <= 0 || reps <= 0) return false;
    return calcular1RM(peso, reps) > base1RM;
  }

  /// Verifica se um par (peso, reps) supera qualquer uma das métricas base (Carga Máxima ou 1RM estimado).
  static bool superaMarca({
    required double peso,
    required int reps,
    required double baseCarga,
    required int baseReps,
    required double base1RM,
  }) {
    return bateuCarga(
          peso: peso,
          reps: reps,
          baseCarga: baseCarga,
          baseReps: baseReps,
        ) ||
        bateu1RM(
          peso: peso,
          reps: reps,
          base1RM: base1RM,
        );
  }

  /// Verifica se uma série por duração supera a marca base (maior tempo, ou mesmo tempo com mais carga extra).
  static bool bateuDuracao({
    required int duracaoSegundos,
    required double peso,
    required int baseDuracaoSegundos,
    required double basePeso,
  }) {
    if (duracaoSegundos <= 0) return false;
    return duracaoSegundos > baseDuracaoSegundos ||
        (duracaoSegundos == baseDuracaoSegundos && peso > basePeso);
  }

  /// Verifica se uma série de peso corporal supera a marca base (aceitando 0 kg).
  static bool bateuPesoCorporal({
    required double peso,
    required int reps,
    required double baseCarga,
    required int baseReps,
    required double base1RM,
  }) {
    if (peso < 0 || reps <= 0) return false;
    final superouCarga =
        peso > baseCarga || (peso == baseCarga && reps > baseReps);
    final superou1RM = peso > 0 && calcular1RM(peso, reps) > base1RM;
    return superouCarga || superou1RM;
  }

  /// Verifica se uma série assistida (contrapeso) supera a marca base:
  /// menor contrapeso é melhor, ou mesmo contrapeso com mais repetições.
  static bool bateuAssistido({
    required double peso,
    required int reps,
    required double baseCarga,
    required int baseReps,
  }) {
    if (peso < 0 || reps <= 0) return false;
    return peso < baseCarga || (peso == baseCarga && reps > baseReps);
  }

  /// Verifica se o par (peso, reps) supera a carga máxima deste recorde.
  bool superaCarga(double peso, int reps) => bateuCarga(
        peso: peso,
        reps: reps,
        baseCarga: cargaMaxima,
        baseReps: repsCargaMaxima,
      );

  /// Verifica se o par (peso, reps) supera o 1RM estimado deste recorde.
  bool supera1RM(double peso, int reps) => bateu1RM(
        peso: peso,
        reps: reps,
        base1RM: umRepMaxEstimado,
      );

  /// Verifica se o par (peso, reps) quebra o recorde pessoal (carga máxima ou 1RM estimado).
  bool supera(double peso, int reps) => superaMarca(
        peso: peso,
        reps: reps,
        baseCarga: cargaMaxima,
        baseReps: repsCargaMaxima,
        base1RM: umRepMaxEstimado,
      );

  /// Avalia se uma [Serie] supera este recorde respeitando o [tipoMetrica].
  bool superaSerie(Serie serie, {TipoMetricaExercicio? tipo}) {
    final metrica = tipo ?? tipoMetrica;
    if (serie.isWarmup) return false;

    switch (metrica) {
      case TipoMetricaExercicio.duracao:
        final dur = serie.duracaoSegundos ?? 0;
        final peso = serie.peso ?? 0.0;
        if (dur <= 0 || duracaoMaximaSegundos <= 0) return false;
        return bateuDuracao(
          duracaoSegundos: dur,
          peso: peso,
          baseDuracaoSegundos: duracaoMaximaSegundos,
          basePeso: pesoDuracaoMaxima,
        );
      case TipoMetricaExercicio.pesoCorporal:
        final peso = serie.peso ?? 0.0;
        final reps = serie.reps ?? 0;
        if (reps <= 0 || (cargaMaxima <= 0 && repsCargaMaxima <= 0)) {
          return false;
        }
        return bateuPesoCorporal(
          peso: peso,
          reps: reps,
          baseCarga: cargaMaxima,
          baseReps: repsCargaMaxima,
          base1RM: umRepMaxEstimado,
        );
      case TipoMetricaExercicio.assistido:
        final peso = serie.peso;
        final reps = serie.reps ?? 0;
        if (peso == null || peso < 0 || reps <= 0 || repsCargaMaxima <= 0) {
          return false;
        }
        return bateuAssistido(
          peso: peso,
          reps: reps,
          baseCarga: cargaMaxima,
          baseReps: repsCargaMaxima,
        );
      case TipoMetricaExercicio.pesoReps:
        final peso = serie.peso ?? 0.0;
        final reps = serie.reps ?? 0;
        if (peso <= 0 ||
            reps <= 0 ||
            (cargaMaxima <= 0 && umRepMaxEstimado <= 0)) {
          return false;
        }
        return supera(peso, reps);
    }
  }

  RecordePessoal copyWith({
    String? exercicioNome,
    String? grupo,
    TipoMetricaExercicio? tipoMetrica,
    double? cargaMaxima,
    int? repsCargaMaxima,
    double? umRepMaxEstimado,
    double? peso1RM,
    int? reps1RM,
    int? duracaoMaximaSegundos,
    double? pesoDuracaoMaxima,
    DateTime? dataRecorde,
    int? sessaoId,
  }) {
    return RecordePessoal(
      exercicioNome: exercicioNome ?? this.exercicioNome,
      grupo: grupo ?? this.grupo,
      tipoMetrica: tipoMetrica ?? this.tipoMetrica,
      cargaMaxima: cargaMaxima ?? this.cargaMaxima,
      repsCargaMaxima: repsCargaMaxima ?? this.repsCargaMaxima,
      umRepMaxEstimado: umRepMaxEstimado ?? this.umRepMaxEstimado,
      peso1RM: peso1RM ?? this.peso1RM,
      reps1RM: reps1RM ?? this.reps1RM,
      duracaoMaximaSegundos:
          duracaoMaximaSegundos ?? this.duracaoMaximaSegundos,
      pesoDuracaoMaxima: pesoDuracaoMaxima ?? this.pesoDuracaoMaxima,
      dataRecorde: dataRecorde ?? this.dataRecorde,
      sessaoId: sessaoId ?? this.sessaoId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'exercicioNome': exercicioNome,
      'grupo': grupo,
      'tipoMetrica': tipoMetrica.codigo,
      'cargaMaxima': cargaMaxima,
      'repsCargaMaxima': repsCargaMaxima,
      'umRepMaxEstimado': umRepMaxEstimado,
      'peso1RM': peso1RM,
      'reps1RM': reps1RM,
      'duracaoMaximaSegundos': duracaoMaximaSegundos,
      'pesoDuracaoMaxima': pesoDuracaoMaxima,
      'dataRecorde': dataRecorde?.toIso8601String(),
      'sessaoId': sessaoId,
    };
  }

  factory RecordePessoal.fromMap(Map<String, dynamic> map) {
    return RecordePessoal(
      exercicioNome: map['exercicioNome'] as String? ?? '',
      grupo: map['grupo'] as String? ?? '',
      tipoMetrica: TipoMetricaExercicio.fromCodigo(
        map['tipoMetrica'] as String?,
      ),
      cargaMaxima: (map['cargaMaxima'] as num?)?.toDouble() ?? 0.0,
      repsCargaMaxima: (map['repsCargaMaxima'] as num?)?.toInt() ?? 0,
      umRepMaxEstimado: (map['umRepMaxEstimado'] as num?)?.toDouble() ?? 0.0,
      peso1RM: (map['peso1RM'] as num?)?.toDouble() ?? 0.0,
      reps1RM: (map['reps1RM'] as num?)?.toInt() ?? 0,
      duracaoMaximaSegundos:
          (map['duracaoMaximaSegundos'] as num?)?.toInt() ?? 0,
      pesoDuracaoMaxima:
          (map['pesoDuracaoMaxima'] as num?)?.toDouble() ?? 0.0,
      dataRecorde: map['dataRecorde'] != null
          ? DateTime.tryParse(map['dataRecorde'] as String)
          : null,
      sessaoId: (map['sessaoId'] as num?)?.toInt(),
    );
  }
}
