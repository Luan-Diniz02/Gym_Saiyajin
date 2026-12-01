import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../controllers/progresso_controller.dart';
import '../models/medida_corporal.dart';
import '../theme/app_colors.dart';

class EvolucaoCorporalWidget extends StatelessWidget {
  final ProgressoController controller;
  final VoidCallback onRegistrarMedida;

  const EvolucaoCorporalWidget({
    super.key,
    required this.controller,
    required this.onRegistrarMedida,
  });

  @override
  Widget build(BuildContext context) {
    final medidas = controller.medidasCorporais;
    final medidasComPeso = medidas.where((m) => m.pesoKg != null).toList();
    final ultima = controller.ultimaMedidaCorporal;
    final forcaRelativa = controller.calcularForcaRelativa(limite: 3);

    double? deltaPeso;
    if (medidasComPeso.length >= 2) {
      deltaPeso = medidasComPeso.last.pesoKg! - medidasComPeso.first.pesoKg!;
    }

    return Container(
      key: const Key('card-evolucao-corporal'),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'EVOLUÇÃO CORPORAL',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: AppColors.textLight,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Última atualização: ${controller.dataUltimaAtualizacaoFormatada}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textDimmed,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                key: const Key('btn-registrar-medida-corporal'),
                onTap: onRegistrarMedida,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, color: AppColors.primary, size: 15),
                      SizedBox(width: 4),
                      Text(
                        'REGISTRAR',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${controller.pesoAtual.toStringAsFixed(1)} kg',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.accent,
                ),
              ),
              if (deltaPeso != null) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (deltaPeso >= 0
                            ? AppColors.primary
                            : const Color(0xFF00E5FF))
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${deltaPeso >= 0 ? '+' : ''}${deltaPeso.toStringAsFixed(1)} kg (${medidas.length} reg.)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: deltaPeso >= 0
                          ? AppColors.primary
                          : const Color(0xFF00E5FF),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (medidasComPeso.length >= 2) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 145,
              child: _buildGraficoPeso(medidasComPeso),
            ),
          ] else ...[
            const SizedBox(height: 10),
            const Text(
              'Registre mais pesagens para visualizar a curva de evolução corporal.',
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
          ],
          if (ultima != null && ultima.temMedidasExtras) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (ultima.bracoCm != null)
                  _buildChipMedida('BRAÇO', '${ultima.bracoCm!.toStringAsFixed(1)} cm'),
                if (ultima.cinturaCm != null)
                  _buildChipMedida('CINTURA', '${ultima.cinturaCm!.toStringAsFixed(1)} cm'),
                if (ultima.coxaCm != null)
                  _buildChipMedida('COXA', '${ultima.coxaCm!.toStringAsFixed(1)} cm'),
                if (ultima.peitoCm != null)
                  _buildChipMedida('PEITO', '${ultima.peitoCm!.toStringAsFixed(1)} cm'),
              ],
            ),
          ],
          if (forcaRelativa.isNotEmpty) ...[
            const SizedBox(height: 18),
            Container(height: 1, color: AppColors.cardBorder),
            const SizedBox(height: 14),
            const Row(
              children: [
                Icon(Icons.bolt_rounded, size: 15, color: AppColors.accent),
                SizedBox(width: 6),
                Text(
                  'FORÇA RELATIVA (1RM / PESO CORPORAL)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                    color: AppColors.textDimmed,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...forcaRelativa.map(_buildLinhaForcaRelativa),
          ],
        ],
      ),
    );
  }

  Widget _buildGraficoPeso(List<MedidaCorporal> medidas) {
    final spots = <FlSpot>[];
    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    for (int i = 0; i < medidas.length; i++) {
      final p = medidas[i].pesoKg ?? 0.0;
      spots.add(FlSpot(i.toDouble(), p));
      if (p < minY) minY = p;
      if (p > maxY) maxY = p;
    }

    final amplitude = (maxY - minY).abs();
    final margem = math.max(1.5, amplitude * 0.25);
    final eixoMinY = (minY - margem).floorToDouble();
    final eixoMaxY = (maxY + margem).ceilToDouble();
    final intervaloY = math.max(1.0, ((eixoMaxY - eixoMinY) / 3).ceilToDouble());
    final indicesVisiveis = ProgressoController.calcularIndicesVisiveisEixoX(
      medidas.length,
      maxLabels: 4,
    );

    return LineChart(
      LineChartData(
        minY: eixoMinY,
        maxY: eixoMaxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: intervaloY,
          getDrawingHorizontalLine: (_) => FlLine(
            color: AppColors.cardBorder.withValues(alpha: 0.5),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: intervaloY,
              reservedSize: 38,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return Text(
                  value.toStringAsFixed(0),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 22,
              getTitlesWidget: (value, _) {
                final idx = value.toInt();
                if (idx < 0 ||
                    idx >= medidas.length ||
                    !indicesVisiveis.contains(idx)) {
                  return const SizedBox.shrink();
                }
                final d = medidas[idx].data;
                final label =
                    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.background,
            tooltipBorder: const BorderSide(color: AppColors.primary),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = spot.x.toInt().clamp(0, medidas.length - 1);
                final m = medidas[idx];
                final d = m.data;
                final dataStr =
                    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
                return LineTooltipItem(
                  '${(m.pesoKg ?? 0.0).toStringAsFixed(1)} kg\n$dataStr',
                  const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.25,
            color: AppColors.accent,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: medidas.length <= 12,
              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                radius: 3.5,
                color: AppColors.accent,
                strokeWidth: 1.5,
                strokeColor: AppColors.background,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.accent.withValues(alpha: 0.25),
                  AppColors.accent.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChipMedida(String label, String valor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
              letterSpacing: 0.5,
            ),
          ),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinhaForcaRelativa(ForcaRelativaItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.exercicio,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '1RM est. ${item.umRM.toStringAsFixed(0)} kg',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              '${item.ratioBw.toStringAsFixed(2)}× BW',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
