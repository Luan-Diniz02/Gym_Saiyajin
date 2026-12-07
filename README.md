<p align="center">
  <img src="docs/images/shenlong_logo.png" width="130" alt="Gym Saiyajin Logo" />
  <br>
  <h1 align="center">Gym Saiyajin</h1>
  <strong>Aplicativo mobile offline-first para rastreamento de treinos de musculação, construído com Flutter, SQLite e arquitetura limpa com foco em ergonomia esportiva, robustez visual e temática Saiyajin.</strong>
</p>

<p align="center">
  <a href="https://github.com/Luan-Diniz02/Gym_Saiyajin/releases/tag/v2.4.0"><img src="https://img.shields.io/badge/Release-v2.4.0-FF8C00?logo=github&logoColor=white" alt="Release v2.4.0" /></a>
  <a href="https://luan-diniz02.github.io/Gym_Saiyajin/"><img src="https://img.shields.io/badge/Docs-MkDocs%20Material-FF8C00?logo=materialformkdocs&logoColor=white" alt="Docs" /></a>
  <img src="https://img.shields.io/badge/Flutter-%3E%3D3.22.0-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-%3E%3D3.11.4-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Database-SQLite%20v7-003B57?logo=sqlite&logoColor=white" alt="SQLite v7" />
  <img src="https://img.shields.io/badge/Tests-163%20Passing-brightgreen?logo=checkmarx&logoColor=white" alt="Tests" />
  <img src="https://img.shields.io/badge/License-Portfolio%20%2F%20Non--Commercial-FF8C00" alt="License: Portfolio / Non-Commercial" />
</p>

---

## 📸 Demonstração Visual

<p align="center">
  <img src="docs/images/treino.png" width="30%" alt="Tela de Treino" />
  <img src="docs/images/historico.png" width="30%" alt="Histórico" />
  <img src="docs/images/progresso.png" width="30%" alt="Progresso & Ki" />
</p>

### 🎨 Design System Vetorial Nativo (Canvas Puro via CustomPainters)

Todos os elementos temáticos foram construídos com `CustomPainter` vetorial matemático, garantindo nitidez absoluta em qualquer densidade de tela (DPI), ausência de distorções e tamanho de aplicativo ultraleve:

| Câmara de Regeneração | Chamas de Ki (Aura) | Planeta do Sr. Kaioh | Radar do Dragão | Esfera do Dragão | Cápsula Hoi-Poi |
| :---: | :---: | :---: | :---: | :---: | :---: |
| <img src="docs/images/icons/preview_escotilha_camara_ativa.png" width="90" alt="Câmara de Regeneração Médica com Escotilha e Micro-Bolhas" /> | <img src="docs/images/icons/preview_ki_aura_gold.png" width="90" alt="Aura de Ki Super Saiyajin Dourada" /> | <img src="docs/images/icons/preview_planeta_kaioh.png" width="90" alt="Planeta do Senhor Kaioh Vetorial" /> | <img src="docs/images/icons/preview_dragon_radar_7dots.png" width="90" alt="Radar do Dragão com 7 Esferas Ativas" /> | <img src="docs/images/icons/preview_dragon_ball_4stars.png" width="90" alt="Esfera do Dragão de 4 Estrelas (Goku / Vovô Gohan)" /> | <img src="docs/images/icons/preview_capsule_blue.png" width="90" alt="Cápsula Hoi-Poi Azul da Capsule Corp" /> |
| Escotilha com micro-bolhas | Vigor e transformações | Marco de 1.000.000 km | Meta semanal de treino | Recordes batidos (PRs) | Composição corporal |

---

## 📲 Download & Instalação (APK Android)

A versão estável do aplicativo está pronta para instalação imediata no seu celular Android:

<p align="center">
  <a href="https://github.com/Luan-Diniz02/Gym_Saiyajin/releases/download/v2.4.0/Gym.Saiyajin.v2.4.0.-.Offline.Edition.apk">
    <img src="https://img.shields.io/badge/Download_APK-Gym_Saiyajin_v2.4.0-FF8C00?style=for-the-badge&logo=android&logoColor=white" alt="Download APK" />
  </a>
</p>

### 📥 Instruções para Instalação no Smartphone:
1. **Baixar o APK**: Faça o download do arquivo **[`Gym.Saiyajin.v2.4.0.-.Offline.Edition.apk`](https://github.com/Luan-Diniz02/Gym_Saiyajin/releases/download/v2.4.0/Gym.Saiyajin.v2.4.0.-.Offline.Edition.apk)** diretamente no seu dispositivo Android.
2. **Autorizar Fontes Desconhecidas**: Ao abrir o arquivo baixado, caso o Android solicite, autorize a instalação a partir do navegador ou gerenciador de arquivos.
3. **Instalar e Treinar**: Toque em **Instalar** e inicie o uso. O aplicativo opera **100% offline-first**, sem necessidade de cadastro, criação de conta ou acesso à internet.

---

## 📚 Documentação Especializada

<p align="center">
  <a href="https://luan-diniz02.github.io/Gym_Saiyajin/">
    <img src="https://img.shields.io/badge/Acessar_Portal_Web-MkDocs_Material-FF8C00?style=for-the-badge&logo=materialformkdocs&logoColor=white" alt="Portal de Documentação MkDocs" />
  </a>
</p>

> 🌐 **Portal Interativo Online**: Acesse a documentação técnica completa com navegação por abas, busca instantânea e renderização matemática via GitHub Pages em **[luan-diniz02.github.io/Gym_Saiyajin](https://luan-diniz02.github.io/Gym_Saiyajin/)**.

Para manter o repositório organizado e detalhar com profundidade cada engenharia do projeto, a documentação está dividida nos seguintes guias modulares:

- 🏛️ **[Arquitetura & Engenharia de Software](docs/ARQUITETURA.md)**: Detalhamento das camadas do app (Controllers, Repositories, Services, Models), schema do banco de dados SQLite (v7) com integridade referencial, estratégias de migração cumulativa (`v1 → v7`), recuperação de rascunho (*Crash Recovery*), interoperabilidade CSV/JSON e matriz da suíte de testes (163 testes automatizados).
- 🎨 **[Design System, Ergonomia & UI/UX](docs/UI_UX.md)**: Princípios de usabilidade sob fadiga física, manifesto de identidade anti-caricatura (seriedade esportiva e fisiologia em primeiro lugar), design tokens, anatomia simétrica das séries, Calculadora de Anilhas bilateral (`BarraAnilhasPainter`), proteção contra inversão de `Peso ↔ Reps`, padronização global de modais e alto contraste, arte vetorial nativa no Canvas (`DragonBallIcon`, `ScouterIcon`, `DragonRadarIcon`, `CapsuleIcon`, `PlanetaKaiohIcon`, `KiAuraIcon`, `KintoUnIcon`, `EscotilhaCamaraPainter`), Mapa de Calor Muscular (`ScouterAnatomicoWidget`) e ergonomia do Histórico, Calendário e Cronômetro.
- ⚡ **[Sistema Saiyajin & Progressão de Poder (Ki)](docs/SISTEMA_SAIYAJIN.md)**: Matemática da fórmula híbrida do Ki (Força Base, Vigor Saiyajin e Limites Superados), patamares de poder canônicos, design do Super Saiyajin 2, componentes vetoriais nativos, fórmula de Epley refinada para estimativa de 1RM, a jornada de 1.000.000 km no Caminho da Serpente, a Câmara de Regeneração Médica e a telemetria fisiológica do Mapa de Calor Muscular.
- 📸 **[Compartilhamento Social Personalizável](docs/COMPARTILHAMENTO_SOCIAL.md)**: Guia completo do gerador de cartões sociais, proporções Stories (9:16) e Feed (1:1), os 3 presets de overlay (Slim Clássico, Scouter HUD e Rodapé Minimalista), personalização de cores/legenda e pipeline de captura em alta resolução (3x DPI).
- 🏋️ **[Guia Técnico do Catálogo de Exercícios](docs/GUIA_CATALOGO_EXERCICIOS.md)**: Procedimento operacional padrão para curadoria, download de miniaturas/GIFs (`180×180`), cadastro de sinônimos brasileiros e validação automatizada dos 106 exercícios offline.
- 📜 **[Propostas Temáticas & Próximos Passos](docs/ROADMAP_TEMATICO.md)**: Histórico completo das 5 implementações canônicas concluídas (Câmara de Regeneração, Caminho da Serpente, Nuvem Voadora / RIR, Mapa de Calor Muscular e Calculadora de Anilhas).

---

## 🚀 Funcionalidades Principais

### 🏋️ Treino em Tempo Real

<p align="center">
  <img src="docs/images/demo_treino_series.gif" width="31%" alt="Demonstração do Treino e Catálogo" />
  <img src="docs/images/series_input.png" width="31%" alt="Anatomia Simétrica das Séries e PR" />
  <img src="docs/images/demo_descanso_camara.gif" width="31%" alt="Escotilha da Câmara de Regeneração" />
</p>

- **Catálogo Offline de 106 Exercícios com Miniaturas, GIFs Sob Demanda & Sinônimos Brasileiros**:
  - Miniaturas anatômicas em containers arredondados no modal de busca, na fila *Próximos da Ficha*, no *Gerenciador de Fichas*, no cabeçalho fixo do exercício ativo, nos cards do *Histórico* e de *Exercícios Concluídos*, no *Registro de Poder* e no *Gráfico de Progressão de Carga* (zero impacto de CPU/RAM na rolagem).
  - **Execução Animada Sob Demanda**: Toque diretamente na miniatura com indicador de play para abrir o modal com o **GIF animado (`180×180`)**, equipamento, músculo alvo, sinergistas e instruções técnicas passo a passo em PT-BR — sem empurrar as séries para baixo durante o treino.
  - **Exercícios Personalizados com Edição, Exclusão & Mídia Customizada**: Crie, edite (atualizando nome e grupo muscular em cascata nas sessões e fichas) ou exclua seus exercícios personalizados, podendo associar qualquer uma das **106 animações 100% offline do catálogo** ou enviar **fotos/GIFs próprios da Galeria ou Câmera** (`ExercicioCustomMidiaService`).
  - **Unificação de Exercícios Customizados**: Associe/funda exercícios criados anteriormente a qualquer exercício padrão do catálogo com 1 toque (`AssociarExercicioModal`), transferindo 100% do histórico de séries, recordes (PRs) e fichas sem perder progresso.
- **Nome & Divisão do Treino**: Chips de seleção rápida padronizados (`Treino A`, `Treino B`, `Push`, `Pull`, `Legs`, etc.) ou nome customizado digitado pelo usuário. Registrado na sessão e estampado na timeline e no card social.
- **Fichas / Templates Permanentes com Reordenação Drag-and-Drop**: Crie, edite, reordene exercícios clicando e arrastando (`ReorderableListView`) e configure a quantidade de séries padrão por exercício (`[-] X [+]`). Enfileiramento em 1 toque.
  <p align="center">
    <img src="docs/images/demo_catalogo_fichas.gif" width="40%" alt="Fichas de Treino com Reordenação Drag-and-Drop" />
  </p>
- **Aparelho Ocupado? Substituição Ágil**: Toque no botão de troca (`Swap`) para substituir um exercício da fila por outro do mesmo grupo muscular sem alterar a ficha base.
- **Carga Anterior Inteligente (Sobrecarga Progressiva)**: O app busca o histórico do exercício e sugere a última carga e reps nos campos (`hintText`) e na linha de apoio. Tocar no check com campos vazios auto-preenche a série com os valores anteriores.
- **Séries com Ergonomia Avançada, Nuvem Voadora (*Kinto-un*) & Esforço (RIR/RPE)**:
  - Alinhamento simétrico, fluxo contínuo de teclado (`Next` pula para reps, `Done` conclui a série), micro-badge dinâmico `PR ⚡` em tempo real e remoção rápida de séries via gesto de deslizar (*Swipe*).
  - **Proteção Contra Erros de Digitação & Inversão `Peso ↔ Reps` (Estilo Hevy)**: Ao concluir uma série, o sistema detecta automaticamente se o peso e as repetições foram digitados invertidos (oferecendo inversão instantânea em 1 toque) ou se houve um salto anômalo acidental de carga/reps (ex.: um zero a mais), prevenindo falsos recordes (`PRs`).
  - **Classificação Biomecânica de Séries**: Toque no círculo da série para alternar entre **Série de Trabalho** (`N`), **Aquecimento / Kinto-un** (`W` com ícone vetorial `KintoUnIcon` que blinda o cálculo de 1RM e evita falsos PRs), **Drop-set** (`D`) e **Falha Total** (`F`).
  - **Calculadora de Anilhas e Barra (`CalculadoraAnilhasModal` & `BarraAnilhasPainter`)**: Atalho direto `ANILHAS` em cada série para decompor cargas alvo por lado ou montar a barra interativamente (`+25 KG` a `+1.25 KG`) com visualização vetorial simétrica nos dois lados da barra, seletor de equipamento (`20 KG`, `15 KG`, `10 KG` ou `SÓ ANILHAS` automático em máquinas) e aplicação em 1 toque.
  - **Métrica de Esforço Retrátil (`RIR / RPE`)**: Seletor compacto de *Reps in Reserve* (`RIR 0` a `RIR 4+` / `RPE 10` a `RPE 6`) integrado à linha da série sem comprometer a velocidade de digitação.
- **Escotilha da Câmara de Regeneração Médica (*Medical Machine / Cápsula de Namekusei*)**:
  - Cronômetro de descanso estilizado como a escotilha de inspeção blindada da câmara médica de Dragon Ball Z: aro exterior em liga de titânio escuro com **8 rebites prateados chanfrados**, anel de fluido bioenergético em **Ouro Super Saiyajin e Âmbar** (`#FFD700` $\to$ `#FF8C00`), micro-bolhas de oxigênio com física de subida contínua e silhueta imersiva da máscara respiratória submersa no fundo.
  - **Sincronização Matemática Exata**: Eliminação do delay de 1s via arredondamento teto (`ceil`), garantindo que o cronômetro regressivo e o contador de descanso acumulado permaneçam 100% espelhados segundo a segundo.
  - **Telemetria Médica**: Chip superior com LED pulsante dinâmico (`REGENERAÇÃO` / `PAUSADO` / `CÂMARA DE CURA`) e botões de controle na paleta Saiyajin.
- **Cronômetro Geral de Treino & Segundo Plano**:
  - Duração total da sessão com controle de pausa e retomada.
  - Registro contínuo do tempo total de descanso acumulado.
  - Resiliência contra tela bloqueada com recálculo por timestamp e alerta sonoro/háptico nativo ao zerar o tempo.
- **Encerramento Protegido & Celebração de Conquistas**: Confirmação segura com **nota opcional da sessão**, cálculo imediato do Ki ganho na sessão com bônus de $+150$ Ki por PR conquistado e disparo do modal de compartilhamento.
- **Horário da Sessão, Exercícios por Duração & Superséries (`v2.4.0`)**:
  - **Registro de Horário (`SaiyajinTimePicker`)**: Salva hora de início e exibe o intervalo completo (`HH:mm – HH:mm`) no Histórico e Calendário.
  - **Exercícios por Duração, Peso Corporal & Assistidos (`TipoMetricaExercicio`)**: Suporte nativo a isometrias como *Prancha* e *Prancha Lateral* com mini-cronômetro embutido na linha da série, além de exercícios de peso corporal (`0 kg` ou `+ carga`) e assistidos.
  - **Notas Fixas & Descanso Personalizado por Exercício**: Salve lembretes permanentes por exercício (ajuste de banco, pegada, strap) e tempo de descanso exclusivo com retorno automático ao padrão global nos demais exercícios.
  - **Superséries (Bi-sets / Tri-sets)**: Agrupe exercícios em tempo real com alternância em 1 toque, contador de séries por parceiro, destaque visual ciano (`#00E5FF`) e agrupamento no Histórico.
  - **Resiliência contra Fechamento Inesperado (*Crash / Kill Recovery*)**: Rascunho automático (`TreinoRascunhoService`) que restaura a sessão ativa caso o SO encerre o app, descartando o rascunho quando o usuário opta intencionalmente por sair.

### 📜 Histórico de Sessões & Caminho da Serpente

<p align="center">
  <img src="docs/images/caminho_serpente.png" width="55%" alt="Card do Caminho da Serpente no Histórico" />
</p>

- **Caminho da Serpente (*Snake Way*)**:
  - Barra de progresso senoidal contínua com curvas suaves de alta fidelidade matemática, nuvens celestiais do Outro Mundo, aura de Ki do guerreiro e o Planeta do Senhor Kaioh vetorial (`PlanetaKaiohIcon`) na chegada. Sempre visível no card.
  - Card interativo com Kanji Kaioh oficial (**界王**) e alternância de dados analíticos: odômetro de ferro (meta épica de 1.000.000 km), marcos de lore canônica e métricas consolidadas (*Carga Total*, *Tempo Total* e *Sessões*).
- **Timeline Contínua, Calendário Mensal, Identificação de PRs por Série & Rótulos Padronizados**:
  - **Alternador `LISTA` vs `CALENDÁRIO`**: Alterne entre a linha do tempo completa e a grade mensal de **Domingo a Sábado** (`DOM` a `SÁB`) com faixa de resumo (*Sequência Semanal / Streak*, *Dias Treinados no Mês* e *Dias de Descanso*), destaque em Laranja Saiyajin nos dias treinados, micro-badge `DragonBallIcon` nos dias com quebra de recorde (`PR`) e consulta instantânea dos treinos da data selecionada.
  - **Seletor de Data Saiyajin Unificado (`SaiyajinDatePickerModal`)**: Calendário customizado 100% em português na tela de treino e na edição de sessões.
  - **Rastreamento de PR por Exercício e Série Ápice**: Quando o card do exercício está recolhido, o badge `[🟠 PR]` é exibido no cabeçalho ao lado da contagem de séries; ao expandir o card, o badge do cabeçalho é ocultado e exibido exclusivamente na **série ápice** que bateu o recorde daquela sessão, eliminando redundância visual.
  - **Rótulos Descritivos de Séries (Estilo Hevy)**: Identificação clara por tipo de série tanto no Histórico quanto nos Exercícios Concluídos: `(☁️) Aquecimento`, `(1) Série 1`, `(D) Drop-set` e `(F) Falha`.
  - Linha de métricas esportivas em caixa alta: `EXERCÍCIOS • SÉRIES • VOLUME • DURAÇÃO • DESCANSO`.
- **Menu de Ações Unificado (`⋮`)**: Botão discreto substituindo múltiplos controles dispersos, permitindo *Compartilhar card*, *Editar treino* e *Excluir treino*.
- **Comparativo de Sessão ("Melhor que o Último") (`v2.4.0`)**: Exibe badge de variação de volume (`↗ +kg` / `↘ -kg`) comparando cada treino com a sessão anterior da mesma divisão.
- **Edição Completa de Sessão & Séries Salvas (`v2.4.0`)**: Ajuste data, horário, divisão, nota da sessão, tempos (steppers de 5 min) e edite diretamente cargas, repetições, durações e tipos de série de treinos já finalizados (`ModalEditarSeriesSessaoDialog`) com atualização transacional e recálculo automático de PRs e Ki.
- **Backup JSON v5 & Interoperabilidade CSV (`Hevy` / `Strong` / `Excel`) (`v2.4.0`)**:
  - **Backup JSON v5**: Exportação e importação completa (sessões, fichas, configurações por exercício, histórico de medidas corporais e perfil), retrocompatível com backups `v1–v4`.
  - **Exportação CSV (Excel)**: Arquivo RFC 4180 com UTF-8 BOM para análise em planilhas.
  - **Importação CSV (Hevy / Strong / Gym Saiyajin)**: Detecção automática de layout, mapeamento EN/PT-BR para o catálogo padrão, conversão de `lbs → kg` e `RPE → RIR`, e modal de pré-visualização para ajustar grupos ou vincular exercícios personalizados antes de importar.
- **Exclusão Segura**: Confirmação modal com exclusão em cascata transacional (`ON DELETE CASCADE`) no SQLite.

### 📈 Dashboard de Progresso & Métricas

<p align="center">
  <img src="docs/images/mapa_calor.png" width="55%" alt="Mapa de Calor Muscular Frontal e Dorsal" />
</p>

- **Medidor de Poder de Luta (Ki) & Transformações**:
  - Pontuação híbrida unindo força máxima nos 6 grupos musculares, quilometragem de volume histórico e bônus de recordes.
  - Escala canônica de patamares: *Classe Baixa* $\to$ *Guerreiro Z* $\to$ *Elite Saiyajin* $\to$ *Super Saiyajin* $\to$ *Super Saiyajin 2* $\to$ *Super Saiyajin 3* $\to$ *Instinto Superior*.
  - Subtítulos épicos oficiais e badge com gradiente e sombras temáticas.
- **Registro de Poder (Quadro de Recordes)**:
  - Marcado com o ícone oficial da Esfera do Dragão (`DragonBallIcon`), cujas estrelas refletem dinamicamente os recordes conquistados (1 a 7 estrelas).
  - Lista detalhada de maiores cargas e 1RMs estimados com miniatura anatômica por exercício, busca instantânea e filtros musculares padronizados.
- **Mapa de Calor Muscular Frontal & Dorsal (`muscle_mapper`)**:
  - Telemetria biológica anatômica em SVG (`ScouterAnatomicoWidget` & `MuscleMapper`) que mapeia o volume de séries válidas (excluindo aquecimentos) nos **11 grupos musculares canônicos** (`PEITO`, `COSTAS`, `QUADRÍCEPS`, `POSTERIOR`, `GLÚTEOS`, `PANTURRILHAS`, `ADUTORES`, `OMBROS`, `BÍCEPS`, `TRÍCEPS`, `ABDÔMEN`) em janelas de **7 DIAS** ou **30 DIAS**.
  - Renderização em dupla camada (`DarkThemeAnatomyProvider` + `_OverlayLinhasAnatomicas`) que preserva a nitidez das divisões anatômicas internas em branco/prata translúcido mesmo sobre grupos musculares iluminados.
  - Colorização dinâmica em 4 estágios fisiológicos (*Sem Estímulo*, *Ativado* em ciano bioelétrico, *Zona Ideal* em ouro Super Saiyajin e *Sobrecarga* em rubro Kaioken), inspeção interativa por toque direto nos feixes musculares e alerta de pontos fracos (*lagging muscles*).
- **Gráfico de Evolução de Cargas (`fl_chart`)**: Curva analítica de sobrecarga progressiva com miniatura do exercício selecionado, filtro rápido de período (`ÚLTIMOS 10`, `3 MESES`, `TUDO`), espaçamento inteligente de datas no eixo X (máximo de 5 rótulos sem sobreposição) e tooltip interativo (`carga × reps` ou duração + data completa).
- **Tendência Semanal (8 Semanas) (`v2.4.0`)**: Gráfico de barras (`TendenciaSemanalWidget`) comparando as últimas 8 semanas em **Séries Válidas** ou **Volume Total**, filtrável pelos 11 grupos musculares canônicos.
- **Evolução Corporal (Cápsula Hoi-Poi 2.0) & Força Relativa (`v2.4.0`)**: Linha do tempo de peso corporal (`fl_chart`), registro opcional de circunferências (`Braço`, `Cintura`, `Coxa`, `Peito`), cálculo de IMC/BF e ranking **Top 3 Força Relativa (`1RM / peso corporal`, ex.: `1.81× BW`)**.

### 📱 Compartilhamento Social de Alta Performance

<p align="center">
  <img src="docs/images/preset_slim_classico.png" width="31%" alt="Preset Slim Clássico" />
  <img src="docs/images/preset_scouter_hud.png" width="31%" alt="Preset Scouter HUD" />
  <img src="docs/images/preset_rodape_minimalista.png" width="31%" alt="Preset Rodapé Minimalista" />
</p>

- **Proporções Flexíveis**: Alternância entre `STORIES (9:16)` (Instagram Stories / WhatsApp Status) e `FEED (1:1)` (Instagram Feed / WhatsApp Chat).
- **Presets de Overlay**:
  - **Slim Clássico**: Minimalista, divisão e troféu de PRs com DragonBallIcon no topo, e 3 métricas de impacto (Volume, Séries, Duração) na base, valorizando 100% da foto.
  - **Scouter HUD**: Estilo telemetria esportiva com visor holográfico (`ScouterIcon`), ganho de Ki e contador de PRs com `DragonBallIcon`.
  - **Rodapé Minimalista**: Topo totalmente limpo e painel translúcido inferior (*frosted glass*).
- **Customização Total**: Alternância de cor (Branco vs Dourado), campo para `@handle` do atleta e fallback texturizado premium caso não deseje usar foto.

---

## 🛠️ Stack Tecnológico

- **Flutter / Dart** (Framework mobile multiplataforma)
- **sqflite** (Banco de dados relacional offline-first com integridade referencial e migrações)
- **share_plus** (Compartilhamento nativo de cards de imagem PNG, backups JSON e exportações CSV)
- **image_picker** (Captura de fotos via câmera e seleção da galeria para o card de treino)
- **file_picker** (Seleção de arquivos de backup JSON e CSV Hevy/Strong no armazenamento local)
- **path_provider** (Gerenciamento de caminhos temporários e de documentos)
- **fl_chart** (Renderização gráfica analítica de curvas de progressão de carga)
- **muscle_mapper** (Renderização anatômica interativa Frontal e Dorsal em SVG para o Mapa de Calor Muscular)
- **shared_preferences** (Armazenamento de preferências e configurações chave-valor)
- **flutter_local_notifications & timezone** (Notificações locais agendadas e resiliência de alarmes)
- **flutter_ringtone_player** (Alerta sonoro nativo de alarme para encerramento de descansos)
- **vibration** (Feedback háptico de hardware)
- **flutter_test & sqflite_common_ffi** (Suíte robusta de 163 testes unitários, de widgets e de persistência SQLite em memória)

---

## 🏛️ Estrutura de Arquivos

```text
gym_saiyajin/
├── .github/
│   └── workflows/
│       └── deploy-docs.yml             # Pipeline de CI/CD para deploy no GitHub Pages
├── docs/                               # Documentação técnica especializada
│   ├── ARQUITETURA.md                  # Camadas, SQLite (v7), migrações e testes
│   ├── UI_UX.md                        # Design System, ergonomia, CustomPainters e Heatmap
│   ├── SISTEMA_SAIYAJIN.md             # Matemática do Ki, patamares, 1RM e telemetria
│   ├── COMPARTILHAMENTO_SOCIAL.md      # Presets, proporções 9:16/1:1 e exportação
│   ├── GUIA_CATALOGO_EXERCICIOS.md     # Curadoria e inclusão de exercícios offline (180x180)
│   ├── ROADMAP_TEMATICO.md             # Propostas canônicas concluídas e backlog
│   ├── stylesheets/                    # Estilos customizados (Laranja & Ouro Saiyajin)
│   │   └── extra.css
│   ├── javascripts/                    # Configurações de renderização (MathJax)
│   │   └── mathjax.js
│   └── images/                         # Assets visuais da documentação
├── hooks/                              # Lifecycle Hooks do MkDocs (Docs-as-Code)
│   └── sync_readme.py                  # Sincronização automática e sem perdas (UTF-8)
├── lib/
│   ├── main.dart                       # Ponto de entrada, PopScope e navegação base
│   ├── controllers/                    # Gerenciamento de estado reativo (ChangeNotifier)
│   │   ├── historico_controller.dart
│   │   ├── progresso_controller.dart
│   │   └── treino_controller.dart
│   ├── database/                       # Helper do SQLite, PRAGMAs e migrações (v1 -> v7)
│   │   └── db_helper.dart
│   ├── models/                         # Entidades de domínio imutáveis com serialização
│   │   ├── catalogo_exercicios.dart    # Catálogo offline de 106 exercícios, músculos, assets e sinônimos
│   │   ├── exercicio.dart
│   │   ├── exercicio_config.dart       # Notas fixas e descanso personalizado por exercício
│   │   ├── ficha_treino.dart
│   │   ├── medida_corporal.dart        # Histórico de peso e medidas (Cápsula Hoi-Poi 2.0)
│   │   ├── poder_luta.dart
│   │   ├── recorde_pessoal.dart
│   │   ├── serie.dart
│   │   └── sessao_treino.dart
│   ├── repositories/                   # Acesso a dados transacionais e queries preparadas
│   │   └── treino_repository.dart
│   ├── screens/                        # Telas principais (Treino, Histórico, Progresso)
│   │   ├── historico_screen.dart
│   │   ├── progresso_screen.dart
│   │   └── treino_screen.dart
│   ├── services/                       # Infraestrutura, Hardware, Backup e Interoperabilidade
│   │   ├── backup_service.dart         # Backup e restauração JSON v5
│   │   ├── card_share_service.dart
│   │   ├── csv_export_service.dart     # Exportação CSV (UTF-8 BOM / Excel)
│   │   ├── csv_import_service.dart     # Importação CSV (Hevy / Strong / Gym Saiyajin)
│   │   ├── exercicio_custom_midia_service.dart
│   │   ├── notification_service.dart
│   │   ├── preferences_service.dart
│   │   └── treino_rascunho_service.dart # Recuperação automática de treino (Crash Recovery)
│   ├── theme/                          # Design Tokens e paleta de cores centralizada
│   │   └── app_colors.dart
│   └── widgets/                        # Componentes visuais atômicos e CustomPainters
│       ├── calculadora_anilhas_modal.dart # Calculadora de Anilhas e BarraAnilhasPainter
│       ├── caminho_serpente_progress_bar.dart # Barra senoidal contínua e Planeta Kaioh
│       ├── capsule_icon.dart           # CustomPainter da Cápsula Hoi-Poi da Capsule Corp
│       ├── celebracao_transformacao_modal.dart
│       ├── compartilhar_card_modal.dart
│       ├── config_tempo_descanso_modal.dart
│       ├── cronometro_widget.dart
│       ├── dragon_ball_icon.dart       # CustomPainter das Esferas do Dragão (1-7 estrelas)
│       ├── dragon_radar_icon.dart      # CustomPainter do Radar do Dragão (meta semanal)
│       ├── escotilha_camara_painter.dart # CustomPainter da Câmara de Regeneração Médica
│       ├── evolucao_corporal_widget.dart # Curva de peso corporal e Força Relativa (× BW)
│       ├── exercicio_midia_widget.dart # Miniaturas arredondadas e modal de GIF sob demanda
│       ├── gerenciar_fichas_modal.dart
│       ├── historico_card_widget.dart  # Card de exercício com transição inteligente de PR
│       ├── kinto_un_icon.dart          # CustomPainter da Nuvem Voadora (séries de aquecimento)
│       ├── ki_aura_icon.dart           # CustomPainter da Aura de Ki Saiyajin
│       ├── metricas_dashboard_widget.dart
│       ├── modal_ajuste_tempo_sessao.dart
│       ├── modal_editar_series_sessao.dart # Edição completa de séries em sessões salvas
│       ├── modal_editar_sessao.dart
│       ├── modal_encerrar_treino.dart
│       ├── modal_importar_backup.dart
│       ├── modal_importar_csv_dialog.dart # Pré-visualização e mapeamento CSV Hevy/Strong
│       ├── planeta_kaioh_icon.dart     # CustomPainter do Planeta do Sr. Kaioh
│       ├── poder_luta_card_widget.dart
│       ├── progresso_grafico_widget.dart
│       ├── quadro_recordes_modal.dart
│       ├── saiyajin_date_picker_modal.dart # Seletor de data unificado em PT-BR (Dom-Sáb)
│       ├── saiyajin_time_picker.dart   # Seletor de horário da sessão
│       ├── scouter_anatomico_widget.dart # Mapa de Calor Muscular Frontal e Dorsal (MuscleMapper)
│       ├── scouter_icon.dart           # CustomPainter do Scouter com lente e telemetria
│       ├── selecao_exercicio_modal.dart
│       ├── serie_row_widget.dart
│       └── tendencia_semanal_widget.dart # Gráfico de tendência semanal (8 semanas)
├── test/                               # Suíte de 163 testes automatizados
│   ├── backup_test.dart
│   ├── caminho_serpente_test.dart
│   ├── capsule_icon_test.dart
│   ├── catalogo_exercicios_test.dart
│   ├── compartilhar_card_test.dart
│   ├── cronometro_widget_test.dart
│   ├── dragon_ball_icon_test.dart
│   ├── dragon_radar_icon_test.dart
│   ├── fase1_horario_duracao_test.dart
│   ├── fase2_ergonomia_resiliencia_test.dart
│   ├── fase3_superset_medidas_tendencia_test.dart
│   ├── fase4_csv_interoperabilidade_test.dart
│   ├── ficha_test.dart
│   ├── imc_test.dart
│   ├── kinto_un_icon_test.dart
│   ├── ki_aura_icon_test.dart
│   ├── notification_service_test.dart
│   ├── poder_luta_test.dart
│   ├── pr_test.dart
│   ├── render_preview_test.dart
│   ├── scouter_anatomico_test.dart
│   ├── serie_row_widget_test.dart
│   ├── tempo_treino_test.dart
│   ├── treino_controller_test.dart
│   ├── treino_repository_test.dart
│   └── volume_sessao_test.dart
├── mkdocs.yml                          # Configuração do portal MkDocs Material
├── pubspec.yaml
└── README.md
```

---

## 🧪 Como Executar e Testar

### Pré-requisitos
- Flutter SDK instalado (`>= 3.22.0`)
- Dispositivo Android conectado via USB (com depuração ativada) ou emulador

### Comandos
```bash
# Obter dependências do projeto
flutter pub get

# Executar a suíte completa de testes automatizados (163 testes)
flutter test

# Verificar análise estática de código (Linter)
dart analyze

# Executar a aplicação em modo debug
flutter run

# Compilar pacote de produção otimizado (Release APK)
flutter build apk
```

---

## 📄 Licença & Termos de Uso

Este projeto foi desenvolvido por **Luan Pereira Diniz** para fins de demonstração técnica e exibição em portfólio profissional de Engenharia de Computação.

- **Código e Arquitetura**: Licenciados para visualização, estudo acadêmico, compilação local e auditoria técnica. É **estritamente proibida** a exploração comercial, sublicenciamento, cópia não autorizada ou publicação em lojas de aplicativos (como Google Play Store, App Store ou equivalentes) sem autorização prévia por escrito do autor.
- **Tributo & Fair Use**: *"Dragon Ball"*, *"Dragon Ball Z"*, *"Saiyajin"* e elementos visuais associados são marcas registradas e propriedades intelectuais de *Bird Studio / Shueisha / Toei Animation*. Este é um tributo esportivo independente, sem fins lucrativos e sem qualquer vínculo oficial.
- **Mídia de Exercícios (Miniaturas & GIFs 180×180)**: Provenientes do dataset [`hasaneyldrm/exercises-dataset`](https://github.com/hasaneyldrm/exercises-dataset) — **© Gym visual — [https://gymvisual.com/](https://gymvisual.com/)**, redistribuídos em resolução `180×180` com a devida atribuição de direitos autorais.

Consulte o arquivo [`LICENSE`](LICENSE) para o texto completo dos termos.
