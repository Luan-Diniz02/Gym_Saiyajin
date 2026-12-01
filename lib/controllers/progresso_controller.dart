import 'dart:async';
import 'dart:collection';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';

import '../models/exercicio.dart';
import '../models/medida_corporal.dart';
import '../models/poder_luta.dart';
import '../models/recorde_pessoal.dart';
import '../models/serie.dart';
import '../models/sessao_treino.dart';
import '../repositories/treino_repository.dart';
import '../services/preferences_service.dart';

enum PeriodoGrafico {
  ultimos10('ÚLTIMOS 10'),
  tresMeses('3 MESES'),
  tudo('TUDO');

  final String label;
  const PeriodoGrafico(this.label);
}

enum PeriodoMapaMuscular {
  seteDias(7, '7 DIAS'),
  trintaDias(30, '30 DIAS');

  final int dias;
  final String label;
  const PeriodoMapaMuscular(this.dias, this.label);
}

enum NivelAtivacaoMuscular {
  inativo('SEM ESTÍMULO'),
  manutencao('ATIVADO'),
  ideal('ZONA IDEAL'),
  altaDemanda('SOBRECARGA');

  final String label;
  const NivelAtivacaoMuscular(this.label);
}

class TelemetriaMuscular {
  final String grupo;
  final int seriesValidas;
  final double volumeTotalKg;
  final double maior1RM;
  final NivelAtivacaoMuscular nivel;
  final double intensidadeNormalizada;

  const TelemetriaMuscular({
    required this.grupo,
    required this.seriesValidas,
    required this.volumeTotalKg,
    required this.maior1RM,
    required this.nivel,
    required this.intensidadeNormalizada,
  });
}

class ForcaRelativaItem {
  final String exercicio;
  final String grupo;
  final double umRM;
  final double ratioBw;

  const ForcaRelativaItem({
    required this.exercicio,
    required this.grupo,
    required this.umRM,
    required this.ratioBw,
  });
}

class ResumoSemanaTreino {
  final DateTime inicioSemana;
  final String labelSemana;
  final int seriesValidas;
  final double volumeTotalKg;

  const ResumoSemanaTreino({
    required this.inicioSemana,
    required this.labelSemana,
    required this.seriesValidas,
    required this.volumeTotalKg,
  });
}

class ProgressoController extends ChangeNotifier {
  final TreinoRepository _repository;
  final PreferencesService _preferencesService;

  ProgressoController({
    required TreinoRepository repository,
    required PreferencesService preferencesService,
  }) : _repository = repository,
       _preferencesService = preferencesService;

  double _pesoAtual = 69.0;
  double _altura = 1.70;
  double? _percentualGordura;
  int _diasTreinadosNaSemana = 0;
  int _metaDiasSemana = 3;
  DateTime? _dataUltimaAtualizacaoPeso;

  double? get percentualGordura => _percentualGordura;

  String? get classificacaoGordura {
    final bf = _percentualGordura;
    if (bf == null) return null;
    if (bf < 10.0) return 'MUITO DEFINIDO';
    if (bf < 15.0) return 'FÍSICO ATLÉTICO';
    if (bf < 20.0) return 'MODERADO';
    if (bf < 25.0) return 'ELEVADO';
    return 'ALTO';
  }

  PoderLuta _poderLuta = PoderLuta.zero();
  PoderLuta get poderLuta => _poderLuta;

  List<RecordePessoal> _recordesPessoais = [];
  List<RecordePessoal> get recordesPessoais =>
      UnmodifiableListView(_recordesPessoais);
  int get totalRecordes => _recordesPessoais.length;

  List<MedidaCorporal> _medidasCorporais = [];
  List<MedidaCorporal> get medidasCorporais =>
      UnmodifiableListView(_medidasCorporais);
  MedidaCorporal? get ultimaMedidaCorporal =>
      _medidasCorporais.isNotEmpty ? _medidasCorporais.last : null;

  String _exercicioFiltro = 'Nenhum exercício';
  TipoMetricaExercicio _tipoMetricaExercicioFiltro =
      TipoMetricaExercicio.pesoReps;
  PeriodoGrafico _periodoGrafico = PeriodoGrafico.tudo;
  PeriodoMapaMuscular _periodoMapaMuscular = PeriodoMapaMuscular.seteDias;
  String? _grupoMuscularSelecionado;
  final List<String> _exerciciosDisponiveis = ['Nenhum exercício'];
  final List<FlSpot> _pontosDoGraficoFiltrado = [];
  final List<String> _datasDoGrafico = [];
  final List<String> _datasCompletasDoGrafico = [];
  final List<int?> _repsDoGrafico = [];
  final List<double?> _pesosSecundariosGrafico = [];
  List<SessaoTreino> _historicoCache = [];

  double get pesoAtual => _pesoAtual;
  double get altura => _altura;
  int get diasTreinadosNaSemana => _diasTreinadosNaSemana;
  int get metaDiasSemana => _metaDiasSemana;
  PeriodoGrafico get periodoGrafico => _periodoGrafico;
  PeriodoMapaMuscular get periodoMapaMuscular => _periodoMapaMuscular;
  String? get grupoMuscularSelecionado => _grupoMuscularSelecionado;

  static const List<String> gruposMuscularesCanonicos = [
    'PEITO',
    'COSTAS',
    'QUADRÍCEPS',
    'POSTERIOR',
    'GLÚTEOS',
    'PANTURRILHAS',
    'ADUTORES',
    'OMBROS',
    'BÍCEPS',
    'TRÍCEPS',
    'ABDÔMEN',
  ];

  /// Normaliza o nome de qualquer grupo muscular para uma das 11 chaves canônicas.
  static String normalizarGrupoMuscular(String grupoRaw) {
    final g = grupoRaw
        .trim()
        .toUpperCase()
        .replaceAll('Í', 'I')
        .replaceAll('Ú', 'U')
        .replaceAll('Á', 'A')
        .replaceAll('Ç', 'C')
        .replaceAll('Ô', 'O')
        .replaceAll('Ã', 'A')
        .replaceAll('É', 'E');

    if (g.contains('PEITO') || g.contains('PEITORAL')) return 'PEITO';
    if (g.contains('COSTA') || g.contains('DORSAL') || g.contains('LOMBAR')) {
      return 'COSTAS';
    }
    if (g.contains('POSTERIOR') || g.contains('ISQUIO')) return 'POSTERIOR';
    if (g.contains('GLUTE') || g.contains('ABDUTOR')) return 'GLÚTEOS';
    if (g.contains('PANTURRILHA') || g.contains('GEMEO') || g.contains('SOLEO')) {
      return 'PANTURRILHAS';
    }
    if (g.contains('ADUTOR')) return 'ADUTORES';
    if (g.contains('QUADRICEPS') || g.contains('COXA') || g.contains('PERNA')) {
      return 'QUADRÍCEPS';
    }
    if (g.contains('OMBRO') || g.contains('DELTOIDE') || g.contains('TRAPEZIO')) {
      return 'OMBROS';
    }
    if (g.contains('BICEPS') || g.contains('ANTEBRACO')) return 'BÍCEPS';
    if (g.contains('TRICEPS')) return 'TRÍCEPS';
    if (g.contains('ABDOM') || g.contains('CORE')) return 'ABDÔMEN';
    return grupoRaw.trim().toUpperCase();
  }

  void mudarPeriodoMapaMuscular(PeriodoMapaMuscular novoPeriodo) {
    if (_periodoMapaMuscular == novoPeriodo) return;
    _periodoMapaMuscular = novoPeriodo;
    notifyListeners();
  }

  void selecionarGrupoMapaMuscular(String? grupo) {
    if (_grupoMuscularSelecionado == grupo) {
      _grupoMuscularSelecionado = null;
    } else {
      _grupoMuscularSelecionado = grupo;
    }
    notifyListeners();
  }

  /// Calcula a telemetria anatômica de séries válidas (excluindo aquecimentos)
  /// por grupo muscular dentro da janela temporal selecionada.
  Map<String, TelemetriaMuscular> calcularTelemetriaMuscular({
    int? dias,
    DateTime? dataReferencia,
  }) {
    final janelaDias = dias ?? _periodoMapaMuscular.dias;
    final ref = dataReferencia ?? DateTime.now();
    final hojeFim = DateTime(ref.year, ref.month, ref.day, 23, 59, 59);
    final dataInicio = DateTime(ref.year, ref.month, ref.day)
        .subtract(Duration(days: janelaDias - 1));

    final Map<String, int> contagemSeries = {
      for (final g in gruposMuscularesCanonicos) g: 0,
    };
    final Map<String, double> somaVolume = {
      for (final g in gruposMuscularesCanonicos) g: 0.0,
    };

    for (final sessao in _historicoCache) {
      final d = sessao.data;
      if (d == null) continue;
      if (d.isBefore(dataInicio) || d.isAfter(hojeFim)) continue;

      for (final ex in sessao.exerciciosConcluidosHoje) {
        final grupoKey = normalizarGrupoMuscular(ex.grupo);
        if (!contagemSeries.containsKey(grupoKey)) continue;

        for (final s in ex.seriesDetalhes) {
          // Séries de aquecimento (warmup) não contam como séries válidas de trabalho
          if (!s.concluida || s.isWarmup) continue;
          if (!s.isValidaParaTipo(ex.tipoMetrica)) continue;

          contagemSeries[grupoKey] = (contagemSeries[grupoKey] ?? 0) + 1;
          if (!ex.tipoMetrica.isDuracao && !ex.tipoMetrica.isAssistido) {
            final reps = s.reps ?? 0;
            final peso = s.peso ?? 0.0;
            if (peso > 0 && reps > 0) {
              somaVolume[grupoKey] =
                  (somaVolume[grupoKey] ?? 0.0) + (peso * reps);
            }
          }
        }
      }
    }

    // Escala de referência proporcional à janela (1x para 7 dias, 4x para 30 dias)
    final int fatorEscala = janelaDias >= 28 ? 4 : 1;
    final int limiarIdeal = 6 * fatorEscala;
    final int limiarSobrecarga = 13 * fatorEscala;
    final int tetoVisual = 16 * fatorEscala;

    final Map<String, TelemetriaMuscular> resultado = {};
    for (final grupo in gruposMuscularesCanonicos) {
      final int series = contagemSeries[grupo] ?? 0;
      final double volume = somaVolume[grupo] ?? 0.0;
      final double max1RM = _poderLuta.maiores1RMPorGrupo[grupo] ?? 0.0;

      NivelAtivacaoMuscular nivel;
      if (series <= 0) {
        nivel = NivelAtivacaoMuscular.inativo;
      } else if (series < limiarIdeal) {
        nivel = NivelAtivacaoMuscular.manutencao;
      } else if (series < limiarSobrecarga) {
        nivel = NivelAtivacaoMuscular.ideal;
      } else {
        nivel = NivelAtivacaoMuscular.altaDemanda;
      }

      final double intensidade =
          series <= 0 ? 0.0 : (series / tetoVisual).clamp(0.15, 1.0);

      resultado[grupo] = TelemetriaMuscular(
        grupo: grupo,
        seriesValidas: series,
        volumeTotalKg: volume,
        maior1RM: max1RM,
        nivel: nivel,
        intensidadeNormalizada: intensidade,
      );
    }

    return resultado;
  }

  /// Retorna a lista de grupos musculares negligenciados (0 séries no período)
  /// para alertar o atleta sobre pontos fracos na armadura.
  List<String> obterPontosFracosMusculares({
    Map<String, TelemetriaMuscular>? telemetria,
  }) {
    final mapa = telemetria ?? calcularTelemetriaMuscular();
    final temAlgumTreino = mapa.values.any((t) => t.seriesValidas > 0);
    if (!temAlgumTreino) return const [];
    return mapa.values
        .where((t) => t.seriesValidas == 0)
        .map((t) => t.grupo)
        .toList();
  }

  String get dataUltimaAtualizacaoFormatada {
    final data = _dataUltimaAtualizacaoPeso;
    if (data == null) return '--';

    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final dataSemHorario = DateTime(data.year, data.month, data.day);
    if (dataSemHorario == hoje) {
      return 'Hoje';
    }

    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year.toString();
    return '$dia/$mes/$ano';
  }

  String get exercicioFiltro => _exercicioFiltro;
  TipoMetricaExercicio get tipoMetricaExercicioFiltro =>
      _tipoMetricaExercicioFiltro;
  List<String> get exerciciosDisponiveis =>
      UnmodifiableListView(_exerciciosDisponiveis);
  List<String> get datasDoGrafico => UnmodifiableListView(_datasDoGrafico);
  List<String> get datasCompletasDoGrafico =>
      UnmodifiableListView(_datasCompletasDoGrafico);
  List<int?> get repsDoGrafico => UnmodifiableListView(_repsDoGrafico);
  List<double?> get pesosSecundariosGrafico =>
      UnmodifiableListView(_pesosSecundariosGrafico);

  List<FlSpot> get pontosDoGraficoFiltrado =>
      UnmodifiableListView(_pontosDoGraficoFiltrado);

  /// Calcula até [maxLabels] índices espaçados uniformemente no eixo X,
  /// garantindo sempre o primeiro (0) e o último (total - 1) ponto.
  static Set<int> calcularIndicesVisiveisEixoX(
    int totalPontos, {
    int maxLabels = 5,
  }) {
    if (totalPontos <= 0) return const {};
    if (totalPontos <= maxLabels) {
      return Set<int>.from(List<int>.generate(totalPontos, (i) => i));
    }
    final Set<int> indices = {};
    for (int k = 0; k < maxLabels; k++) {
      final idx = ((k * (totalPontos - 1)) / (maxLabels - 1)).round();
      indices.add(idx);
    }
    return indices;
  }

  double calcularIMC() => _pesoAtual / (_altura * _altura);

  double get imc => calcularIMC();

  String get classificacaoImc {
    final valorImc = imc;
    if (valorImc < 18.5) return 'ABAIXO DO PESO';
    if (valorImc < 25.0) return 'PESO NORMAL';
    if (valorImc < 30.0) return 'SOBREPESO';
    if (valorImc < 35.0) return 'OBESIDADE GRAU I';
    if (valorImc < 40.0) return 'OBESIDADE GRAU II';
    return 'OBESIDADE GRAU III';
  }

  Future<void> carregarDados() async {
    await _carregarPreferencias();

    final historico = await _repository.buscarHistoricoTreinos();
    _historicoCache = historico;

    _calcularDiasAtivos(historico);
    _atualizarListaExercicios(historico);
    _recalcularDadosGrafico();

    _recordesPessoais = await _repository.buscarRecordesPessoais();
    _poderLuta = PoderLuta.calcular(
      recordes: _recordesPessoais,
      historico: _historicoCache,
    );

    await _carregarMedidasCorporais();

    notifyListeners();
  }

  Future<void> _carregarMedidasCorporais() async {
    try {
      var medidas = await _repository.buscarMedidasCorporais();
      if (medidas.isEmpty && _pesoAtual > 0) {
        await _repository.salvarMedidaCorporal(
          MedidaCorporal(
            data: _dataUltimaAtualizacaoPeso ?? DateTime.now(),
            pesoKg: _pesoAtual,
            gorduraPct: _percentualGordura,
          ),
        );
        medidas = await _repository.buscarMedidasCorporais();
      }
      _medidasCorporais = medidas;
    } catch (_) {
      _medidasCorporais = [];
    }
  }

  void _calcularDiasAtivos(List<SessaoTreino> historico) {
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);

    // Obtém o domingo da semana atual
    final diasDesdeDomingo = hoje.weekday % 7;
    final inicioSemana = hoje.subtract(Duration(days: diasDesdeDomingo));

    final Set<String> diasUnicos = {};
    for (final sessao in historico) {
      final data = sessao.data;
      if (data == null) continue;

      final diaSessao = DateTime(data.year, data.month, data.day);
      if (diaSessao.isBefore(inicioSemana) || diaSessao.isAfter(hoje)) continue;

      diasUnicos.add('${diaSessao.year}-${diaSessao.month}-${diaSessao.day}');
    }

    _diasTreinadosNaSemana = diasUnicos.length;
  }

  final Map<String, String> _gruposExercicios = {};
  Map<String, String> get gruposExercicios => _gruposExercicios;

  void _atualizarListaExercicios(List<SessaoTreino> historico) {
    final Set<String> unicos = {};
    _gruposExercicios.clear();
    for (final sessao in historico) {
      for (final exercicio in sessao.exerciciosConcluidosHoje) {
        final nome = exercicio.nome.trim();
        if (nome.isNotEmpty) {
          unicos.add(nome);
          if (exercicio.grupo.trim().isNotEmpty) {
            _gruposExercicios[nome] = exercicio.grupo.trim();
          }
        }
      }
    }

    _exerciciosDisponiveis
      ..clear()
      ..addAll(
        unicos.isEmpty ? ['Nenhum exercício'] : unicos.toList()
          ..sort(),
      );

    if (!_exerciciosDisponiveis.contains(_exercicioFiltro)) {
      _exercicioFiltro = _exerciciosDisponiveis.first;
    }
  }

  void _recalcularDadosGrafico() {
    if (_exercicioFiltro == 'Nenhum exercício') {
      _tipoMetricaExercicioFiltro = TipoMetricaExercicio.pesoReps;
      _pontosDoGraficoFiltrado.clear();
      _datasDoGrafico.clear();
      _datasCompletasDoGrafico.clear();
      _repsDoGrafico.clear();
      _pesosSecundariosGrafico.clear();
      return;
    }

    final sessoesComExercicio =
        _historicoCache
            .where(
              (sessao) => sessao.exerciciosConcluidosHoje.any(
                (ex) => ex.nome == _exercicioFiltro,
              ),
            )
            .toList()
          ..sort((a, b) {
            final dataA = a.data;
            final dataB = b.data;
            if (dataA == null && dataB == null) {
              return (a.id ?? 0).compareTo(b.id ?? 0);
            }
            if (dataA == null) return -1;
            if (dataB == null) return 1;
            return dataA.compareTo(dataB);
          });

    TipoMetricaExercicio tipoDetectado = TipoMetricaExercicio.pesoReps;
    for (final sessao in sessoesComExercicio.reversed) {
      final ex = sessao.exerciciosConcluidosHoje
          .where((e) => e.nome == _exercicioFiltro)
          .firstOrNull;
      if (ex != null) {
        tipoDetectado = ex.tipoMetrica;
        break;
      }
    }
    _tipoMetricaExercicioFiltro = tipoDetectado;

    final List<({double valorY, int? reps, double? pesoExtra, DateTime? data})>
        registrosValidos = [];

    for (final sessao in sessoesComExercicio) {
      final melhorSerie = _buscarMelhorSerie(
        sessao.exerciciosConcluidosHoje,
        _exercicioFiltro,
        tipoDetectado,
      );
      if (melhorSerie == null) continue;
      registrosValidos.add((
        valorY: melhorSerie.$1,
        reps: melhorSerie.$2,
        pesoExtra: melhorSerie.$3,
        data: sessao.data,
      ));
    }

    // Aplica filtro de período selecionado
    List<({double valorY, int? reps, double? pesoExtra, DateTime? data})>
        registrosRecortados;
    switch (_periodoGrafico) {
      case PeriodoGrafico.ultimos10:
        if (registrosValidos.length > 10) {
          registrosRecortados = registrosValidos.sublist(
            registrosValidos.length - 10,
          );
        } else {
          registrosRecortados = registrosValidos;
        }
      case PeriodoGrafico.tresMeses:
        final dataReferencia =
            registrosValidos.lastOrNull?.data ?? DateTime.now();
        final dataCorte = dataReferencia.subtract(const Duration(days: 90));
        final filtrados90d = registrosValidos
            .where((r) => r.data == null || !r.data!.isBefore(dataCorte))
            .toList();
        // Caso o usuário tenha menos de 2 registros nos últimos 3 meses, exibe os últimos disponíveis (até 10)
        if (filtrados90d.length < 2 && registrosValidos.length >= 2) {
          registrosRecortados = registrosValidos.length > 10
              ? registrosValidos.sublist(registrosValidos.length - 10)
              : registrosValidos;
        } else {
          registrosRecortados = filtrados90d;
        }
      case PeriodoGrafico.tudo:
        registrosRecortados = registrosValidos;
    }

    _pontosDoGraficoFiltrado.clear();
    _datasDoGrafico.clear();
    _datasCompletasDoGrafico.clear();
    _repsDoGrafico.clear();
    _pesosSecundariosGrafico.clear();

    for (int i = 0; i < registrosRecortados.length; i++) {
      final item = registrosRecortados[i];
      _pontosDoGraficoFiltrado.add(FlSpot(i.toDouble(), item.valorY));
      _repsDoGrafico.add(item.reps);
      _pesosSecundariosGrafico.add(item.pesoExtra);

      final data = item.data;
      if (data == null) {
        _datasDoGrafico.add('--/--');
        _datasCompletasDoGrafico.add('--/--/----');
      } else {
        final dia = data.day.toString().padLeft(2, '0');
        final mes = data.month.toString().padLeft(2, '0');
        final ano = data.year.toString();
        _datasDoGrafico.add('$dia/$mes');
        _datasCompletasDoGrafico.add('$dia/$mes/$ano');
      }
    }
  }

  (double, int?, double?)? _buscarMelhorSerie(
    List<Exercicio> exercicios,
    String nomeExercicio,
    TipoMetricaExercicio tipoMetrica,
  ) {
    final Iterable<Serie> series = exercicios
        .where((exercicio) => exercicio.nome == nomeExercicio)
        .expand((exercicio) => exercicio.seriesDetalhes);

    if (tipoMetrica.isDuracao) {
      int? maxDuracao;
      double? melhorPeso;
      for (final serie in series) {
        if (serie.isWarmup) continue;
        final dur = serie.duracaoSegundos;
        if (dur == null || dur <= 0) continue;
        final peso = serie.peso ?? 0.0;
        if (maxDuracao == null ||
            dur > maxDuracao ||
            (dur == maxDuracao && peso > (melhorPeso ?? 0.0))) {
          maxDuracao = dur;
          melhorPeso = peso;
        }
      }
      if (maxDuracao == null) return null;
      return (maxDuracao.toDouble(), null, melhorPeso);
    }

    if (tipoMetrica.isAssistido) {
      double? menorContrapeso;
      int? melhReps;
      for (final serie in series) {
        if (serie.isWarmup) continue;
        final peso = serie.peso;
        if (peso == null || peso < 0) continue;
        if (menorContrapeso == null ||
            peso < menorContrapeso ||
            (peso == menorContrapeso && (serie.reps ?? 0) > (melhReps ?? 0))) {
          menorContrapeso = peso;
          melhReps = serie.reps;
        }
      }
      if (menorContrapeso == null) return null;
      return (menorContrapeso, melhReps, null);
    }

    double? maximo;
    int? melhReps;
    for (final serie in series) {
      if (serie.isWarmup) continue;
      final peso = serie.peso;
      if (peso == null) continue;
      if (maximo == null ||
          peso > maximo ||
          (peso == maximo && (serie.reps ?? 0) > (melhReps ?? 0))) {
        maximo = peso;
        melhReps = serie.reps;
      }
    }
    if (maximo == null) return null;
    return (maximo, melhReps, null);
  }

  void mudarPeriodoGrafico(PeriodoGrafico novoPeriodo) {
    if (_periodoGrafico == novoPeriodo) return;
    _periodoGrafico = novoPeriodo;
    _recalcularDadosGrafico();
    notifyListeners();
  }

  void mudarExercicioFiltro(String novoExercicio) {
    if (!_exerciciosDisponiveis.contains(novoExercicio)) return;
    _exercicioFiltro = novoExercicio;
    _recalcularDadosGrafico();
    notifyListeners();
  }

  void atualizarFiltroExercicio(String novoExercicio) {
    mudarExercicioFiltro(novoExercicio);
  }

  void atualizarMedidas({
    required double peso,
    required double altura,
    double? percentualGordura,
    double? bracoCm,
    double? cinturaCm,
    double? coxaCm,
    double? peitoCm,
    DateTime? dataRegistro,
  }) {
    final agora = dataRegistro ?? DateTime.now();
    _pesoAtual = peso;
    _altura = altura;
    _percentualGordura = percentualGordura;
    _dataUltimaAtualizacaoPeso = agora;
    _salvarPreferencias();
    unawaited(
      registrarMedidaCorporal(
        MedidaCorporal(
          data: agora,
          pesoKg: peso,
          gorduraPct: percentualGordura,
          bracoCm: bracoCm,
          cinturaCm: cinturaCm,
          coxaCm: coxaCm,
          peitoCm: peitoCm,
        ),
      ),
    );
    notifyListeners();
  }

  Future<void> registrarMedidaCorporal(MedidaCorporal medida) async {
    try {
      await _repository.salvarMedidaCorporal(medida);
      _medidasCorporais = await _repository.buscarMedidasCorporais();
      if (_medidasCorporais.isNotEmpty) {
        final ultima = _medidasCorporais.last;
        if (ultima.pesoKg != null) {
          _pesoAtual = ultima.pesoKg!;
        }
        _percentualGordura = ultima.gorduraPct;
        _dataUltimaAtualizacaoPeso = ultima.data;
        await _salvarPreferencias();
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> excluirMedidaCorporal(int id) async {
    try {
      await _repository.excluirMedidaCorporal(id);
      _medidasCorporais = await _repository.buscarMedidasCorporais();
      notifyListeners();
    } catch (_) {}
  }

  /// Calcula o ranking de força relativa (`1RM estimado / peso corporal`).
  List<ForcaRelativaItem> calcularForcaRelativa({int limite = 3}) {
    if (_pesoAtual <= 0) return const [];
    final itens = <ForcaRelativaItem>[];
    for (final pr in _recordesPessoais) {
      if (pr.tipoMetrica.isDuracao || pr.tipoMetrica.isAssistido) continue;
      if (pr.umRepMaxEstimado <= 0) continue;
      itens.add(
        ForcaRelativaItem(
          exercicio: pr.exercicioNome,
          grupo: pr.grupo,
          umRM: pr.umRepMaxEstimado,
          ratioBw: pr.umRepMaxEstimado / _pesoAtual,
        ),
      );
    }
    itens.sort((a, b) => b.ratioBw.compareTo(a.ratioBw));
    return itens.take(limite).toList();
  }

  /// Calcula a tendência semanal (últimas [semanas] semanas, Domingo a Sábado)
  /// de séries válidas e volume total (kg), com filtro opcional por grupo muscular.
  List<ResumoSemanaTreino> calcularTendenciaSemanal({
    int semanas = 8,
    String? grupoFiltro,
    DateTime? referencia,
  }) {
    final totalSemanas = semanas.clamp(1, 24);
    final ref = referencia ?? DateTime.now();
    final hoje = DateTime(ref.year, ref.month, ref.day);
    final diasDesdeDomingo = hoje.weekday % 7;
    final inicioSemanaAtual = hoje.subtract(Duration(days: diasDesdeDomingo));

    final filtroNormalizado =
        (grupoFiltro != null && grupoFiltro.isNotEmpty && grupoFiltro != 'TODOS')
            ? normalizarGrupoMuscular(grupoFiltro)
            : null;

    final resultado = <ResumoSemanaTreino>[];
    for (int i = totalSemanas - 1; i >= 0; i--) {
      final inicio = inicioSemanaAtual.subtract(Duration(days: i * 7));
      final fim = inicio.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));

      int seriesValidas = 0;
      double volumeKg = 0.0;

      for (final sessao in _historicoCache) {
        final d = sessao.data;
        if (d == null) continue;
        if (d.isBefore(inicio) || d.isAfter(fim)) continue;

        for (final ex in sessao.exerciciosConcluidosHoje) {
          if (filtroNormalizado != null &&
              normalizarGrupoMuscular(ex.grupo) != filtroNormalizado) {
            continue;
          }
          for (final s in ex.seriesDetalhes) {
            if (!s.concluida || s.isWarmup) continue;
            if (!s.isValidaParaTipo(ex.tipoMetrica)) continue;
            seriesValidas++;
            if (!ex.tipoMetrica.isDuracao && !ex.tipoMetrica.isAssistido) {
              final p = s.peso ?? 0.0;
              final r = s.reps ?? 0;
              if (p > 0 && r > 0) {
                volumeKg += p * r;
              }
            }
          }
        }
      }

      final dia = inicio.day.toString().padLeft(2, '0');
      final mes = inicio.month.toString().padLeft(2, '0');
      resultado.add(
        ResumoSemanaTreino(
          inicioSemana: inicio,
          labelSemana: '$dia/$mes',
          seriesValidas: seriesValidas,
          volumeTotalKg: volumeKg,
        ),
      );
    }

    return resultado;
  }

  void atualizarMetaDiasSemana(int novaMeta) {
    if (novaMeta < 1 || novaMeta > 7) return;
    _metaDiasSemana = novaMeta;
    _salvarPreferencias();
    notifyListeners();
  }

  Future<void> _salvarPreferencias() async {
    await _preferencesService.salvarDouble(
      PreferencesService.keyPesoAtual,
      _pesoAtual,
    );
    await _preferencesService.salvarDouble(
      PreferencesService.keyAltura,
      _altura,
    );
    await _preferencesService.salvarInt(
      PreferencesService.keyMetaDiasSemana,
      _metaDiasSemana,
    );

    final gordura = _percentualGordura;
    if (gordura != null) {
      await _preferencesService.salvarDouble(
        PreferencesService.keyPercentualGordura,
        gordura,
      );
    } else {
      await _preferencesService.remover(
        PreferencesService.keyPercentualGordura,
      );
    }

    final data = _dataUltimaAtualizacaoPeso;
    if (data != null) {
      await _preferencesService.salvarString(
        PreferencesService.keyDataUltimaAtualizacaoPeso,
        data.toIso8601String(),
      );
    } else {
      await _preferencesService.remover(
        PreferencesService.keyDataUltimaAtualizacaoPeso,
      );
    }
  }

  Future<void> _carregarPreferencias() async {
    final pesoSalvo = await _preferencesService.lerDouble(
      PreferencesService.keyPesoAtual,
    );
    if (pesoSalvo != null) {
      _pesoAtual = pesoSalvo;
    }

    final alturaSalva = await _preferencesService.lerDouble(
      PreferencesService.keyAltura,
    );
    if (alturaSalva != null) {
      _altura = alturaSalva;
    }

    final gorduraSalva = await _preferencesService.lerDouble(
      PreferencesService.keyPercentualGordura,
    );
    _percentualGordura = gorduraSalva;

    final metaSalva = await _preferencesService.lerInt(
      PreferencesService.keyMetaDiasSemana,
    );
    if (metaSalva != null) {
      _metaDiasSemana = metaSalva;
    }

    final dataSalva = await _preferencesService.lerString(
      PreferencesService.keyDataUltimaAtualizacaoPeso,
    );
    _dataUltimaAtualizacaoPeso = (dataSalva != null && dataSalva.isNotEmpty)
        ? DateTime.tryParse(dataSalva)
        : null;

    notifyListeners();
  }

  /// Calcula quantos recordes pessoais (PRs) foram superados em uma sessão específica,
  /// reconstituindo cronologicamente o histórico até o momento daquela sessão.
  int obterPRsDaSessao(SessaoTreino sessaoAlvo) {
    return obterMapaPRsDaSessao(sessaoAlvo).length;
  }

  /// Retorna um mapa associando o nome normalizado (lowercase/trimmed) de cada
  /// exercício que bateu PR na [sessaoAlvo] ao índice (`0-based`) da série ápice
  /// que conquistou aquele recorde (Opção A).
  Map<String, int> obterMapaPRsDaSessao(SessaoTreino sessaoAlvo) {
    final poolSessoes = List<SessaoTreino>.from(_historicoCache);
    final jaContem = poolSessoes.any(
      (s) =>
          (sessaoAlvo.id != null && s.id == sessaoAlvo.id) ||
          (sessaoAlvo.data != null &&
              s.data != null &&
              s.data!.isAtSameMomentAs(sessaoAlvo.data!)),
    );
    if (!jaContem) {
      poolSessoes.add(sessaoAlvo);
    }

    if (poolSessoes.isEmpty) return const {};

    // Ordena o histórico cronologicamente crescente
    poolSessoes.sort((a, b) {
      final dataA = a.data ?? DateTime(1970);
      final dataB = b.data ?? DateTime(1970);
      final comp = dataA.compareTo(dataB);
      if (comp != 0) return comp;
      return (a.id ?? 0).compareTo(b.id ?? 0);
    });

    final Map<String, RecordePessoal> recordesPrevios = {};

    for (final sessao in poolSessoes) {
      final isSessaoAlvo =
          (sessaoAlvo.id != null && sessao.id == sessaoAlvo.id) ||
          (sessao.data != null &&
              sessaoAlvo.data != null &&
              sessao.data!.isAtSameMomentAs(sessaoAlvo.data!));

      if (isSessaoAlvo) {
        final Map<String, int> mapaPRs = {};

        for (final ex in sessaoAlvo.exerciciosConcluidosHoje) {
          final chave = ex.nome.trim().toLowerCase();
          final previo = recordesPrevios[chave];
          final metrica = ex.tipoMetrica;

          if (previo != null) {
            int? indiceSerieApice;
            double apicePeso = 0.0;
            int apiceReps = 0;
            double apice1RM = 0.0;
            int apiceDuracao = 0;
            double apicePesoDuracao = 0.0;

            for (int i = 0; i < ex.seriesDetalhes.length; i++) {
              final s = ex.seriesDetalhes[i];
              if (!s.concluida || s.isWarmup || !s.isValidaParaTipo(metrica)) {
                continue;
              }

              if (!previo.superaSerie(s, tipo: metrica)) continue;

              if (metrica.isDuracao) {
                final dur = s.duracaoSegundos ?? 0;
                final p = s.peso ?? 0.0;
                final ehNovaApice =
                    indiceSerieApice == null ||
                    RecordePessoal.bateuDuracao(
                      duracaoSegundos: dur,
                      peso: p,
                      baseDuracaoSegundos: apiceDuracao,
                      basePeso: apicePesoDuracao,
                    );
                if (ehNovaApice) {
                  indiceSerieApice = i;
                  apiceDuracao = dur;
                  apicePesoDuracao = p;
                }
                continue;
              }

              final p = s.peso ?? 0.0;
              final r = s.reps ?? 0;
              if (metrica.isAssistido) {
                final ehNovaApice =
                    indiceSerieApice == null ||
                    RecordePessoal.bateuAssistido(
                      peso: p,
                      reps: r,
                      baseCarga: apicePeso,
                      baseReps: apiceReps,
                    );
                if (ehNovaApice) {
                  indiceSerieApice = i;
                  apicePeso = p;
                  apiceReps = r;
                }
                continue;
              }

              final umRM = p > 0 ? RecordePessoal.calcular1RM(p, r) : 0.0;
              final ehNovaApice =
                  indiceSerieApice == null ||
                  p > apicePeso ||
                  (p == apicePeso && r > apiceReps) ||
                  (p == apicePeso && umRM > apice1RM) ||
                  (apicePeso <= previo.cargaMaxima && umRM > apice1RM);

              if (ehNovaApice) {
                indiceSerieApice = i;
                apicePeso = p;
                apiceReps = r;
                apice1RM = umRM;
              }
            }

            if (indiceSerieApice != null) {
              mapaPRs[chave] = indiceSerieApice;
            }
          }
        }
        return mapaPRs;
      }

      // Atualiza os recordes prévios acumulados para os próximos treinos
      for (final ex in sessao.exerciciosConcluidosHoje) {
        final chave = ex.nome.trim().toLowerCase();
        final metrica = ex.tipoMetrica;
        final atualPrev = recordesPrevios[chave];

        double melhorP = atualPrev?.cargaMaxima ?? 0.0;
        int melhorR = atualPrev?.repsCargaMaxima ?? 0;
        double melhor1RM = atualPrev?.umRepMaxEstimado ?? 0.0;
        int melhorDuracao = atualPrev?.duracaoMaximaSegundos ?? 0;
        double melhorPesoDuracao = atualPrev?.pesoDuracaoMaxima ?? 0.0;
        bool temRegistro = atualPrev != null;

        for (final s in ex.seriesDetalhes) {
          if (!s.concluida || s.isWarmup || !s.isValidaParaTipo(metrica)) {
            continue;
          }

          if (metrica.isDuracao) {
            final dur = s.duracaoSegundos ?? 0;
            final p = s.peso ?? 0.0;
            if (!temRegistro ||
                RecordePessoal.bateuDuracao(
                  duracaoSegundos: dur,
                  peso: p,
                  baseDuracaoSegundos: melhorDuracao,
                  basePeso: melhorPesoDuracao,
                )) {
              melhorDuracao = dur;
              melhorPesoDuracao = p;
            }
            temRegistro = true;
            continue;
          }

          final p = s.peso ?? 0.0;
          final r = s.reps ?? 0;

          if (metrica.isAssistido) {
            if (!temRegistro ||
                RecordePessoal.bateuAssistido(
                  peso: p,
                  reps: r,
                  baseCarga: melhorP,
                  baseReps: melhorR,
                )) {
              melhorP = p;
              melhorR = r;
            }
            temRegistro = true;
            continue;
          }

          if (metrica.isPesoCorporal) {
            if (!temRegistro ||
                p > melhorP ||
                (p == melhorP && r > melhorR)) {
              melhorP = p;
              melhorR = r;
            }
            if (p > 0) {
              final umRM = RecordePessoal.calcular1RM(p, r);
              if (umRM > melhor1RM) melhor1RM = umRM;
            }
            temRegistro = true;
            continue;
          }

          final umRM = RecordePessoal.calcular1RM(p, r);
          if (!temRegistro ||
              RecordePessoal.bateuCarga(
                peso: p,
                reps: r,
                baseCarga: melhorP,
                baseReps: melhorR,
              )) {
            melhorP = p;
            melhorR = r;
          }
          if (umRM > melhor1RM) {
            melhor1RM = umRM;
          }
          temRegistro = true;
        }

        if (temRegistro) {
          recordesPrevios[chave] = RecordePessoal(
            exercicioNome: ex.nome,
            grupo: ex.grupo,
            tipoMetrica: metrica,
            cargaMaxima: melhorP,
            repsCargaMaxima: melhorR,
            umRepMaxEstimado: melhor1RM,
            peso1RM: melhorP,
            reps1RM: melhorR,
            duracaoMaximaSegundos: melhorDuracao,
            pesoDuracaoMaxima: melhorPesoDuracao,
          );
        }
      }
    }

    return const {};
  }

  @visibleForTesting
  void definirHistoricoParaTeste(
    List<SessaoTreino> historico, {
    PoderLuta? poderLuta,
  }) {
    _historicoCache = List<SessaoTreino>.from(historico);
    if (poderLuta != null) {
      _poderLuta = poderLuta;
    }
    notifyListeners();
  }
}
