import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/sessao_treino.dart';
import '../repositories/treino_repository.dart';
import '../services/backup_service.dart';
import '../services/csv_export_service.dart';
import '../services/csv_import_service.dart';

class HistoricoDia {
  final String dataLabel;
  final SessaoTreino sessao;

  const HistoricoDia({
    required this.dataLabel,
    required this.sessao,
  });
}

class ComparativoSessao {
  final double deltaVolumeKg;
  final int deltaSeries;
  final DateTime? sessaoAnteriorData;

  const ComparativoSessao({
    required this.deltaVolumeKg,
    required this.deltaSeries,
    this.sessaoAnteriorData,
  });

  bool get evoluiu => deltaVolumeKg > 0;
  bool get regrediu => deltaVolumeKg < 0;

  String get deltaVolumeFormatado {
    final absVal = deltaVolumeKg.abs();
    final sinal = deltaVolumeKg >= 0 ? '+' : '-';
    if (absVal >= 1000) {
      return '$sinal${(absVal / 1000).toStringAsFixed(1)}t';
    }
    return '$sinal${absVal.round()} kg';
  }
}

class HistoricoController extends ChangeNotifier {
  final TreinoRepository _repository;
  final BackupService _backupService;
  final CsvExportService _csvExportService;
  final CsvImportService _csvImportService;
  final List<SessaoTreino> _sessoesTreino = [];
  bool _isProcessandoBackup = false;
  bool _isLoading = true;

  HistoricoController({
    required TreinoRepository repository,
    BackupService? backupService,
    CsvExportService? csvExportService,
    CsvImportService? csvImportService,
  })  : _repository = repository,
        _backupService = backupService ?? BackupService(repository: repository),
        _csvExportService =
            csvExportService ?? CsvExportService(repository: repository),
        _csvImportService =
            csvImportService ?? CsvImportService(repository: repository);

  bool get isProcessandoBackup => _isProcessandoBackup;
  bool get isLoading => _isLoading;

  Future<void> carregarHistorico() async {
    _isLoading = true;
    notifyListeners();
    try {
      final sessoes = await _repository.buscarHistoricoTreinos();
      _sessoesTreino
        ..clear()
        ..addAll(sessoes);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> excluirSessao(int sessaoId) async {
    await _repository.excluirSessaoTreino(sessaoId);
    _sessoesTreino.removeWhere((sessao) => sessao.id == sessaoId);
    notifyListeners();
  }

  Future<void> atualizarSessao(SessaoTreino sessaoAtualizada) async {
    await _repository.atualizarSessaoCompleta(sessaoAtualizada);
    final index = _sessoesTreino.indexWhere((s) => s.id == sessaoAtualizada.id);
    if (index != -1) {
      _sessoesTreino[index] = sessaoAtualizada;
    }
    _sessoesTreino.sort((a, b) {
      final dataA = a.data ?? DateTime.fromMillisecondsSinceEpoch(0);
      final dataB = b.data ?? DateTime.fromMillisecondsSinceEpoch(0);
      return dataB.compareTo(dataA);
    });
    notifyListeners();
  }

  /// Volume total consolidado de todas as sessões do histórico em kg
  double get volumeTotalGeral {
    double total = 0.0;
    for (final sessao in _sessoesTreino) {
      total += sessao.volumeTotal;
    }
    return total;
  }

  /// Tempo total de treino de todas as sessões em minutos
  int get tempoTotalMinutosGeral {
    int totalSegundos = 0;
    for (final sessao in _sessoesTreino) {
      totalSegundos += sessao.duracaoSegundos;
    }
    return totalSegundos ~/ 60;
  }

  /// Distância calculada em quilômetros no Caminho da Serpente (Meta: 1.000.000 km)
  double get distanciaCaminhoSerpenteKm {
    return (volumeTotalGeral / 10.0) + (tempoTotalMinutosGeral * 2.0);
  }

  /// Progresso percentual da travessia rumo ao planeta do Sr. Kaioh (0.0 a 1.0)
  double get progressoCaminhoSerpente {
    return (distanciaCaminhoSerpenteKm / 1000000.0).clamp(0.0, 1.0);
  }

  /// Marco canônico atual da jornada no Caminho da Serpente
  String get marcoCaminhoSerpente {
    final km = distanciaCaminhoSerpenteKm;
    if (km >= 1000000.0) {
      return 'Planeta do Sr. Kaioh (Travessia Concluída!)';
    } else if (km >= 800000.0) {
      return 'Cabeça da Serpente (Aterrissagem Iminente)';
    } else if (km >= 500000.0) {
      return 'Fim do Nevoeiro do Outro Mundo';
    } else if (km >= 200000.0) {
      return 'Palácio da Princesa Serpente';
    } else if (km >= 50000.0) {
      return 'Região das Nuvens Amarelas';
    } else {
      return 'Cauda da Serpente (Início da Jornada)';
    }
  }

  Future<BackupResult> exportarBackup() async {
    _isProcessandoBackup = true;
    notifyListeners();
    try {
      return await _backupService.exportarBackup();
    } finally {
      _isProcessandoBackup = false;
      notifyListeners();
    }
  }

  Future<BackupResult> importarBackup({required bool mesclar}) async {
    _isProcessandoBackup = true;
    notifyListeners();
    try {
      final resultado = await _backupService.importarBackup(mesclar: mesclar);
      if (resultado.sucesso) {
        await carregarHistorico();
      }
      return resultado;
    } finally {
      _isProcessandoBackup = false;
      notifyListeners();
    }
  }

  Future<BackupResult> exportarCsv() async {
    _isProcessandoBackup = true;
    notifyListeners();
    try {
      return await _csvExportService.exportarCsv();
    } finally {
      _isProcessandoBackup = false;
      notifyListeners();
    }
  }

  Future<CsvImportPreview?> selecionarEAnalisarCsv() async {
    _isProcessandoBackup = true;
    notifyListeners();
    try {
      return await _csvImportService.selecionarEAnalisarArquivoCsv();
    } finally {
      _isProcessandoBackup = false;
      notifyListeners();
    }
  }

  Future<BackupResult> confirmarImportacaoCsv({
    required CsvImportPreview preview,
    required Map<String, CsvMapeamentoExercicio> mapeamentosEditados,
    required bool mesclar,
  }) async {
    _isProcessandoBackup = true;
    notifyListeners();
    try {
      final resultado = await _csvImportService.confirmarImportacao(
        preview: preview,
        mapeamentosEditados: mapeamentosEditados,
        mesclar: mesclar,
      );
      if (resultado.sucesso) {
        await carregarHistorico();
      }
      return resultado;
    } finally {
      _isProcessandoBackup = false;
      notifyListeners();
    }
  }

  String _formatarData(DateTime? data) {
    if (data == null) return 'Sem data';
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year.toString();
    return '$dia/$mes/$ano';
  }

  List<SessaoTreino> get sessoesTreino => UnmodifiableListView(_sessoesTreino);

  List<HistoricoDia> get historicoTreinos => UnmodifiableListView(
        _sessoesTreino
            .map(
              (sessao) => HistoricoDia(
                dataLabel: _formatarData(sessao.data),
                sessao: sessao,
              ),
            )
            .toList(),
      );

  /// Agrupa as sessões realizadas em um determinado mês e ano pelo dia do mês (`1..31`).
  Map<int, List<HistoricoDia>> obterDiasTreinadosNoMes(int ano, int mes) {
    final mapa = <int, List<HistoricoDia>>{};
    for (final sessao in _sessoesTreino) {
      final d = sessao.data;
      if (d == null || d.year != ano || d.month != mes) continue;
      mapa.putIfAbsent(d.day, () => []).add(
            HistoricoDia(
              dataLabel: _formatarData(d),
              sessao: sessao,
            ),
          );
    }
    return mapa;
  }

  /// Retorna todas as sessões realizadas em uma data específica (`ano/mês/dia`).
  List<HistoricoDia> obterSessoesDoDia(DateTime data) {
    return _sessoesTreino
        .where((s) {
          final d = s.data;
          return d != null &&
              d.year == data.year &&
              d.month == data.month &&
              d.day == data.day;
        })
        .map(
          (sessao) => HistoricoDia(
            dataLabel: _formatarData(sessao.data),
            sessao: sessao,
          ),
        )
        .toList();
  }

  /// Calcula a sequência atual (*streak*) de semanas consecutivas com pelo menos 1 treino.
  /// Se na semana atual ainda não houve treino, verifica a partir da semana imediatamente anterior.
  int calcularSequenciaSemanas({DateTime? referencia}) {
    if (_sessoesTreino.isEmpty) return 0;

    final agora = referencia ?? DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final inicioSemanaAtual =
        hoje.subtract(Duration(days: hoje.weekday % 7));

    final semanasComTreino = <DateTime>{};
    for (final sessao in _sessoesTreino) {
      final d = sessao.data;
      if (d == null) continue;
      final diaNormalizado = DateTime(d.year, d.month, d.day);
      final inicioSemana = diaNormalizado.subtract(
        Duration(days: diaNormalizado.weekday % 7),
      );
      semanasComTreino.add(inicioSemana);
    }

    DateTime cursorSemana = inicioSemanaAtual;
    if (!semanasComTreino.contains(cursorSemana)) {
      final semanaAnterior = cursorSemana.subtract(const Duration(days: 7));
      if (!semanasComTreino.contains(semanaAnterior)) {
        return 0;
      }
      cursorSemana = semanaAnterior;
    }

    int sequencia = 0;
    while (semanasComTreino.contains(cursorSemana)) {
      sequencia++;
      cursorSemana = cursorSemana.subtract(const Duration(days: 7));
    }
    return sequencia;
  }

  /// Calcula a quantidade de dias de descanso no mês selecionado.
  /// Para o mês atual, contabiliza apenas os dias transcorridos até hoje.
  int calcularDiasDescansoNoMes(int ano, int mes, {DateTime? referencia}) {
    final agora = referencia ?? DateTime.now();
    final inicioMesAlvo = DateTime(ano, mes, 1);
    final inicioMesAtual = DateTime(agora.year, agora.month, 1);

    if (inicioMesAlvo.isAfter(inicioMesAtual)) {
      return 0;
    }

    final totalDiasNoMes = DateTime(ano, mes + 1, 0).day;
    final diasConsiderados =
        (ano == agora.year && mes == agora.month) ? agora.day : totalDiasNoMes;

    final diasTreinados = obterDiasTreinadosNoMes(ano, mes)
        .keys
        .where((dia) => dia <= diasConsiderados)
        .length;

    return (diasConsiderados - diasTreinados).clamp(0, totalDiasNoMes);
  }

  /// Compara [sessao] com a sessão imediatamente anterior de mesmo `nomeTreino`
  /// (case-insensitive), retornando o delta de volume (kg) e séries.
  ComparativoSessao? obterComparativoComAnterior(SessaoTreino sessao) {
    final nomeAlvo = sessao.nomeTreino?.trim().toLowerCase();
    final dataAlvo = sessao.data;
    if (nomeAlvo == null || nomeAlvo.isEmpty || dataAlvo == null) return null;

    SessaoTreino? anterior;
    for (final candidata in _sessoesTreino) {
      if (sessao.id != null && candidata.id == sessao.id) continue;
      final nomeCand = candidata.nomeTreino?.trim().toLowerCase();
      final dataCand = candidata.data;
      if (nomeCand != nomeAlvo || dataCand == null) continue;

      final ehAnterior = dataCand.isBefore(dataAlvo) ||
          (dataCand.isAtSameMomentAs(dataAlvo) &&
              sessao.id != null &&
              candidata.id != null &&
              candidata.id! < sessao.id!);
      if (!ehAnterior) continue;

      if (anterior == null || dataCand.isAfter(anterior.data!)) {
        anterior = candidata;
      }
    }

    if (anterior == null) return null;

    int contarSeries(SessaoTreino s) => s.exerciciosConcluidosHoje.fold<int>(
          0,
          (soma, ex) => soma + ex.seriesDetalhes.length,
        );

    return ComparativoSessao(
      deltaVolumeKg: sessao.volumeTotal - anterior.volumeTotal,
      deltaSeries: contarSeries(sessao) - contarSeries(anterior),
      sessaoAnteriorData: anterior.data,
    );
  }
}
