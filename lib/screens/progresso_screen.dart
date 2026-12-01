import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/progresso_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/dragon_ball_icon.dart';
import '../widgets/evolucao_corporal_widget.dart';
import '../widgets/metricas_dashboard_widget.dart';
import '../widgets/poder_luta_card_widget.dart';
import '../widgets/progresso_grafico_widget.dart';
import '../widgets/quadro_recordes_modal.dart';
import '../widgets/scouter_anatomico_widget.dart';
import '../widgets/tendencia_semanal_widget.dart';

class ProgressoScreen extends StatefulWidget {
  final ProgressoController controller;

  const ProgressoScreen({super.key, required this.controller});

  @override
  State<ProgressoScreen> createState() => _ProgressoScreenState();
}

class _ProgressoScreenState extends State<ProgressoScreen> {
  late final ProgressoController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller;
    _controller.carregarDados();
  }

  void _abrirModalAtualizarMedidas() {
    final ultima = _controller.ultimaMedidaCorporal;
    final pesoController = TextEditingController(text: _controller.pesoAtual.toString());
    final alturaController = TextEditingController(text: _controller.altura.toString());
    final gorduraController = TextEditingController(
      text: _controller.percentualGordura != null
          ? _controller.percentualGordura.toString()
          : '',
    );
    final bracoController = TextEditingController(
      text: ultima?.bracoCm != null ? ultima!.bracoCm.toString() : '',
    );
    final cinturaController = TextEditingController(
      text: ultima?.cinturaCm != null ? ultima!.cinturaCm.toString() : '',
    );
    final coxaController = TextEditingController(
      text: ultima?.coxaCm != null ? ultima!.coxaCm.toString() : '',
    );
    final peitoController = TextEditingController(
      text: ultima?.peitoCm != null ? ultima!.peitoCm.toString() : '',
    );

    double? parseOpcional(TextEditingController c) {
      final t = c.text.trim().replaceAll(',', '.');
      if (t.isEmpty) return null;
      final v = double.tryParse(t);
      return (v != null && v > 0) ? v : null;
    }

    showDialog(
      context: context,
      builder: (context) {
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
                  Icons.monitor_weight_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'COMPOSIÇÃO & MEDIDAS',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: pesoController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Peso (kg)',
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: alturaController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Altura (m)',
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: gorduraController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Gordura Corporal (% BF) - Opcional',
                    hintText: 'Ex: 12.5',
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Recomendado para praticantes de musculação: substitui a estimativa crua de IMC por classificação atlética real.',
                  style: TextStyle(fontSize: 10, color: AppColors.textDimmed),
                ),
                const SizedBox(height: 16),
                const Text(
                  'CIRCUNFERÊNCIAS (CM) — OPCIONAL',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AppColors.textDimmed,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: bracoController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Braço',
                          hintText: 'cm',
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: cinturaController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Cintura',
                          hintText: 'cm',
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: coxaController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Coxa',
                          hintText: 'cm',
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: peitoController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Peito',
                          hintText: 'cm',
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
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
                          letterSpacing: 0.5,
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
                      onPressed: () {
                        final novoPeso = double.tryParse(pesoController.text.replaceAll(',', '.')) ?? _controller.pesoAtual;
                        final novaAltura = double.tryParse(alturaController.text.replaceAll(',', '.')) ?? _controller.altura;
                        final novaGordura = parseOpcional(gorduraController);
                        _controller.atualizarMedidas(
                          peso: novoPeso,
                          altura: novaAltura,
                          percentualGordura: novaGordura,
                          bracoCm: parseOpcional(bracoController),
                          cinturaCm: parseOpcional(cinturaController),
                          coxaCm: parseOpcional(coxaController),
                          peitoCm: parseOpcional(peitoController),
                        );
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.background,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'SALVAR',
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
      },
    ).then((_) {
      pesoController.dispose();
      alturaController.dispose();
      gorduraController.dispose();
      bracoController.dispose();
      cinturaController.dispose();
      coxaController.dispose();
      peitoController.dispose();
    });
  }

  void _abrirModalAtualizarMeta() {
    int metaTemporaria = _controller.metaDiasSemana;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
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
                      Icons.radar_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'META SEMANAL',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Quantos dias por semana você quer treinar?',
                    style: TextStyle(color: AppColors.textDimmed, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () {
                          if (metaTemporaria > 1) setStateModal(() => metaTemporaria--);
                        },
                        icon: const Icon(Icons.remove_circle_outline, size: 32, color: AppColors.primary),
                      ),
                      const SizedBox(width: 20),
                      Text(
                        '$metaTemporaria',
                        style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: AppColors.accent),
                      ),
                      const SizedBox(width: 20),
                      IconButton(
                        onPressed: () {
                          if (metaTemporaria < 7) setStateModal(() => metaTemporaria++);
                        },
                        icon: const Icon(Icons.add_circle_outline, size: 32, color: AppColors.primary),
                      ),
                    ],
                  ),
                ],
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
                              letterSpacing: 0.5,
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
                          onPressed: () {
                            _controller.atualizarMetaDiasSemana(metaTemporaria);
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.background,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'SALVAR',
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
          },
        );
      },
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                const Text(
                  'SEU PROGRESSO',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 1.5),
                ),
                const SizedBox(height: 20),
                PoderLutaCardWidget(controller: _controller),
                const SizedBox(height: 18),
                MetricasDashboardWidget(
                  controller: _controller,
                  onEditarMeta: _abrirModalAtualizarMeta,
                  onEditarMedidas: _abrirModalAtualizarMedidas,
                ),
                const SizedBox(height: 18),
                _buildQuadroRecordesCard(),
                const SizedBox(height: 24),
                ScouterAnatomicoWidget(controller: _controller),
                const SizedBox(height: 24),
                ProgressoGraficoWidget(controller: _controller),
                const SizedBox(height: 24),
                TendenciaSemanalWidget(controller: _controller),
                const SizedBox(height: 24),
                EvolucaoCorporalWidget(
                  controller: _controller,
                  onRegistrarMedida: _abrirModalAtualizarMedidas,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuadroRecordesCard() {
    final total = _controller.totalRecordes;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        QuadroRecordesModal.show(context, _controller.recordesPessoais);
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: total > 0
                ? AppColors.primary.withValues(alpha: 0.35)
                : AppColors.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Center(
                child: DragonBallIcon(
                  size: 26,
                  stars: total > 0 ? total.clamp(1, 7) : 1,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'REGISTRO DE PODER',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textLight,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (total > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '$total PRs',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    total > 0
                        ? 'Ver maiores cargas e 1RM por exercício'
                        : 'Nenhum recorde registrado ainda',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textDimmed,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.textDimmed,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}