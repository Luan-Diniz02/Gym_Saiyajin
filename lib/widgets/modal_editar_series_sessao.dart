import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/exercicio.dart';
import '../models/serie.dart';
import '../theme/app_colors.dart';
import 'kinto_un_icon.dart';

/// Modal dedicado para edição completa das séries e exercícios de uma sessão já salva.
class ModalEditarSeriesSessaoDialog extends StatefulWidget {
  final List<Exercicio> exerciciosIniciais;

  const ModalEditarSeriesSessaoDialog({
    super.key,
    required this.exerciciosIniciais,
  });

  static Future<List<Exercicio>?> show(
    BuildContext context, {
    required List<Exercicio> exercicios,
  }) {
    return showDialog<List<Exercicio>>(
      context: context,
      builder: (_) =>
          ModalEditarSeriesSessaoDialog(exerciciosIniciais: exercicios),
    );
  }

  @override
  State<ModalEditarSeriesSessaoDialog> createState() =>
      _ModalEditarSeriesSessaoDialogState();
}

class _ModalEditarSeriesSessaoDialogState
    extends State<ModalEditarSeriesSessaoDialog> {
  late List<Exercicio> _exercicios;

  @override
  void initState() {
    super.initState();
    _exercicios = widget.exerciciosIniciais
        .map(
          (ex) => ex.copyWith(
            seriesDetalhes: ex.seriesDetalhes.map((s) => s.copy()).toList(),
          ),
        )
        .toList();
  }

  Color _corPorTipo(TipoSerie tipo) {
    switch (tipo) {
      case TipoSerie.normal:
        return AppColors.accent;
      case TipoSerie.warmup:
        return const Color(0xFFFFD700);
      case TipoSerie.dropset:
        return AppColors.primary;
      case TipoSerie.falha:
        return AppColors.danger;
    }
  }

  void _adicionarSerie(int exIndex) {
    setState(() {
      final lista = _exercicios[exIndex].seriesDetalhes;
      final base = lista.isNotEmpty ? lista.last.copy() : Serie(concluida: true);
      base.concluida = true;
      lista.add(base);
    });
  }

  void _removerSerie(int exIndex, int serieIndex) {
    final lista = _exercicios[exIndex].seriesDetalhes;
    if (lista.length <= 1) return;
    setState(() {
      lista.removeAt(serieIndex);
    });
  }

  void _removerExercicio(int exIndex) {
    if (_exercicios.length <= 1) return;
    setState(() {
      _exercicios.removeAt(exIndex);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EDITAR SÉRIES DA SESSÃO',
                          style: TextStyle(
                            color: AppColors.textLight,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Corrija cargas, repetições, tempos ou tipos de série',
                          style: TextStyle(
                            color: AppColors.textDimmed,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(color: AppColors.cardBorder, height: 1),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: _exercicios.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, exIdx) {
                    final ex = _exercicios[exIdx];
                    final isDuracao = ex.tipoMetrica.isDuracao;
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      ex.nome,
                                      style: const TextStyle(
                                        color: AppColors.textLight,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      ex.grupo.toUpperCase(),
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_exercicios.length > 1)
                                IconButton(
                                  tooltip: 'Remover exercício',
                                  onPressed: () => _removerExercicio(exIdx),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.danger,
                                    size: 18,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // Cabeçalho único de colunas (sem rótulos flutuantes repetidos)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                const SizedBox(
                                  width: 30,
                                  child: Text(
                                    'SÉRIE',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isDuracao ? 'CARGA (KG)' : 'PESO (KG)',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isDuracao ? 'TEMPO (S)' : 'REPS',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                                if (ex.seriesDetalhes.length > 1)
                                  const SizedBox(width: 28),
                              ],
                            ),
                          ),
                          ...ex.seriesDetalhes.asMap().entries.map((entry) {
                            final sIdx = entry.key;
                            final serie = entry.value;
                            final tipo = serie.tipoEnum;
                            final cor = _corPorTipo(tipo);
                            final numTrabalho =
                                Serie.calcularNumeroSerieTrabalho(
                              ex.seriesDetalhes,
                              sIdx,
                            );

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        serie.tipo = tipo.proximo.codigo;
                                      });
                                    },
                                    child: Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: cor.withValues(alpha: 0.14),
                                        border: Border.all(color: cor, width: 1.4),
                                      ),
                                      alignment: Alignment.center,
                                      child: tipo == TipoSerie.warmup
                                          ? const KintoUnIcon(
                                              size: 16,
                                              showGlow: false,
                                              showTrail: false,
                                            )
                                          : Text(
                                              tipo == TipoSerie.normal
                                                  ? '$numTrabalho'
                                                  : tipo.sigla,
                                              style: TextStyle(
                                                color: cor,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      key: ValueKey(
                                        'edit-peso-$exIdx-$sIdx-${serie.hashCode}',
                                      ),
                                      initialValue: serie.peso != null
                                          ? (serie.peso! % 1 == 0
                                              ? serie.peso!.toInt().toString()
                                              : serie.peso!.toString())
                                          : '0',
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.textLight,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        filled: true,
                                        fillColor: AppColors.surface,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 10,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          borderSide: const BorderSide(
                                            color: AppColors.cardBorder,
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          borderSide: const BorderSide(
                                            color: AppColors.cardBorder,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          borderSide: const BorderSide(
                                            color: AppColors.primary,
                                            width: 1.4,
                                          ),
                                        ),
                                      ),
                                      onChanged: (val) {
                                        final norm =
                                            val.replaceAll(',', '.').trim();
                                        serie.peso = double.tryParse(norm) ?? 0;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      key: ValueKey(
                                        'edit-val2-$exIdx-$sIdx-${serie.hashCode}',
                                      ),
                                      initialValue: isDuracao
                                          ? '${serie.duracaoSegundos ?? 0}'
                                          : '${serie.reps ?? 0}',
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.textLight,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        filled: true,
                                        fillColor: AppColors.surface,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 10,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          borderSide: const BorderSide(
                                            color: AppColors.cardBorder,
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          borderSide: const BorderSide(
                                            color: AppColors.cardBorder,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          borderSide: const BorderSide(
                                            color: AppColors.primary,
                                            width: 1.4,
                                          ),
                                        ),
                                      ),
                                      onChanged: (val) {
                                        final parsed = int.tryParse(val.trim());
                                        if (isDuracao) {
                                          serie.duracaoSegundos = parsed ?? 0;
                                        } else {
                                          serie.reps = parsed ?? 0;
                                        }
                                      },
                                    ),
                                  ),
                                  if (ex.seriesDetalhes.length > 1)
                                    IconButton(
                                      onPressed: () =>
                                          _removerSerie(exIdx, sIdx),
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: AppColors.textDimmed,
                                        size: 16,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 28,
                                        minHeight: 28,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () => _adicionarSerie(exIdx),
                              icon: const Icon(Icons.add, size: 15),
                              label: const Text(
                                'ADICIONAR SÉRIE',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.accent,
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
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
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context, _exercicios),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text(
                          'APLICAR SÉRIES',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.background,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
