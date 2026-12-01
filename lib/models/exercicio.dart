import 'serie.dart';

/// Tipo de métrica registrada nas séries de um exercício.
enum TipoMetricaExercicio {
  pesoReps(
    codigo: 'peso_reps',
    label: 'Carga × Reps',
    labelCurto: 'CARGA × REPS',
    descricao: 'Exercício padrão com carga (kg) e repetições.',
  ),
  duracao(
    codigo: 'duracao',
    label: 'Duração (Tempo)',
    labelCurto: 'DURAÇÃO',
    descricao:
        'Exercício isométrico ou por tempo (ex.: Prancha) com carga extra opcional.',
  ),
  pesoCorporal(
    codigo: 'peso_corporal',
    label: 'Peso Corporal (+ Carga)',
    labelCurto: 'PESO CORPORAL',
    descricao:
        'Repetições com peso do corpo (0 kg válido) e carga adicional opcional.',
  ),
  assistido(
    codigo: 'assistido',
    label: 'Assistido (- Carga)',
    labelCurto: 'ASSISTIDO',
    descricao:
        'Exercício com contrapeso/assistência (ex.: Graviton): menor carga = mais força.',
  );

  final String codigo;
  final String label;
  final String labelCurto;
  final String descricao;

  const TipoMetricaExercicio({
    required this.codigo,
    required this.label,
    required this.labelCurto,
    required this.descricao,
  });

  bool get isPesoReps => this == TipoMetricaExercicio.pesoReps;
  bool get isDuracao => this == TipoMetricaExercicio.duracao;
  bool get isPesoCorporal => this == TipoMetricaExercicio.pesoCorporal;
  bool get isAssistido => this == TipoMetricaExercicio.assistido;
  bool get permitePesoZero => isDuracao || isPesoCorporal || isAssistido;

  static TipoMetricaExercicio fromCodigo(String? codigo) {
    final norm = codigo?.trim().toLowerCase() ?? 'peso_reps';
    for (final item in TipoMetricaExercicio.values) {
      if (item.codigo == norm) return item;
    }
    return TipoMetricaExercicio.pesoReps;
  }
}

class Exercicio {
  final String nome;
  final String grupo;
  final List<Serie> seriesDetalhes;
  final TipoMetricaExercicio tipoMetrica;

  Exercicio({
    required this.nome,
    required this.grupo,
    required this.seriesDetalhes,
    this.tipoMetrica = TipoMetricaExercicio.pesoReps,
  });

  Exercicio copyWith({
    String? nome,
    String? grupo,
    List<Serie>? seriesDetalhes,
    TipoMetricaExercicio? tipoMetrica,
  }) {
    return Exercicio(
      nome: nome ?? this.nome,
      grupo: grupo ?? this.grupo,
      seriesDetalhes: seriesDetalhes ??
          this.seriesDetalhes.map((serie) => serie.copy()).toList(),
      tipoMetrica: tipoMetrica ?? this.tipoMetrica,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'grupo': grupo,
      'tipoMetrica': tipoMetrica.codigo,
      'seriesDetalhes': seriesDetalhes.map((s) => s.toJson()).toList(),
    };
  }

  factory Exercicio.fromJson(Map<String, dynamic> json) {
    final seriesList = (json['seriesDetalhes'] as List<dynamic>?) ?? [];
    return Exercicio(
      nome: json['nome'] as String? ?? '',
      grupo: json['grupo'] as String? ?? '',
      tipoMetrica: TipoMetricaExercicio.fromCodigo(
        json['tipoMetrica'] as String?,
      ),
      seriesDetalhes: seriesList
          .map((s) => Serie.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }
}
