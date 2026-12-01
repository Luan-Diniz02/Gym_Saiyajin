import 'exercicio.dart';

class SessaoTreino {
  final int? id;
  final DateTime? data;
  final bool horaRegistrada;
  final String? nomeTreino;
  final String? nota;
  final int duracaoSegundos;
  final int descansoTotalSegundos;
  final List<Exercicio> exerciciosConcluidosHoje;
  Exercicio? exercicioAtual;

  SessaoTreino({
    this.id,
    this.data,
    this.horaRegistrada = false,
    this.nomeTreino,
    this.nota,
    this.duracaoSegundos = 0,
    this.descansoTotalSegundos = 0,
    required this.exerciciosConcluidosHoje,
    this.exercicioAtual,
  });

  factory SessaoTreino.vazia() {
    return SessaoTreino(exerciciosConcluidosHoje: []);
  }

  SessaoTreino copyWith({
    int? id,
    DateTime? data,
    bool? horaRegistrada,
    String? nomeTreino,
    String? nota,
    bool limparNota = false,
    int? duracaoSegundos,
    int? descansoTotalSegundos,
    List<Exercicio>? exerciciosConcluidosHoje,
    Exercicio? exercicioAtual,
  }) {
    return SessaoTreino(
      id: id ?? this.id,
      data: data ?? this.data,
      horaRegistrada: horaRegistrada ?? this.horaRegistrada,
      nomeTreino: nomeTreino ?? this.nomeTreino,
      nota: limparNota ? null : (nota ?? this.nota),
      duracaoSegundos: duracaoSegundos ?? this.duracaoSegundos,
      descansoTotalSegundos:
          descansoTotalSegundos ?? this.descansoTotalSegundos,
      exerciciosConcluidosHoje:
          exerciciosConcluidosHoje ?? this.exerciciosConcluidosHoje,
      exercicioAtual: exercicioAtual ?? this.exercicioAtual,
    );
  }

  static String formatarSegundosLegivel(int segundos) {
    if (segundos <= 0) return '0 min';
    final horas = segundos ~/ 3600;
    final minutos = (segundos % 3600) ~/ 60;
    if (horas > 0) {
      return minutos > 0 ? '${horas}h ${minutos}m' : '${horas}h';
    }
    return '${minutos > 0 ? minutos : 1} min';
  }

  static String formatarHoraMinuto(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get duracaoFormatada => formatarSegundosLegivel(duracaoSegundos);
  String get descansoFormatado => formatarSegundosLegivel(descansoTotalSegundos);

  /// Retorna o horário de início formatado (`HH:mm`), ou `null` para sessões legadas sem horário.
  String? get horarioInicioFormatado {
    if (!horaRegistrada || data == null) return null;
    return formatarHoraMinuto(data!);
  }

  /// Retorna o intervalo completo da sessão (`HH:mm – HH:mm`) quando há duração > 0,
  /// ou apenas `HH:mm` quando a duração é 0. Retorna `null` para sessões legadas sem horário.
  String? get intervaloHorarioFormatado {
    if (!horaRegistrada || data == null) return null;
    final inicio = formatarHoraMinuto(data!);
    if (duracaoSegundos > 0) {
      final fim = formatarHoraMinuto(
        data!.add(Duration(seconds: duracaoSegundos)),
      );
      if (fim != inicio) {
        return '$inicio – $fim';
      }
    }
    return inicio;
  }

  /// Calcula o volume total em kg da sessão (soma de peso * reps de todas as séries válidas).
  /// Exercícios baseados em duração ou assistidos (contrapeso) não somam tonelagem artificial.
  double get volumeTotal {
    double total = 0.0;
    for (final ex in exerciciosConcluidosHoje) {
      if (ex.tipoMetrica.isDuracao || ex.tipoMetrica.isAssistido) continue;
      for (final s in ex.seriesDetalhes) {
        final peso = s.peso ?? 0.0;
        final reps = s.reps ?? 0;
        if (peso > 0 && reps > 0) {
          total += peso * reps;
        }
      }
    }
    return total;
  }

  /// Total de séries registradas na sessão
  int get totalSeries {
    int total = 0;
    for (final ex in exerciciosConcluidosHoje) {
      total += ex.seriesDetalhes.length;
    }
    return total;
  }

  /// Formata o volume em kg com separador de milhar (ex: '8.440 kg')
  static String formatarVolume(double volume) {
    if (volume <= 0) return '0 kg';
    final intVal = volume.round();
    final str = intVal.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i > 0) {
        buffer.write('.');
      }
    }
    final formatted = buffer.toString().split('').reversed.join('');
    return '$formatted kg';
  }

  /// Retorna o volume total formatado da sessão
  String get volumeFormatado => formatarVolume(volumeTotal);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'data': data?.toIso8601String(),
      'horaRegistrada': horaRegistrada,
      'nomeTreino': nomeTreino,
      if (nota != null && nota!.trim().isNotEmpty) 'nota': nota,
      'duracaoSegundos': duracaoSegundos,
      'descansoTotalSegundos': descansoTotalSegundos,
      'exercicios': exerciciosConcluidosHoje.map((e) => e.toJson()).toList(),
    };
  }

  factory SessaoTreino.fromJson(Map<String, dynamic> json) {
    final exerciciosList = (json['exercicios'] as List<dynamic>?) ?? [];
    final notaRaw = (json['nota'] as String?)?.trim();
    return SessaoTreino(
      id: json['id'] as int?,
      data: json['data'] != null
          ? DateTime.tryParse(json['data'] as String)
          : null,
      horaRegistrada: (json['horaRegistrada'] as bool?) ?? false,
      nomeTreino: json['nomeTreino'] as String?,
      nota: (notaRaw != null && notaRaw.isNotEmpty) ? notaRaw : null,
      duracaoSegundos: (json['duracaoSegundos'] as num?)?.toInt() ?? 0,
      descansoTotalSegundos:
          (json['descansoTotalSegundos'] as num?)?.toInt() ?? 0,
      exerciciosConcluidosHoje: exerciciosList
          .map((e) => Exercicio.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
