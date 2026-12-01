import 'package:flutter/material.dart';

import '../controllers/progresso_controller.dart';
import '../models/catalogo_exercicios.dart';
import '../services/csv_import_service.dart';
import '../theme/app_colors.dart';

class ResultadoImportacaoCsv {
  final Map<String, CsvMapeamentoExercicio> mapeamentos;
  final bool mesclar;

  const ResultadoImportacaoCsv({
    required this.mapeamentos,
    required this.mesclar,
  });
}

class ModalImportarCsvDialog extends StatefulWidget {
  final CsvImportPreview preview;

  const ModalImportarCsvDialog({
    super.key,
    required this.preview,
  });

  static Future<ResultadoImportacaoCsv?> show(
    BuildContext context, {
    required CsvImportPreview preview,
  }) {
    return showDialog<ResultadoImportacaoCsv>(
      context: context,
      builder: (_) => ModalImportarCsvDialog(preview: preview),
    );
  }

  @override
  State<ModalImportarCsvDialog> createState() => _ModalImportarCsvDialogState();
}

class _ModalImportarCsvDialogState extends State<ModalImportarCsvDialog> {
  late final Map<String, CsvMapeamentoExercicio> _mapeamentos;
  bool _mesclar = true;
  bool _mostrarMapeados = false;

  @override
  void initState() {
    super.initState();
    _mapeamentos = Map<String, CsvMapeamentoExercicio>.from(
      widget.preview.mapeamentos,
    );
  }

  Future<void> _abrirSeletorCatalogo(String nomeOriginal) async {
    final buscaCtrl = TextEditingController();
    final escolhido = await showDialog<InfoExercicioCatalogo>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final q = buscaCtrl.text.trim().toLowerCase();
            final lista = CatalogoExercicios.exerciciosPadrao.where((ex) {
              if (q.isEmpty) return true;
              return ex.nome.toLowerCase().contains(q) ||
                  ex.grupo.toLowerCase().contains(q);
            }).toList();

            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.cardBorder),
              ),
              title: Text(
                'VINCULAR "$nomeOriginal"',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textLight,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 340,
                child: Column(
                  children: [
                    TextField(
                      controller: buscaCtrl,
                      onChanged: (_) => setStateDialog(() {}),
                      style: const TextStyle(
                        color: AppColors.textLight,
                        fontSize: 13,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Buscar exercício ou grupo...',
                        hintStyle: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: AppColors.textDimmed,
                        ),
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.separated(
                        itemCount: lista.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: AppColors.cardBorder,
                        ),
                        itemBuilder: (_, idx) {
                          final ex = lista[idx];
                          return ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 0,
                            ),
                            title: Text(
                              ex.nome,
                              style: const TextStyle(
                                color: AppColors.textLight,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              ex.grupo,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            onTap: () => Navigator.pop(dialogContext, ex),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'CANCELAR',
                    style: TextStyle(color: AppColors.textDimmed),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
    buscaCtrl.dispose();

    if (escolhido != null && mounted) {
      final atual = _mapeamentos[nomeOriginal];
      if (atual != null) {
        setState(() {
          _mapeamentos[nomeOriginal] = atual.copyWith(
            nomeDestino: escolhido.nome,
            grupoDestino: escolhido.grupo,
            tipoMetrica: escolhido.tipoMetrica,
            encontradoNoCatalogo: true,
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final naoReconhecidos = _mapeamentos.values
        .where((m) => !m.encontradoNoCatalogo)
        .toList()
      ..sort((a, b) => a.nomeOriginal.compareTo(b.nomeOriginal));

    final reconhecidos = _mapeamentos.values
        .where((m) => m.encontradoNoCatalogo)
        .toList()
      ..sort((a, b) => a.nomeOriginal.compareTo(b.nomeOriginal));

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.35),
              ),
            ),
            child: const Icon(
              Icons.upload_file_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'IMPORTAR CSV',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                    color: AppColors.textLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.preview.formato.label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Resumo numérico
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildMetricaResumo(
                      '${widget.preview.totalSessoes}',
                      'SESSÕES',
                    ),
                    _buildMetricaResumo(
                      '${_mapeamentos.length}',
                      'EXERCÍCIOS',
                    ),
                    _buildMetricaResumo(
                      '${widget.preview.totalSeries}',
                      'SÉRIES',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Exercícios novos / personalizados
              if (naoReconhecidos.isNotEmpty) ...[
                Text(
                  'NOVOS / PERSONALIZADOS (${naoReconhecidos.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ajuste o grupo muscular ou vincule a um exercício do catálogo padrão:',
                  style: TextStyle(fontSize: 11, color: AppColors.textDimmed),
                ),
                const SizedBox(height: 8),
                ...naoReconhecidos.map(_buildItemPersonalizado),
                const SizedBox(height: 12),
              ],

              // Exercícios já mapeados no catálogo (expansível)
              if (reconhecidos.isNotEmpty) ...[
                InkWell(
                  onTap: () =>
                      setState(() => _mostrarMapeados = !_mostrarMapeados),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 16,
                          color: Color(0xFF22C55E),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Mapeados no catálogo (${reconhecidos.length})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textLight,
                            ),
                          ),
                        ),
                        Icon(
                          _mostrarMapeados
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.textDimmed,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_mostrarMapeados) ...[
                  const SizedBox(height: 8),
                  ...reconhecidos.map((m) {
                    final renomeado = m.nomeOriginal.toLowerCase() !=
                        m.nomeDestino.toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              renomeado
                                  ? '${m.nomeOriginal} → ${m.nomeDestino}'
                                  : m.nomeDestino,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textDimmed,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            m.grupoDestino,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 14),
              ],

              // Modo de importação (Mesclar vs Substituir)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  activeThumbColor: AppColors.primary,
                  title: const Text(
                    'Mesclar com histórico atual',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textLight,
                    ),
                  ),
                  subtitle: Text(
                    _mesclar
                        ? 'Mantém seus treinos atuais e adiciona apenas sessões novas.'
                        : 'Atenção: substitui todo o histórico atual pelo CSV.',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: _mesclar ? AppColors.textDimmed : AppColors.danger,
                    ),
                  ),
                  value: _mesclar,
                  onChanged: (v) => setState(() => _mesclar = v),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.background,
                    foregroundColor: AppColors.textLight,
                    side: const BorderSide(
                      color: AppColors.buttonBorder,
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'CANCELAR',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 44,
                child: ElevatedButton(
                  key: const Key('btn-confirmar-importacao-csv'),
                  onPressed: () => Navigator.pop(
                    context,
                    ResultadoImportacaoCsv(
                      mapeamentos: _mapeamentos,
                      mesclar: _mesclar,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'IMPORTAR',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricaResumo(String valor, String rotulo) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          valor,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: AppColors.accent,
          ),
        ),
        Text(
          rotulo,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: AppColors.textDimmed,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }

  Widget _buildItemPersonalizado(CsvMapeamentoExercicio item) {
    final grupos = ProgressoController.gruposMuscularesCanonicos;
    final grupoAtual =
        grupos.contains(item.grupoDestino) ? item.grupoDestino : grupos.first;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.nomeOriginal,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textLight,
                  ),
                ),
              ),
              InkWell(
                onTap: () => _abrirSeletorCatalogo(item.nomeOriginal),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.link_rounded,
                        size: 13,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Vincular',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Text(
                'Grupo:',
                style: TextStyle(fontSize: 11, color: AppColors.textDimmed),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: grupoAtual,
                    isDense: true,
                    dropdownColor: AppColors.surface,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accent,
                    ),
                    items: grupos
                        .map(
                          (g) => DropdownMenuItem<String>(
                            value: g,
                            child: Text(g),
                          ),
                        )
                        .toList(),
                    onChanged: (novoGrupo) {
                      if (novoGrupo == null) return;
                      setState(() {
                        _mapeamentos[item.nomeOriginal] = item.copyWith(
                          grupoDestino: novoGrupo,
                        );
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
