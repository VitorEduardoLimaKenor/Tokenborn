# GDD — Documento de Design do Jogo

> Referência de **gênero**: RPGs de exploração com combate tático por turnos (como *Vampire's Fall: Origins*).
> Usamos o mesmo **tipo** de mecânica; história, personagens, arte, interface e mapas são originais.

## Visão geral
| | |
|---|---|
| **Gênero** | RPG de exploração + combate tático por turnos |
| **Câmera** | 2D vista de cima, pixel art |
| **Plataformas** | Web (navegador) e PC |
| **Duração alvo** | ~1h por ato (MVP: Ato 1 completo) |
| **Público** | Ensino médio e público geral |

## Ciclo principal
```
Explorar o mapa → Encontrar inimigos / NPCs / tesouros → Batalhar ou conversar
      ↑                                                          ↓
Melhorar equipamentos e atributos  ←  Ganhar Tokens, Dados (XP), itens e páginas do Códex
```

## Sistemas

### 1. Exploração
- Mapa-mundo em grade, movimento por casas.
- Encontros com inimigos visíveis e aleatórios em áreas perigosas.
- Pontos de interesse: vilas (abrigos), baús, registros de história, NPCs com missões.
- Neblina sobre áreas ainda não exploradas.

### 2. Combate tático por turnos
- Arena em grade pequena (ex.: 6×4) com Lumen de um lado e inimigos do outro.
- Cada turno: **Pontos de Ação** para mover, atacar, usar habilidade ou item.
- Iniciativa definida pelos atributos.
- Efeitos de status educativos (Viés, Alucinação, Dados Envenenados, Eco); ver `didatica.md`.
- Vitória: Dados (XP), Tokens e itens. Derrota: volta ao último abrigo com penalidade leve.

### 3. Progressão
- **Nível** sobe com Dados (XP) e dá pontos de atributo (Precisão, Generalização, Robustez, Contexto).
- **Árvore de habilidades** em 3 ramos (nomes a definir): ataque, suporte/cura e controle.

### 4. Equipamentos e inventário
- Espaços: **Núcleo** (arma), **Camada** (armadura), **Filtro** (escudo/acessório), **Módulo** (amuleto).
- Raridades: Comum, Incomum, Raro, Épico e Lendário.
- Cada item tem uma **descrição educativa** curta (ex.: *Dataset Curado*: "Dados revisados por humanos").

### 5. Forja (criação e melhoria)
- Com a Almirante Hopperheim: melhorar e "depurar" equipamentos usando materiais.

### 6. Missões
- **Principal:** conduz os atos.
- **Secundárias:** cada uma reforça um conceito, com escolhas de diálogo que têm resposta certa ou errada
  (errar não pune forte: gera uma explicação e uma recompensa menor).

### 7. Códex
- Enciclopédia desbloqueada ao encontrar inimigos, itens, conceitos e personagens.
- Cada página tem: explicação simples, exemplo da vida real e "quem inspirou" (no caso dos aliados).

### 8. Diálogos
- Caixa de texto com retrato, escolhas ramificadas e marcação de termos que abrem o Códex.
- Conteúdo em arquivos de dados (`game/data/dialogues/`), não no código.

### 9. Salvamento
- Salvamento automático nos abrigos + salvamento manual.
- No navegador, salvo no armazenamento local.

## Escopo (MVP primeiro)
| Fase | Conteúdo |
|---|---|
| **MVP** | Exploração + combate + inventário + 1 região (Ato 1) + Códex + 3 missões secundárias |
| **v1** | Atos 1–3 |
| **Completo** | Atos 1–5 e final com escolhas |

## Organização técnica (Godot)
- `game/scripts/autoload/`: estado global (jogador, inventário, missões, salvamento).
- `game/data/`: conteúdo em JSON (itens, habilidades, inimigos, missões, diálogos, Códex).
- `game/scenes/`: `world/` (mapa), `battle/` (arena), `ui/` (menus e HUD), `characters/`.
- Código em inglês; textos do jogo em português.
