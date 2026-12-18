<p align="center">
  <img src="images/shenlong_logo.png" width="120" alt="Gym Saiyajin Logo" />
  <br>
  <h1 align="center">Design System, Ergonomia & UI/UX</h1>
</p>

O **Gym Saiyajin** foi projetado para uso real na academia: mãos suadas, fadiga muscular, iluminação adversa e pouco tempo entre séries. A interface combina a sobriedade de aplicativos esportivos de alto rendimento com referências sutis ao universo Dragon Ball Z, priorizando leitura imediata e velocidade de input.

---

## 1. Princípios de UX e Identidade

- **Ergonomia sob fadiga**: alvos de toque mínimos de `44–48 dp`, tipografia numérica de alto contraste (`w800–w900`) e `SafeArea`/`viewInsets` em todos os modais.
- **Input contínuo**: `TextInputAction.next` (Peso → Reps) e `TextInputAction.done` (valida e conclui a série); controllers de texto preservam foco durante ticks do cronômetro via `ValueNotifier`.
- **Feedback háptico e sonoro**: `HapticFeedback` nativo em interações-chave e alarme sonoro (`flutter_ringtone_player`) ao encerrar o descanso.
- **Anti-caricatura (Fisiologia em 1º lugar)**: dados brutos (Carga, Reps, 1RM, Volume, RIR) têm prioridade absoluta; zero stickers de personagens, zero gírias caricatas; tom marcial e estoico.

---

## 2. Design Tokens (`AppColors`)

Paleta **OLED True Dark** para reduzir consumo de bateria e ofuscamento:

| Token | Hex | Uso |
| :--- | :--- | :--- |
| `background` | `#000000` | Fundo OLED e botões secundários em modais |
| `surface` | `#1E1E1E` | Cards, painéis e diálogos |
| `cardBorder` | `#2C2C2C` | Bordas sutis de `1px` |
| `buttonBorder` | `#454545` | Borda de alto contraste para botões secundários |
| `primary` | `#FF8C00` | Laranja Ki — ações principais e destaques ativos |
| `accent` | `#FFD700` | Ouro SSJ — PRs, métricas de destaque |
| `textLight` / `textDimmed` / `textMuted` | `#FFFFFF` / `#AAAAAA` / `#757575` | Hierarquia tipográfica |
| `success` / `danger` | `#00E676` / `#FF4444` | Conclusão / ações destrutivas |
| Supersérie (destaque) | `#00E5FF` | Ciano bioelétrico — pareamento de bi-sets/tri-sets |

---

## 3. Componentes e Fluxos Principais

### Linha de Série (`SerieRowWidget`)
<p align="center">
  <img src="images/series_input.png" width="42%" alt="Anatomia Simétrica das Séries e PR" />
</p>

- **Indicador circular + PR em `Stack`**: micro-badge `PR` (`top: -8`, `Clip.none`) sem deslocar os campos em telas estreitas (`360 dp`). Toque curto alterna o tipo (`Normal`, `Aquecimento / Kinto-un`, `Drop-set`, `Falha`); toque longo abre o modal descritivo.
- **Adaptação por `TipoMetricaExercicio`**: renderiza `PESO (KG) + REPS`, `CARGA OPC. + TEMPO (S)` com mini-cronômetro embutido (duração), `+ CARGA (KG) + REPS` (peso corporal) ou `ASSIST. (KG) + REPS` (assistido).
- **Ações integradas**: atalho `ANILHAS` (`CalculadoraAnilhasModal` com barra bilateral `BarraAnilhasPainter` e modos `20/15/10 KG` ou `SÓ ANILHAS`), seletor retrátil `RIR / RPE` (`RIR 0` a `4+`) e proteção automática contra inversão `Peso ↔ Reps` ou saltos anômalos de carga.

### Exercício Ativo, Notas, Descanso e Superséries (`TreinoScreen`)
- **Cabeçalho fixo**: miniatura estática (`48–52 dp`) com indicador de play abrindo o GIF sob demanda (`ExercicioDetalheModal`), sem empurrar as séries para baixo.
- **Nota fixa e descanso individual**: pill compacta abaixo do título quando vazia, barra expandida quando preenchida; `ConfigTempoDescansoModal` permite alternar entre `PADRÃO GLOBAL` e `ESTE EXERCÍCIO`.
- **Superséries (Bi-set / Tri-set)**: barra ciano (`#00E5FF`) acima das séries com alternância em 1 toque entre parceiros e contador de séries concluídas por exercício.
- **Cronômetro de Descanso (`CronometroWidget`)**: escotilha circular da Câmara de Regeneração (`EscotilhaCamaraPainter`) com 8 rebites, anel ouro/âmbar e micro-bolhas animadas apenas durante a contagem. Sincronização exata via `ceil` sem delay de 1s.

### Histórico, Calendário e Edição (`HistoricoScreen` & `HistoricoCardWidget`)
- **Alternador `LISTA` vs `CALENDÁRIO`**: linha do tempo com intervalo completo (`HH:mm – HH:mm`), pill de comparativo de volume (`↗ +kg` / `↘ -kg`) contra a sessão anterior da mesma divisão, ou grade mensal (`DOM–SÁB`) com *streak*, dias treinados e micro-badge de PR.
- **Seletores unificados em PT-BR**: `SaiyajinDatePickerModal` e `SaiyajinTimePicker` substituem os pickers nativos.
- **Badge `[PR]` sem redundância**: exibido no cabeçalho quando o card está recolhido e exclusivamente na **série ápice** quando expandido.
- **Edição completa (`ModalEditarSessaoDialog` & `ModalEditarSeriesSessaoDialog`)**: edição de data, horário, divisão, nota da sessão, tempos (steppers de 5 min com salvaguarda `descanso <= duracao`) e séries individuais em transação única.
- **Importação CSV (`ModalImportarCsvDialog`)**: pré-visualização com contagem de sessões/séries, ajuste de grupo muscular ou vinculação ao catálogo para exercícios novos, e toggle `Mesclar` vs `Substituir`.

### Progresso e Telemetria (`ProgressoScreen`)
- **Mapa de Calor Muscular (`ScouterAnatomicoWidget`)**: SVG Frontal e Dorsal (`muscle_mapper`) em dupla camada (preenchimento + contorno anatômico nítido) mapeando os **11 grupos musculares canônicos** em `7 DIAS` ou `30 DIAS`.
- **Gráficos analíticos (`fl_chart`)**: curva de progressão de carga/duração (`ÚLTIMOS 10`, `3 MESES`, `TUDO`), barras de tendência semanal (8 semanas em `SÉRIES` ou `VOLUME`, filtrável por grupo) e linha do tempo corporal com **Força Relativa (`× BW`)** (`EvolucaoCorporalWidget`).
- **Compartilhamento Social**: detalhado em [COMPARTILHAMENTO_SOCIAL.md](COMPARTILHAMENTO_SOCIAL.md).

---

## 4. Componentes Vetoriais Nativos (`CustomPainter`)

Todos os ícones temáticos são desenhados em Canvas puro para nitidez independente de DPI:

| Componente | Arquivo | Papel na Interface |
| :--- | :--- | :--- |
| `DragonBallIcon` | `dragon_ball_icon.dart` | PRs no card social, calendário, série ativa e Quadro de Recordes (1–7 estrelas) |
| `ScouterIcon` | `scouter_icon.dart` | Telemetria de Ki no preset Scouter HUD e nível de transformação |
| `DragonRadarIcon` | `dragon_radar_icon.dart` | Meta semanal no Progresso (acende 1 esfera por dia treinado, `0..7`) |
| `CapsuleIcon` | `capsule_icon.dart` | Composição corporal e medidas (Cápsula Hoi-Poi) |
| `PlanetaKaiohIcon` | `planeta_kaioh_icon.dart` | Destino final na barra senoidal `CaminhoSerpenteProgressBar` |
| `EscotilhaCamaraPainter` | `escotilha_camara_painter.dart` | Cronômetro circular de descanso (`CronometroWidget`) |
| `KiAuraIcon` | `ki_aura_icon.dart` | Pilar de Vigor Saiyajin no card de Poder de Luta |
| `KintoUnIcon` | `kinto_un_icon.dart` | Marcador das séries de aquecimento (`warmup`) |
| `BarraAnilhasPainter` | `calculadora_anilhas_modal.dart` | Visualização bilateral simétrica da barra e anilhas |

<details>
<summary><strong>Ver galeria de previews dos CustomPainters</strong></summary>
<br>
<p align="center">
  <img src="images/icons/preview_dragon_ball_4stars.png" width="80" alt="Dragon Ball" />
  <img src="images/icons/preview_dragon_radar_7dots.png" width="80" alt="Dragon Radar" />
  <img src="images/icons/preview_capsule_blue.png" width="80" alt="Cápsula Hoi-Poi" />
  <img src="images/icons/preview_planeta_kaioh.png" width="80" alt="Planeta Kaioh" />
  <img src="images/icons/preview_escotilha_camara_ativa.png" width="80" alt="Câmara de Regeneração" />
  <img src="images/icons/preview_ki_aura_gold.png" width="80" alt="Aura de Ki" />
</p>
</details>

---

## 5. Padronização de Modais e Formatação Numérica

- **Modais padronizados**: `AppColors.surface`, `borderRadius: 20`, borda `AppColors.cardBorder`, cabeçalho com badge circular (`38×38`), títulos/botões em `UPPERCASE` e botões secundários em `#000000` com borda `#454545` e texto `#FFFFFF`.
- **Ocultação de métricas zeradas**: badges contextuais (como PRs no encerramento) só aparecem quando maiores que zero.
- **Formatação numérica**: inteiros sem decimais (`100 kg`), frações com 1 casa (`12.5 kg`) e separador de milhar acima de 1.000 (`27.080 kg`).
