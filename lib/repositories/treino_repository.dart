import 'package:sqflite/sqflite.dart';

import '../database/db_helper.dart';
import '../models/catalogo_exercicios.dart';
import '../models/exercicio.dart';
import '../models/exercicio_config.dart';
import '../models/ficha_treino.dart';
import '../models/medida_corporal.dart';
import '../models/recorde_pessoal.dart';
import '../models/serie.dart';
import '../models/sessao_treino.dart';

class TreinoRepository {
  final DatabaseHelper _databaseHelper;

  TreinoRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<void> salvarSessaoTreino(SessaoTreino sessao) async {
    try {
      final db = await _databaseHelper.database;

      await db.transaction((txn) async {
        final int sessaoId = await txn.insert('sessoes', {
          'data': (sessao.data ?? DateTime.now()).toIso8601String(),
          'hora_registrada': sessao.horaRegistrada ? 1 : 0,
          'nome_treino': sessao.nomeTreino,
          'nota': sessao.nota?.trim().isNotEmpty == true
              ? sessao.nota!.trim()
              : null,
          'duracao_segundos': sessao.duracaoSegundos,
          'descanso_total_segundos': sessao.descansoTotalSegundos,
        });

        for (final exercicio in sessao.exerciciosConcluidosHoje) {
          final int exercicioId = await txn.insert('exercicios', {
            'sessao_id': sessaoId,
            'nome': exercicio.nome,
            'grupo': exercicio.grupo,
            'tipo_metrica': exercicio.tipoMetrica.codigo,
            'superset_grupo': exercicio.supersetGrupo,
          });

          for (final serie in exercicio.seriesDetalhes) {
            if (exercicio.tipoMetrica.isDuracao) {
              if (serie.duracaoSegundos == null || serie.duracaoSegundos! <= 0) {
                throw ArgumentError(
                  'Serie invalida para o exercicio "${exercicio.nome}": duracao deve ser maior que zero ao salvar.',
                );
              }
            } else if (exercicio.tipoMetrica.isPesoCorporal) {
              if (serie.reps == null || serie.reps! <= 0) {
                throw ArgumentError(
                  'Serie invalida para o exercicio "${exercicio.nome}": reps devem ser maiores que zero ao salvar.',
                );
              }
            } else if (exercicio.tipoMetrica.isAssistido) {
              if (serie.peso == null || serie.reps == null || serie.reps! <= 0) {
                throw ArgumentError(
                  'Serie invalida para o exercicio "${exercicio.nome}": carga assistida e reps nao podem ser nulos ao salvar.',
                );
              }
            } else {
              if (serie.peso == null || serie.reps == null) {
                throw ArgumentError(
                  'Serie invalida para o exercicio "${exercicio.nome}": peso e reps nao podem ser nulos ao salvar.',
                );
              }
            }

            await txn.insert('series', {
              'exercicio_id': exercicioId,
              'peso': serie.peso ?? 0.0,
              'reps': serie.reps ?? 0,
              'duracao_segundos': serie.duracaoSegundos,
              'concluida': serie.concluida ? 1 : 0,
              'tipo': serie.tipo,
              'rir': serie.rir,
            });
          }
        }
      });
    } catch (e) {
      if (e is ArgumentError) rethrow;
      throw Exception('Erro ao salvar sessao de treino: $e');
    }
  }

  Future<List<Map<String, String>>> buscarExerciciosUnicosRegistrados() async {
    try {
      final db = await _databaseHelper.database;
      final List<Map<String, Object?>> rows = await db.rawQuery(
        'SELECT DISTINCT nome, grupo FROM exercicios ORDER BY nome ASC',
      );
      return rows.map((row) => {
        'nome': row['nome'] as String? ?? '',
        'grupo': row['grupo'] as String? ?? '',
      }).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<SessaoTreino>> buscarHistoricoTreinos() async {
    try {
      final db = await _databaseHelper.database;

      final List<Map<String, Object?>> sessoesRows = await db.query(
        'sessoes',
        orderBy: 'data DESC',
      );
      
      if (sessoesRows.isEmpty) return [];

      final List<Map<String, Object?>> exerciciosRows = await db.query(
        'exercicios',
        orderBy: 'id ASC',
      );
      
      final List<Map<String, Object?>> seriesRows = await db.query(
        'series',
        orderBy: 'id ASC',
      );

      // Agrupando series por exercicio_id
      final Map<int, List<Serie>> seriesMap = {};
      for (final row in seriesRows) {
        final exId = (row['exercicio_id'] as num).toInt();
        seriesMap.putIfAbsent(exId, () => []).add(Serie(
          peso: (row['peso'] as num).toDouble(),
          reps: (row['reps'] as num).toInt(),
          duracaoSegundos: (row['duracao_segundos'] as num?)?.toInt(),
          concluida: ((row['concluida'] as num).toInt()) == 1,
          tipo: (row['tipo'] as String?) ?? 'normal',
          rir: (row['rir'] as num?)?.toInt(),
        ));
      }

      // Agrupando exercicios por sessao_id
      final Map<int, List<Exercicio>> exerciciosMap = {};
      for (final row in exerciciosRows) {
        final sessaoId = (row['sessao_id'] as num).toInt();
        final exId = (row['id'] as num).toInt();
        final nomeEx = row['nome'] as String;
        final grupoEx = CatalogoExercicios.resolverGrupoLegado(
          nomeEx,
          row['grupo'] as String,
        );
        exerciciosMap.putIfAbsent(sessaoId, () => []).add(Exercicio(
          nome: nomeEx,
          grupo: grupoEx,
          tipoMetrica: TipoMetricaExercicio.fromCodigo(
            row['tipo_metrica'] as String?,
          ),
          supersetGrupo: row['superset_grupo'] as String?,
          seriesDetalhes: seriesMap[exId] ?? [],
        ));
      }

      // Construindo o historico
      final List<SessaoTreino> historico = [];
      for (final row in sessoesRows) {
        final sessaoId = (row['id'] as num).toInt();
        historico.add(
          SessaoTreino(
            id: sessaoId,
            data: DateTime.parse(row['data'] as String),
            horaRegistrada: ((row['hora_registrada'] as num?)?.toInt() ?? 0) == 1,
            nomeTreino: row['nome_treino'] as String?,
            nota: row['nota'] as String?,
            duracaoSegundos: (row['duracao_segundos'] as num?)?.toInt() ?? 0,
            descansoTotalSegundos:
                (row['descanso_total_segundos'] as num?)?.toInt() ?? 0,
            exerciciosConcluidosHoje: exerciciosMap[sessaoId] ?? [],
          ),
        );
      }

      return historico;
    } catch (e) {
      throw Exception('Erro ao buscar historico de treinos: $e');
    }
  }

  Future<void> atualizarSessaoTreino(SessaoTreino sessao) async {
    try {
      final db = await _databaseHelper.database;
      if (sessao.id == null) return;

      await db.update(
        'sessoes',
        {
          'data': (sessao.data ?? DateTime.now()).toIso8601String(),
          'hora_registrada': sessao.horaRegistrada ? 1 : 0,
          'nome_treino': sessao.nomeTreino,
          'nota': sessao.nota?.trim().isNotEmpty == true
              ? sessao.nota!.trim()
              : null,
          'duracao_segundos': sessao.duracaoSegundos,
          'descanso_total_segundos': sessao.descansoTotalSegundos,
        },
        where: 'id = ?',
        whereArgs: [sessao.id],
      );
    } catch (e) {
      throw Exception('Erro ao atualizar sessao de treino: $e');
    }
  }

  /// Atualiza os metadados e todos os exercícios/séries de uma sessão já salva em transação atômica.
  Future<void> atualizarSessaoCompleta(SessaoTreino sessao) async {
    try {
      final db = await _databaseHelper.database;
      if (sessao.id == null) return;
      final sessaoId = sessao.id!;

      await db.transaction((txn) async {
        await txn.update(
          'sessoes',
          {
            'data': (sessao.data ?? DateTime.now()).toIso8601String(),
            'hora_registrada': sessao.horaRegistrada ? 1 : 0,
            'nome_treino': sessao.nomeTreino,
            'nota': sessao.nota?.trim().isNotEmpty == true
                ? sessao.nota!.trim()
                : null,
            'duracao_segundos': sessao.duracaoSegundos,
            'descanso_total_segundos': sessao.descansoTotalSegundos,
          },
          where: 'id = ?',
          whereArgs: [sessaoId],
        );

        await txn.rawDelete(
          'DELETE FROM series WHERE exercicio_id IN (SELECT id FROM exercicios WHERE sessao_id = ?)',
          [sessaoId],
        );
        await txn.delete(
          'exercicios',
          where: 'sessao_id = ?',
          whereArgs: [sessaoId],
        );

        for (final exercicio in sessao.exerciciosConcluidosHoje) {
          if (exercicio.seriesDetalhes.isEmpty) continue;
          final int exercicioId = await txn.insert('exercicios', {
            'sessao_id': sessaoId,
            'nome': exercicio.nome,
            'grupo': exercicio.grupo,
            'tipo_metrica': exercicio.tipoMetrica.codigo,
            'superset_grupo': exercicio.supersetGrupo,
          });

          for (final serie in exercicio.seriesDetalhes) {
            await txn.insert('series', {
              'exercicio_id': exercicioId,
              'peso': serie.peso ?? 0.0,
              'reps': serie.reps ?? 0,
              'duracao_segundos': serie.duracaoSegundos,
              'concluida': serie.concluida ? 1 : 0,
              'tipo': serie.tipo,
              'rir': serie.rir,
            });
          }
        }
      });
    } catch (e) {
      throw Exception('Erro ao atualizar sessao completa: $e');
    }
  }

  Future<void> excluirSessaoTreino(int sessaoId) async {
    try {
      final db = await _databaseHelper.database;

      await db.transaction((txn) async {
        await txn.rawDelete(
          'DELETE FROM series WHERE exercicio_id IN (SELECT id FROM exercicios WHERE sessao_id = ?)',
          [sessaoId],
        );
        await txn.delete('exercicios', where: 'sessao_id = ?', whereArgs: [sessaoId]);
        await txn.delete('sessoes', where: 'id = ?', whereArgs: [sessaoId]);
      });
    } catch (e) {
      throw Exception('Erro ao excluir sessao de treino: $e');
    }
  }

  Future<void> limparTodoHistorico() async {
    try {
      final db = await _databaseHelper.database;
      await db.transaction((txn) async {
        await txn.delete('series');
        await txn.delete('exercicios');
        await txn.delete('sessoes');
      });
    } catch (e) {
      throw Exception('Erro ao limpar histórico: $e');
    }
  }

  Future<int> importarSessoes(List<SessaoTreino> sessoesNovas, {bool mesclar = true}) async {
    try {
      final db = await _databaseHelper.database;

      return await db.transaction<int>((txn) async {
        if (!mesclar) {
          await txn.delete('series');
          await txn.delete('exercicios');
          await txn.delete('sessoes');
        }

        final List<Map<String, Object?>> sessoesExistentes = mesclar
            ? await txn.query('sessoes', columns: ['data'])
            : [];
        final Set<String> datasExistentes = sessoesExistentes
            .map((r) => r['data'] as String? ?? '')
            .where((d) => d.isNotEmpty)
            .toSet();

        int importadas = 0;
        for (final sessao in sessoesNovas) {
          final dataIso = (sessao.data ?? DateTime.now()).toIso8601String();
          if (mesclar && datasExistentes.contains(dataIso)) {
            // Sessão já existe com mesma data ISO, pula para não duplicar
            continue;
          }

          final int sessaoId = await txn.insert('sessoes', {
            'data': dataIso,
            'hora_registrada': sessao.horaRegistrada ? 1 : 0,
            'nome_treino': sessao.nomeTreino,
            'nota': sessao.nota?.trim().isNotEmpty == true
                ? sessao.nota!.trim()
                : null,
            'duracao_segundos': sessao.duracaoSegundos,
            'descanso_total_segundos': sessao.descansoTotalSegundos,
          });

          for (final exercicio in sessao.exerciciosConcluidosHoje) {
            final int exercicioId = await txn.insert('exercicios', {
              'sessao_id': sessaoId,
              'nome': exercicio.nome,
              'grupo': exercicio.grupo,
              'tipo_metrica': exercicio.tipoMetrica.codigo,
              'superset_grupo': exercicio.supersetGrupo,
            });

            for (final serie in exercicio.seriesDetalhes) {
              await txn.insert('series', {
                'exercicio_id': exercicioId,
                'peso': serie.peso ?? 0.0,
                'reps': serie.reps ?? 0,
                'duracao_segundos': serie.duracaoSegundos,
                'concluida': serie.concluida ? 1 : 0,
                'tipo': serie.tipo,
                'rir': serie.rir,
              });
            }
          }

          datasExistentes.add(dataIso);
          importadas++;
        }

        return importadas;
      });
    } catch (e) {
      throw Exception('Erro ao importar sessões de treino: $e');
    }
  }

  Future<List<Serie>> buscarUltimasSeriesExercicio(String nomeExercicio) async {
    try {
      final db = await _databaseHelper.database;
      final List<Map<String, Object?>> exRows = await db.rawQuery('''
        SELECT e.id as ex_id
        FROM exercicios e
        JOIN sessoes s ON e.sessao_id = s.id
        WHERE LOWER(TRIM(e.nome)) = LOWER(TRIM(?))
        ORDER BY s.data DESC, e.id DESC
        LIMIT 1
      ''', [nomeExercicio]);

      if (exRows.isEmpty) return [];

      final exId = (exRows.first['ex_id'] as num).toInt();
      final List<Map<String, Object?>> seriesRows = await db.query(
        'series',
        where: 'exercicio_id = ?',
        whereArgs: [exId],
        orderBy: 'id ASC',
      );

      return seriesRows.map((row) => Serie(
        peso: (row['peso'] as num?)?.toDouble(),
        reps: (row['reps'] as num?)?.toInt(),
        duracaoSegundos: (row['duracao_segundos'] as num?)?.toInt(),
        concluida: ((row['concluida'] as num?)?.toInt() ?? 0) == 1,
        tipo: (row['tipo'] as String?) ?? 'normal',
        rir: (row['rir'] as num?)?.toInt(),
      )).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<FichaTreino>> buscarFichas() async {
    try {
      final db = await _databaseHelper.database;
      final List<Map<String, Object?>> fichasRows = await db.query('fichas', orderBy: 'nome ASC');
      if (fichasRows.isEmpty) return [];

      final List<Map<String, Object?>> itensRows = await db.query('ficha_exercicios', orderBy: 'ordem ASC, id ASC');

      final Map<int, List<FichaExercicioItem>> itensPorFicha = {};
      for (final row in itensRows) {
        final fId = (row['ficha_id'] as num).toInt();
        final nomeItem = row['nome'] as String? ?? '';
        final grupoItem = CatalogoExercicios.resolverGrupoLegado(
          nomeItem,
          row['grupo'] as String? ?? '',
        );
        final tipoSalvo = TipoMetricaExercicio.fromCodigo(
          row['tipo_metrica'] as String?,
        );
        final tipoResolvido = tipoSalvo.isPesoReps
            ? CatalogoExercicios.obterTipoMetricaPadrao(nomeItem)
            : tipoSalvo;
        itensPorFicha.putIfAbsent(fId, () => []).add(
          FichaExercicioItem(
            id: (row['id'] as num?)?.toInt(),
            fichaId: fId,
            nome: nomeItem,
            grupo: grupoItem,
            ordem: (row['ordem'] as num?)?.toInt() ?? 0,
            seriesPadrao: (row['series_padrao'] as num?)?.toInt() ?? 3,
            tipoMetrica: tipoResolvido,
            supersetGrupo: row['superset_grupo'] as String?,
          ),
        );
      }

      return fichasRows.map((row) {
        final fId = (row['id'] as num).toInt();
        return FichaTreino(
          id: fId,
          nome: row['nome'] as String? ?? '',
          descricao: row['descricao'] as String?,
          exercicios: itensPorFicha[fId] ?? [],
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<int> salvarFicha(FichaTreino ficha) async {
    try {
      final db = await _databaseHelper.database;

      return await db.transaction<int>((txn) async {
        int fichaId;
        if (ficha.id == null) {
          fichaId = await txn.insert('fichas', {
            'nome': ficha.nome.trim(),
            'descricao': ficha.descricao?.trim(),
          });
        } else {
          fichaId = ficha.id!;
          await txn.update(
            'fichas',
            {
              'nome': ficha.nome.trim(),
              'descricao': ficha.descricao?.trim(),
            },
            where: 'id = ?',
            whereArgs: [fichaId],
          );
          await txn.delete(
            'ficha_exercicios',
            where: 'ficha_id = ?',
            whereArgs: [fichaId],
          );
        }

        for (int i = 0; i < ficha.exercicios.length; i++) {
          final item = ficha.exercicios[i];
          await txn.insert('ficha_exercicios', {
            'ficha_id': fichaId,
            'nome': item.nome.trim(),
            'grupo': item.grupo.trim(),
            'ordem': i,
            'series_padrao': item.seriesPadrao,
            'tipo_metrica': item.tipoMetrica.codigo,
            'superset_grupo': item.supersetGrupo,
          });
        }

        return fichaId;
      });
    } catch (e) {
      throw Exception('Erro ao salvar ficha de treino: $e');
    }
  }

  Future<void> excluirFicha(int fichaId) async {
    try {
      final db = await _databaseHelper.database;
      await db.transaction((txn) async {
        await txn.delete('ficha_exercicios', where: 'ficha_id = ?', whereArgs: [fichaId]);
        await txn.delete('fichas', where: 'id = ?', whereArgs: [fichaId]);
      });
    } catch (e) {
      throw Exception('Erro ao excluir ficha de treino: $e');
    }
  }

  /// Importa fichas de treino a partir de uma lista (utilizado na restauração de backups).
  /// Se [mesclar] for false, todas as fichas existentes são removidas antes de importar.
  /// Se [mesclar] for true, fichas com nomes idênticos aos existentes não são duplicadas.
  Future<int> importarFichas(List<FichaTreino> fichasNovas, {bool mesclar = true}) async {
    try {
      final db = await _databaseHelper.database;

      return await db.transaction<int>((txn) async {
        if (!mesclar) {
          await txn.delete('ficha_exercicios');
          await txn.delete('fichas');
        }

        final List<Map<String, Object?>> fichasExistentes = mesclar
            ? await txn.query('fichas', columns: ['nome'])
            : [];
        final Set<String> nomesExistentes = fichasExistentes
            .map((r) => (r['nome'] as String? ?? '').toLowerCase().trim())
            .where((n) => n.isNotEmpty)
            .toSet();

        int importadas = 0;
        for (final ficha in fichasNovas) {
          final nomeNormalizado = ficha.nome.trim().toLowerCase();
          if (nomeNormalizado.isEmpty) continue;

          if (mesclar && nomesExistentes.contains(nomeNormalizado)) {
            continue;
          }

          final int fichaId = await txn.insert('fichas', {
            'nome': ficha.nome.trim(),
            'descricao': ficha.descricao?.trim(),
          });

          for (int i = 0; i < ficha.exercicios.length; i++) {
            final item = ficha.exercicios[i];
            await txn.insert('ficha_exercicios', {
              'ficha_id': fichaId,
              'nome': item.nome.trim(),
              'grupo': item.grupo.trim(),
              'ordem': i,
              'series_padrao': item.seriesPadrao,
              'tipo_metrica': item.tipoMetrica.codigo,
              'superset_grupo': item.supersetGrupo,
            });
          }

          nomesExistentes.add(nomeNormalizado);
          importadas++;
        }

        return importadas;
      });
    } catch (e) {
      throw Exception('Erro ao importar fichas de treino: $e');
    }
  }

  /// Busca todos os recordes pessoais (PRs) consolidados no histórico de treinos.
  Future<List<RecordePessoal>> buscarRecordesPessoais() async {
    try {
      final db = await _databaseHelper.database;
      final List<Map<String, Object?>> rows = await db.rawQuery('''
        SELECT 
          e.nome as ex_nome,
          e.grupo as ex_grupo,
          e.tipo_metrica as ex_tipo_metrica,
          s.peso as peso,
          s.reps as reps,
          s.duracao_segundos as duracao_segundos,
          sess.data as sessao_data,
          sess.id as sessao_id
        FROM series s
        JOIN exercicios e ON s.exercicio_id = e.id
        JOIN sessoes sess ON e.sessao_id = sess.id
        WHERE s.concluida = 1 
          AND (s.tipo IS NULL OR s.tipo != 'warmup')
        ORDER BY sess.data ASC, s.id ASC
      ''');

      if (rows.isEmpty) return [];

      final Map<String, _RecordeAcumulador> mapaRecordes = {};

      for (final row in rows) {
        final nome = (row['ex_nome'] as String? ?? '').trim();
        if (nome.isEmpty) continue;
        final chave = nome.toLowerCase();
        final grupo = CatalogoExercicios.resolverGrupoLegado(
          nome,
          (row['ex_grupo'] as String? ?? '').trim(),
        );
        final tipoMetrica = TipoMetricaExercicio.fromCodigo(
          row['ex_tipo_metrica'] as String?,
        );
        final peso = (row['peso'] as num?)?.toDouble() ?? 0.0;
        final reps = (row['reps'] as num?)?.toInt() ?? 0;
        final duracao = (row['duracao_segundos'] as num?)?.toInt() ?? 0;
        final sessaoId = (row['sessao_id'] as num?)?.toInt();
        final dataStr = row['sessao_data'] as String?;
        final data = dataStr != null ? DateTime.tryParse(dataStr) : null;

        final valida = switch (tipoMetrica) {
          TipoMetricaExercicio.duracao => duracao > 0,
          TipoMetricaExercicio.pesoCorporal => reps > 0 && peso >= 0,
          TipoMetricaExercicio.assistido => reps > 0 && peso >= 0,
          TipoMetricaExercicio.pesoReps => peso > 0 && reps > 0,
        };
        if (!valida) continue;

        final acumulador = mapaRecordes.putIfAbsent(
          chave,
          () => _RecordeAcumulador(
            nomeOriginal: nome,
            grupo: grupo,
            tipoMetrica: tipoMetrica,
          ),
        );

        acumulador.atualizar(
          peso: peso,
          reps: reps,
          duracaoSegundos: duracao,
          tipoMetrica: tipoMetrica,
          data: data,
          sessaoId: sessaoId,
          grupo: grupo.isNotEmpty ? grupo : null,
        );
      }

      final List<RecordePessoal> recordes = mapaRecordes.values
          .where((ac) => ac.temRegistro)
          .map((ac) => ac.construir())
          .toList();

      recordes.sort((a, b) => a.exercicioNome.toLowerCase().compareTo(b.exercicioNome.toLowerCase()));
      return recordes;
    } catch (_) {
      return [];
    }
  }

  /// Busca o recorde pessoal histórico de um exercício antes da sessão ativa.
  Future<RecordePessoal?> buscarRecordeHistoricoExercicio(String nomeExercicio) async {
    final nomeTrimmed = nomeExercicio.trim();
    if (nomeTrimmed.isEmpty) return null;

    try {
      final db = await _databaseHelper.database;
      final List<Map<String, Object?>> rows = await db.rawQuery('''
        SELECT 
          e.nome as ex_nome,
          e.grupo as ex_grupo,
          e.tipo_metrica as ex_tipo_metrica,
          s.peso as peso,
          s.reps as reps,
          s.duracao_segundos as duracao_segundos,
          sess.data as sessao_data,
          sess.id as sessao_id
        FROM series s
        JOIN exercicios e ON s.exercicio_id = e.id
        JOIN sessoes sess ON e.sessao_id = sess.id
        WHERE LOWER(TRIM(e.nome)) = LOWER(TRIM(?))
          AND s.concluida = 1 
          AND (s.tipo IS NULL OR s.tipo != 'warmup')
        ORDER BY sess.data ASC, s.id ASC
      ''', [nomeTrimmed]);

      if (rows.isEmpty) return null;

      final tipoInicial = TipoMetricaExercicio.fromCodigo(
        rows.last['ex_tipo_metrica'] as String?,
      );
      final acumulador = _RecordeAcumulador(
        nomeOriginal: nomeTrimmed,
        grupo: (rows.first['ex_grupo'] as String? ?? '').trim(),
        tipoMetrica: tipoInicial,
      );

      for (final row in rows) {
        final tipoMetrica = TipoMetricaExercicio.fromCodigo(
          row['ex_tipo_metrica'] as String?,
        );
        final peso = (row['peso'] as num?)?.toDouble() ?? 0.0;
        final reps = (row['reps'] as num?)?.toInt() ?? 0;
        final duracao = (row['duracao_segundos'] as num?)?.toInt() ?? 0;
        final sessaoId = (row['sessao_id'] as num?)?.toInt();
        final dataStr = row['sessao_data'] as String?;
        final data = dataStr != null ? DateTime.tryParse(dataStr) : null;
        final grupo = (row['ex_grupo'] as String? ?? '').trim();

        final valida = switch (tipoMetrica) {
          TipoMetricaExercicio.duracao => duracao > 0,
          TipoMetricaExercicio.pesoCorporal => reps > 0 && peso >= 0,
          TipoMetricaExercicio.assistido => reps > 0 && peso >= 0,
          TipoMetricaExercicio.pesoReps => peso > 0 && reps > 0,
        };
        if (!valida) continue;

        acumulador.atualizar(
          peso: peso,
          reps: reps,
          duracaoSegundos: duracao,
          tipoMetrica: tipoMetrica,
          data: data,
          sessaoId: sessaoId,
          grupo: grupo.isNotEmpty ? grupo : null,
        );
      }

      if (!acumulador.temRegistro) return null;
      return acumulador.construir();
    } catch (_) {
      return null;
    }
  }

  /// Funde/associa um exercício existente ([nomeOrigem]) com um exercício alvo ([nomeDestino] e [grupoDestino]),
  /// atualizando todas as sessões históricas e todas as fichas salvas sem perder séries ou recordes.
  Future<int> fundirExercicio({
    required String nomeOrigem,
    required String nomeDestino,
    required String grupoDestino,
  }) async {
    final origemTrim = nomeOrigem.trim();
    final destinoTrim = nomeDestino.trim();
    final grupoTrim = grupoDestino.trim();
    if (origemTrim.isEmpty || destinoTrim.isEmpty || grupoTrim.isEmpty) {
      return 0;
    }

    try {
      final db = await _databaseHelper.database;
      return await db.transaction((txn) async {
        final afetadosHistorico = await txn.rawUpdate(
          '''
          UPDATE exercicios
          SET nome = ?, grupo = ?
          WHERE LOWER(TRIM(nome)) = LOWER(TRIM(?))
          ''',
          [destinoTrim, grupoTrim, origemTrim],
        );

        final afetadosFichas = await txn.rawUpdate(
          '''
          UPDATE ficha_exercicios
          SET nome = ?, grupo = ?
          WHERE LOWER(TRIM(nome)) = LOWER(TRIM(?))
          ''',
          [destinoTrim, grupoTrim, origemTrim],
        );

        return afetadosHistorico + afetadosFichas;
      });
    } catch (_) {
      return 0;
    }
  }

  /// Remove um exercício personalizado das fichas e, opcionalmente, do histórico de treinos.
  Future<void> excluirExercicioCustomizado(
    String nome, {
    bool removerHistorico = false,
  }) async {
    try {
      final nomeTrim = nome.trim();
      if (nomeTrim.isEmpty) return;

      final db = await _databaseHelper.database;
      await db.transaction((txn) async {
        await txn.rawDelete(
          '''
          DELETE FROM ficha_exercicios
          WHERE LOWER(TRIM(nome)) = LOWER(TRIM(?))
          ''',
          [nomeTrim],
        );

        if (removerHistorico) {
          final exerciciosIdsRows = await txn.rawQuery(
            '''
            SELECT id FROM exercicios
            WHERE LOWER(TRIM(nome)) = LOWER(TRIM(?))
            ''',
            [nomeTrim],
          );
          for (final row in exerciciosIdsRows) {
            final exId = row['id'] as int?;
            if (exId != null) {
              await txn.delete(
                'series',
                where: 'exercicio_id = ?',
                whereArgs: [exId],
              );
            }
          }
          await txn.rawDelete(
            '''
            DELETE FROM exercicios
            WHERE LOWER(TRIM(nome)) = LOWER(TRIM(?))
            ''',
            [nomeTrim],
          );
        }
      });
    } catch (_) {}
  }

  /// Busca as configurações persistentes (nota fixa e descanso padrão) de um exercício.
  Future<ExercicioConfig?> buscarExercicioConfig(String nomeExercicio) async {
    final chave = ExercicioConfig.normalizarNome(nomeExercicio);
    if (chave.isEmpty) return null;
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        'exercicio_configs',
        where: 'nome_normalizado = ?',
        whereArgs: [chave],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      final row = rows.first;
      return ExercicioConfig(
        nomeNormalizado: row['nome_normalizado'] as String? ?? chave,
        notaFixa: row['nota_fixa'] as String?,
        descansoPadraoSegundos:
            (row['descanso_padrao_segundos'] as num?)?.toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Lista todas as configurações persistentes de exercícios (usado no backup JSON).
  Future<List<ExercicioConfig>> buscarTodasExercicioConfigs() async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        'exercicio_configs',
        orderBy: 'nome_normalizado ASC',
      );
      return rows
          .map(
            (row) => ExercicioConfig(
              nomeNormalizado: row['nome_normalizado'] as String? ?? '',
              notaFixa: row['nota_fixa'] as String?,
              descansoPadraoSegundos:
                  (row['descanso_padrao_segundos'] as num?)?.toInt(),
            ),
          )
          .where((c) => c.nomeNormalizado.isNotEmpty && !c.isVazia)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Salva ou atualiza parcialmente a nota fixa e/ou o descanso padrão de um exercício.
  Future<ExercicioConfig?> salvarExercicioConfig({
    required String nomeExercicio,
    String? notaFixa,
    bool atualizarNota = false,
    int? descansoPadraoSegundos,
    bool atualizarDescanso = false,
  }) async {
    final chave = ExercicioConfig.normalizarNome(nomeExercicio);
    if (chave.isEmpty) return null;

    try {
      final db = await _databaseHelper.database;
      final atual = await buscarExercicioConfig(chave);

      final String? novaNota = atualizarNota
          ? (notaFixa?.trim().isNotEmpty == true ? notaFixa!.trim() : null)
          : atual?.notaFixa;

      final int? novoDescanso = atualizarDescanso
          ? (descansoPadraoSegundos != null && descansoPadraoSegundos > 0
              ? descansoPadraoSegundos
              : null)
          : atual?.descansoPadraoSegundos;

      final config = ExercicioConfig(
        nomeNormalizado: chave,
        notaFixa: novaNota,
        descansoPadraoSegundos: novoDescanso,
      );

      if (config.isVazia) {
        await db.delete(
          'exercicio_configs',
          where: 'nome_normalizado = ?',
          whereArgs: [chave],
        );
        return null;
      }

      await db.insert(
        'exercicio_configs',
        {
          'nome_normalizado': chave,
          'nota_fixa': config.notaFixa,
          'descanso_padrao_segundos': config.descansoPadraoSegundos,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return config;
    } catch (_) {
      return null;
    }
  }

  /// Importa configurações de exercícios (notas fixas e descansos) a partir de um backup.
  Future<int> importarExercicioConfigs(
    List<ExercicioConfig> configs, {
    bool mesclar = true,
  }) async {
    try {
      final db = await _databaseHelper.database;
      return await db.transaction<int>((txn) async {
        if (!mesclar) {
          await txn.delete('exercicio_configs');
        }
        int total = 0;
        for (final config in configs) {
          if (config.nomeNormalizado.isEmpty || config.isVazia) continue;
          await txn.insert(
            'exercicio_configs',
            {
              'nome_normalizado': config.nomeNormalizado,
              'nota_fixa': config.notaFixa,
              'descanso_padrao_segundos': config.descansoPadraoSegundos,
            },
            conflictAlgorithm: mesclar
                ? ConflictAlgorithm.ignore
                : ConflictAlgorithm.replace,
          );
          total++;
        }
        return total;
      });
    } catch (_) {
      return 0;
    }
  }

  /// Salva um registro de medida corporal (atualiza se já existir registro no mesmo dia).
  Future<int> salvarMedidaCorporal(MedidaCorporal medida) async {
    try {
      final db = await _databaseHelper.database;
      final diaPrefix =
          '${medida.data.year.toString().padLeft(4, '0')}-${medida.data.month.toString().padLeft(2, '0')}-${medida.data.day.toString().padLeft(2, '0')}';

      final existentesDia = await db.query(
        'medidas_corporais',
        where: 'data LIKE ?',
        whereArgs: ['$diaPrefix%'],
        orderBy: 'id DESC',
      );

      final dados = {
        'data': medida.data.toIso8601String(),
        'peso_kg': medida.pesoKg,
        'gordura_pct': medida.gorduraPct,
        'braco_cm': medida.bracoCm,
        'cintura_cm': medida.cinturaCm,
        'coxa_cm': medida.coxaCm,
        'peito_cm': medida.peitoCm,
      };

      if (existentesDia.isNotEmpty) {
        final idAlvo = (existentesDia.first['id'] as num).toInt();
        await db.update(
          'medidas_corporais',
          dados,
          where: 'id = ?',
          whereArgs: [idAlvo],
        );
        // Remove eventuais duplicatas antigas do mesmo dia
        if (existentesDia.length > 1) {
          for (int i = 1; i < existentesDia.length; i++) {
            final idDup = (existentesDia[i]['id'] as num).toInt();
            await db.delete(
              'medidas_corporais',
              where: 'id = ?',
              whereArgs: [idDup],
            );
          }
        }
        return idAlvo;
      }

      return await db.insert('medidas_corporais', dados);
    } catch (e) {
      throw Exception('Erro ao salvar medida corporal: $e');
    }
  }

  /// Busca todo o histórico de medidas corporais em ordem cronológica crescente,
  /// mantendo apenas o registro mais recente por dia.
  Future<List<MedidaCorporal>> buscarMedidasCorporais() async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query('medidas_corporais', orderBy: 'data ASC, id ASC');
      final porDia = <String, MedidaCorporal>{};
      for (final row in rows) {
        final data = DateTime.tryParse(row['data'] as String? ?? '') ??
            DateTime.now();
        final chaveDia =
            '${data.year.toString().padLeft(4, '0')}-${data.month.toString().padLeft(2, '0')}-${data.day.toString().padLeft(2, '0')}';
        porDia[chaveDia] = MedidaCorporal(
          id: (row['id'] as num?)?.toInt(),
          data: data,
          pesoKg: (row['peso_kg'] as num?)?.toDouble(),
          gorduraPct: (row['gordura_pct'] as num?)?.toDouble(),
          bracoCm: (row['braco_cm'] as num?)?.toDouble(),
          cinturaCm: (row['cintura_cm'] as num?)?.toDouble(),
          coxaCm: (row['coxa_cm'] as num?)?.toDouble(),
          peitoCm: (row['peito_cm'] as num?)?.toDouble(),
        );
      }
      final resultado = porDia.values.toList()
        ..sort((a, b) => a.data.compareTo(b.data));
      return resultado;
    } catch (_) {
      return [];
    }
  }

  Future<void> excluirMedidaCorporal(int id) async {
    try {
      final db = await _databaseHelper.database;
      await db.delete('medidas_corporais', where: 'id = ?', whereArgs: [id]);
    } catch (_) {}
  }

  /// Importa histórico de medidas corporais a partir de um backup JSON.
  Future<int> importarMedidasCorporais(
    List<MedidaCorporal> medidas, {
    bool mesclar = true,
  }) async {
    try {
      final db = await _databaseHelper.database;
      return await db.transaction<int>((txn) async {
        if (!mesclar) {
          await txn.delete('medidas_corporais');
        }
        final existentes = mesclar
            ? (await txn.query('medidas_corporais', columns: ['data']))
                .map((r) => r['data'] as String? ?? '')
                .toSet()
            : <String>{};

        int total = 0;
        for (final m in medidas) {
          if (!m.temAlgumaMedida) continue;
          final iso = m.data.toIso8601String();
          if (mesclar && existentes.contains(iso)) continue;
          await txn.insert('medidas_corporais', {
            'data': iso,
            'peso_kg': m.pesoKg,
            'gordura_pct': m.gorduraPct,
            'braco_cm': m.bracoCm,
            'cintura_cm': m.cinturaCm,
            'coxa_cm': m.coxaCm,
            'peito_cm': m.peitoCm,
          });
          existentes.add(iso);
          total++;
        }
        return total;
      });
    } catch (_) {
      return 0;
    }
  }
}

class _RecordeAcumulador {
  String nomeOriginal;
  String grupo;
  TipoMetricaExercicio tipoMetrica;
  bool temRegistro = false;
  double cargaMaxima = 0.0;
  int repsCargaMaxima = 0;
  DateTime? dataCargaMaxima;

  double umRepMaxEstimado = 0.0;
  double peso1RM = 0.0;
  int reps1RM = 0;
  DateTime? data1RM;

  int duracaoMaximaSegundos = 0;
  double pesoDuracaoMaxima = 0.0;
  DateTime? dataDuracaoMaxima;
  int? sessaoId;

  _RecordeAcumulador({
    required this.nomeOriginal,
    required this.grupo,
    this.tipoMetrica = TipoMetricaExercicio.pesoReps,
  });

  void atualizar({
    required double peso,
    required int reps,
    int duracaoSegundos = 0,
    required TipoMetricaExercicio tipoMetrica,
    DateTime? data,
    int? sessaoId,
    String? grupo,
  }) {
    this.tipoMetrica = tipoMetrica;
    if (grupo != null && grupo.isNotEmpty) {
      this.grupo = grupo;
    }
    if (sessaoId != null) {
      this.sessaoId = sessaoId;
    }

    if (tipoMetrica.isDuracao) {
      if (duracaoSegundos <= 0) return;
      if (!temRegistro ||
          RecordePessoal.bateuDuracao(
            duracaoSegundos: duracaoSegundos,
            peso: peso,
            baseDuracaoSegundos: duracaoMaximaSegundos,
            basePeso: pesoDuracaoMaxima,
          )) {
        duracaoMaximaSegundos = duracaoSegundos;
        pesoDuracaoMaxima = peso;
        dataDuracaoMaxima = data;
      }
      temRegistro = true;
      return;
    }

    if (tipoMetrica.isAssistido) {
      if (reps <= 0 || peso < 0) return;
      if (!temRegistro ||
          RecordePessoal.bateuAssistido(
            peso: peso,
            reps: reps,
            baseCarga: cargaMaxima,
            baseReps: repsCargaMaxima,
          )) {
        cargaMaxima = peso;
        repsCargaMaxima = reps;
        dataCargaMaxima = data;
      }
      temRegistro = true;
      return;
    }

    if (tipoMetrica.isPesoCorporal) {
      if (reps <= 0 || peso < 0) return;
      if (!temRegistro ||
          peso > cargaMaxima ||
          (peso == cargaMaxima && reps > repsCargaMaxima)) {
        cargaMaxima = peso;
        repsCargaMaxima = reps;
        dataCargaMaxima = data;
      }
      if (peso > 0) {
        final umRM = RecordePessoal.calcular1RM(peso, reps);
        if (umRM > umRepMaxEstimado) {
          umRepMaxEstimado = umRM;
          peso1RM = peso;
          reps1RM = reps;
          data1RM = data;
        }
      }
      temRegistro = true;
      return;
    }

    final umRM = RecordePessoal.calcular1RM(peso, reps);
    if (!temRegistro ||
        RecordePessoal.bateuCarga(
          peso: peso,
          reps: reps,
          baseCarga: cargaMaxima,
          baseReps: repsCargaMaxima,
        )) {
      cargaMaxima = peso;
      repsCargaMaxima = reps;
      dataCargaMaxima = data;
    }

    if (umRM > umRepMaxEstimado) {
      umRepMaxEstimado = umRM;
      peso1RM = peso;
      reps1RM = reps;
      data1RM = data;
    }
    temRegistro = true;
  }

  RecordePessoal construir() {
    DateTime? dataFinal = dataDuracaoMaxima ?? data1RM ?? dataCargaMaxima;
    if (dataCargaMaxima != null && data1RM != null) {
      dataFinal = dataCargaMaxima!.isAfter(data1RM!) ? dataCargaMaxima : data1RM;
    }

    return RecordePessoal(
      exercicioNome: nomeOriginal,
      grupo: grupo,
      tipoMetrica: tipoMetrica,
      cargaMaxima: cargaMaxima,
      repsCargaMaxima: repsCargaMaxima,
      umRepMaxEstimado: umRepMaxEstimado,
      peso1RM: peso1RM,
      reps1RM: reps1RM,
      duracaoMaximaSegundos: duracaoMaximaSegundos,
      pesoDuracaoMaxima: pesoDuracaoMaxima,
      dataRecorde: dataFinal,
      sessaoId: sessaoId,
    );
  }
}
