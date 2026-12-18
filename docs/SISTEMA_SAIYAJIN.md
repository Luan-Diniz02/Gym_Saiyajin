<p align="center">
  <img src="images/shenlong_logo.png" width="120" alt="Gym Saiyajin Logo" />
  <br>
  <h1 align="center">Sistema Saiyajin & Telemetria Fisiológica</h1>
</p>

Este documento detalha a matemática por trás do **Poder de Luta (Ki)**, da estimativa de **1RM**, da **Força Relativa**, do **Caminho da Serpente** e do **Mapa de Calor Muscular**. Para a especificação visual dos `CustomPainters`, consulte [UI_UX.md](UI_UX.md).

---

## 1. Fórmula Híbrida do Poder de Luta (Ki)

$$\text{Poder de Luta (Ki)} = \left(\sum \text{Maior 1RM por Grupo} \times 10\right) + \left(\frac{\text{Volume Total Histórico}}{100}\right) + (\text{PRs Batidos} \times 150)$$

1. **Força Base ($\sum \text{Maior 1RM} \times 10$)**: soma o maior 1RM estimado em cada grupo principal, multiplicado por 10. Premia a progressão de intensidade absoluta nos levantamentos.
2. **Vigor Saiyajin ($\frac{\text{Volume Histórico}}{100}$)**: soma $\sum (\text{peso} \times \text{reps})$ de toda a jornada (excluindo exercícios de duração e assistidos), dividida por 100. Premia capacidade de trabalho acumulada.
3. **Limites Superados ($\text{PRs} \times 150$)**: cada Recorde Pessoal (PR) histórico concede `+150 Ki` permanente.

---

## 2. Patamares de Poder e Transformações

| Patamar | Faixa de Ki | Cor do Badge | Lente do Scouter | Subtítulo Oficial |
| :--- | :--- | :--- | :--- | :--- |
| **Classe Baixa** | 0 – 999 | `#9E9E9E` | `#9E9E9E` | *Início da jornada do guerreiro* |
| **Guerreiro Z** | 1.000 – 3.999 | `#4FC3F7` | `#4FC3F7` | *Defensor em treinamento constante* |
| **Elite Saiyajin** | 4.000 – 7.999 | `#FF5252` | `#FF5252` | *Aura vermelha de poder concentrado* |
| **Super Saiyajin** | 8.000 – 14.999 | `#FFD700` | `#FFD700` | *O lendário guerreiro dourado despertou* |
| **Super Saiyajin 2** | 15.000 – 29.999 | `#FF9E00` | `#00E5FF` | *A fúria que rompeu a barreira do Super Saiyajin* |
| **Super Saiyajin 3** | 30.000 – 49.999 | `#FF6D00` | `#FF6D00` | *A força colossal que faz o universo estremecer* |
| **Instinto Superior** | 50.000+ | `#FFFFFF` | `#80D8FF` | *O estado divino onde o corpo age por puro instinto* |

---

## 3. Estimativa de 1RM, PRs e Força Relativa

Para estimar força máxima sem exigir testes de 1 repetição, o app aplica a fórmula de Epley com salvaguardas:

$$1\text{RM} = \begin{cases}
\text{peso} & \text{se } \text{reps} = 1 \\
\text{peso} \times \left(1 + \frac{\text{reps}}{30}\right) & \text{se } 2 \le \text{reps} \le 15 \\
0 & \text{se } \text{peso} \le 0 \text{ ou } \text{reps} \le 0 \text{ ou } \text{tipo} = \text{'warmup'}
\end{cases}$$

- **Blindagem de aquecimento**: séries `warmup` são excluídas de 1RM, PRs e Força Base.
- **Teto de 15 repetições**: limita o multiplicador para evitar distorções em séries de resistência localizada.
- **Regras por tipo de métrica**: em exercícios de duração (`duracao`), o PR compara maior tempo (com carga como desempate); em assistidos (`assistido`), compara menor assistência (ou mais reps com a mesma assistência).
- **Série Ápice (`obterMapaPRsDaSessao`)**: quando várias séries superam o recorde na mesma sessão, apenas a série de maior marca recebe o selo `[PR]`, mantendo correspondência 1:1 com o contador da sessão.
- **Força Relativa (`× BW`)**: no card de Evolução Corporal (Cápsula Hoi-Poi 2.0), o app calcula o Top 3 de eficiência neuromuscular pela razão:

$$\text{Força Relativa} = \frac{1\text{RM Estimado}}{\text{Peso Corporal Atual (kg)}}$$

---

## 4. O Caminho da Serpente (1.000.000 km)

$$\text{Distância (km)} = \left(\frac{\text{Volume Total em kg}}{10}\right) + (\text{Minutos Totais de Treino} \times 2)$$

<p align="center">
  <img src="images/caminho_serpente.png" width="52%" alt="Card do Caminho da Serpente no Histórico" />
</p>

| Faixa (%) / Distância | Marco Narrativo |
| :--- | :--- |
| **0.0% – 4.9%** (< 50.000 km) | *Cauda da Serpente (Início da Jornada)* |
| **5.0% – 19.9%** (50.000 – 199.999 km) | *Região das Nuvens Amarelas* |
| **20.0% – 49.9%** (200.000 – 499.999 km) | *Palácio da Princesa Serpente* |
| **50.0% – 79.9%** (500.000 – 799.999 km) | *Fim do Nevoeiro do Outro Mundo* |
| **80.0% – 99.9%** (800.000 – 999.999 km) | *Cabeça da Serpente (Aterrissagem Iminente)* |
| **100.0%+** (≥ 1.000.000 km) | *Planeta do Sr. Kaioh (Travessia Concluída!)* |

---

## 5. Mapa de Calor Muscular (11 Grupos Canônicos)

<p align="center">
  <img src="images/mapa_calor.png" width="52%" alt="Mapa de Calor Muscular Frontal e Dorsal" />
</p>

O `ScouterAnatomicoWidget` contabiliza séries válidas concluídas (excluindo `warmup`) nos **11 grupos musculares canônicos**: `PEITO`, `COSTAS`, `QUADRÍCEPS`, `POSTERIOR`, `GLÚTEOS`, `PANTURRILHAS`, `ADUTORES`, `OMBROS`, `BÍCEPS`, `TRÍCEPS` e `ABDÔMEN`.

| Estágio Fisiológico | 7 Dias | 30 Dias | Cor no Mapa | Significado |
| :--- | :---: | :---: | :--- | :--- |
| **Sem Estímulo** | `0` séries | `0` séries | `#2D3748` | Grupo em repouso total na janela selecionada |
| **Ativado** | `1–5` séries | `1–23` séries | `#00E5FF` | Volume de manutenção ou estímulo inicial |
| **Zona Ideal** | `6–12` séries | `24–48` séries | `#FFD700` | Faixa ótima de volume para hipertrofia |
| **Sobrecarga** | `13+` séries | `49+` séries | `#FF5252` | Alto volume acumulado; atenção à recuperação |

---

## 6. Equivalência Fisiológica da Temática

- **Câmara de Regeneração** → restauração de ATP-CP e tamponamento metabólico entre séries.
- **Caminho da Serpente** → consistência e sobrecarga progressiva acumulada ao longo do tempo.
- **Cápsula Hoi-Poi 2.0** → acompanhamento longitudinal de composição corporal, circunferências e força relativa.
- **Ki e Patamares** → indicador composto de força máxima, volume acumulado e superação de recordes.
