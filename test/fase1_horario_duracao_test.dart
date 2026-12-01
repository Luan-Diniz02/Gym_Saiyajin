import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_saiyajin/controllers/progresso_controller.dart';
import 'package:gym_saiyajin/controllers/treino_controller.dart';
import 'package:gym_saiyajin/database/db_helper.dart';
import 'package:gym_saiyajin/models/catalogo_exercicios.dart';
import 'package:gym_saiyajin/models/exercicio.dart';
import 'package:gym_saiyajin/models/ficha_treino.dart';
import 'package:gym_saiyajin/models/poder_luta.dart';
import 'package:gym_saiyajin/models/recorde_pessoal.dart';
import 'package:gym_saiyajin/models/serie.dart';
import 'package:gym_saiyajin/models/sessao_treino.dart';
import 'package:gym_saiyajin/repositories/treino_repository.dart';
import 'package:gym_saiyajin/services/notification_service.dart';
import 'package:gym_saiyajin/services/preferences_service.dart';
import 'package:gym_saiyajin/widgets/serie_row_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeNotificationService extends Fake implements NotificationService {
  @override
  Future<void> agendarNotificacaoDescanso(int segundos) async {}
  @override
  Future<void> cancelarNotificacao() async {}
}

class _FakeTreinoRepository extends Fake implements TreinoRepository {
  @override
  Future<List<Map<String, String>>> buscarExerciciosUnicosRegistrados() async => [];
  @override
  Future<List<Serie>> buscarUltimasSeriesExercicio(String nomeExercicio) async => [];
  @override
  Future<RecordePessoal?> buscarRecordeHistoricoExercicio(String nomeExercicio) async => null;
  @override
  Future<List<FichaTreino>> buscarFichas() async => [];
  @override
  Future<void> salvarSessaoTreino(SessaoTreino sessao) async {}
}

class _FakePreferencesService extends Fake implements PreferencesService {
  @override
  Future<int?> lerInt(String key) async => null;
  @override
  Future<String?> lerString(String key) async => null;
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Fase 1 - Horário da Sessão (v2.4.0)', () {
    test('intervaloHorarioFormatado exibe intervalo completo ou null para legadas', () {
      final sessaoComHorario = SessaoTreino(
        data: DateTime(2026, 12, 1, 18, 30),
        horaRegistrada: true,
        duracaoSegundos: 3900, // 1h 05m
        exerciciosConcluidosHoje: [],
      );
      expect(sessaoComHorario.horarioInicioFormatado, '18:30');
      expect(sessaoComHorario.intervaloHorarioFormatado, '18:30 – 19:35');

      final sessaoSemDuracao = SessaoTreino(
        data: DateTime(2026, 12, 1, 7, 15),
        horaRegistrada: true,
        duracaoSegundos: 0,
        exerciciosConcluidosHoje: [],
      );
      expect(sessaoSemDuracao.intervaloHorarioFormatado, '07:15');

      final sessaoLegada = SessaoTreino(
        data: DateTime(2026, 12, 1, 0, 0),
        horaRegistrada: false,
        duracaoSegundos: 3600,
        exerciciosConcluidosHoje: [],
      );
      expect(sessaoLegada.horarioInicioFormatado, isNull);
      expect(sessaoLegada.intervaloHorarioFormatado, isNull);
    });

    test('alterarDataSessao preserva horário e alterarHorarioSessao persiste hora manual', () async {
      final db = await openDatabase(
        inMemoryDatabasePath,
        version: 5,
        onCreate: (db, v) => DatabaseHelper.createSchema(db),
      );
      final repo = TreinoRepository(databaseHelper: DatabaseHelper.withDatabase(db));
      final controller = TreinoController(
        repository: repo,
        preferencesService: PreferencesService(),
        notificationService: _FakeNotificationService(),
      );

      controller.alterarHorarioSessao(6, 45);
      expect(controller.horarioSessaoFormatado, '06:45');

      controller.alterarDataSessao(DateTime(2026, 11, 20));
      expect(controller.dataSessao.year, 2026);
      expect(controller.dataSessao.month, 11);
      expect(controller.dataSessao.day, 20);
      expect(controller.dataSessao.hour, 6);
      expect(controller.dataSessao.minute, 45);

      // Iniciar treino não deve sobrescrever horário editado manualmente
      controller.iniciarTreinoSeNecessario();
      expect(controller.horarioSessaoFormatado, '06:45');

      controller.dispose();
      await db.close();
    });

    test('serialização JSON preserva horaRegistrada e mantém retrocompatibilidade', () {
      final sessao = SessaoTreino(
        data: DateTime(2026, 12, 1, 19, 0),
        horaRegistrada: true,
        nomeTreino: 'Push',
        duracaoSegundos: 3600,
        exerciciosConcluidosHoje: [],
      );
      final json = sessao.toJson();
      final restaurada = SessaoTreino.fromJson(json);
      expect(restaurada.horaRegistrada, isTrue);
      expect(restaurada.intervaloHorarioFormatado, '19:00 – 20:00');

      // JSON legado v2 sem campo horaRegistrada
      final legado = SessaoTreino.fromJson({
        'data': '2026-10-01T00:00:00.000',
        'nomeTreino': 'Pull',
        'duracaoSegundos': 2400,
        'exercicios': [],
      });
      expect(legado.horaRegistrada, isFalse);
      expect(legado.intervaloHorarioFormatado, isNull);
    });
  });

  group('Fase 1 - Exercícios por Duração & Tipos de Métrica', () {
    test('Catálogo classifica corretamente Prancha, Barra Fixa e Supino', () {
      expect(
        CatalogoExercicios.obterTipoMetricaPadrao('Prancha'),
        TipoMetricaExercicio.duracao,
      );
      expect(
        CatalogoExercicios.obterTipoMetricaPadrao('Prancha Lateral'),
        TipoMetricaExercicio.duracao,
      );
      expect(
        CatalogoExercicios.obterTipoMetricaPadrao('Barra Fixa'),
        TipoMetricaExercicio.pesoCorporal,
      );
      expect(
        CatalogoExercicios.obterTipoMetricaPadrao('Supino Reto'),
        TipoMetricaExercicio.pesoReps,
      );
    });

    test('Serie formata e faz parse de durações em segundos e mm:ss', () {
      expect(Serie.formatarDuracao(45), '45s');
      expect(Serie.formatarDuracao(60), '1m');
      expect(Serie.formatarDuracao(90), '1m 30s');
      expect(Serie.parseDuracaoParaSegundos('60'), 60);
      expect(Serie.parseDuracaoParaSegundos('1:30'), 90);
      expect(Serie.parseDuracaoParaSegundos('02:05'), 125);
      expect(Serie.parseDuracaoParaSegundos(''), isNull);
    });

    test('Volume total e PoderLuta não inflam com exercícios de duração ou assistidos', () {
      final sessao = SessaoTreino(
        data: DateTime(2026, 12, 1, 18, 0),
        horaRegistrada: true,
        exerciciosConcluidosHoje: [
          Exercicio(
            nome: 'Supino Reto',
            grupo: 'PEITO',
            tipoMetrica: TipoMetricaExercicio.pesoReps,
            seriesDetalhes: [Serie(peso: 100, reps: 10, concluida: true)],
          ),
          Exercicio(
            nome: 'Prancha',
            grupo: 'ABDÔMEN',
            tipoMetrica: TipoMetricaExercicio.duracao,
            seriesDetalhes: [
              Serie(peso: 10, duracaoSegundos: 60, concluida: true),
            ],
          ),
          Exercicio(
            nome: 'Graviton',
            grupo: 'COSTAS',
            tipoMetrica: TipoMetricaExercicio.assistido,
            seriesDetalhes: [Serie(peso: 25, reps: 10, concluida: true)],
          ),
        ],
      );

      expect(sessao.volumeTotal, 1000.0);
      final poder = PoderLuta.calcular(recordes: const [], historico: [sessao]);
      expect(poder.vigorSaiyajin, 10); // 1000 / 100
    });

    test('RecordePessoal avalia corretamente PR de duração, peso corporal e assistido', () {
      final prPrancha = RecordePessoal(
        exercicioNome: 'Prancha',
        grupo: 'ABDÔMEN',
        tipoMetrica: TipoMetricaExercicio.duracao,
        cargaMaxima: 0,
        repsCargaMaxima: 0,
        umRepMaxEstimado: 0,
        peso1RM: 0,
        reps1RM: 0,
        duracaoMaximaSegundos: 60,
        pesoDuracaoMaxima: 0,
      );
      expect(prPrancha.superaSerie(Serie(duracaoSegundos: 75)), isTrue);
      expect(prPrancha.superaSerie(Serie(duracaoSegundos: 60, peso: 10)), isTrue);
      expect(prPrancha.superaSerie(Serie(duracaoSegundos: 55, peso: 20)), isFalse);

      final prGraviton = RecordePessoal(
        exercicioNome: 'Barra Fixa Graviton',
        grupo: 'COSTAS',
        tipoMetrica: TipoMetricaExercicio.assistido,
        cargaMaxima: 30,
        repsCargaMaxima: 10,
        umRepMaxEstimado: 0,
        peso1RM: 0,
        reps1RM: 0,
      );
      expect(prGraviton.superaSerie(Serie(peso: 25, reps: 8)), isTrue);
      expect(prGraviton.superaSerie(Serie(peso: 30, reps: 12)), isTrue);
      expect(prGraviton.superaSerie(Serie(peso: 35, reps: 15)), isFalse);
    });

    test('Persistência SQLite v5, migração v4 -> v5 e ProgressoController com Prancha', () async {
      // 1. Testa migração direta de v4 para v5 preservando registros existentes
      final dbMig = await openDatabase(inMemoryDatabasePath, version: 1);
      await dbMig.execute('''
        CREATE TABLE sessoes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          data TEXT NOT NULL,
          nome_treino TEXT,
          duracao_segundos INTEGER DEFAULT 0,
          descanso_total_segundos INTEGER DEFAULT 0
        )
      ''');
      await dbMig.execute('''
        CREATE TABLE exercicios (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sessao_id INTEGER NOT NULL,
          nome TEXT NOT NULL,
          grupo TEXT NOT NULL
        )
      ''');
      await dbMig.execute('''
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
      await dbMig.execute('''
        CREATE TABLE fichas (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nome TEXT NOT NULL,
          descricao TEXT
        )
      ''');
      await dbMig.execute('''
        CREATE TABLE ficha_exercicios (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          ficha_id INTEGER NOT NULL,
          nome TEXT NOT NULL,
          grupo TEXT NOT NULL,
          ordem INTEGER NOT NULL DEFAULT 0,
          series_padrao INTEGER NOT NULL DEFAULT 3
        )
      ''');

      final sId = await dbMig.insert('sessoes', {
        'data': '2026-11-01T00:00:00.000',
        'nome_treino': 'Legado',
        'duracao_segundos': 1800,
        'descanso_total_segundos': 300,
      });
      final eId = await dbMig.insert('exercicios', {
        'sessao_id': sId,
        'nome': 'Supino Reto',
        'grupo': 'PEITO',
      });
      await dbMig.insert('series', {
        'exercicio_id': eId,
        'peso': 80.0,
        'reps': 10,
        'concluida': 1,
        'tipo': 'normal',
      });

      await DatabaseHelper.upgradeSchema(dbMig, 4, 7);

      final repo = TreinoRepository(
        databaseHelper: DatabaseHelper.withDatabase(dbMig),
      );

      // Verifica que sessão legada tem horaRegistrada == false
      final historicoPosMig = await repo.buscarHistoricoTreinos();
      expect(historicoPosMig.length, 1);
      expect(historicoPosMig.first.horaRegistrada, isFalse);
      expect(
        historicoPosMig.first.exerciciosConcluidosHoje.first.tipoMetrica,
        TipoMetricaExercicio.pesoReps,
      );

      // Salva duas sessões novas com Prancha (duração) e horário registrado
      await repo.salvarSessaoTreino(
        SessaoTreino(
          data: DateTime(2026, 11, 25, 18, 0),
          horaRegistrada: true,
          duracaoSegundos: 2700,
          exerciciosConcluidosHoje: [
            Exercicio(
              nome: 'Prancha',
              grupo: 'ABDÔMEN',
              tipoMetrica: TipoMetricaExercicio.duracao,
              seriesDetalhes: [
                Serie(peso: 0, duracaoSegundos: 60, concluida: true),
              ],
            ),
          ],
        ),
      );
      await repo.salvarSessaoTreino(
        SessaoTreino(
          data: DateTime(2026, 12, 1, 18, 30),
          horaRegistrada: true,
          duracaoSegundos: 3000,
          exerciciosConcluidosHoje: [
            Exercicio(
              nome: 'Prancha',
              grupo: 'ABDÔMEN',
              tipoMetrica: TipoMetricaExercicio.duracao,
              seriesDetalhes: [
                Serie(peso: 10, duracaoSegundos: 90, concluida: true),
              ],
            ),
          ],
        ),
      );

      final progresso = ProgressoController(
        repository: repo,
        preferencesService: PreferencesService(),
      );
      await progresso.carregarDados();

      // Verifica PR de Prancha
      final prPrancha = progresso.recordesPessoais
          .firstWhere((r) => r.exercicioNome == 'Prancha');
      expect(prPrancha.tipoMetrica, TipoMetricaExercicio.duracao);
      expect(prPrancha.duracaoMaximaSegundos, 90);
      expect(prPrancha.pesoDuracaoMaxima, 10.0);

      // Verifica gráfico de duração
      progresso.mudarExercicioFiltro('Prancha');
      expect(progresso.tipoMetricaExercicioFiltro, TipoMetricaExercicio.duracao);
      expect(progresso.pontosDoGraficoFiltrado.length, 2);
      expect(progresso.pontosDoGraficoFiltrado[0].y, 60.0);
      expect(progresso.pontosDoGraficoFiltrado[1].y, 90.0);

      // Verifica Mapa de Calor Muscular contando séries válidas de Prancha em ABDÔMEN
      final telemetria = progresso.calcularTelemetriaMuscular(
        dias: 7,
        dataReferencia: DateTime(2026, 12, 1),
      );
      expect(telemetria['ABDÔMEN']!.seriesValidas, 2);

      // Verifica detecção de PR na segunda sessão de Prancha
      final historicoAtual = await repo.buscarHistoricoTreinos();
      final sessaoMaisRecente = historicoAtual.first;
      expect(sessaoMaisRecente.horaRegistrada, isTrue);
      expect(sessaoMaisRecente.intervaloHorarioFormatado, '18:30 – 19:20');
      final mapaPRs = progresso.obterMapaPRsDaSessao(sessaoMaisRecente);
      expect(mapaPRs['prancha'], 0);

      await dbMig.close();
    });

    testWidgets('SerieRowWidget renderiza modo duração com mini-cronômetro para Prancha',
        (tester) async {
      final controller = TreinoController(
        repository: _FakeTreinoRepository(),
        preferencesService: _FakePreferencesService(),
        notificationService: _FakeNotificationService(),
      );

      controller.iniciarNovoExercicio('Prancha', 'ABDÔMEN', quantidadeSeries: 1);
      expect(controller.exercicioAtual!.tipoMetrica, TipoMetricaExercicio.duracao);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SerieRowWidget(index: 0, controller: controller),
          ),
        ),
      );

      expect(find.text('CARGA OPC.'), findsOneWidget);
      expect(find.text('TEMPO (S)'), findsOneWidget);
      expect(find.byKey(const ValueKey('btn-cronometro-serie-0')), findsOneWidget);

      final campoDuracao = tester.widget<TextField>(
        find.byKey(const ValueKey('duracao-Prancha-0')),
      );
      expect(campoDuracao.keyboardType, TextInputType.number);

      // Inicia mini-cronômetro e avança 2 segundos
      await tester.tap(find.byKey(const ValueKey('btn-cronometro-serie-0')));
      await tester.pump();
      expect(find.text('TEMPO • ATIVO'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      expect(controller.exercicioAtual!.seriesDetalhes.first.duracaoSegundos, 2);

      // Pausa o mini-cronômetro
      await tester.tap(find.byKey(const ValueKey('btn-cronometro-serie-0')));
      await tester.pump();
      expect(find.text('TEMPO (S)'), findsOneWidget);

      // Digita 1:30 manualmente e conclui a série sem disparar alerta de inversão
      await tester.enterText(
        find.byKey(const ValueKey('duracao-Prancha-0')),
        '1:30',
      );
      await tester.pump();
      expect(controller.exercicioAtual!.seriesDetalhes.first.duracaoSegundos, 90);

      await tester.tap(find.byKey(const ValueKey('btn-check-serie-0')));
      await tester.pump();
      expect(controller.exercicioAtual!.seriesDetalhes.first.concluida, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    });

    test('Carregar ficha legada com Prancha resolve automaticamente para tipo duracao', () {
      final controller = TreinoController(
        repository: _FakeTreinoRepository(),
        preferencesService: _FakePreferencesService(),
        notificationService: _FakeNotificationService(),
      );

      final fichaLegada = FichaTreino(
        nome: 'Lower',
        exercicios: [
          FichaExercicioItem(
            nome: 'Prancha',
            grupo: 'ABDÔMEN',
            seriesPadrao: 3,
            tipoMetrica: TipoMetricaExercicio.pesoReps, // simulando ficha salva na v4
          ),
        ],
      );

      controller.carregarFichaParaTreino(fichaLegada);
      expect(controller.exercicioAtual, isNotNull);
      expect(controller.exercicioAtual!.nome, 'Prancha');
      expect(controller.exercicioAtual!.tipoMetrica, TipoMetricaExercicio.duracao);
      controller.dispose();
    });
  });
}
