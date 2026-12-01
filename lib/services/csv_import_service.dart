import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../models/catalogo_exercicios.dart';
import '../models/exercicio.dart';
import '../models/serie.dart';
import '../models/sessao_treino.dart';
import '../repositories/treino_repository.dart';
import 'backup_service.dart';
import 'preferences_service.dart';

enum CsvFormatoDetectado {
  hevy('Hevy CSV'),
  strong('Strong CSV'),
  gymSaiyajin('Gym Saiyajin CSV'),
  desconhecido('Desconhecido');

  final String label;
  const CsvFormatoDetectado(this.label);
}

class CsvMapeamentoExercicio {
  final String nomeOriginal;
  final String nomeDestino;
  final String grupoDestino;
  final TipoMetricaExercicio tipoMetrica;
  final bool encontradoNoCatalogo;
  final int ocorrenciasSeries;

  const CsvMapeamentoExercicio({
    required this.nomeOriginal,
    required this.nomeDestino,
    required this.grupoDestino,
    required this.tipoMetrica,
    required this.encontradoNoCatalogo,
    this.ocorrenciasSeries = 0,
  });

  CsvMapeamentoExercicio copyWith({
    String? nomeDestino,
    String? grupoDestino,
    TipoMetricaExercicio? tipoMetrica,
    bool? encontradoNoCatalogo,
    int? ocorrenciasSeries,
  }) {
    return CsvMapeamentoExercicio(
      nomeOriginal: nomeOriginal,
      nomeDestino: nomeDestino ?? this.nomeDestino,
      grupoDestino: grupoDestino ?? this.grupoDestino,
      tipoMetrica: tipoMetrica ?? this.tipoMetrica,
      encontradoNoCatalogo: encontradoNoCatalogo ?? this.encontradoNoCatalogo,
      ocorrenciasSeries: ocorrenciasSeries ?? this.ocorrenciasSeries,
    );
  }
}

class CsvImportPreview {
  final CsvFormatoDetectado formato;
  final List<SessaoTreino> sessoes;
  final Map<String, CsvMapeamentoExercicio> mapeamentos;
  final String? erro;

  const CsvImportPreview({
    required this.formato,
    required this.sessoes,
    required this.mapeamentos,
    this.erro,
  });

  bool get isValido => erro == null && sessoes.isNotEmpty;

  int get totalSessoes => sessoes.length;
  int get totalSeries => sessoes.fold<int>(
        0,
        (soma, s) =>
            soma +
            s.exerciciosConcluidosHoje.fold<int>(
              0,
              (acc, ex) => acc + ex.seriesDetalhes.length,
            ),
      );

  List<CsvMapeamentoExercicio> get exerciciosNaoReconhecidos =>
      mapeamentos.values.where((m) => !m.encontradoNoCatalogo).toList()
        ..sort((a, b) => a.nomeOriginal.compareTo(b.nomeOriginal));

  List<CsvMapeamentoExercicio> get exerciciosReconhecidos =>
      mapeamentos.values.where((m) => m.encontradoNoCatalogo).toList()
        ..sort((a, b) => a.nomeOriginal.compareTo(b.nomeOriginal));

  /// Reaplica os mapeamentos editados pelo usuário sobre as sessões da pré-visualização.
  List<SessaoTreino> aplicarMapeamentos(
    Map<String, CsvMapeamentoExercicio> mapeamentosEditados,
  ) {
    return sessoes.map((sessao) {
      final exsMapeados = sessao.exerciciosConcluidosHoje.map((ex) {
        final mapa = mapeamentosEditados[ex.nome] ?? mapeamentos[ex.nome];
        if (mapa == null) return ex;
        return ex.copyWith(
          nome: mapa.nomeDestino,
          grupo: mapa.grupoDestino,
          tipoMetrica: mapa.tipoMetrica,
        );
      }).toList();
      return sessao.copyWith(exerciciosConcluidosHoje: exsMapeados);
    }).toList();
  }
}

/// Serviço de importação de histórico CSV compatível com **Hevy**, **Strong** e **Gym Saiyajin**.
class CsvImportService {
  final TreinoRepository _repository;
  final PreferencesService _preferencesService;

  CsvImportService({
    TreinoRepository? repository,
    PreferencesService? preferencesService,
  })  : _repository = repository ?? TreinoRepository(),
        _preferencesService = preferencesService ?? PreferencesService();

  static const double _lbsParaKg = 0.45359237;

  /// Dicionário curado de sinônimos Strong/Hevy (inglês) -> nomes canônicos do Gym Saiyajin.
  static const Map<String, String> _sinonimosEnPt = {
    // Peito
    'bench press': 'Supino Reto',
    'bench press barbell': 'Supino Reto',
    'barbell bench press': 'Supino Reto',
    'bench press dumbbell': 'Supino Reto Halteres',
    'dumbbell bench press': 'Supino Reto Halteres',
    'incline bench press': 'Supino Inclinado',
    'incline bench press barbell': 'Supino Inclinado',
    'incline bench press dumbbell': 'Supino Inclinado Halteres',
    'incline dumbbell bench press': 'Supino Inclinado Halteres',
    'decline bench press': 'Supino Declinado',
    'decline bench press barbell': 'Supino Declinado',
    'decline bench press dumbbell': 'Supino Declinado com Halteres',
    'chest press machine': 'Supino Máquina',
    'incline chest press machine': 'Supino Inclinado Máquina',
    'chest fly': 'Crucifixo',
    'chest fly dumbbell': 'Crucifixo',
    'dumbbell fly': 'Crucifixo',
    'butterfly pec deck': 'Voador',
    'pec deck': 'Voador',
    'chest fly machine': 'Voador',
    'cable crossover': 'Crossover',
    'cable fly': 'Crossover',
    'push up': 'Flexão de Braço',
    'push-up': 'Flexão de Braço',
    'chest dip': 'Mergulho Paralelas',
    'dip': 'Mergulho Paralelas',
    // Costas
    'lat pulldown': 'Puxada Frontal',
    'lat pulldown cable': 'Puxada Frontal',
    'wide grip lat pulldown': 'Puxada Frontal',
    'pull up': 'Barra Fixa',
    'pull-up': 'Barra Fixa',
    'pull up assisted': 'Barra Fixa Graviton',
    'chin up': 'Barra Fixa Supinada',
    'bent over row': 'Remada Curvada',
    'bent over row barbell': 'Remada Curvada',
    'barbell row': 'Remada Curvada',
    'seated cable row': 'Remada Baixa',
    'seated row cable': 'Remada Baixa',
    'dumbbell row': 'Remada Unilateral',
    'bent over one arm row dumbbell': 'Remada Unilateral',
    't bar row': 'Remada Cavalinho',
    't-bar row': 'Remada Cavalinho',
    'deadlift': 'Levantamento Terra',
    'deadlift barbell': 'Levantamento Terra',
    'conventional deadlift': 'Levantamento Terra',
    'face pull': 'Face Pull',
    'face pull cable': 'Face Pull',
    'shrug barbell': 'Encolhimento Barra',
    'shrug dumbbell': 'Encolhimento Halteres',
    // Pernas (5 grupos canônicos)
    'squat': 'Agachamento Livre',
    'squat barbell': 'Agachamento Livre',
    'back squat': 'Agachamento Livre',
    'front squat': 'Agachamento Frontal',
    'smith machine squat': 'Agachamento Smith',
    'hack squat': 'Agachamento Hack',
    'goblet squat': 'Agachamento Goblet',
    'bulgarian split squat': 'Agachamento Búlgaro',
    'leg press': 'Leg Press 45',
    'leg press 45': 'Leg Press 45',
    'leg extension': 'Cadeira Extensora',
    'leg extension machine': 'Cadeira Extensora',
    'lying leg curl': 'Mesa Flexora',
    'lying leg curl machine': 'Mesa Flexora',
    'seated leg curl': 'Cadeira Flexora',
    'seated leg curl machine': 'Cadeira Flexora',
    'romanian deadlift': 'Stiff',
    'romanian deadlift barbell': 'Stiff',
    'romanian deadlift dumbbell': 'Stiff com Halteres',
    'stiff leg deadlift': 'Stiff',
    'hip thrust': 'Elevação Pélvica',
    'hip thrust barbell': 'Elevação Pélvica',
    'hip abduction': 'Cadeira Abdutora',
    'hip abduction machine': 'Cadeira Abdutora',
    'hip adduction': 'Cadeira Adutora',
    'hip adduction machine': 'Cadeira Adutora',
    'standing calf raise': 'Panturrilha em Pé',
    'seated calf raise': 'Panturrilha Sentado',
    'calf press on leg press': 'Panturrilha no Leg Press',
    'lunge': 'Afundo',
    'walking lunge': 'Passada',
    // Ombros
    'overhead press': 'Desenvolvimento Militar',
    'overhead press barbell': 'Desenvolvimento Militar',
    'shoulder press dumbbell': 'Desenvolvimento Halteres',
    'seated overhead press dumbbell': 'Desenvolvimento Halteres',
    'shoulder press machine': 'Desenvolvimento Máquina',
    'arnold press': 'Desenvolvimento Arnold',
    'lateral raise': 'Elevação Lateral',
    'lateral raise dumbbell': 'Elevação Lateral',
    'lateral raise cable': 'Elevação Lateral Polia',
    'front raise': 'Elevação Frontal',
    'reverse fly': 'Crucifixo Inverso',
    'rear delt fly': 'Crucifixo Inverso',
    // Bíceps
    'bicep curl': 'Rosca Direta',
    'bicep curl barbell': 'Rosca Direta',
    'barbell curl': 'Rosca Direta',
    'ez bar biceps curl': 'Rosca Direta Barra W',
    'bicep curl dumbbell': 'Rosca Alternada',
    'hammer curl': 'Rosca Martelo',
    'hammer curl dumbbell': 'Rosca Martelo',
    'preacher curl': 'Rosca Scott',
    'concentration curl': 'Rosca Concentrada',
    'incline curl dumbbell': 'Rosca Inclinada',
    'cable bicep curl': 'Rosca Polia',
    // Tríceps
    'triceps pushdown': 'Tríceps Polia',
    'triceps pushdown cable': 'Tríceps Polia',
    'triceps rope pushdown': 'Tríceps Corda',
    'skullcrusher': 'Tríceps Testa',
    'skullcrusher barbell': 'Tríceps Testa',
    'triceps extension': 'Tríceps Francês',
    'overhead triceps extension': 'Tríceps Francês',
    'bench dip': 'Tríceps Banco',
    // Abdômen
    'plank': 'Prancha',
    'side plank': 'Prancha Lateral',
    'crunch': 'Abdominal Supra',
    'cable crunch': 'Abdominal Polia',
    'decline crunch': 'Abdominal Declinado',
    'hanging leg raise': 'Elevação de Pernas',
    'russian twist': 'Abdominal Russo',
    'ab wheel': 'Roda Abdominal',
    // Hevy / Strong em Português (PT-BR)
    'supino reto barra': 'Supino Reto',
    'supino reto halter': 'Supino Reto Halteres',
    'supino inclinado barra': 'Supino Inclinado',
    'supino inclinado halter': 'Supino Inclinado Halteres',
    'supino declinado barra': 'Supino Declinado',
    'supino declinado halter': 'Supino Declinado com Halteres',
    'crucifixo maquina': 'Voador',
    'desenvolvimento halter': 'Desenvolvimento Halteres',
    'desenvolvimento barra': 'Desenvolvimento Militar',
    'triceps na polia': 'Tríceps Polia',
    'triceps testa polia': 'Tríceps Testa na Polia',
    'triceps frances polia': 'Tríceps Francês Polia',
    'agachamento barra': 'Agachamento Livre',
    'leg press 45 maquina': 'Leg Press 45',
    'panturrilha em pe maquina': 'Panturrilha Máquina',
    'panturrilha em pe': 'Panturrilha Máquina',
    'levantamento terra com pernas estendidas': 'Stiff',
    'levantamento terra romeno': 'Stiff',
    'levantamento terra romeno barra': 'Stiff',
    'levantamento terra romeno halter': 'Stiff com Halteres',
    'levantamento terra barra': 'Levantamento Terra',
    'puxada frontal polia': 'Puxada Frontal',
    'remada baixa polia': 'Remada Baixa',
    'rosca direta barra': 'Rosca Direta',
    'rosca martelo halter': 'Rosca Martelo',
  };

  /// Seleciona um arquivo `.csv` via FilePicker e retorna a pré-visualização para confirmação.
  Future<CsvImportPreview?> selecionarEAnalisarArquivoCsv() async {
    final selectedFiles = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
    );
    if (selectedFiles.isEmpty) return null;

    final conteudo = await selectedFiles.first.xFile.readAsString();
    return analisarCsv(conteudo);
  }

  /// Faz o parsing RFC 4180 de uma string CSV em matriz de linhas/colunas.
  static List<List<String>> parseLinhasCsv(String raw) {
    final texto = raw.startsWith('\uFEFF') ? raw.substring(1) : raw;
    if (texto.trim().isEmpty) return const [];

    // Detecta delimitador pela primeira linha fora de aspas (',' vs ';')
    final primeiraQuebra = texto.indexOf('\n');
    final primeiraLinha =
        primeiraQuebra == -1 ? texto : texto.substring(0, primeiraQuebra);
    final virgulas = ','.allMatches(primeiraLinha).length;
    final pontoVirgulas = ';'.allMatches(primeiraLinha).length;
    final delimitador = pontoVirgulas > virgulas ? ';' : ',';

    final linhas = <List<String>>[];
    var linhaAtual = <String>[];
    final campo = StringBuffer();
    bool emAspas = false;

    for (int i = 0; i < texto.length; i++) {
      final ch = texto[i];
      if (emAspas) {
        if (ch == '"') {
          if (i + 1 < texto.length && texto[i + 1] == '"') {
            campo.write('"');
            i++;
          } else {
            emAspas = false;
          }
        } else {
          campo.write(ch);
        }
      } else {
        if (ch == '"') {
          emAspas = true;
        } else if (ch == delimitador) {
          linhaAtual.add(campo.toString().trim());
          campo.clear();
        } else if (ch == '\r') {
          continue;
        } else if (ch == '\n') {
          linhaAtual.add(campo.toString().trim());
          campo.clear();
          if (linhaAtual.any((c) => c.isNotEmpty)) {
            linhas.add(linhaAtual);
          }
          linhaAtual = <String>[];
        } else {
          campo.write(ch);
        }
      }
    }

    linhaAtual.add(campo.toString().trim());
    if (linhaAtual.any((c) => c.isNotEmpty)) {
      linhas.add(linhaAtual);
    }

    return linhas;
  }

  /// Analisa o conteúdo CSV, detecta automaticamente o layout (Hevy, Strong ou Gym Saiyajin)
  /// e gera a pré-visualização com mapeamentos sugeridos.
  static CsvImportPreview analisarCsv(String conteudo) {
    final linhas = parseLinhasCsv(conteudo);
    if (linhas.length < 2) {
      return const CsvImportPreview(
        formato: CsvFormatoDetectado.desconhecido,
        sessoes: [],
        mapeamentos: {},
        erro: 'O arquivo CSV está vazio ou não possui linhas de dados.',
      );
    }

    final headerRaw = linhas.first;
    final headerNorm =
        headerRaw.map((h) => h.trim().toLowerCase().replaceAll(' ', '_')).toList();
    final colIndex = <String, int>{
      for (int i = 0; i < headerNorm.length; i++) headerNorm[i]: i,
    };

    final formato = _detectarFormato(colIndex);
    if (formato == CsvFormatoDetectado.desconhecido) {
      return const CsvImportPreview(
        formato: CsvFormatoDetectado.desconhecido,
        sessoes: [],
        mapeamentos: {},
        erro:
            'Layout CSV não reconhecido. Utilize arquivos exportados do Hevy, Strong ou Gym Saiyajin.',
      );
    }

    final linhasDados = linhas.sublist(1);
    switch (formato) {
      case CsvFormatoDetectado.hevy:
        return _processarHevy(linhasDados, colIndex);
      case CsvFormatoDetectado.strong:
        return _processarStrong(linhasDados, colIndex);
      case CsvFormatoDetectado.gymSaiyajin:
        return _processarGymSaiyajin(linhasDados, colIndex);
      case CsvFormatoDetectado.desconhecido:
        return const CsvImportPreview(
          formato: CsvFormatoDetectado.desconhecido,
          sessoes: [],
          mapeamentos: {},
          erro: 'Formato CSV inválido.',
        );
    }
  }

  static CsvFormatoDetectado _detectarFormato(Map<String, int> cols) {
    if (cols.containsKey('exercicio') &&
        cols.containsKey('grupo_muscular') &&
        cols.containsKey('serie_ordem')) {
      return CsvFormatoDetectado.gymSaiyajin;
    }
    if (cols.containsKey('exercise_title') && cols.containsKey('start_time')) {
      return CsvFormatoDetectado.hevy;
    }
    if (cols.containsKey('exercise_name') && cols.containsKey('date')) {
      return CsvFormatoDetectado.strong;
    }
    return CsvFormatoDetectado.desconhecido;
  }

  static String _lerCol(List<String> row, Map<String, int> cols, String key) {
    final idx = cols[key];
    if (idx == null || idx < 0 || idx >= row.length) return '';
    return row[idx].trim();
  }

  static String _lerColAny(
    List<String> row,
    Map<String, int> cols,
    List<String> keys,
  ) {
    for (final k in keys) {
      final v = _lerCol(row, cols, k);
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  static CsvImportPreview _processarHevy(
    List<List<String>> rows,
    Map<String, int> cols,
  ) {
    final sessoesMap = <String, _SessaoBuilder>{};
    final mapeamentos = <String, CsvMapeamentoExercicio>{};

    for (final row in rows) {
      final titulo = _lerCol(row, cols, 'title');
      final startStr = _lerCol(row, cols, 'start_time');
      final endStr = _lerCol(row, cols, 'end_time');
      final desc = _lerCol(row, cols, 'description');
      final exTitle = _lerCol(row, cols, 'exercise_title');
      if (exTitle.isEmpty) continue;

      final inicio = _parseDataFlexivel(startStr);
      if (inicio == null) continue;
      final fim = _parseDataFlexivel(endStr);
      final duracaoSessao = (fim != null && fim.isAfter(inicio))
          ? fim.difference(inicio).inSeconds
          : 0;

      final sessaoKey = '${inicio.toIso8601String()}|$titulo';
      final sb = sessoesMap.putIfAbsent(
        sessaoKey,
        () => _SessaoBuilder(
          data: inicio,
          horaRegistrada: true,
          nomeTreino: titulo.isNotEmpty ? titulo : null,
          nota: desc.isNotEmpty ? desc : null,
          duracaoSegundos: duracaoSessao,
        ),
      );

      final supersetRaw = _lerCol(row, cols, 'superset_id');
      final setTypeRaw = _lerCol(row, cols, 'set_type').toLowerCase();
      final weightKgRaw = _lerCol(row, cols, 'weight_kg');
      final weightLbsRaw = _lerCol(row, cols, 'weight_lbs');
      final repsRaw = _lerCol(row, cols, 'reps');
      final durRaw = _lerCol(row, cols, 'duration_seconds');
      final rpeRaw = _lerCol(row, cols, 'rpe');

      double? pesoKg;
      if (weightKgRaw.isNotEmpty) {
        pesoKg = double.tryParse(weightKgRaw.replaceAll(',', '.'));
      } else if (weightLbsRaw.isNotEmpty) {
        final lbs = double.tryParse(weightLbsRaw.replaceAll(',', '.'));
        if (lbs != null) {
          pesoKg = double.parse((lbs * _lbsParaKg).toStringAsFixed(1));
        }
      }
      final reps = int.tryParse(repsRaw.split('.').first);
      final duracaoSerie = int.tryParse(durRaw.split('.').first);
      final rpe = double.tryParse(rpeRaw.replaceAll(',', '.'));
      final int? rir = rpe != null ? (10 - rpe).round().clamp(0, 4) : null;

      final tipoSerie = switch (setTypeRaw) {
        'warmup' => 'warmup',
        'dropset' => 'dropset',
        'failure' => 'falha',
        _ => 'normal',
      };

      final mapa = _resolverOuRegistrarMapeamento(
        mapeamentos,
        nomeOriginal: exTitle,
        temDuracao: duracaoSerie != null && duracaoSerie > 0 && (reps == null || reps == 0),
      );

      final exKey = '$exTitle|$supersetRaw';
      final exBuilder = sb.obterOuCriarExercicio(
        chave: exKey,
        nomeOriginal: exTitle,
        grupo: mapa.grupoDestino,
        tipoMetrica: mapa.tipoMetrica,
        supersetGrupo: supersetRaw.isNotEmpty ? 'SS-HEVY-$supersetRaw' : null,
      );

      exBuilder.series.add(
        Serie(
          peso: pesoKg ?? (mapa.tipoMetrica.isDuracao || mapa.tipoMetrica.isPesoCorporal ? 0.0 : null),
          reps: reps,
          duracaoSegundos: (duracaoSerie != null && duracaoSerie > 0) ? duracaoSerie : null,
          concluida: true,
          tipo: tipoSerie,
          rir: rir,
        ),
      );
    }

    final sessoes = _construirSessoesOrdenadas(sessoesMap);
    return CsvImportPreview(
      formato: CsvFormatoDetectado.hevy,
      sessoes: sessoes,
      mapeamentos: mapeamentos,
      erro: sessoes.isEmpty ? 'Nenhuma sessão válida encontrada no arquivo Hevy.' : null,
    );
  }

  static CsvImportPreview _processarStrong(
    List<List<String>> rows,
    Map<String, int> cols,
  ) {
    final sessoesMap = <String, _SessaoBuilder>{};
    final mapeamentos = <String, CsvMapeamentoExercicio>{};

    for (final row in rows) {
      final dateStr = _lerCol(row, cols, 'date');
      final workoutName = _lerCol(row, cols, 'workout_name');
      final durationStr = _lerCol(row, cols, 'duration');
      final exName = _lerCol(row, cols, 'exercise_name');
      final setOrderRaw = _lerCol(row, cols, 'set_order').toUpperCase();
      final weightRaw = _lerCol(row, cols, 'weight');
      final weightUnit = _lerColAny(row, cols, ['weight_unit', 'unit']).toLowerCase();
      final repsRaw = _lerCol(row, cols, 'reps');
      final secRaw = _lerCol(row, cols, 'seconds');
      final rpeRaw = _lerCol(row, cols, 'rpe');
      final workoutNotes = _lerCol(row, cols, 'workout_notes');

      if (exName.isEmpty) continue;
      // Strong insere linhas especiais como "Rest Timer" com set_order == "REST"
      if (setOrderRaw == 'REST') continue;

      final data = _parseDataFlexivel(dateStr);
      if (data == null) continue;

      final duracaoSessao = _parseDuracaoTextoStrong(durationStr);
      final sessaoKey = '${data.toIso8601String()}|$workoutName';
      final sb = sessoesMap.putIfAbsent(
        sessaoKey,
        () => _SessaoBuilder(
          data: data,
          horaRegistrada: data.hour != 0 || data.minute != 0,
          nomeTreino: workoutName.isNotEmpty ? workoutName : null,
          nota: workoutNotes.isNotEmpty ? workoutNotes : null,
          duracaoSegundos: duracaoSessao,
        ),
      );

      double? peso = double.tryParse(weightRaw.replaceAll(',', '.'));
      if (peso != null && (weightUnit == 'lbs' || weightUnit == 'lb')) {
        peso = double.parse((peso * _lbsParaKg).toStringAsFixed(1));
      }
      final reps = int.tryParse(repsRaw.split('.').first);
      final segundos = int.tryParse(secRaw.split('.').first);
      final rpe = double.tryParse(rpeRaw.replaceAll(',', '.'));
      final int? rir = rpe != null ? (10 - rpe).round().clamp(0, 4) : null;

      final tipoSerie = switch (setOrderRaw) {
        'W' => 'warmup',
        'F' => 'falha',
        'D' => 'dropset',
        _ => 'normal',
      };

      final mapa = _resolverOuRegistrarMapeamento(
        mapeamentos,
        nomeOriginal: exName,
        temDuracao: segundos != null && segundos > 0 && (reps == null || reps == 0),
      );

      final exBuilder = sb.obterOuCriarExercicio(
        chave: exName,
        nomeOriginal: exName,
        grupo: mapa.grupoDestino,
        tipoMetrica: mapa.tipoMetrica,
      );

      exBuilder.series.add(
        Serie(
          peso: peso ?? (mapa.tipoMetrica.isDuracao || mapa.tipoMetrica.isPesoCorporal ? 0.0 : null),
          reps: reps,
          duracaoSegundos: (segundos != null && segundos > 0) ? segundos : null,
          concluida: true,
          tipo: tipoSerie,
          rir: rir,
        ),
      );
    }

    final sessoes = _construirSessoesOrdenadas(sessoesMap);
    return CsvImportPreview(
      formato: CsvFormatoDetectado.strong,
      sessoes: sessoes,
      mapeamentos: mapeamentos,
      erro: sessoes.isEmpty ? 'Nenhuma sessão válida encontrada no arquivo Strong.' : null,
    );
  }

  static CsvImportPreview _processarGymSaiyajin(
    List<List<String>> rows,
    Map<String, int> cols,
  ) {
    final sessoesMap = <String, _SessaoBuilder>{};
    final mapeamentos = <String, CsvMapeamentoExercicio>{};

    for (final row in rows) {
      final dataStr = _lerCol(row, cols, 'data');
      final horaInicio = _lerCol(row, cols, 'hora_inicio');
      final divisao = _lerCol(row, cols, 'divisao');
      final durSessao = int.tryParse(_lerCol(row, cols, 'duracao_segundos')) ?? 0;
      final descSessao = int.tryParse(_lerCol(row, cols, 'descanso_segundos')) ?? 0;
      final nota = _lerCol(row, cols, 'nota_sessao');
      final exNome = _lerCol(row, cols, 'exercicio');
      final grupo = _lerCol(row, cols, 'grupo_muscular');
      final tipoMetricaRaw = _lerCol(row, cols, 'tipo_metrica');
      final superset = _lerCol(row, cols, 'superset_grupo');
      final tipoSerie = _lerCol(row, cols, 'tipo_serie');
      final peso = double.tryParse(_lerCol(row, cols, 'peso_kg').replaceAll(',', '.'));
      final reps = int.tryParse(_lerCol(row, cols, 'reps'));
      final durSerie = int.tryParse(_lerCol(row, cols, 'duracao_serie_segundos'));
      final rir = int.tryParse(_lerCol(row, cols, 'rir'));
      final concluida = _lerCol(row, cols, 'concluida') != '0';

      if (exNome.isEmpty || dataStr.isEmpty) continue;
      final dataBase = _parseDataFlexivel(
        horaInicio.isNotEmpty ? '$dataStr $horaInicio' : dataStr,
      );
      if (dataBase == null) continue;

      final sessaoKey = '${dataBase.toIso8601String()}|$divisao|$durSessao';
      final sb = sessoesMap.putIfAbsent(
        sessaoKey,
        () => _SessaoBuilder(
          data: dataBase,
          horaRegistrada: horaInicio.isNotEmpty,
          nomeTreino: divisao.isNotEmpty ? divisao : null,
          nota: nota.isNotEmpty ? nota : null,
          duracaoSegundos: durSessao,
          descansoTotalSegundos: descSessao,
        ),
      );

      final mapa = _resolverOuRegistrarMapeamento(
        mapeamentos,
        nomeOriginal: exNome,
        grupoExplicito: grupo.isNotEmpty ? grupo : null,
        tipoMetricaExplicito: tipoMetricaRaw.isNotEmpty
            ? TipoMetricaExercicio.fromCodigo(tipoMetricaRaw)
            : null,
        temDuracao: durSerie != null && durSerie > 0 && (reps == null || reps == 0),
      );

      final exBuilder = sb.obterOuCriarExercicio(
        chave: '$exNome|$superset',
        nomeOriginal: exNome,
        grupo: mapa.grupoDestino,
        tipoMetrica: mapa.tipoMetrica,
        supersetGrupo: superset.isNotEmpty ? superset : null,
      );

      exBuilder.series.add(
        Serie(
          peso: peso,
          reps: reps,
          duracaoSegundos: durSerie,
          concluida: concluida,
          tipo: tipoSerie.isNotEmpty ? tipoSerie : 'normal',
          rir: rir,
        ),
      );
    }

    final sessoes = _construirSessoesOrdenadas(sessoesMap);
    return CsvImportPreview(
      formato: CsvFormatoDetectado.gymSaiyajin,
      sessoes: sessoes,
      mapeamentos: mapeamentos,
      erro: sessoes.isEmpty
          ? 'Nenhuma sessão válida encontrada no arquivo CSV.'
          : null,
    );
  }

  static List<SessaoTreino> _construirSessoesOrdenadas(
    Map<String, _SessaoBuilder> sessoesMap,
  ) {
    final sessoes = sessoesMap.values
        .map((sb) => sb.build())
        .where((s) => s.exerciciosConcluidosHoje.isNotEmpty)
        .toList()
      ..sort((a, b) {
        final da = a.data ?? DateTime(1970);
        final db = b.data ?? DateTime(1970);
        return db.compareTo(da);
      });
    return sessoes;
  }

  static CsvMapeamentoExercicio _resolverOuRegistrarMapeamento(
    Map<String, CsvMapeamentoExercicio> mapeamentos, {
    required String nomeOriginal,
    String? grupoExplicito,
    TipoMetricaExercicio? tipoMetricaExplicito,
    bool temDuracao = false,
  }) {
    final existente = mapeamentos[nomeOriginal];
    if (existente != null) {
      final atualizado = existente.copyWith(
        ocorrenciasSeries: existente.ocorrenciasSeries + 1,
      );
      mapeamentos[nomeOriginal] = atualizado;
      return atualizado;
    }

    final resolvido = mapearExercicio(
      nomeOriginal,
      grupoExplicito: grupoExplicito,
      tipoMetricaExplicito: tipoMetricaExplicito,
      temDuracao: temDuracao,
    ).copyWith(ocorrenciasSeries: 1);

    mapeamentos[nomeOriginal] = resolvido;
    return resolvido;
  }

  /// Tenta casar [nomeOriginal] com o catálogo padrão (direto ou via sinônimos EN->PT).
  /// Quando não encontrado, cria um mapeamento personalizado com grupo muscular inferido.
  static CsvMapeamentoExercicio mapearExercicio(
    String nomeOriginal, {
    String? grupoExplicito,
    TipoMetricaExercicio? tipoMetricaExplicito,
    bool temDuracao = false,
  }) {
    // 1. Busca exata no catálogo
    final direto = CatalogoExercicios.buscarPorNome(nomeOriginal);
    if (direto != null) {
      return CsvMapeamentoExercicio(
        nomeOriginal: nomeOriginal,
        nomeDestino: direto.nome,
        grupoDestino: direto.grupo,
        tipoMetrica: tipoMetricaExplicito ?? direto.tipoMetrica,
        encontradoNoCatalogo: true,
      );
    }

    // 2. Dicionário EN / PT-BR completo (preservando equipamento: ex. "Supino Inclinado (Halter)", "Crucifixo (Máquina)")
    final chaveEn = _normalizarChaveEn(nomeOriginal);
    final sinonimoExato = _sinonimosEnPt[chaveEn];
    if (sinonimoExato != null) {
      final info = CatalogoExercicios.buscarPorNome(sinonimoExato);
      if (info != null) {
        return CsvMapeamentoExercicio(
          nomeOriginal: nomeOriginal,
          nomeDestino: info.nome,
          grupoDestino: info.grupo,
          tipoMetrica: tipoMetricaExplicito ?? info.tipoMetrica,
          encontradoNoCatalogo: true,
        );
      }
    }

    // 3. Fallback removendo equipamento entre parênteses / "º" (ex.: "Cadeira Extensora (Máquina)", "Leg Press 45º (Máquina)")
    final semParentesesCatalogo =
        CatalogoExercicios.buscarPorNome(_removerParentesesOriginal(nomeOriginal));
    if (semParentesesCatalogo != null) {
      return CsvMapeamentoExercicio(
        nomeOriginal: nomeOriginal,
        nomeDestino: semParentesesCatalogo.nome,
        grupoDestino: semParentesesCatalogo.grupo,
        tipoMetrica: tipoMetricaExplicito ?? semParentesesCatalogo.tipoMetrica,
        encontradoNoCatalogo: true,
      );
    }

    final sinonimoSemParenteses = _sinonimosEnPt[_removerParenteses(nomeOriginal)];
    if (sinonimoSemParenteses != null) {
      final info = CatalogoExercicios.buscarPorNome(sinonimoSemParenteses);
      if (info != null) {
        return CsvMapeamentoExercicio(
          nomeOriginal: nomeOriginal,
          nomeDestino: info.nome,
          grupoDestino: info.grupo,
          tipoMetrica: tipoMetricaExplicito ?? info.tipoMetrica,
          encontradoNoCatalogo: true,
        );
      }
    }

    // 3. Não encontrado: mantém como exercício personalizado com grupo inferido
    String grupoInferido;
    if (grupoExplicito != null && grupoExplicito.isNotEmpty) {
      final resolvido =
          CatalogoExercicios.resolverGrupoLegado(nomeOriginal, grupoExplicito);
      grupoInferido = resolvido.toUpperCase() == 'PERNAS'
          ? inferirGrupoMuscular(nomeOriginal)
          : resolvido;
    } else {
      grupoInferido = inferirGrupoMuscular(nomeOriginal);
    }

    final tipoMetrica = tipoMetricaExplicito ??
        (temDuracao
            ? TipoMetricaExercicio.duracao
            : TipoMetricaExercicio.pesoReps);

    return CsvMapeamentoExercicio(
      nomeOriginal: nomeOriginal,
      nomeDestino: nomeOriginal.trim(),
      grupoDestino: grupoInferido,
      tipoMetrica: tipoMetrica,
      encontradoNoCatalogo: false,
    );
  }

  static String _removerAcentos(String texto) {
    return texto
        .replaceAll(RegExp(r'[áàâãä]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[íìîï]'), 'i')
        .replaceAll(RegExp(r'[óòôõö]'), 'o')
        .replaceAll(RegExp(r'[úùûü]'), 'u')
        .replaceAll('ç', 'c');
  }

  static String _normalizarChaveEn(String texto) {
    return _removerAcentos(texto.toLowerCase())
        .replaceAll(RegExp(r'[()\-_,/º°]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _removerParentesesOriginal(String texto) {
    return texto
        .replaceAll(RegExp(r'\([^)]*\)'), '')
        .replaceAll(RegExp(r'[º°]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _removerParenteses(String texto) {
    return _normalizarChaveEn(
      texto.replaceAll(RegExp(r'\([^)]*\)'), ''),
    );
  }

  /// Infere um dos 11 grupos musculares canônicos por palavras-chave EN/PT.
  static String inferirGrupoMuscular(String nome) {
    final n = _normalizarChaveEn(nome);
    if (n.contains('bench') ||
        n.contains('chest') ||
        n.contains('pec') ||
        n.contains('supino') ||
        n.contains('peito') ||
        n.contains('crucifixo') ||
        n.contains('push up')) {
      return 'PEITO';
    }
    if (n.contains('calf') || n.contains('calves') || n.contains('panturrilha')) {
      return 'PANTURRILHAS';
    }
    if (n.contains('adduct') || n.contains('adutor')) {
      return 'ADUTORES';
    }
    if (n.contains('glute') ||
        n.contains('hip thrust') ||
        n.contains('abduct') ||
        n.contains('abdutor') ||
        n.contains('elevacao pelvica')) {
      return 'GLÚTEOS';
    }
    if (n.contains('hamstring') ||
        n.contains('leg curl') ||
        n.contains('romanian') ||
        n.contains('rdl') ||
        n.contains('stiff') ||
        n.contains('pernas estendidas') ||
        n.contains('flexora') ||
        n.contains('posterior')) {
      return 'POSTERIOR';
    }
    if (n.contains('squat') ||
        n.contains('leg press') ||
        n.contains('leg extension') ||
        n.contains('quad') ||
        n.contains('lunge') ||
        n.contains('agachamento') ||
        n.contains('extensora') ||
        n.contains('afundo')) {
      return 'QUADRÍCEPS';
    }
    if (n.contains('lat') ||
        n.contains('row') ||
        n.contains('pull up') ||
        n.contains('chin up') ||
        n.contains('deadlift') ||
        n.contains('levantamento terra') ||
        n.contains('back') ||
        n.contains('remada') ||
        n.contains('puxada') ||
        n.contains('costas')) {
      return 'COSTAS';
    }
    if (n.contains('shoulder') ||
        n.contains('deltoid') ||
        n.contains('lateral raise') ||
        n.contains('overhead press') ||
        n.contains('ombro') ||
        n.contains('desenvolvimento') ||
        n.contains('elevacao lateral')) {
      return 'OMBROS';
    }
    if (n.contains('tricep') ||
        n.contains('pushdown') ||
        n.contains('skullcrusher') ||
        n.contains('dip')) {
      return 'TRÍCEPS';
    }
    if (n.contains('bicep') ||
        n.contains('curl') ||
        n.contains('rosca') ||
        n.contains('hammer')) {
      return 'BÍCEPS';
    }
    if (n.contains('plank') ||
        n.contains('crunch') ||
        n.contains('ab ') ||
        n.contains('abs') ||
        n.contains('core') ||
        n.contains('prancha') ||
        n.contains('abdominal')) {
      return 'ABDÔMEN';
    }
    return 'PEITO';
  }

  static DateTime? _parseDataFlexivel(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;

    // 1. ISO 8601 ou "YYYY-MM-DD HH:mm:ss" / "YYYY-MM-DD HH:mm"
    final isoTry = DateTime.tryParse(s.replaceFirst(' ', 'T'));
    if (isoTry != null) return isoTry;

    // 2. Formato Hevy: "12 Mar 2026, 18:30" ou "2 Jan 2026, 09:15"
    final hevyRegex = RegExp(
      r'^(\d{1,2})\s+([A-Za-z]{3,})\s+(\d{4})(?:,?\s*(\d{1,2}):(\d{2}))?',
    );
    final mHevy = hevyRegex.firstMatch(s);
    if (mHevy != null) {
      final dia = int.tryParse(mHevy.group(1)!);
      final mes = _mesAbreviadoParaInt(mHevy.group(2)!);
      final ano = int.tryParse(mHevy.group(3)!);
      final hora = int.tryParse(mHevy.group(4) ?? '0') ?? 0;
      final min = int.tryParse(mHevy.group(5) ?? '0') ?? 0;
      if (dia != null && mes != null && ano != null) {
        return DateTime(ano, mes, dia, hora, min);
      }
    }

    // 3. Formato BR "DD/MM/YYYY" ou "DD/MM/YYYY HH:mm"
    final brRegex = RegExp(
      r'^(\d{2})/(\d{2})/(\d{4})(?:\s+(\d{1,2}):(\d{2}))?',
    );
    final mBr = brRegex.firstMatch(s);
    if (mBr != null) {
      final dia = int.tryParse(mBr.group(1)!);
      final mes = int.tryParse(mBr.group(2)!);
      final ano = int.tryParse(mBr.group(3)!);
      final hora = int.tryParse(mBr.group(4) ?? '0') ?? 0;
      final min = int.tryParse(mBr.group(5) ?? '0') ?? 0;
      if (dia != null && mes != null && ano != null) {
        return DateTime(ano, mes, dia, hora, min);
      }
    }

    return null;
  }

  static int? _mesAbreviadoParaInt(String mes) {
    const mapa = {
      'jan': 1,
      'feb': 2,
      'fev': 2,
      'mar': 3,
      'apr': 4,
      'abr': 4,
      'may': 5,
      'mai': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'ago': 8,
      'sep': 9,
      'set': 9,
      'oct': 10,
      'out': 10,
      'nov': 11,
      'dec': 12,
      'dez': 12,
    };
    final chave = mes.toLowerCase().substring(0, mes.length >= 3 ? 3 : mes.length);
    return mapa[chave];
  }

  /// Converte durações do Strong como "1h 15m", "45m", "3600s", "52:30" em segundos.
  static int _parseDuracaoTextoStrong(String raw) {
    final s = raw.trim().toLowerCase();
    if (s.isEmpty) return 0;

    final direto = int.tryParse(s);
    if (direto != null) return direto;

    int total = 0;
    final hMatch = RegExp(r'(\d+)\s*h').firstMatch(s);
    final mMatch = RegExp(r'(\d+)\s*m').firstMatch(s);
    final sMatch = RegExp(r'(\d+)\s*s').firstMatch(s);
    if (hMatch != null) total += (int.tryParse(hMatch.group(1)!) ?? 0) * 3600;
    if (mMatch != null) total += (int.tryParse(mMatch.group(1)!) ?? 0) * 60;
    if (sMatch != null) total += int.tryParse(sMatch.group(1)!) ?? 0;
    if (total > 0) return total;

    return Serie.parseDuracaoParaSegundos(s) ?? 0;
  }

  /// Persiste as sessões confirmadas no SQLite em transação única e registra
  /// exercícios personalizados (não existentes no catálogo) nas preferências.
  Future<BackupResult> confirmarImportacao({
    required CsvImportPreview preview,
    required Map<String, CsvMapeamentoExercicio> mapeamentosEditados,
    required bool mesclar,
  }) async {
    try {
      final sessoesFinais = preview.aplicarMapeamentos(mapeamentosEditados);
      if (sessoesFinais.isEmpty) {
        return const BackupResult(
          sucesso: false,
          mensagem: 'Nenhuma sessão válida para importar.',
        );
      }

      final totalImportadas = await _repository.importarSessoes(
        sessoesFinais,
        mesclar: mesclar,
      );

      // Registra exercícios personalizados que permaneceram fora do catálogo
      final novosCustomizados = mapeamentosEditados.values
          .where((m) => !m.encontradoNoCatalogo)
          .toList();
      if (novosCustomizados.isNotEmpty) {
        await _registrarExerciciosCustomizados(novosCustomizados);
      }

      return BackupResult(
        sucesso: true,
        mensagem: mesclar
            ? 'Importação ${preview.formato.label} concluída: $totalImportadas nova(s) sessão(ões) importada(s)!'
            : 'Histórico substituído com $totalImportadas sessão(ões) do ${preview.formato.label}!',
        totalSessoes: totalImportadas,
      );
    } catch (e) {
      return BackupResult(
        sucesso: false,
        mensagem: 'Falha ao importar CSV: $e',
      );
    }
  }

  Future<void> _registrarExerciciosCustomizados(
    List<CsvMapeamentoExercicio> novos,
  ) async {
    final prefsString = await _preferencesService
        .lerString(PreferencesService.keyExerciciosCustomizados);
    final existentes = <Map<String, dynamic>>[];
    if (prefsString != null && prefsString.isNotEmpty) {
      try {
        final decoded = jsonDecode(prefsString) as List<dynamic>;
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            existentes.add(item);
          }
        }
      } catch (_) {}
    }

    final nomesExistentes = existentes
        .map((e) => (e['nome'] as String? ?? '').toLowerCase().trim())
        .toSet();

    for (final m in novos) {
      final nome = m.nomeDestino.trim();
      if (nome.isEmpty || nomesExistentes.contains(nome.toLowerCase())) {
        continue;
      }
      existentes.add({
        'nome': nome,
        'grupo': m.grupoDestino,
        'tipoMetrica': m.tipoMetrica.codigo,
      });
      nomesExistentes.add(nome.toLowerCase());
    }

    await _preferencesService.salvarString(
      PreferencesService.keyExerciciosCustomizados,
      jsonEncode(existentes),
    );
  }
}

class _ExercicioBuilder {
  final String nomeOriginal;
  final String grupo;
  final TipoMetricaExercicio tipoMetrica;
  final String? supersetGrupo;
  final List<Serie> series = [];

  _ExercicioBuilder({
    required this.nomeOriginal,
    required this.grupo,
    required this.tipoMetrica,
    this.supersetGrupo,
  });

  Exercicio build() {
    return Exercicio(
      nome: nomeOriginal,
      grupo: grupo,
      tipoMetrica: tipoMetrica,
      supersetGrupo: supersetGrupo,
      seriesDetalhes: series,
    );
  }
}

class _SessaoBuilder {
  final DateTime data;
  final bool horaRegistrada;
  final String? nomeTreino;
  final String? nota;
  final int duracaoSegundos;
  final int descansoTotalSegundos;
  final Map<String, _ExercicioBuilder> _exercicios = {};

  _SessaoBuilder({
    required this.data,
    required this.horaRegistrada,
    this.nomeTreino,
    this.nota,
    this.duracaoSegundos = 0,
    this.descansoTotalSegundos = 0,
  });

  _ExercicioBuilder obterOuCriarExercicio({
    required String chave,
    required String nomeOriginal,
    required String grupo,
    required TipoMetricaExercicio tipoMetrica,
    String? supersetGrupo,
  }) {
    return _exercicios.putIfAbsent(
      chave,
      () => _ExercicioBuilder(
        nomeOriginal: nomeOriginal,
        grupo: grupo,
        tipoMetrica: tipoMetrica,
        supersetGrupo: supersetGrupo,
      ),
    );
  }

  SessaoTreino build() {
    return SessaoTreino(
      data: data,
      horaRegistrada: horaRegistrada,
      nomeTreino: nomeTreino,
      nota: nota,
      duracaoSegundos: duracaoSegundos,
      descansoTotalSegundos: descansoTotalSegundos,
      exerciciosConcluidosHoje: _exercicios.values
          .where((e) => e.series.isNotEmpty)
          .map((e) => e.build())
          .toList(),
    );
  }
}
