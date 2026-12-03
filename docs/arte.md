# Direção de arte

> Estética **original**, inspirada no *tipo* de visual de RPGs de fantasia sombria pintados.
> Não copiamos sprites, interface, logos, ícones nem mapas de outros jogos.

## Estilo
- **2D pintado à mão** (pintura digital), **não pixel art**.
- **Mistura de fantasia sombria com digital**: névoa, florestas escuras, casas de madeira e pedra, paleta
  dessaturada (verdes-acinzentados, azuis frios, marrons) + elementos digitais (veios de circuito nas
  árvores, rios de dados luminosos, engrenagens, símbolos de tokens).
- **Ciano** = conhecimento verdadeiro (Lumen e aliados). **Magenta** = corrupção (Malgoritmo e IAs enviesadas).
- IAs corrompidas aparecem com *glitches*, brilho magenta e formas distorcidas.
- Lumen: figura encapuzada de manto escuro, rosto de **máscara de luz ciano** com circuitos e lâmina de luz.

## Arte conceitual aprovada
| Tela | Arquivo | Notas |
|---|---|---|
| Tela inicial | [`arte-conceitual/tela-inicial.png`](arte-conceitual/tela-inicial.png) | Logo metálico "Tokenborn"; trocar "Press Start" por texto em português no jogo |
| Batalha | [`arte-conceitual/batalha.png`](arte-conceitual/batalha.png) | Vista lateral; interface com abas e cartas de ícones; rio de dados ao fundo |
| Exploração | [`arte-conceitual/exploracao.png`](arte-conceitual/exploracao.png) | Babbagem em vista 3/4, mais sombria; HUD com ícones, barras e minimapa |
| Mapa-múndi | [`arte-conceitual/mapa-mundi.png`](arte-conceitual/mapa-mundi.png) | Pergaminho; 5 regiões; corrupção magenta a nordeste |

## Como a arte entra no jogo
1. **Tela inicial e fundos de batalha:** pintura inteira como fundo; a interface é desenhada pelo Godot por cima.
2. **Exploração:** uma pintura grande por área, com colisões invisíveis; personagens são imagens separadas.
3. **Personagens e inimigos:** gerados um a um no estilo acima, sobre fundo liso; o fundo é removido com
   `tools/remove_flat_background.py`.
4. **Personalização do personagem:** 2 pinturas base (Lâmina de Luz e Cajado de Dados) com manto em **cinza neutro**
   e luz em **ciano**. O shader `game/assets/shaders/character_recolor.gdshader` troca a cor do manto e da luz
   no jogo, mantendo as pinceladas.

## Personagens e objetos do mapa
- Cada morador tem uma **pintura própria de corpo inteiro** (virada para a esquerda, fundo transparente),
  usada no mapa e nos diálogos. Objetos (carroça, caixotes, barris...) também são imagens próprias.
- Fluxo: gerar em `art_src/generated/<nome>.png` sobre fundo cinza liso → `python3 tools/import_sprites.py`
  (remove o fundo e salva em `game/assets/sprites/`) → posicionar em `game/data/areas/<area>.json`
  (`npcs` / `objects`: pés, altura, direção, base de colisão).
- Prompts usados ficam em `art_src/generated/LEIAME.md`.

## Interface
- Molduras de **metal escuro escovado** com cantos chanfrados, linha gravada e rebites em losango.
- A linha gravada **acende em ciano** no hover/seleção; ações perigosas (Apagar) acendem em **magenta**.
- Texturas 9-slice em `game/assets/ui/`, geradas por `tools/generate_ui_frames.py` (rode de novo para ajustar cores).
- Títulos e botões em **Cinzel**; textos em **Atkinson Hyperlegible** (alta legibilidade).

## Tamanhos
| Elemento | Tamanho |
|---|---|
| Resolução base do jogo | 1280×720 |
| Fundos de batalha / tela inicial | 1920×1080 (ou 1376×768 dos conceitos) |
| Pintura de área de exploração | 2048×2048 ou maior |
| Personagens na batalha | ~300–450 px de altura |
| Personagens na exploração | ~48–64 px de altura |
| Retratos de diálogo | 256×256 |
| Ícones de itens e habilidades | 128×128 |

## Origem dos assets
1. **Imagens geradas por IA** (Antigravity, Canva) a partir de prompts próprios, registrados em `game/assets/CREDITS.md`.
2. Pacotes **CC0** (Kenney.nl, OpenGameArt com licença CC0) para áudio e elementos de interface.
3. **Todo asset de terceiros ou gerado deve ser registrado em `game/assets/CREDITS.md`.**

## Áudio
- Música ambiente sombria com timbres eletrônicos suaves; efeitos sonoros "digitais".
- Fontes sugeridas: pacotes CC0 do Kenney e do OpenGameArt.
