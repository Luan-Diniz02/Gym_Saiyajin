import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:gym_saiyajin/database/db_helper.dart';
import 'package:gym_saiyajin/models/exercicio.dart';
import 'package:gym_saiyajin/models/serie.dart';
import 'package:gym_saiyajin/models/sessao_treino.dart';
import 'package:gym_saiyajin/repositories/treino_repository.dart';
import 'package:gym_saiyajin/services/csv_export_service.dart';
import 'package:gym_saiyajin/services/csv_import_service.dart';
import 'package:gym_saiyajin/services/preferences_service.dart';
import 'package:gym_saiyajin/widgets/modal_importar_csv_dialog.dart';

class _InMemoryPrefs extends PreferencesService {
  final Map<String, Object> _store = {};

  @override
  Future<void> salvarString(String key, String value) async =>
      _store[key] = value;

  @override
  Future<String?> lerString(String key) async => _store[key] as String?;
}

Future<Database> _abrirBancoV7() async {
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 7,
      onCreate: (db, version) => DatabaseHelper.createSchema(db),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Fase 4 — Exportação CSV & Round-trip Gym Saiyajin', () {
    test('gera CSV com UTF-8 BOM, escape RFC 4180 e reimporta preservando dados', () {
      final sessao = SessaoTreino(
        data: DateTime(2026, 12, 1, 18, 30),
        horaRegistrada: true,
        nomeTreino: 'Push A',
        nota: 'Treino forte, "ombro" estável',
        duracaoSegundos: 3600,
        descansoTotalSegundos: 900,
        exerciciosConcluidosHoje: [
          Exercicio(
            nome: 'Supino Reto',
            grupo: 'PEITO',
            supersetGrupo: 'SS-1',
            seriesDetalhes: [
              Serie(peso: 80.5, reps: 8, concluida: true, tipo: 'normal', rir: 2),
              Serie(peso: 90, reps: 5, concluida: true, tipo: 'falha', rir: 0),
            ],
          ),
          Exercicio(
            nome: 'Prancha',
            grupo: 'ABDÔMEN',
            tipoMetrica: TipoMetricaExercicio.duracao,
            seriesDetalhes: [
              Serie(peso: 0, duracaoSegundos: 65, concluida: true),
            ],
          ),
        ],
      );

      final csv = CsvExportService.gerarCsv([sessao]);
      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv.contains('"Treino forte, ""ombro"" estável"'), isTrue);

      final preview = CsvImportService.analisarCsv(csv);
      expect(preview.isValido, isTrue);
      expect(preview.formato, CsvFormatoDetectado.gymSaiyajin);
      expect(preview.totalSessoes, 1);
      expect(preview.totalSeries, 3);

      final reimportada = preview.sessoes.first;
      expect(reimportada.nomeTreino, 'Push A');
      expect(reimportada.nota, 'Treino forte, "ombro" estável');
      expect(reimportada.horaRegistrada, isTrue);
      expect(reimportada.exerciciosConcluidosHoje.length, 2);
      expect(reimportada.exerciciosConcluidosHoje[0].supersetGrupo, 'SS-1');
      expect(reimportada.exerciciosConcluidosHoje[0].seriesDetalhes[0].peso, 80.5);
      expect(reimportada.exerciciosConcluidosHoje[0].seriesDetalhes[1].tipo, 'falha');
      expect(
        reimportada.exerciciosConcluidosHoje[1].tipoMetrica,
        TipoMetricaExercicio.duracao,
      );
      expect(
        reimportada.exerciciosConcluidosHoje[1].seriesDetalhes.first.duracaoSegundos,
        65,
      );
    });
  });

  group('Fase 4 — Importação Hevy CSV', () {
    test('detecta Hevy, mapeia sinônimos EN->PT, superset, duração e exercícios desconhecidos', () {
      const hevyCsv = '''
title,start_time,end_time,description,exercise_title,superset_id,exercise_notes,set_index,set_type,weight_kg,reps,distance_km,duration_seconds,rpe
"Upper Push","12 Mar 2026, 18:00","12 Mar 2026, 19:10","Energia alta","Bench Press (Barbell)","0","",0,warmup,60,10,,,
"Upper Push","12 Mar 2026, 18:00","12 Mar 2026, 19:10","Energia alta","Bench Press (Barbell)","0","",1,normal,100,6,,,8.5
"Upper Push","12 Mar 2026, 18:00","12 Mar 2026, 19:10","Energia alta","Plank","","",0,normal,0,,,75,
"Upper Push","12 Mar 2026, 18:00","12 Mar 2026, 19:10","Energia alta","Zercher Carry Exotic","","",0,failure,40,12,,,10
''';

      final preview = CsvImportService.analisarCsv(hevyCsv);
      expect(preview.isValido, isTrue);
      expect(preview.formato, CsvFormatoDetectado.hevy);
      expect(preview.totalSessoes, 1);
      expect(preview.totalSeries, 4);

      final mapBench = preview.mapeamentos['Bench Press (Barbell)'];
      expect(mapBench, isNotNull);
      expect(mapBench!.encontradoNoCatalogo, isTrue);
      expect(mapBench.nomeDestino, 'Supino Reto');
      expect(mapBench.grupoDestino, 'PEITO');

      final mapPlank = preview.mapeamentos['Plank'];
      expect(mapPlank, isNotNull);
      expect(mapPlank!.encontradoNoCatalogo, isTrue);
      expect(mapPlank.nomeDestino, 'Prancha');
      expect(mapPlank.tipoMetrica, TipoMetricaExercicio.duracao);

      final mapExotic = preview.mapeamentos['Zercher Carry Exotic'];
      expect(mapExotic, isNotNull);
      expect(mapExotic!.encontradoNoCatalogo, isFalse);

      final sessao = preview.sessoes.first;
      expect(sessao.duracaoSegundos, 4200); // 1h 10m
      expect(sessao.exerciciosConcluidosHoje[0].supersetGrupo, 'SS-HEVY-0');
      expect(sessao.exerciciosConcluidosHoje[0].seriesDetalhes[0].tipo, 'warmup');
      expect(sessao.exerciciosConcluidosHoje[0].seriesDetalhes[1].rir, 2); // 10 - 8.5 -> 2
      expect(sessao.exerciciosConcluidosHoje[2].seriesDetalhes[0].tipo, 'falha');
    });

    test('mapeia automaticamente exercícios do Hevy em Português (PT-BR) e reclassifica PERNAS legado', () {
      const hevyPtBr = '''
"title","start_time","end_time","description","exercise_title","superset_id","exercise_notes","set_index","set_type","weight_kg","reps","distance_km","duration_seconds","rpe"
"Treinamento noturno","28 ago 2026, 19:23","28 ago 2026, 21:03","","Supino Reto (Barra)",,"",0,"normal",60,8,,,
"Treinamento noturno","28 ago 2026, 19:23","28 ago 2026, 21:03","","Supino Inclinado (Halter)",,"",0,"normal",24,8,,,
"Treinamento noturno","28 ago 2026, 19:23","28 ago 2026, 21:03","","Crucifixo (Máquina)",,"",0,"normal",80,8,,,
"Treinamento noturno","28 ago 2026, 19:23","28 ago 2026, 21:03","","Desenvolvimento (Halter)",,"",0,"normal",14,8,,,
"Treinamento noturno","28 ago 2026, 19:23","28 ago 2026, 21:03","","Tríceps na Polia",,"",0,"normal",50,8,,,
"Treinamento noturno","28 ago 2026, 19:23","28 ago 2026, 21:03","","Tríceps Testa (Polia)",,"",0,"normal",40,8,,,
"Treinamento noturno","26 ago 2026, 19:00","26 ago 2026, 20:56","","Levantamento Terra com Pernas Estendidas",,"",0,"normal",50,8,,,
"Treinamento noturno","26 ago 2026, 19:00","26 ago 2026, 20:56","","Agachamento (Barra)",,"",0,"normal",100,8,,,
"Treinamento noturno","26 ago 2026, 19:00","26 ago 2026, 20:56","","Cadeira Extensora (Máquina)",,"",0,"normal",80,8,,,
"Treinamento noturno","26 ago 2026, 19:00","26 ago 2026, 20:56","","Mesa Flexora (Máquina)",,"",0,"normal",80,8,,,
"Treinamento noturno","26 ago 2026, 19:00","26 ago 2026, 20:56","","Panturrilha em Pé (Máquina)",,"",0,"normal",100,12,,,
"Treinamento noturno","26 ago 2026, 19:00","26 ago 2026, 20:56","","Leg Press 45º (Máquina)",,"",0,"normal",240,8,,,
''';

      final preview = CsvImportService.analisarCsv(hevyPtBr);
      expect(preview.isValido, isTrue);
      expect(preview.exerciciosNaoReconhecidos, isEmpty);
      expect(preview.mapeamentos['Supino Inclinado (Halter)']!.nomeDestino, 'Supino Inclinado Halteres');
      expect(preview.mapeamentos['Crucifixo (Máquina)']!.nomeDestino, 'Voador');
      expect(preview.mapeamentos['Agachamento (Barra)']!.nomeDestino, 'Agachamento Livre');
      expect(preview.mapeamentos['Levantamento Terra com Pernas Estendidas']!.nomeDestino, 'Stiff');
      expect(preview.mapeamentos['Leg Press 45º (Máquina)']!.nomeDestino, 'Leg Press 45');

      // Reclassifica grupo legado PERNAS para exercício personalizado
      final legado = CsvImportService.mapearExercicio(
        'Leg Press 45 Unilateral',
        grupoExplicito: 'PERNAS',
      );
      expect(legado.grupoDestino, 'QUADRÍCEPS');
    });
  });

  group('Fase 4 — Importação Strong CSV & Persistência SQLite', () {
    test('detecta Strong, converte Duration/lbs, ignora REST e registra exercício customizado', () async {
      const strongCsv = '''
Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Weight Unit,Reps,Distance,Seconds,Notes,Workout Notes,RPE
2026-04-10 07:30:00,Legs Day,1h 15m,Squat (Barbell),W,135,lbs,8,0,0,,Bom aquecimento,
2026-04-10 07:30:00,Legs Day,1h 15m,Squat (Barbell),1,225,lbs,5,0,0,,Bom aquecimento,8
2026-04-10 07:30:00,Legs Day,1h 15m,Rest Timer,REST,0,lbs,0,0,90,,,
2026-04-10 07:30:00,Legs Day,1h 15m,Tibialis Raise Custom,1,15,kg,15,0,0,,,9
''';

      final preview = CsvImportService.analisarCsv(strongCsv);
      expect(preview.isValido, isTrue);
      expect(preview.formato, CsvFormatoDetectado.strong);
      expect(preview.totalSessoes, 1);
      expect(preview.totalSeries, 3); // REST ignorado

      final mapSquat = preview.mapeamentos['Squat (Barbell)']!;
      expect(mapSquat.nomeDestino, 'Agachamento Livre');
      expect(mapSquat.grupoDestino, 'QUADRÍCEPS');

      final mapCustom = preview.mapeamentos['Tibialis Raise Custom']!;
      expect(mapCustom.encontradoNoCatalogo, isFalse);

      // Usuário ajusta grupo do exercício customizado antes de confirmar
      final editados = Map<String, CsvMapeamentoExercicio>.from(preview.mapeamentos);
      editados['Tibialis Raise Custom'] =
          mapCustom.copyWith(grupoDestino: 'PANTURRILHAS');

      final db = await _abrirBancoV7();
      addTearDown(db.close);
      final repo = TreinoRepository(databaseHelper: DatabaseHelper.withDatabase(db));
      final prefs = _InMemoryPrefs();
      final service = CsvImportService(repository: repo, preferencesService: prefs);

      final res = await service.confirmarImportacao(
        preview: preview,
        mapeamentosEditados: editados,
        mesclar: true,
      );
      expect(res.sucesso, isTrue);
      expect(res.totalSessoes, 1);

      final historico = await repo.buscarHistoricoTreinos();
      expect(historico.length, 1);
      expect(historico.first.duracaoSegundos, 4500); // 1h 15m
      expect(historico.first.exerciciosConcluidosHoje.length, 2);
      expect(historico.first.exerciciosConcluidosHoje[0].nome, 'Agachamento Livre');
      expect(
        historico.first.exerciciosConcluidosHoje[0].seriesDetalhes[1].peso,
        closeTo(102.1, 0.2), // 225 lbs -> ~102.1 kg
      );
      expect(
        historico.first.exerciciosConcluidosHoje[1].grupo,
        'PANTURRILHAS',
      );

      // Exercício customizado salvo nas preferências
      final rawCustom =
          await prefs.lerString(PreferencesService.keyExerciciosCustomizados);
      expect(rawCustom, isNotNull);
      final listaCustom = jsonDecode(rawCustom!) as List<dynamic>;
      expect(listaCustom.length, 1);
      expect((listaCustom.first as Map)['nome'], 'Tibialis Raise Custom');
      expect((listaCustom.first as Map)['grupo'], 'PANTURRILHAS');
    });
  });

  group('Fase 4 — ModalImportarCsvDialog Widget Test', () {
    testWidgets('exibe pré-visualização e retorna mapeamentos ao confirmar', (tester) async {
      const csv = '''
title,start_time,end_time,description,exercise_title,superset_id,exercise_notes,set_index,set_type,weight_kg,reps,distance_km,duration_seconds,rpe
"Push","12 Mar 2026, 18:00","12 Mar 2026, 18:45","","Bench Press (Barbell)","","",0,normal,80,10,,,
"Push","12 Mar 2026, 18:00","12 Mar 2026, 18:45","","Custom Cable Fly X","","",0,normal,20,12,,,
''';
      final preview = CsvImportService.analisarCsv(csv);
      ResultadoImportacaoCsv? resultado;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  resultado = await ModalImportarCsvDialog.show(
                    context,
                    preview: preview,
                  );
                },
                child: const Text('ABRIR'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('ABRIR'));
      await tester.pumpAndSettle();

      expect(find.text('IMPORTAR CSV'), findsOneWidget);
      expect(find.text('Hevy CSV'), findsOneWidget);
      expect(find.text('Custom Cable Fly X'), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn-confirmar-importacao-csv')));
      await tester.pumpAndSettle();

      expect(resultado, isNotNull);
      expect(resultado!.mesclar, isTrue);
      expect(resultado!.mapeamentos.length, 2);
    });
  });
}
