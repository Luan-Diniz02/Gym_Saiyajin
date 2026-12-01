<p align="center">
  <img src="images/shenlong_logo.png" width="120" alt="Gym Saiyajin Logo" />
  <br>
  <h1 align="center">Arquitetura e Engenharia de Software</h1>
</p>

O **Gym Saiyajin** é estruturado sobre princípios sólidos de arquitetura limpa e separação de preocupações (*Separation of Concerns*), projetado para operar em modelo **offline-first** com tolerância a falhas, integridade referencial e alta performance em dispositivos móveis Android.

---

## 🏗️ 1. Visão Geral das Camadas

```mermaid
graph TD
    subgraph UI ["Camada de Apresentação (UI)"]
        Screens[Screens: Treino, Histórico, Progresso]
        Widgets[Widgets Reutilizáveis, Modais & ScouterAnatomicoWidget]
        Painters[CustomPainters: DragonBallIcon, ScouterIcon, DragonRadarIcon, CapsuleIcon, PlanetaKaiohIcon, KiAuraIcon, KintoUnIcon, EscotilhaCamaraPainter, BarraAnilhasPainter]
    end

    subgraph ControllersLayer ["Camada de Controle & Estado"]
        TC[TreinoController]
        HC[HistoricoController]
        PC[ProgressoController]
    end

    subgraph DataLayer ["Camada de Dados & Persistência"]
        Repo[TreinoRepository]
        DB[DbHelper SQLite]
        Prefs[PreferencesService]
    end

    subgraph InfrastructureLayer ["Serviços de Infraestrutura"]
        Backup[BackupService JSON v5]
        Csv[CsvExportService & CsvImportService]
        Draft[TreinoRascunhoService]
        Share[CardShareService]
        Notify[NotificationService]
        CustomMidia[ExercicioCustomMidiaService]
    end

    Screens --> TC & HC & PC
    Widgets --> TC & HC & PC
    TC & HC & PC --> Repo
    TC & HC & PC --> Prefs
    Repo --> DB
    HC --> Backup & Csv
    TC --> Draft & Notify
    Screens --> Share
```

### Detalhamento das Camadas:

- **`lib/screens/`**: Telas de alto nível (`TreinoScreen`, `HistoricoScreen`, `ProgressoScreen`), responsáveis pela montagem do Scaffold, BottomNavigationBar e injeção dos controllers.
- **`lib/widgets/`**: Componentes modulares reutilizáveis e modais operacionais (ex: gerenciamento de fichas, quadro de recordes, compartilhamento de card, cronômetro circular).
- **`lib/controllers/`**: Implementam a lógica de negócio estendendo `ChangeNotifier`. Não guardam dependência de contexto de UI (`BuildContext`), permitindo testes unitários rápidos e puros.
- **`lib/models/`**: Entidades de domínio tipadas com construtores imutáveis, métodos `copyWith` e serialização bidirecional `toJson`/`fromJson`.
- **`lib/repositories/`**: Centralizam o acesso aos dados SQLite através de operações transacionais (`db.transaction`), queries parametrizadas e tratamento de erros.
- **`lib/services/`**: Serviços transversais (notificações nativas, vibração háptica, player sonoro, gerenciamento de mídias de exercícios personalizados, compartilhamento e exportação de backups).
- **`lib/theme/`**: Design tokens e paleta centralizada em `AppColors`.

---

## 💾 2. Banco de Dados SQLite (Schema v7 & Migrações Cumulativas)

O banco de dados relacional é gerenciado pela classe [`DatabaseHelper`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/lib/database/db_helper.dart), armazenado no arquivo `gym_saiyajin.db`.

### Configurações de Integridade:
- **`PRAGMA foreign_keys = ON;`**: Ativado via callback `onConfigure`, garantindo integridade referencial estrita e exclusões automáticas em cascata (`ON DELETE CASCADE`).

```mermaid
erDiagram
    SESSOES ||--o{ EXERCICIOS : "possui (CASCADE)"
    EXERCICIOS ||--o{ SERIES : "possui (CASCADE)"
    FICHAS ||--o{ FICHA_EXERCICIOS : "possui (CASCADE)"

    SESSOES {
        int id PK
        string data
        int hora_registrada
        string nome_treino
        string nota
        int duracao_segundos
        int descanso_total_segundos
    }

    EXERCICIOS {
        int id PK
        int sessao_id FK
        string nome
        string grupo
        string tipo_metrica
        string superset_grupo
    }

    SERIES {
        int id PK
        int exercicio_id FK
        real peso
        int reps
        int duracao_segundos
        int concluida
        string tipo
        int rir
    }

    FICHAS {
        int id PK
        string nome
        string descricao
    }

    FICHA_EXERCICIOS {
        int id PK
        int ficha_id FK
        string nome
        string grupo
        int ordem
        int series_padrao
        string tipo_metrica
        string superset_grupo
    }

    EXERCICIO_CONFIGS {
        string nome_normalizado PK
        string nota_fixa
        int descanso_padrao_segundos
        string atualizado_em
    }

    MEDIDAS_CORPORAIS {
        int id PK
        string data
        real peso_kg
        real gordura_pct
        real braco_cm
        real cintura_cm
        real coxa_cm
        real peito_cm
    }
```

### Histórico de Migrações (`onUpgrade` — Cumulativas e Idempotentes):
- **Versão 1 $\to$ 2**:
  - Adição das colunas de telemetria temporal `duracao_segundos INTEGER DEFAULT 0` e `descanso_total_segundos INTEGER DEFAULT 0` na tabela `sessoes`.
- **Versão 2 $\to$ 3**:
  - Criação das tabelas de templates e rotinas permanentes `fichas` e `ficha_exercicios` (com `series_padrao INTEGER DEFAULT 3` e chave estrangeira `CASCADE`).
  - Criação de índices de busca rápida (`idx_exercicios_sessao_id`, `idx_series_exercicio_id`, `idx_ficha_exercicios_ficha_id`).
- **Versão 3 $\to$ 4**:
  - Adição idempotente das colunas biomecânicas `tipo TEXT NOT NULL DEFAULT 'normal'` (`normal`, `warmup`, `dropset`, `falha`) e `rir INTEGER` (*Reps in Reserve*) na tabela `series`.
- **Versão 4 $\to$ 5**:
  - Adição de `hora_registrada INTEGER NOT NULL DEFAULT 0` em `sessoes`, `tipo_metrica TEXT NOT NULL DEFAULT 'peso_reps'` em `exercicios` e `ficha_exercicios`, e `duracao_segundos INTEGER` em `series`.
- **Versão 5 $\to$ 6**:
  - Adição de `nota TEXT` em `sessoes` e criação da tabela `exercicio_configs` (notas fixas e tempo de descanso personalizado por exercício).
- **Versão 6 $\to$ 7**:
  - Adição de `superset_grupo TEXT` em `exercicios` e `ficha_exercicios` e criação da tabela `medidas_corporais` (linha do tempo da Cápsula Hoi-Poi 2.0).
  - Atualizações diretas de `v2.3.0` (SQLite `v4`) para `v2.4.0` (SQLite `v7`) executam todos os blocos em sequência com checagem `PRAGMA table_info(...)` e auto-reclassificação do grupo legado `PERNAS` nos 5 grupos canônicos de membros inferiores.

---

## ⏱️ 3. Resiliência de Ciclo de Vida e Segundo Plano

O monitoramento do tempo de treino e o cronômetro regressivo de descanso entre séries foram desenvolvidos para serem à prova de interrupções de hardware (como tela bloqueada ou alternância de aplicativos):

1. **Sincronização com Timestamp Real**:
   - O tempo não depende exclusivamente de `Timer.periodic`. O cálculo de duração é derivado da diferença entre `DateTime.now()` e o momento do início do treino menos as pausas acumuladas.
2. **Ciclo de Vida do SO (`WidgetsBindingObserver`)**:
   - No método `didChangeAppLifecycleState`, ao retornar para `AppLifecycleState.resumed`, o controller recalcula imediatamente o tempo decorrido, compensando saltos temporais sem perda de precisão.
3. **Cancelamento Atômico de Notificações**:
   - Ao iniciar um novo descanso ou reiniciar o cronômetro, o `NotificationService` cancela notificações anteriores agendadas antes de emitir um novo alerta, prevenindo toques ou vibrações duplicadas.

---

## 🧪 4. Suíte de Testes Automatizados (163 Testes)

O repositório possui cobertura ampla de testes unitários, de widgets e de persistência na pasta `test/`, executáveis via `flutter test`:

| Arquivo de Teste | Área de Cobertura | Casos Chave |
| :--- | :--- | :--- |
| [`test/fase1_horario_duracao_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/fase1_horario_duracao_test.dart) | Horário da Sessão & Exercícios por Duração | Intervalo `HH:mm – HH:mm`, `TipoMetricaExercicio`, mini-cronômetro na `SerieRowWidget`, PRs de duração e migração `v4 → v7`. |
| [`test/fase2_ergonomia_resiliencia_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/fase2_ergonomia_resiliencia_test.dart) | Notas, Descanso por Exercício, Edição & Crash Recovery | `exercicio_configs`, nota da sessão, edição transacional completa de séries salvas e restauração automática de rascunho. |
| [`test/fase3_superset_medidas_tendencia_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/fase3_superset_medidas_tendencia_test.dart) | Superséries, Cápsula 2.0, Comparativo & Tendência | Salto direto `v4 → v7`, agrupamento/alternância de superséries + rascunho, medidas corporais, força relativa (`× BW`), delta entre sessões e tendência de 8 semanas. |
| [`test/fase4_csv_interoperabilidade_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/fase4_csv_interoperabilidade_test.dart) | Exportação CSV & Importação Hevy / Strong | UTF-8 BOM, escape RFC 4180, round-trip, mapeamento EN/PT-BR do Hevy e Strong, conversão `lbs → kg` e `RPE → RIR`, modal de pré-visualização. |
| [`test/catalogo_exercicios_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/catalogo_exercicios_test.dart) | Catálogo Offline (106 Exercícios) & Mídias | Integridade dos 106 exercícios, existência de miniaturas `.jpg` e `.gif` locais, normalização de busca por sinônimos brasileiros e execução sob demanda. |
| [`test/scouter_anatomico_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/scouter_anatomico_test.dart) | Mapa de Calor Muscular & PRs por Série | Telemetria de volume em 7/30 dias, `ScouterAnatomicoWidget` (`MuscleMapper`), detecção de série ápice de PR no Histórico, transição recolhido/expandido do badge PR e rótulos descritivos de séries. |
| [`test/kinto_un_icon_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/kinto_un_icon_test.dart) | Nuvem Voadora (`KintoUnIcon`) & Tipos de Série / RIR | Renderização vetorial do `KintoUnIcon`, ciclo de tipos (`normal`, `warmup`, `dropset`, `falha`), blindagem de 1RM para aquecimentos e migração SQLite v3 $\to$ v4. |
| [`test/volume_sessao_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/volume_sessao_test.dart) | Volume e Séries Unificados | Simetria de cálculo do volume em sessões completas, séries não checadas e formatação com pontuação de milhar. |
| [`test/compartilhar_card_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/compartilhar_card_test.dart) | Modal de Compartilhamento Social | Proporções (Stories/Feed), Presets (Slim, Scouter HUD, Rodapé), Cores e Ícones. |
| [`test/dragon_ball_icon_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/dragon_ball_icon_test.dart) | CustomPainter Esfera do Dragão | Dimensões, renderização de 1 a 7 estrelas e método `shouldRepaint`. |
| [`test/poder_luta_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/poder_luta_test.dart) | Matemática do Ki e Transformações | Fórmula híbrida, pontuação dos 3 pilares, faixas de poder e auras. |
| [`test/pr_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/pr_test.dart) | Cálculo de 1RM e Recordes | Fórmula de Epley, teto de 15 reps, regras canônicas de superação de PR, formatação limpa e serialização. |
| [`test/tempo_treino_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/tempo_treino_test.dart) | Cronômetro e Background | Pausa/retomada, saltos temporais com tela bloqueada, persistência de descanso e notifiers isolados. |
| [`test/treino_controller_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/treino_controller_test.dart) | Fluxo do Treino e Fichas | Carga anterior, substituição de aparelho ocupado, volume e bônus de Ki por PR. |
| [`test/ficha_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/ficha_test.dart) | CRUD de Fichas e Templates | Criação, edição, enfileiramento e personalização de séries padrão. |
| [`test/backup_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/backup_test.dart) | Exportação e Importação JSON | Mesclagem de dados, deduplicação e integridade de schema. |
| [`test/imc_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/imc_test.dart) | Métricas Corporais & Eixo X do Gráfico | Cálculo de IMC nas 6 faixas da OMS, categorização de BF e algoritmo de espaçamento inteligente de datas no gráfico. |
| [`test/dragon_radar_icon_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/dragon_radar_icon_test.dart) | CustomPainter Radar do Dragão | Variação de 0 a 7 esferas dinâmicas, mira, dial metálico e shouldRepaint. |
| [`test/capsule_icon_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/capsule_icon_test.dart) | CustomPainter Cápsula Hoi-Poi | Cores personalizadas, dimensões, botão push trigger e shouldRepaint. |
| [`test/caminho_serpente_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/caminho_serpente_test.dart) | Caminho da Serpente, Calendário & Planeta Kaioh | Progressão senoidal, `PlanetaKaiohIcon`, alternância entre Lista e Calendário Mensal (Dom-Sáb), cálculo de sequência semanal (*streak*) e modal de ajuste de tempo. |
| [`test/cronometro_widget_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/cronometro_widget_test.dart) | Escotilha da Câmara de Regeneração | Estados de repouso, regeneração ativa com bolhas animadas, pausa e telemetria. |
| [`test/ki_aura_icon_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/ki_aura_icon_test.dart) | CustomPainter Chamas de Ki | Dimensões, suporte a cores de transformação, núcleo de energia, glow e sparks. |
| [`test/notification_service_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/notification_service_test.dart) | Notificações e Hardware | Cancelamento atômico de alarmes, agendamento exato alarmClock e controle de concorrência. |
| [`test/serie_row_widget_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/serie_row_widget_test.dart) | Ergonomia, Segurança, Calculadora de Anilhas & Proteção de Séries | Confirmação de exclusão em `Dismissible`, detecção de inversão `Peso ↔ Reps` com correção em 1 toque, alerta de salto anômalo e decomposição/montagem na `CalculadoraAnilhasModal`. |
| [`test/treino_repository_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/treino_repository_test.dart) | Persistência SQLite em Memória (FFI) | Inserção/leitura de sessões, cascata (`ON DELETE CASCADE`), agregação de PRs e CRUD de fichas. |
| [`test/render_preview_test.dart`](https://github.com/Luan-Diniz02/Gym_Saiyajin/blob/main/test/render_preview_test.dart) | Renderização de Arte Gráfica | Geração de previews em alta resolução dos CustomPainters em PNG. |
