<p align="center">
  <img src="docs/images/shenlong_logo.png" width="120" alt="Gym Saiyajin Logo" />
  <br>
  <h1 align="center">Gym Saiyajin</h1>
  <strong>Rastreador de treinos de musculação 100% offline-first para Android, com foco em ergonomia sob fadiga, telemetria fisiológica e estética esportiva Saiyajin.</strong>
</p>

<p align="center">
  <a href="https://github.com/Luan-Diniz02/Gym_Saiyajin/releases/tag/v2.4.0"><img src="https://img.shields.io/badge/Release-v2.4.0-FF8C00?logo=github&logoColor=white" alt="Release v2.4.0" /></a>
  <a href="https://luan-diniz02.github.io/Gym_Saiyajin/"><img src="https://img.shields.io/badge/Docs-MkDocs%20Material-FF8C00?logo=materialformkdocs&logoColor=white" alt="Docs" /></a>
  <img src="https://img.shields.io/badge/Flutter-%3E%3D3.22.0-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Database-SQLite%20v7-003B57?logo=sqlite&logoColor=white" alt="SQLite v7" />
  <img src="https://img.shields.io/badge/Tests-163%20Passing-brightgreen?logo=checkmarx&logoColor=white" alt="Tests" />
  <img src="https://img.shields.io/badge/License-Portfolio%20%2F%20Non--Commercial-FF8C00" alt="License: Portfolio / Non-Commercial" />
</p>

<p align="center">
  <img src="docs/images/treino.png" width="30%" alt="Tela de Treino" />
  <img src="docs/images/historico.png" width="30%" alt="Histórico de Treinos" />
  <img src="docs/images/progresso.png" width="30%" alt="Progresso e Poder de Luta" />
</p>

---

## Sobre o Projeto

O **Gym Saiyajin** é um aplicativo Android para registro e análise de treinos de musculação sem depender de internet, conta ou assinatura. Foi projetado para uso real na academia — leitura rápida sob fadiga, digitação mínima entre séries, proteção contra erros de lançamento e métricas de evolução física — combinando sobriedade esportiva com referências sutis à temática Saiyajin.

---

## Funcionalidades

### Treino em Tempo Real
- **Catálogo offline de 106 exercícios** com miniaturas, GIFs de execução sob demanda, busca por sinônimos brasileiros e criação/unificação de exercícios personalizados com mídia própria.
- **Fichas permanentes** com reordenação por arraste, definição de séries padrão e substituição rápida de aparelho ocupado.
- **Registro ágil de séries** com sugestão da última sessão, classificação biomecânica (Trabalho, Aquecimento, Drop-set e Falha), seletor retrátil de esforço (RIR/RPE) e proteção contra inversão acidental de `Peso ↔ Reps` ou saltos anômalos de carga.
- **Múltiplos tipos de métrica**: peso e repetições, duração com mini-cronômetro embutido (ex.: prancha), peso corporal e exercícios assistidos.
- **Superséries (bi-sets e tri-sets)** com alternância em um toque, contador por exercício e soma unificada de volume.
- **Calculadora bilateral de anilhas** integrada à série para decomposição de carga alvo ou montagem manual na barra.
- **Notas fixas e descanso individual por exercício**, além de cronômetro de descanso temático (Câmara de Regeneração) com alarme sonoro/háptico em segundo plano e recuperação automática de sessão após fechamento inesperado do sistema.

### Histórico e Dados
- **Timeline e Calendário Mensal** com intervalo completo de horário (`HH:mm – HH:mm`), sequência semanal (*streak*), dias de descanso, marcação de recordes (PRs) na série ápice e comparativo de volume frente à sessão anterior da mesma divisão.
- **Caminho da Serpente**: barra de progresso acumulada rumo a 1.000.000 km combinando volume levantado e tempo total de treino.
- **Edição completa de sessões salvas** (data, horário, divisão, tempos, notas e valores individuais de cada série) com recálculo automático de recordes.
- **Portabilidade total**: backup e restauração completa em JSON, exportação CSV compatível com Excel e importação de histórico CSV do **Hevy** e **Strong** com mapeamento automático EN/PT-BR e tela de pré-visualização.

### Progresso e Compartilhamento
- **Mapa de Calor Muscular (Frontal e Dorsal)** cobrindo 11 grupos musculares canônicos em janelas de 7 ou 30 dias, com inspeção por toque e alerta de grupos sem estímulo.
- **Análise de evolução**: curva de carga/duração por exercício, gráfico de tendência semanal (últimas 8 semanas em séries válidas ou volume), histórico de peso e circunferências corporais, IMC/BF e ranking Top 3 de **Força Relativa** (`1RM / peso corporal`).
- **Sistema de Poder de Luta (Ki)** com patamares de transformação e quadro completo de recordes pessoais (PRs).
- **Cartões sociais para compartilhamento** em proporções Stories (9:16) e Feed (1:1) com 3 presets de overlay, personalização de cor/foto e exportação em alta resolução.

---

## Demonstrações e Galerias

<details>
<summary><strong>Ver GIFs de uso (Treino, Cronômetro e Fichas)</strong></summary>
<br>
<p align="center">
  <img src="docs/images/demo_treino_series.gif" width="31%" alt="Registro de Séries e Catálogo" />
  <img src="docs/images/demo_descanso_camara.gif" width="31%" alt="Câmara de Regeneração" />
  <img src="docs/images/demo_catalogo_fichas.gif" width="31%" alt="Gestão de Fichas" />
</p>
</details>

<details>
<summary><strong>Ver telas analíticas e cartões sociais</strong></summary>
<br>
<p align="center">
  <img src="docs/images/series_input.png" width="31%" alt="Input de Séries e PR" />
  <img src="docs/images/caminho_serpente.png" width="31%" alt="Caminho da Serpente" />
  <img src="docs/images/mapa_calor.png" width="31%" alt="Mapa de Calor Muscular" />
</p>
<p align="center">
  <img src="docs/images/preset_slim_classico.png" width="31%" alt="Preset Slim Clássico" />
  <img src="docs/images/preset_scouter_hud.png" width="31%" alt="Preset Scouter HUD" />
  <img src="docs/images/preset_rodape_minimalista.png" width="31%" alt="Preset Rodapé Minimalista" />
</p>
</details>

<details>
<summary><strong>Ver componentes vetoriais nativos (CustomPainter)</strong></summary>
<br>

| Câmara de Regeneração | Aura de Ki | Planeta do Sr. Kaioh | Radar do Dragão | Esfera do Dragão | Cápsula Hoi-Poi |
| :---: | :---: | :---: | :---: | :---: | :---: |
| <img src="docs/images/icons/preview_escotilha_camara_ativa.png" width="84" alt="Câmara de Regeneração" /> | <img src="docs/images/icons/preview_ki_aura_gold.png" width="84" alt="Aura de Ki" /> | <img src="docs/images/icons/preview_planeta_kaioh.png" width="84" alt="Planeta do Sr. Kaioh" /> | <img src="docs/images/icons/preview_dragon_radar_7dots.png" width="84" alt="Radar do Dragão" /> | <img src="docs/images/icons/preview_dragon_ball_4stars.png" width="84" alt="Esfera do Dragão" /> | <img src="docs/images/icons/preview_capsule_blue.png" width="84" alt="Cápsula Hoi-Poi" /> |

</details>

---

## Arquitetura e Destaques Técnicos

### Stack Principal
- **Flutter & Dart**: interface reativa multiplataforma com `ChangeNotifier` e `ValueNotifier`.
- **SQLite (`sqflite`)**: persistência relacional local com integridade referencial (`ON DELETE CASCADE`) e transações atômicas.
- **Visualização (`fl_chart`, `muscle_mapper`, `CustomPainter`)**: gráficos analíticos, mapa anatômico SVG em dupla camada e ícones vetoriais em Canvas puro.
- **Hardware e Interoperabilidade**: `flutter_local_notifications` + `timezone` (alarmes exatos), `flutter_ringtone_player`, `vibration`, `share_plus`, `file_picker` e `image_picker`.
- **Testes**: `flutter_test` + `sqflite_common_ffi`.

### Decisões de Engenharia
- **Arquitetura limpa em camadas**: separação estrita entre `screens`, `widgets`, `controllers` (lógica de negócio sem `BuildContext`), `repositories`, `models` imutáveis e `services`.
- **Migrações SQLite cumulativas e idempotentes (`v1 → v7`)**: checagem de schema via `PRAGMA table_info` antes de `ALTER TABLE`, garantindo upgrade direto sem perda de dados entre qualquer versão anterior.
- **Resiliência de cronômetro e estado em background**: tempos recalculados por timestamp real via `WidgetsBindingObserver` (imunes a bloqueio de tela/Doze Mode), `ValueNotifier` dedicado para evitar rebuilds da árvore a cada segundo e rascunho contínuo (`TreinoRascunhoService`) para *Crash/Kill Recovery*.
- **Performance de mídia offline**: carregamento de miniaturas estáticas em listas e abertura sob demanda dos 106 GIFs (`180×180`), mantendo baixo consumo de RAM/CPU durante a rolagem.
- **ETL/Interoperabilidade sem dependências externas**: parser e exportador CSV (RFC 4180 + UTF-8 BOM) escritos em Dart puro com detecção de layout (Hevy, Strong, Gym Saiyajin), conversão de unidades (`lbs → kg`, `RPE → RIR`) e dicionário de sinônimos EN/PT-BR.
- **Qualidade verificada**: suíte com **163 testes automatizados** (unitários, widgets e persistência SQLite em memória) e zero advertências no `dart analyze`.

### Documentação Técnica

<p align="center">
  <a href="https://luan-diniz02.github.io/Gym_Saiyajin/">
    <img src="https://img.shields.io/badge/Acessar_Portal_Web-MkDocs_Material-FF8C00?style=for-the-badge&logo=materialformkdocs&logoColor=white" alt="Portal de Documentação MkDocs" />
  </a>
</p>

> **Portal Interativo Online**: acesse a documentação técnica completa em **[luan-diniz02.github.io/Gym_Saiyajin](https://luan-diniz02.github.io/Gym_Saiyajin/)**.

- [Arquitetura e Engenharia de Software](docs/ARQUITETURA.md) — camadas, diagrama ER do SQLite v7, migrações e matriz dos 163 testes.
- [Design System, Ergonomia e UI/UX](docs/UI_UX.md) — tokens OLED, ergonomia sob fadiga, CustomPainters e padrões de modais.
- [Sistema Saiyajin e Progressão de Ki](docs/SISTEMA_SAIYAJIN.md) — fórmula do Ki, estimativa de 1RM, Caminho da Serpente e telemetria muscular.
- [Compartilhamento Social](docs/COMPARTILHAMENTO_SOCIAL.md) — presets de overlay, proporções e captura em 3x DPI.
- [Guia Técnico do Catálogo de Exercícios](docs/GUIA_CATALOGO_EXERCICIOS.md) — curadoria de assets (`180×180`) e validação dos 106 exercícios.
- [Propostas Temáticas](docs/ROADMAP_TEMATICO.md) — registro das propostas temáticas implementadas.

---

## Download e Execução

### Instalar APK (Android)

<p align="center">
  <a href="https://github.com/Luan-Diniz02/Gym_Saiyajin/releases/download/v2.4.0/Gym.Saiyajin.v2.4.0.-.Offline.Edition.apk">
    <img src="https://img.shields.io/badge/Download_APK-Gym_Saiyajin_v2.4.0-FF8C00?style=for-the-badge&logo=android&logoColor=white" alt="Download APK" />
  </a>
</p>

1. Baixe [`Gym.Saiyajin.v2.4.0.-.Offline.Edition.apk`](https://github.com/Luan-Diniz02/Gym_Saiyajin/releases/download/v2.4.0/Gym.Saiyajin.v2.4.0.-.Offline.Edition.apk) no dispositivo Android.
2. Autorize a instalação de fontes desconhecidas quando solicitado e conclua a instalação.

### Rodar Localmente (Desenvolvimento)
- **Pré-requisitos**: Flutter SDK `>= 3.22.0` (Dart `>= 3.11.4`) e emulador ou dispositivo Android conectado via USB.

```bash
# Instalar dependências
flutter pub get

# Executar suíte completa de testes (163 testes)
flutter test

# Executar análise estática
dart analyze

# Rodar em modo debug
flutter run

# Gerar APK de produção
flutter build apk --release
```

---

## Licença

Desenvolvido por **Luan Pereira Diniz** para portfólio profissional de Engenharia de Computação.

- **Código e Arquitetura**: liberados para visualização, estudo acadêmico e compilação local; proibida exploração comercial ou publicação em lojas sem autorização prévia. Consulte [`LICENSE`](LICENSE).
- **Tributo & Fair Use**: *"Dragon Ball"*, *"Dragon Ball Z"* e *"Saiyajin"* são marcas registradas de *Bird Studio / Shueisha / Toei Animation*. Projeto independente e sem fins lucrativos.
- **Mídia de Exercícios**: miniaturas e GIFs (`180×180`) provenientes de [`hasaneyldrm/exercises-dataset`](https://github.com/hasaneyldrm/exercises-dataset) (**© Gym visual — [gymvisual.com](https://gymvisual.com/)**).
