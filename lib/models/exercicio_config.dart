/// Preferências persistentes por exercício (nota fixa e tempo de descanso padrão).
class ExercicioConfig {
  final String nomeNormalizado;
  final String? notaFixa;
  final int? descansoPadraoSegundos;

  const ExercicioConfig({
    required this.nomeNormalizado,
    this.notaFixa,
    this.descansoPadraoSegundos,
  });

  static String normalizarNome(String nome) => nome.trim().toLowerCase();

  bool get isVazia =>
      (notaFixa == null || notaFixa!.trim().isEmpty) &&
      (descansoPadraoSegundos == null || descansoPadraoSegundos! <= 0);

  ExercicioConfig copyWith({
    String? nomeNormalizado,
    String? notaFixa,
    bool limparNota = false,
    int? descansoPadraoSegundos,
    bool limparDescanso = false,
  }) {
    return ExercicioConfig(
      nomeNormalizado: nomeNormalizado ?? this.nomeNormalizado,
      notaFixa: limparNota ? null : (notaFixa ?? this.notaFixa),
      descansoPadraoSegundos: limparDescanso
          ? null
          : (descansoPadraoSegundos ?? this.descansoPadraoSegundos),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nomeNormalizado': nomeNormalizado,
      if (notaFixa != null && notaFixa!.trim().isNotEmpty) 'notaFixa': notaFixa,
      if (descansoPadraoSegundos != null && descansoPadraoSegundos! > 0)
        'descansoPadraoSegundos': descansoPadraoSegundos,
    };
  }

  factory ExercicioConfig.fromJson(Map<String, dynamic> json) {
    final notaRaw = (json['notaFixa'] as String?)?.trim();
    final descansoRaw = (json['descansoPadraoSegundos'] as num?)?.toInt();
    return ExercicioConfig(
      nomeNormalizado: normalizarNome(json['nomeNormalizado'] as String? ?? ''),
      notaFixa: (notaRaw != null && notaRaw.isNotEmpty) ? notaRaw : null,
      descansoPadraoSegundos:
          (descansoRaw != null && descansoRaw > 0) ? descansoRaw : null,
    );
  }
}
