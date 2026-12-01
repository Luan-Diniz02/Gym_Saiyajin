import 'package:flutter/material.dart';

import '../models/exercicio.dart';
import '../models/sessao_treino.dart';
import '../theme/app_colors.dart';
import 'modal_ajuste_tempo_sessao.dart';
import 'modal_editar_series_sessao.dart';
import 'saiyajin_date_picker_modal.dart';
import 'saiyajin_time_picker.dart';

class ModalEditarSessaoDialog extends StatefulWidget {
  final SessaoTreino sessao;

  const ModalEditarSessaoDialog({
    super.key,
    required this.sessao,
  });

  @override
  State<ModalEditarSessaoDialog> createState() => _ModalEditarSessaoDialogState();
}

class _ModalEditarSessaoDialogState extends State<ModalEditarSessaoDialog> {
  late final TextEditingController _nomeTreinoController;
  late final TextEditingController _notaController;
  late DateTime _data;
  late bool _horaRegistrada;
  late int _duracaoSegundos;
  late int _descansoTotalSegundos;
  late List<Exercicio> _exerciciosEditados;
  String? _divisaoSelecionada;

  final List<String> _divisoesPadrao = const [
    'Push',
    'Pull',
    'Legs',
  ];

  @override
  void initState() {
    super.initState();
    final nomeAtual = widget.sessao.nomeTreino ?? '';
    _nomeTreinoController = TextEditingController(text: nomeAtual);
    _notaController = TextEditingController(text: widget.sessao.nota ?? '');
    _data = widget.sessao.data ?? DateTime.now();
    _horaRegistrada = widget.sessao.horaRegistrada;
    _duracaoSegundos = widget.sessao.duracaoSegundos;
    _descansoTotalSegundos = widget.sessao.descansoTotalSegundos;
    _exerciciosEditados = widget.sessao.exerciciosConcluidosHoje
        .map(
          (e) => e.copyWith(
            seriesDetalhes: e.seriesDetalhes.map((s) => s.copy()).toList(),
          ),
        )
        .toList();

    if (nomeAtual.isNotEmpty && _divisoesPadrao.contains(nomeAtual)) {
      _divisaoSelecionada = nomeAtual;
    }
  }

  @override
  void dispose() {
    _nomeTreinoController.dispose();
    _notaController.dispose();
    super.dispose();
  }

  Future<void> _abrirEditarSeries() async {
    final editados = await ModalEditarSeriesSessaoDialog.show(
      context,
      exercicios: _exerciciosEditados,
    );
    if (editados != null && mounted) {
      setState(() => _exerciciosEditados = editados);
    }
  }

  void _selecionarDivisao(String divisao) {
    setState(() {
      if (_divisaoSelecionada == divisao) {
        _divisaoSelecionada = null;
      } else {
        _divisaoSelecionada = divisao;
        _nomeTreinoController.text = divisao;
      }
    });
  }

  String _formatarTempo(int segundos) {
    final h = segundos ~/ 3600;
    final m = (segundos % 3600) ~/ 60;
    final s = segundos % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _selecionarData() async {
    final novaData = await SaiyajinDatePickerModal.show(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      titulo: 'DATA DA SESSÃO',
    );

    if (novaData != null && mounted) {
      setState(() {
        _data = DateTime(
          novaData.year,
          novaData.month,
          novaData.day,
          _data.hour,
          _data.minute,
          _data.second,
        );
      });
    }
  }

  Future<void> _selecionarHorario() async {
    final escolhido = await SaiyajinTimePicker.show(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_data),
      helpText: 'HORÁRIO DE INÍCIO DA SESSÃO',
    );

    if (escolhido != null && mounted) {
      setState(() {
        _data = DateTime(
          _data.year,
          _data.month,
          _data.day,
          escolhido.hour,
          escolhido.minute,
        );
        _horaRegistrada = true;
      });
    }
  }

  String? get _intervaloPreview {
    if (!_horaRegistrada) return null;
    final inicio = SessaoTreino.formatarHoraMinuto(_data);
    if (_duracaoSegundos > 0) {
      final fim = SessaoTreino.formatarHoraMinuto(
        _data.add(Duration(seconds: _duracaoSegundos)),
      );
      if (fim != inicio) {
        return '$inicio – $fim';
      }
    }
    return inicio;
  }

  Future<void> _abrirAjusteDuracao() async {
    final novoTempo = await ModalAjusteTempoSessao.show(
      context: context,
      titulo: 'DURAÇÃO DO TREINO',
      icone: Icons.timer_outlined,
      corDestaque: AppColors.primary,
      tempoInicialSegundos: _duracaoSegundos,
      isDescanso: false,
    );

    if (novoTempo != null && mounted) {
      setState(() {
        _duracaoSegundos = novoTempo;
        // Validação estrita: o descanso não pode ultrapassar o tempo de treino
        if (_descansoTotalSegundos > _duracaoSegundos) {
          _descansoTotalSegundos = _duracaoSegundos;
        }
      });
    }
  }

  Future<void> _abrirAjusteDescanso() async {
    final novoTempo = await ModalAjusteTempoSessao.show(
      context: context,
      titulo: 'TEMPO DE DESCANSO',
      icone: Icons.snooze_rounded,
      corDestaque: const Color(0xFF00E676),
      tempoInicialSegundos: _descansoTotalSegundos,
      limiteMaximoSegundos: _duracaoSegundos,
      isDescanso: true,
    );

    if (novoTempo != null && mounted) {
      setState(() => _descansoTotalSegundos = novoTempo);
    }
  }

  String _formatarData(DateTime data) {
    const dias = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year;
    final sem = dias[data.weekday - 1];
    return '$dia/$mes/$ano ($sem)';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cabeçalho
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.edit_calendar_rounded,
                        size: 22,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Editar Treino Salvo',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                            color: AppColors.textLight,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Corrija data, divisão ou tempos registrados',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textDimmed,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: AppColors.cardBorder, height: 1),
              const SizedBox(height: 16),

              // Seletor de Data e Horário
              const Text(
                'DATA & HORÁRIO DA SESSÃO',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDimmed,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: InkWell(
                      onTap: _selecionarData,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_rounded,
                              color: AppColors.accent,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _formatarData(_data),
                                style: const TextStyle(
                                  color: AppColors.textLight,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: InkWell(
                      key: const Key('btn-editar-horario-sessao'),
                      onTap: _selecionarHorario,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              color: AppColors.primary,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _horaRegistrada
                                    ? SessaoTreino.formatarHoraMinuto(_data)
                                    : 'Definir',
                                style: TextStyle(
                                  color: _horaRegistrada
                                      ? AppColors.textLight
                                      : AppColors.textDimmed,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_intervaloPreview != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.access_time_filled_rounded,
                      size: 13,
                      color: AppColors.textDimmed,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Intervalo registrado: $_intervaloPreview',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textDimmed,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),

              // Tempos da Sessão (Duração e Descanso)
              const Text(
                'DURAÇÃO & DESCANSO DA SESSÃO',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDimmed,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  // Duração
                  Expanded(
                    child: InkWell(
                      onTap: _abrirAjusteDuracao,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.timer_outlined,
                                size: 16,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Duração',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDimmed,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _formatarTempo(_duracaoSegundos),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.edit_outlined,
                              size: 14,
                              color: AppColors.textDimmed,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Descanso
                  Expanded(
                    child: InkWell(
                      onTap: _abrirAjusteDescanso,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00E676).withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.snooze_rounded,
                                size: 16,
                                color: Color(0xFF00E676),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Descanso',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDimmed,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _formatarTempo(_descansoTotalSegundos),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.edit_outlined,
                              size: 14,
                              color: AppColors.textDimmed,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Nome / Divisão
              const Text(
                'DIVISÃO / NOME DO TREINO',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDimmed,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: _divisoesPadrao.map((divisao) {
                  final isSel = _divisaoSelecionada == divisao;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: divisao != _divisoesPadrao.last ? 8.0 : 0.0,
                      ),
                      child: InkWell(
                        onTap: () => _selecionarDivisao(divisao),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 42,
                          decoration: BoxDecoration(
                            color: isSel ? AppColors.primary : AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSel ? AppColors.primary : AppColors.cardBorder,
                              width: 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            divisao,
                            style: TextStyle(
                              color: isSel ? AppColors.background : AppColors.textLight,
                              fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nomeTreinoController,
                style: const TextStyle(color: AppColors.textLight, fontSize: 14, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  hintText: 'Ou digite o nome (ex: Peito e Tríceps)',
                  hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                  prefixIcon: const Icon(Icons.edit_note_rounded, color: AppColors.textDimmed, size: 20),
                  filled: true,
                  fillColor: AppColors.background,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
                onChanged: (val) {
                  if (_divisaoSelecionada != val) {
                    setState(() => _divisaoSelecionada = null);
                  }
                },
              ),
              const SizedBox(height: 14),

              // Nota da Sessão
              const Text(
                'NOTA DA SESSÃO (OPCIONAL)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDimmed,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notaController,
                maxLines: 2,
                minLines: 1,
                style: const TextStyle(
                  color: AppColors.textLight,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  hintText: 'Ex.: Dormi pouco, ombro cansado, treino excelente...',
                  hintStyle: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                  prefixIcon: const Icon(
                    Icons.sticky_note_2_outlined,
                    color: AppColors.textDimmed,
                    size: 18,
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Botão para editar exercícios e séries da sessão
              if (_exerciciosEditados.isNotEmpty) ...[
                InkWell(
                  key: const Key('btn-abrir-editar-series-sessao'),
                  onTap: _abrirEditarSeries,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.tune_rounded,
                          color: AppColors.accent,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Builder(
                            builder: (_) {
                              final totalEx = _exerciciosEditados.length;
                              final totalSer = _exerciciosEditados.fold<int>(
                                0,
                                (acc, e) => acc + e.seriesDetalhes.length,
                              );
                              final labelEx = totalEx == 1
                                  ? '1 exercício'
                                  : '$totalEx exercícios';
                              final labelSer = totalSer == 1
                                  ? '1 série'
                                  : '$totalSer séries';
                              return Text(
                                'Editar séries ($labelEx • $labelSer)',
                                style: const TextStyle(
                                  color: AppColors.textLight,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              );
                            },
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.accent,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),

              // Botões
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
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
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final nomeTreinoFinal = _nomeTreinoController.text.trim();
                          final notaFinal = _notaController.text.trim();
                          final sessaoEditada = widget.sessao.copyWith(
                            nomeTreino: nomeTreinoFinal.isNotEmpty ? nomeTreinoFinal : null,
                            nota: notaFinal.isNotEmpty ? notaFinal : null,
                            limparNota: notaFinal.isEmpty,
                            data: _data,
                            horaRegistrada: _horaRegistrada,
                            duracaoSegundos: _duracaoSegundos,
                            descansoTotalSegundos: _descansoTotalSegundos,
                            exerciciosConcluidosHoje: _exerciciosEditados,
                          );
                          Navigator.pop(context, sessaoEditada);
                        },
                        icon: const Icon(Icons.save_rounded, size: 18),
                        label: const Text(
                          'SALVAR',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 0.5,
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
