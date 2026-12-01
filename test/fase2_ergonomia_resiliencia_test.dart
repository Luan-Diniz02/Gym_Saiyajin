import 'package:flutter_test/flutter_test.dart';
import 'package:gym_saiyajin/controllers/historico_controller.dart';
import 'package:gym_saiyajin/controllers/progresso_controller.dart';
import 'package:gym_saiyajin/controllers/treino_controller.dart';
import 'package:gym_saiyajin/database/db_helper.dart';
import 'package:gym_saiyajin/models/exercicio.dart';
import 'package:gym_saiyajin/models/exercicio_config.dart';
import 'package:gym_saiyajin/models/serie.dart';
import 'package:gym_saiyajin/models/sessao_treino.dart';
import 'package:gym_saiyajin/repositories/treino_repository.dart';
import 'package:gym_saiyajin/services/notification_service.dart';
import 'package:gym_saiyajin/services/preferences_service.dart';
import 'package:gym_saiyajin/services/treino_rascunho_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeNotificationService extends Fake implements NotificationService {
  @override
  Future<void> agendarNotificacaoDescanso(int segundos) async {}
  @override
  Future<void> cancelarNotificacao() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Fase 2 - Migração SQLite (v4 -> v6 direto e v5 -> v6)', () {
    test('salto direto v4 -> v6 preserva dados e cria exercicio_configs e sessoes.nota', () async {
      final db = await openDatabase(inMemoryDatabasePath, version: 1);
      await db.execute('''
        CREATE TABLE sessoes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          data TEXT NOT NULL,
          nome_treino TEXT,
          duracao_segundos INTEGER DEFAULT 0,
          descanso_total_segundos INTEGER DEFAULT 0
        )
      ''');
      await db.execute('''
        CREATE TABLE exercicios (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sessao_id INTEGER NOT NULL,
          nome TEXT NOT NULL,
          grupo TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE series (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          exercicio_id INTEGER NOT NULL,
          peso REAL NOT NULL,
          reps INTEGER NOT NULL,
          concluida INTEGER NOT NULL,
          tipo TEXT NOT NULL DEFAULT 'normal',
          rir INTEGER
        )
      ''');
      await db.execute('''
        CREATE TABLE fichas (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nome TEXT NOT NULL,
          descricao TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE ficha_exercicios (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          ficha_id INTEGER NOT NULL,
          nome TEXT NOT NULL,
          grupo TEXT NOT NULL,
          ordem INTEGER NOT NULL DEFAULT 0,
          series_padrao INTEGER NOT NULL DEFAULT 3
        )
      ''');

      await db.insert('sessoes', {
        'data': '2026-10-01T00:00:00.000',
        'nome_treino': 'Push v4',
      });

      // Salto direto v4 -> v6 sem passar intermediariamente por v5
      await DatabaseHelper.upgradeSchema(db, 4, 6);

      final repo = TreinoRepository(
        databaseHelper: DatabaseHelper.withDatabase(db),
      );
      final historico = await repo.buscarHistoricoTreinos();
      expect(historico.length, 1);
      expect(historico.first.nomeTreino, 'Push v4');
      expect(historico.first.nota, isNull);

      await repo.salvarExercicioConfig(
        nomeExercicio: 'Supino Reto',
        notaFixa: 'Banco furo 3',
        atualizarNota: true,
        descansoPadraoSegundos: 150,
        atualizarDescanso: true,
      );
      final cfg = await repo.buscarExercicioConfig('supino reto');
      expect(cfg, isNotNull);
      expect(cfg!.notaFixa, 'Banco furo 3');
      expect(cfg.descansoPadraoSegundos, 150);

      await db.close();
    });
  });

  group('Fase 2 - Notas Fixas, Descanso por Exercício e Nota da Sessão', () {
    test('salva nota fixa, descanso personalizado por exercício e nota na sessão', () async {
      final db = await openDatabase(
        inMemoryDatabasePath,
        version: 6,
        onCreate: (db, v) => DatabaseHelper.createSchema(db),
      );
      final repo = TreinoRepository(databaseHelper: DatabaseHelper.withDatabase(db));
      final controller = TreinoController(
        repository: repo,
        preferencesService: PreferencesService(),
        notificationService: _FakeNotificationService(),
      );

      // Descanso global = 90s
      controller.atualizarTempoDescanso(90);
      expect(controller.tempoDescansoGlobal, 90);

      // Inicia Agachamento Livre e define nota fixa + descanso 180s
      controller.iniciarNovoExercicio('Agachamento Livre', 'QUADRÍCEPS');
      await controller.salvarNotaFixaExercicio(
        'Agachamento Livre',
        'Rack altura 12 • usar cinto',
      );
      await controller.atualizarTempoDescansoExercicioAtual(180);

      expect(
        controller.obterNotaFixaExercicio('Agachamento Livre'),
        'Rack altura 12 • usar cinto',
      );
      expect(controller.tempoDescansoPadrao, 180);
      expect(controller.exercicioAtualTemDescansoPersonalizado, isTrue);

      // Ao trocar para Elevação Lateral, volta para o descanso global (90s)
      controller.atualizarPesoSerie(0, '100');
      controller.atualizarRepsSerie(0, '8');
      controller.finalizarExercicioAtual();
      controller.iniciarNovoExercicio('Elevação Lateral', 'OMBROS');
      await controller.carregarSeriesAnteriores('Elevação Lateral');
      expect(controller.tempoDescansoPadrao, 90);
      expect(controller.exercicioAtualTemDescansoPersonalizado, isFalse);

      // Encerra treino com nota da sessão
      final salva = await controller.encerrarTreino(
        descartarAtual: true,
        notaSessao: 'Treino forte, joelho 100%',
      );
      expect(salva, isNotNull);
      expect(salva!.nota, 'Treino forte, joelho 100%');

      final historico = await repo.buscarHistoricoTreinos();
      expect(historico.first.nota, 'Treino forte, joelho 100%');

      // Reabrindo Agachamento Livre em outro treino: nota e descanso 180s voltam automaticamente
      controller.iniciarNovoExercicio('Agachamento Livre', 'QUADRÍCEPS');
      await controller.carregarSeriesAnteriores('Agachamento Livre');
      expect(controller.tempoDescansoPadrao, 180);
      expect(
        controller.obterNotaFixaExercicio('Agachamento Livre'),
        'Rack altura 12 • usar cinto',
      );

      // Limpar descanso personalizado volta ao global
      await controller.limparTempoDescansoExercicioAtual();
      expect(controller.tempoDescansoPadrao, 90);
      expect(controller.exercicioAtualTemDescansoPersonalizado, isFalse);

      controller.dispose();
      await db.close();
    });
  });

  group('Fase 2 - Edição Completa de Séries Salvas', () {
    test('atualizarSessaoCompleta edita séries, nota e recalcula PRs', () async {
      final db = await openDatabase(
        inMemoryDatabasePath,
        version: 6,
        onCreate: (db, v) => DatabaseHelper.createSchema(db),
      );
      final repo = TreinoRepository(databaseHelper: DatabaseHelper.withDatabase(db));
      final historicoController = HistoricoController(repository: repo);
      final progressoController = ProgressoController(
        repository: repo,
        preferencesService: PreferencesService(),
      );

      await repo.salvarSessaoTreino(
        SessaoTreino(
          data: DateTime(2026, 12, 1, 18, 0),
          horaRegistrada: true,
          nomeTreino: 'Push',
          exerciciosConcluidosHoje: [
            Exercicio(
              nome: 'Supino Reto',
              grupo: 'PEITO',
              seriesDetalhes: [
                Serie(peso: 80, reps: 10, concluida: true),
              ],
            ),
          ],
        ),
      );

      await historicoController.carregarHistorico();
      final original = historicoController.sessoesTreino.first;

      // Corrige carga de 80 -> 90 e adiciona uma 2ª série + nota
      final editada = original.copyWith(
        nota: 'Carga corrigida',
        exerciciosConcluidosHoje: [
          Exercicio(
            nome: 'Supino Reto',
            grupo: 'PEITO',
            seriesDetalhes: [
              Serie(peso: 90, reps: 10, concluida: true),
              Serie(peso: 95, reps: 6, concluida: true),
            ],
          ),
        ],
      );

      await historicoController.atualizarSessao(editada);
      await progressoController.carregarDados();

      final recarregadas = await repo.buscarHistoricoTreinos();
      expect(recarregadas.first.nota, 'Carga corrigida');
      expect(
        recarregadas.first.exerciciosConcluidosHoje.first.seriesDetalhes.length,
        2,
      );
      expect(
        recarregadas.first.exerciciosConcluidosHoje.first.seriesDetalhes.last.peso,
        95.0,
      );

      final prSupino = progressoController.recordesPessoais
          .firstWhere((r) => r.exercicioNome == 'Supino Reto');
      expect(prSupino.cargaMaxima, 95.0);

      await db.close();
    });
  });

  group('Fase 2 - Recuperação de Rascunho (Crash / Kill Recovery)', () {
    test('salva rascunho automaticamente e restaura sessão ativa em nova instância do controller', () async {
      final db = await openDatabase(
        inMemoryDatabasePath,
        version: 6,
        onCreate: (db, v) => DatabaseHelper.createSchema(db),
      );
      final repo = TreinoRepository(databaseHelper: DatabaseHelper.withDatabase(db));
      final prefs = PreferencesService();
      final rascunhoService = TreinoRascunhoService(preferencesService: prefs);

      final controller1 = TreinoController(
        repository: repo,
        preferencesService: prefs,
        notificationService: _FakeNotificationService(),
        rascunhoService: rascunhoService,
      );

      controller1.definirNomeTreino('Push');
      controller1.iniciarNovoExercicio('Supino Reto', 'PEITO', quantidadeSeries: 2);
      controller1.atualizarPesoSerie(0, '85');
      controller1.atualizarRepsSerie(0, '8');
      controller1.toggleConcluidaSerie(0);

      // Aguarda gravação assíncrona do rascunho
      await Future<void>.delayed(const Duration(milliseconds: 50));
      controller1.dispose();

      // Simula reabertura do app com uma nova instância de TreinoController
      final controller2 = TreinoController(
        repository: repo,
        preferencesService: prefs,
        notificationService: _FakeNotificationService(),
        rascunhoService: rascunhoService,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller2.rascunhoRestaurado, isTrue);
      expect(controller2.nomeTreino, 'Push');
      expect(controller2.exercicioAtual, isNotNull);
      expect(controller2.exercicioAtual!.nome, 'Supino Reto');
      expect(controller2.exercicioAtual!.seriesDetalhes.first.peso, 85.0);
      expect(controller2.exercicioAtual!.seriesDetalhes.first.reps, 8);
      expect(controller2.exercicioAtual!.seriesDetalhes.first.concluida, isTrue);

      // Descartar treino limpa estado e rascunho persistido
      await controller2.descartarTreinoEmAndamento();
      expect(controller2.treinoAtivo, isFalse);
      expect(await rascunhoService.carregarRascunho(), isNull);

      controller2.dispose();
      await db.close();
    });

    test('ExercicioConfig serializa e importa no repositório sem duplicar ao mesclar', () async {
      final db = await openDatabase(
        inMemoryDatabasePath,
        version: 6,
        onCreate: (db, v) => DatabaseHelper.createSchema(db),
      );
      final repo = TreinoRepository(databaseHelper: DatabaseHelper.withDatabase(db));

      final cfg = ExercicioConfig.fromJson({
        'nomeNormalizado': 'Prancha',
        'notaFixa': 'Manter lombar neutra',
        'descansoPadraoSegundos': 60,
      });
      expect(cfg.nomeNormalizado, 'prancha');
      expect(cfg.toJson()['descansoPadraoSegundos'], 60);

      await repo.importarExercicioConfigs([cfg], mesclar: true);
      final todas = await repo.buscarTodasExercicioConfigs();
      expect(todas.length, 1);
      expect(todas.first.notaFixa, 'Manter lombar neutra');

      await db.close();
    });
  });
}
