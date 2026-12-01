import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/sessao_treino.dart';
import '../repositories/treino_repository.dart';
import 'backup_service.dart';

/// Serviço responsável por exportar o histórico de treinos para CSV (UTF-8 com BOM,
/// compatível com Excel, Google Sheets e reimportação no Gym Saiyajin).
class CsvExportService {
  final TreinoRepository _repository;

  CsvExportService({TreinoRepository? repository})
      : _repository = repository ?? TreinoRepository();

  static const List<String> cabecalho = [
    'data',
    'hora_inicio',
    'hora_fim',
    'divisao',
    'duracao_segundos',
    'descanso_segundos',
    'nota_sessao',
    'exercicio',
    'grupo_muscular',
    'tipo_metrica',
    'superset_grupo',
    'serie_ordem',
    'tipo_serie',
    'peso_kg',
    'reps',
    'duracao_serie_segundos',
    'rir',
    'concluida',
  ];

  /// Escapa um valor conforme RFC 4180 (aspas duplas dobradas quando há vírgula, aspas ou quebra de linha).
  static String escaparCampo(String valor) {
    final precisaAspas = valor.contains(',') ||
        valor.contains('"') ||
        valor.contains('\n') ||
        valor.contains('\r');
    if (!precisaAspas) return valor;
    return '"${valor.replaceAll('"', '""')}"';
  }

  /// Gera o conteúdo CSV completo (com UTF-8 BOM no início para abertura correta no Excel).
  static String gerarCsv(List<SessaoTreino> sessoes) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(cabecalho.join(','));

    for (final sessao in sessoes) {
      final data = sessao.data;
      final dataIso = data != null
          ? '${data.year.toString().padLeft(4, '0')}-${data.month.toString().padLeft(2, '0')}-${data.day.toString().padLeft(2, '0')}'
          : '';
      final horaInicio = sessao.horarioInicioFormatado ?? '';
      String horaFim = '';
      if (data != null && sessao.horaRegistrada && sessao.duracaoSegundos > 0) {
        final fim = data.add(Duration(seconds: sessao.duracaoSegundos));
        horaFim = SessaoTreino.formatarHoraMinuto(fim);
      }

      final divisao = sessao.nomeTreino ?? '';
      final nota = sessao.nota ?? '';

      for (final ex in sessao.exerciciosConcluidosHoje) {
        for (int i = 0; i < ex.seriesDetalhes.length; i++) {
          final s = ex.seriesDetalhes[i];
          final pesoStr = s.peso != null
              ? (s.peso! % 1 == 0
                  ? s.peso!.toInt().toString()
                  : s.peso!.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), ''))
              : '';
          final linha = <String>[
            dataIso,
            horaInicio,
            horaFim,
            divisao,
            sessao.duracaoSegundos.toString(),
            sessao.descansoTotalSegundos.toString(),
            nota,
            ex.nome,
            ex.grupo,
            ex.tipoMetrica.codigo,
            ex.supersetGrupo ?? '',
            (i + 1).toString(),
            s.tipo,
            pesoStr,
            s.reps?.toString() ?? '',
            s.duracaoSegundos?.toString() ?? '',
            s.rir?.toString() ?? '',
            s.concluida ? '1' : '0',
          ].map(escaparCampo).join(',');
          buffer.writeln(linha);
        }
      }
    }

    return buffer.toString();
  }

  /// Exporta o histórico salvo no SQLite para um arquivo `.csv` e abre o menu de compartilhamento.
  Future<BackupResult> exportarCsv() async {
    try {
      final sessoes = await _repository.buscarHistoricoTreinos();
      if (sessoes.isEmpty) {
        return const BackupResult(
          sucesso: false,
          mensagem: 'Nenhum treino registrado para exportar em CSV.',
        );
      }

      final csvContent = gerarCsv(sessoes);
      final tempDir = await getTemporaryDirectory();
      final now = DateTime.now();
      final carimbo =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
      final fileName = 'gym_saiyajin_historico_$carimbo.csv';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsString(csvContent);

      final xFile = XFile(
        file.path,
        mimeType: 'text/csv',
        name: fileName,
      );

      final shareResult = await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          subject: 'Histórico Gym Saiyajin CSV ($carimbo)',
          text: 'Exportação CSV do histórico de treinos do Gym Saiyajin.',
        ),
      );

      return BackupResult(
        sucesso: true,
        mensagem: shareResult.status == ShareResultStatus.success ||
                shareResult.status == ShareResultStatus.dismissed
            ? 'Histórico CSV exportado com sucesso (${sessoes.length} sessões)!'
            : 'Arquivo CSV gerado.',
        totalSessoes: sessoes.length,
      );
    } catch (e) {
      return BackupResult(
        sucesso: false,
        mensagem: 'Falha ao exportar CSV: $e',
      );
    }
  }
}
