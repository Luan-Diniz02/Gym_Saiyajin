<p align="center">
  <img src="images/shenlong_logo.png" width="120" alt="Gym Saiyajin Logo" />
  <br>
  <h1 align="center">Arquitetura e Engenharia de Software</h1>
</p>

O **Gym Saiyajin** é estruturado sobre princípios sólidos de arquitetura limpa e separação de preocupações (*Separation of Concerns*), projetado para operar em modelo **offline-first** com tolerância a falhas, integridade referencial e alta performance em dispositivos móveis Android.

---

## 1. Visão Geral das Camadas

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

## 2. Banco de Dados SQLite (Schema v7 & Migrações Cumulativas)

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

## 3. Resiliência de Ciclo de Vida e Segundo Plano

O monitoramento do tempo de treino e o cronômetro regressivo de descanso entre séries foram desenvolvidos para serem à prova de interrupções de hardware (como tela bloqueada ou alternância de aplicativos):

1. **Sincronização com Timestamp Real**:
   - O tempo não depende exclusivamente de `Timer.periodic`. O cálculo de duração é derivado da diferença entre `DateTime.now()` e o momento do início do treino menos as pausas acumuladas.
2. **Ciclo de Vida do SO (`WidgetsBindingObserver`)**:
   - No método `didChangeAppLifecycleState`, ao retornar para `AppLifecycleState.resumed`, o controller recalcula imediatamente o tempo decorrido, compensando saltos temporais sem perda de precisão.
3. **Cancelamento Atômico de Notificações**:
   - Ao iniciar um novo descanso ou reiniciar o cronômetro, o `NotificationService` cancela notificações anteriores agendadas antes de emitir um novo alerta, prevenindo toques ou vibrações duplicadas.

---

## 4. Suíte de Testes Automatizados (163 Testes)

Executável via `flutter test`, a suíte cobre lógica de domínio, persistência SQLite em memória (`sqflite_common_ffi`) e renderização de widgets/painters:

| Domínio | Escopo Validado |
| :--- | :--- |
| **Persistência & Migrações SQLite** | CRUD transacional, `ON DELETE CASCADE`, agregação de PRs, notas fixas/descanso por exercício, medidas corporais e migrações cumulativas (`v3 → v4`, `v4 → v7`). |
| **Treino, Ergonomia & Resiliência** | Fluxo de séries, tipos (`normal`, `warmup`, `dropset`, `falha`), RIR/RPE, proteção `Peso ↔ Reps`, calculadora de anilhas, superséries, cronômetro em background e *Crash Recovery*. |
| **Telemetria, Progresso & Histórico** | Fórmula do Ki, 1RM (Epley), Mapa de Calor (11 grupos), série ápice de PR, Caminho da Serpente, calendário mensal (*streak*), comparativo de sessão, tendência de 8 semanas e Força Relativa. |
| **Interoperabilidade & Backup** | Exportação/importação Backup JSON `v5` (retrocompatível `v1–v4`), exportação CSV (UTF-8 BOM / RFC 4180) e importação Hevy/Strong CSV com mapeamento EN/PT-BR. |
| **Catálogo, Mídias & CustomPainters** | Integridade dos 106 exercícios e assets locais (`.jpg`/`.gif`), sinônimos brasileiros, presets de compartilhamento social e renderização de todos os `CustomPainters`. |
