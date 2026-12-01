import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:gym_saiyajin/controllers/historico_controller.dart';
import 'package:gym_saiyajin/controllers/progresso_controller.dart';
import 'package:gym_saiyajin/controllers/treino_controller.dart';
import 'package:gym_saiyajin/database/db_helper.dart';
import 'package:gym_saiyajin/models/exercicio.dart';
import 'package:gym_saiyajin/models/medida_corporal.dart';
import 'package:gym_saiyajin/models/serie.dart';
import 'package:gym_saiyajin/models/sessao_treino.dart';
import 'package:gym_saiyajin/repositories/treino_repository.dart';
import 'package:gym_saiyajin/services/notification_service.dart';
import 'package:gym_saiyajin/services/preferences_service.dart';
import 'package:gym_saiyajin/services/treino_rascunho_service.dart';
import 'package:gym_saiyajin/widgets/evolucao_corporal_widget.dart';
import 'package:gym_saiyajin/widgets/tendencia_semanal_widget.dart';

class _InMemoryPreferencesService extends PreferencesService {
  final Map<String, Object> _store = {};

  @override
  Future<void> salvarString(String key, String value) async =>
      _store[key] = value;

  @override
  Future<String?> lerString(String key) async => _store[key] as String?;

  @override
  Future<void> salvarInt(String key, int value) async => _store[key] = value;

  @override
  Future<int?> lerInt(String key) async => _store[key] as int?;

  @override
  Future<void> salvarDouble(String key, double value) async =>
      _store[key] = value;

  @override
  Future<double?> lerDouble(String key) async => _store[key] as double?;

  @override
  Future<void> remover(String key) async => _store.remove(key);
}

class _SilentNotificationService extends NotificationService {
  @override
  Future<void> agendarNotificacaoDescanso(int segundos) async {}

  @override
  Future<void> cancelarNotificacao() async {}
}

class _FakeRepoParaWidget extends Fake implements TreinoRepository {}

Future<Database> _abrirBancoV7EmMemoria() async {
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 7,
      onCreate: (db, version) => DatabaseHelper.createSchema(db),
    ),
  );
}

Future<Database> _criarBancoLegadoV4() async {
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 4,
      onCreate: (db, version) async {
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
            tipo TEXT DEFAULT 'normal',
            rir INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE fichas (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nome TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE ficha_exercicios (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ficha_id INTEGER NOT NULL,
            nome TEXT NOT NULL,
            grupo TEXT NOT NULL,
            ordem INTEGER NOT NULL,
            series_padrao INTEGER DEFAULT 3
          )
        ''');
      },
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Fase 3 — Migração SQLite v4 -> v7 (Salto Direto)', () {
    test('migra banco v4 diretamente para v7 preservando dados legados', () async {
      final db = await _criarBancoLegadoV4();
      addTearDown(db.close);

      final sessaoId = await db.insert('sessoes', {
        'data': DateTime(2026, 3, 1, 18, 0).toIso8601String(),
        'nome_treino': 'Legs Legado',
        'duracao_segundos': 2400,
        'descanso_total_segundos': 600,
      });
      final exId = await db.insert('exercicios', {
        'sessao_id': sessaoId,
        'nome': 'Agachamento Livre',
        'grupo': 'PERNAS',
      });
      await db.insert('series', {
        'exercicio_id': exId,
        'peso': 100.0,
        'reps': 8,
        'concluida': 1,
        'tipo': 'normal',
      });

      await DatabaseHelper.upgradeSchema(db, 4, 7);

      final repo = TreinoRepository(
        databaseHelper: DatabaseHelper.withDatabase(db),
      );
      final historico = await repo.buscarHistoricoTreinos();
      expect(historico.length, 1);
      expect(historico.first.exerciciosConcluidosHoje.first.grupo, 'QUADRÍCEPS');

      await repo.salvarMedidaCorporal(
        MedidaCorporal(
          data: DateTime(2026, 3, 2),
          pesoKg: 75.2,
          bracoCm: 38.5,
        ),
      );
      final medidas = await repo.buscarMedidasCorporais();
      expect(medidas.length, 1);
      expect(medidas.first.pesoKg, 75.2);
      expect(medidas.first.bracoCm, 38.5);
    });
  });

  group('Fase 3 — Superséries (TreinoController, Rascunho e Persistência)', () {
    test('agrupa, alterna, restaura rascunho e persiste supersetGrupo', () async {
      final db = await _abrirBancoV7EmMemoria();
      addTearDown(db.close);

      final repo = TreinoRepository(
        databaseHelper: DatabaseHelper.withDatabase(db),
      );
      final prefs = _InMemoryPreferencesService();
      final notif = _SilentNotificationService();
      final rascunhoService = TreinoRascunhoService(preferencesService: prefs);

      final controller = TreinoController(
        repository: repo,
        preferencesService: prefs,
        notificationService: notif,
        rascunhoService: rascunhoService,
      );
      addTearDown(controller.dispose);

      controller.iniciarNovoExercicio('Rosca Direta', 'BÍCEPS', quantidadeSeries: 2);
      controller.atualizarPesoSerie(0, '20');
      controller.atualizarRepsSerie(0, '10');
      controller.atualizarPesoSerie(1, '20');
      controller.atualizarRepsSerie(1, '10');

      controller.adicionarExercicioSuperset('Tríceps Corda', 'TRÍCEPS');
      expect(controller.isEmSupersetAtiva, isTrue);
      expect(controller.exercicioAtual?.nome, 'Tríceps Corda');
      expect(controller.supersetParceiros.length, 1);
      expect(controller.supersetParceiros.first.nome, 'Rosca Direta');

      final grupoId = controller.exercicioAtual?.supersetGrupo;
      expect(grupoId, isNotNull);
      expect(controller.supersetParceiros.first.supersetGrupo, grupoId);

      controller.atualizarPesoSerie(0, '30');
      controller.atualizarRepsSerie(0, '12');
      controller.atualizarPesoSerie(1, '30');
      controller.atualizarRepsSerie(1, '12');

      // Volume deve somar Rosca Direta (20*10*2 = 400) + Tríceps Corda (30*12*2 = 720) = 1120
      expect(controller.calcularVolumeSessao(), closeTo(1120.0, 0.01));

      // Alternar foco para Rosca Direta
      controller.alternarExercicioSuperset(0);
      expect(controller.exercicioAtual?.nome, 'Rosca Direta');
      expect(controller.supersetParceiros.first.nome, 'Tríceps Corda');

      // Aguarda gravação assíncrona do rascunho
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Simula restauração em novo controller
      final controllerRestaurado = TreinoController(
        repository: repo,
        preferencesService: prefs,
        notificationService: notif,
        rascunhoService: rascunhoService,
      );
      addTearDown(controllerRestaurado.dispose);

      final restaurou = await controllerRestaurado.restaurarRascunhoSeExistir();
      expect(restaurou, isTrue);
      expect(controllerRestaurado.isEmSupersetAtiva, isTrue);
      expect(controllerRestaurado.exercicioAtual?.nome, 'Rosca Direta');
      expect(controllerRestaurado.supersetParceiros.first.nome, 'Tríceps Corda');

      // Encerra treino e valida persistência SQLite do superset_grupo
      final salva = await controllerRestaurado.encerrarTreino();
      expect(salva, isNotNull);

      final historico = await repo.buscarHistoricoTreinos();
      expect(historico.length, 1);
      final exs = historico.first.exerciciosConcluidosHoje;
      expect(exs.length, 2);
      expect(exs[0].supersetGrupo, grupoId);
      expect(exs[1].supersetGrupo, grupoId);
    });
  });

  group('Fase 3 — Histórico Corporal, Força Relativa e Tendência Semanal', () {
    test('auto-seed de peso, cálculo de força relativa e tendência 8 semanas', () async {
      final db = await _abrirBancoV7EmMemoria();
      addTearDown(db.close);

      final repo = TreinoRepository(
        databaseHelper: DatabaseHelper.withDatabase(db),
      );
      final prefs = _InMemoryPreferencesService();
      await prefs.salvarDouble(PreferencesService.keyPesoAtual, 80.0);

      final hoje = DateTime(2026, 6, 10, 18, 0); // Quarta-feira
      await repo.salvarSessaoTreino(
        SessaoTreino(
          data: hoje,
          nomeTreino: 'Push',
          exerciciosConcluidosHoje: [
            Exercicio(
              nome: 'Supino Reto',
              grupo: 'PEITO',
              seriesDetalhes: [
                Serie(peso: 60, reps: 10, concluida: true, tipo: 'warmup'),
                Serie(peso: 100, reps: 5, concluida: true),
                Serie(peso: 100, reps: 5, concluida: true),
              ],
            ),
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

      final progresso = ProgressoController(
        repository: repo,
        preferencesService: prefs,
      );
      await progresso.carregarDados();

      // Auto-seed deve ter criado 1 registro inicial com 80.0 kg
      expect(progresso.medidasCorporais.length, 1);
      expect(progresso.medidasCorporais.first.pesoKg, 80.0);

      // Força relativa: Supino Reto 100kg x 5 -> 1RM Brzycki ~= 112.5kg -> 112.5 / 80 ~= 1.41x BW
      // Prancha (duração) não entra no ranking de força relativa
      final forca = progresso.calcularForcaRelativa();
      expect(forca.length, 1);
      expect(forca.first.exercicio, 'Supino Reto');
      expect(forca.first.ratioBw, greaterThan(1.3));

      // Tendência semanal (referência = hoje): semana atual tem 2 séries válidas de PEITO (warmup ignorado)
      final tendenciaPeito = progresso.calcularTendenciaSemanal(
        semanas: 8,
        grupoFiltro: 'PEITO',
        referencia: hoje,
      );
      expect(tendenciaPeito.length, 8);
      expect(tendenciaPeito.last.seriesValidas, 2);
      expect(tendenciaPeito.last.volumeTotalKg, closeTo(1000.0, 0.01));

      final tendenciaTodos = progresso.calcularTendenciaSemanal(
        semanas: 8,
        grupoFiltro: 'TODOS',
        referencia: hoje,
      );
      expect(tendenciaTodos.last.seriesValidas, 3); // 2 Supino + 1 Prancha
    });
  });

  group('Fase 3 — Comparativo de Sessão ("Melhor que o Último")', () {
    test('compara sessões de mesmo split ignorando outros splits intermediários', () async {
      final db = await _abrirBancoV7EmMemoria();
      addTearDown(db.close);

      final repo = TreinoRepository(
        databaseHelper: DatabaseHelper.withDatabase(db),
      );

      await repo.salvarSessaoTreino(
        SessaoTreino(
          data: DateTime(2026, 6, 1, 18, 0),
          nomeTreino: 'Push',
          exerciciosConcluidosHoje: [
            Exercicio(
              nome: 'Supino Reto',
              grupo: 'PEITO',
              seriesDetalhes: [
                Serie(peso: 100, reps: 10, concluida: true), // 1000 kg
              ],
            ),
          ],
        ),
      );
      await repo.salvarSessaoTreino(
        SessaoTreino(
          data: DateTime(2026, 6, 3, 18, 0),
          nomeTreino: 'Pull',
          exerciciosConcluidosHoje: [
            Exercicio(
              nome: 'Remada Curvada',
              grupo: 'COSTAS',
              seriesDetalhes: [
                Serie(peso: 80, reps: 10, concluida: true), // 800 kg
              ],
            ),
          ],
        ),
      );
      await repo.salvarSessaoTreino(
        SessaoTreino(
          data: DateTime(2026, 6, 5, 18, 0),
          nomeTreino: 'push', // case-insensitive
          exerciciosConcluidosHoje: [
            Exercicio(
              nome: 'Supino Reto',
              grupo: 'PEITO',
              seriesDetalhes: [
                Serie(peso: 100, reps: 10, concluida: true),
                Serie(peso: 70, reps: 6, concluida: true), // +420 kg -> 1420 kg
              ],
            ),
          ],
        ),
      );

      final histCtrl = HistoricoController(repository: repo);
      await histCtrl.carregarHistorico();

      final sessaoMaisRecente = histCtrl.sessoesTreino.first; // 05/06 push
      final sessaoMaisAntiga = histCtrl.sessoesTreino.last; // 01/06 Push

      final compRecente = histCtrl.obterComparativoComAnterior(sessaoMaisRecente);
      expect(compRecente, isNotNull);
      expect(compRecente!.deltaVolumeKg, closeTo(420.0, 0.01));
      expect(compRecente.deltaSeries, 1);
      expect(compRecente.evoluiu, isTrue);
      expect(compRecente.deltaVolumeFormatado, '+420 kg');

      expect(histCtrl.obterComparativoComAnterior(sessaoMaisAntiga), isNull);
    });
  });

  group('Fase 3 — Widgets de Progresso', () {
    testWidgets('renderiza EvolucaoCorporalWidget e TendenciaSemanalWidget', (tester) async {
      final prefs = _InMemoryPreferencesService();
      final repo = _FakeRepoParaWidget();
      final progresso = ProgressoController(
        repository: repo,
        preferencesService: prefs,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  EvolucaoCorporalWidget(
                    controller: progresso,
                    onRegistrarMedida: () {},
                  ),
                  TendenciaSemanalWidget(controller: progresso),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('EVOLUÇÃO CORPORAL'), findsOneWidget);
      expect(find.text('TENDÊNCIA SEMANAL'), findsOneWidget);
      expect(find.text('SÉRIES'), findsOneWidget);
      expect(find.text('VOLUME'), findsOneWidget);
    });

    test('check em exercício de duração segue histórico anterior e evita duplicata de medida no mesmo dia', () async {
      final db = await _abrirBancoV7EmMemoria();
      addTearDown(db.close);

      final repo = TreinoRepository(
        databaseHelper: DatabaseHelper.withDatabase(db),
      );
      final prefs = _InMemoryPreferencesService();
      final notif = _SilentNotificationService();
      final controller = TreinoController(
        repository: repo,
        preferencesService: prefs,
        notificationService: notif,
      );
      addTearDown(controller.dispose);

      // Sem histórico anterior: não inventa valor fixo de duração
      controller.iniciarNovoExercicio('Prancha', 'ABDÔMEN', quantidadeSeries: 1);
      controller.toggleConcluidaSerie(0);
      expect(controller.exercicioAtual?.seriesDetalhes.first.concluida, isTrue);
      expect(controller.exercicioAtual?.seriesDetalhes.first.duracaoSegundos, isNull);
      expect(controller.exercicioAtual?.seriesDetalhes.first.peso, 0.0);

      // Com histórico anterior: check preenche automaticamente a duração anterior (45s)
      await repo.salvarSessaoTreino(
        SessaoTreino(
          data: DateTime(2026, 9, 20, 18, 0),
          exerciciosConcluidosHoje: [
            Exercicio(
              nome: 'Prancha',
              grupo: 'ABDÔMEN',
              tipoMetrica: TipoMetricaExercicio.duracao,
              seriesDetalhes: [
                Serie(peso: 0, duracaoSegundos: 45, concluida: true),
              ],
            ),
          ],
        ),
      );
      await controller.carregarSeriesAnteriores('Prancha');
      controller.iniciarNovoExercicio('Prancha', 'ABDÔMEN', quantidadeSeries: 1);
      controller.toggleConcluidaSerie(0);
      expect(controller.exercicioAtual?.seriesDetalhes.first.duracaoSegundos, 45);

      // Duas pesagens no mesmo dia devem manter apenas 1 registro atualizado
      await repo.salvarMedidaCorporal(
        MedidaCorporal(data: DateTime(2026, 9, 26, 8, 0), pesoKg: 77.0),
      );
      await repo.salvarMedidaCorporal(
        MedidaCorporal(data: DateTime(2026, 9, 26, 19, 0), pesoKg: 77.4),
      );
      final medidas = await repo.buscarMedidasCorporais();
      expect(medidas.length, 1);
      expect(medidas.first.pesoKg, 77.4);
    });
  });
}
