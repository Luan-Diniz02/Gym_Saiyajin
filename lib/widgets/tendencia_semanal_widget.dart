import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../controllers/progresso_controller.dart';
import '../theme/app_colors.dart';

class TendenciaSemanalWidget extends StatefulWidget {
  final ProgressoController controller;

  const TendenciaSemanalWidget({
    super.key,
    required this.controller,
  });

  @override
  State<TendenciaSemanalWidget> createState() => _TendenciaSemanalWidgetState();
}

class _TendenciaSemanalWidgetState extends State<TendenciaSemanalWidget> {
  bool _exibirVolume = false;
  String _grupoFiltro = 'TODOS';

  String _formatarVolumeCurto(double kg) {
    if (kg >= 1000) {
      return '${(kg / 1000).toStringAsFixed(1)}t';
    }
    return '${kg.toStringAsFixed(0)} kg';
  }

  @override
  Widget build(BuildContext context) {
    final semanas = widget.controller.calcularTendenciaSemanal(
      semanas: 8,
      grupoFiltro: _grupoFiltro,
    );

    final valores = semanas
        .map((s) => _exibirVolume ? s.volumeTotalKg : s.seriesValidas.toDouble())
        .toList();
    final maxVal = valores.fold<double>(0.0, math.max);
    final soma = valores.fold<double>(0.0, (a, b) => a + b);
    final semanasComTreino = valores.where((v) => v > 0).length;
    final media = semanasComTreino > 0 ? soma / semanasComTreino : 0.0;

    final grupos = ['TODOS', ...ProgressoController.gruposMuscularesCanonicos];

    return Container(
      key: const Key('card-tendencia-semanal'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TENDÊNCIA SEMANAL',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: AppColors.textLight,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Últimas 8 semanas de treino',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textDimmed,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildToggleMetrica(
                      label: 'SÉRIES',
                      ativo: !_exibirVolume,
                      onTap: () => setState(() => _exibirVolume = false),
                    ),
                    _buildToggleMetrica(
                      label: 'VOLUME',
                      ativo: _exibirVolume,
                      onTap: () => setState(() => _exibirVolume = true),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 30,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: grupos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final grupo = grupos[index];
                final selecionado = grupo == _grupoFiltro;
                return InkWell(
                  onTap: () => setState(() => _grupoFiltro = grupo),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: selecionado
                          ? AppColors.primary.withValues(alpha: 0.18)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selecionado
                            ? AppColors.primary
                            : AppColors.cardBorder,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        grupo,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: selecionado
                              ? AppColors.primary
                              : AppColors.textDimmed,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 165,
            child: maxVal <= 0
                ? const Center(
                    child: Text(
                      'Sem dados suficientes nas últimas 8 semanas para este filtro.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  )
                : BarChart(
                    BarChartData(
                      maxY: maxVal * 1.2,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: AppColors.cardBorder.withValues(alpha: 0.5),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 38,
                            getTitlesWidget: (value, meta) {
                              if (value == 0 || value == meta.max) {
                                return const SizedBox.shrink();
                              }
                              final label = _exibirVolume
                                  ? _formatarVolumeCurto(value)
                                  : value.toInt().toString();
                              return Text(
                                label,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 22,
                            getTitlesWidget: (value, _) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= semanas.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  semanas[idx].labelSemana,
                                  style: TextStyle(
                                    color: idx == semanas.length - 1
                                        ? AppColors.accent
                                        : AppColors.textMuted,
                                    fontSize: 9.5,
                                    fontWeight: idx == semanas.length - 1
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => AppColors.background,
                          tooltipBorder: const BorderSide(
                            color: AppColors.primary,
                          ),
                          getTooltipItem: (group, _, rod, _) {
                            final s = semanas[group.x.toInt()];
                            final texto = _exibirVolume
                                ? _formatarVolumeCurto(s.volumeTotalKg)
                                : '${s.seriesValidas} séries';
                            return BarTooltipItem(
                              'Sem. ${s.labelSemana}\n$texto',
                              const TextStyle(
                                color: AppColors.textLight,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            );
                          },
                        ),
                      ),
                      barGroups: List.generate(semanas.length, (i) {
                        final isAtual = i == semanas.length - 1;
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: valores[i],
                              width: 16,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                              color: isAtual
                                  ? AppColors.accent
                                  : AppColors.primary,
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                semanasComTreino > 0
                    ? 'Média ativa: ${_exibirVolume ? _formatarVolumeCurto(media) : '${media.toStringAsFixed(1)} séries'}/sem'
                    : 'Média ativa: --',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDimmed,
                ),
              ),
              Text(
                'Semana atual: ${_exibirVolume ? _formatarVolumeCurto(semanas.last.volumeTotalKg) : '${semanas.last.seriesValidas} séries'}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToggleMetrica({
    required String label,
    required bool ativo,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: ativo ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
            color: ativo ? AppColors.background : AppColors.textDimmed,
          ),
        ),
      ),
    );
  }
}
