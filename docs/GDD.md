# GDD — Documento de Design do Jogo

> Referência de **gênero**: RPGs de exploração com combate por turnos em vista lateral (como *Vampire's Fall: Origins*).
> Usamos o mesmo **tipo** de mecânica e de telas; história, personagens, arte, interface e mapas são originais.
> Arte conceitual aprovada em [`arte-conceitual/`](arte-conceitual/).

## Visão geral
| | |
|---|---|
| **Gênero** | RPG de exploração + combate por turnos |
| **Câmera** | Exploração em vista de cima 3/4; batalha em vista lateral |
| **Arte** | 2D pintada (não pixel art), fantasia sombria + toques digitais |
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

### 0. Tela inicial, saves e criação de personagem
- **Tela inicial:** arte da capa com o menu Jogar, Opções (tela cheia, volume), Créditos e Sair (Sair não aparece no navegador).
- **Saves:** **2 slots**. Um slot vazio mostra "Novo jogo"; um slot ocupado mostra nome, nível, local, tempo de jogo e
  data do último salvamento, com **Continuar** e **Apagar** (pede confirmação). O jogo salva sozinho no slot escolhido
  (ao entrar numa área e a cada 60 s). Arquivos em `user://save_slot_N.json`; no navegador ficam guardados no próprio navegador.
- **Criação de personagem:** nome (até 16 letras), aparência (cor do manto, cor da luz e arma, sobre o personagem pintado) e **8 pontos** para
  distribuir entre os 4 atributos (todos começam em 3, máximo 8). Ao passar o mouse num atributo aparece
  "Na vida real", explicando o conceito de IA por trás dele. O jogo só começa com todos os pontos distribuídos.
- A cor da luz não oferece magenta, que é a cor da corrupção. A própria tela explica isso.
- Conteúdo dessas telas em `game/data/character_creation.json`.

### 1. Exploração
- Vista de cima em 3/4, **movimento livre** (teclado/WASD ou clique), câmera seguindo Lumen.
- Cada área é uma **pintura grande** com colisões invisíveis por cima; Lumen e NPCs são personagens separados.
- HUD (implementado): 4 botões de ícone no canto superior esquerdo (Inventário I, Códex C, Missões J, Menu Esc)
  com avisos de novidade; Vida | emblema do nível | Contexto e barra fina de experiência no topo ao centro;
  minimapa redondo com bússola, nome da área e tokens no canto superior direito. Missões ficam no diário (J).
- Inimigos de missão visíveis no mapa; encontros aleatórios em áreas perigosas (ex.: Brejo do Ruído Branco).
- Pontos de interesse: vilas (abrigos), baús, registros de história, NPCs com missões (marcados com "!").
- **Viagem rápida entre abrigos**, para evitar caminhadas longas.
- **Implementado (Babbagem):** cada área é descrita em `game/data/areas/<id>.json`, com coordenadas em pixels
  da pintura original (`art_src/areas/<id>.png`):
  - `walkable` (chão andável), `obstacles` (colisões), `spawn` (início);
  - `props`: objetos recortados da pintura (barracas, fonte, tochas, cercas). Cada um tem `sort_y`, a linha onde
    toca o chão: com o jogador acima dessa linha, o objeto fica na frente dele (profundidade). `front: true` = sempre na frente;
  - `npcs`: moradores recortados da pintura (o chão por baixo é repintado), com respiração e nome ao chegar perto;
  - `lights`: tochas (luz tremulando e brasas) e o farol de dados (luz pulsando e bits subindo).
  - Depois de mudar `props` ou `npcs`, rode `python3 tools/build_area_layers.py <id>`.
  - No jogo, **F3** mostra colisões (rosa), o chão andável (ciano) e as linhas de profundidade (amarelo).
  - Ambiente: tom noturno, névoa passando, luz em volta de Lumen na cor escolhida.
  - Esc abre o menu de pausa (Continuar, Salvar, Sair para o título). A posição é salva a cada 60 s e ao sair.

### 1.1 Mapa do mundo
- Mapa em estilo **pergaminho**, com um continente pequeno dividido em 5 regiões separadas por paredões de rocha.
- Rio Booleano atravessa o continente; a Torre do Eco fica no canto nordeste, com a corrupção magenta se espalhando.
- Cada região abre quando o chefe da anterior é derrotado. No prazo atual, só o **Ato 1** é jogável.

### 2. Combate por turnos (vista lateral) (implementado)
- Interface no estilo da referência: barras longas de Vida (nome dentro) e Contexto de Lumen à esquerda e do inimigo
  alvo à direita, turno e efeitos no topo; embaixo, abas **Arma** (painel com a arte da arma equipada, dano e a
  habilidade do equipamento) e **Habilidades** (cartas com custo e origem: Básica, Rede Neural ou item),
  **itens** sempre à mão, **Passar turno** e **Fugir** (70%; não vale contra chefes). Teclas 1-9 e Tab.
- Equipamentos com habilidade: Filtro Antispam (Filtrar Spam: bloqueia metade do dano por uma rodada e tira
  Alucinação), Lampião (Chama da Primeira Voz: cura e tira envenenamento), Pascalina (Cálculo Exato: nunca erra).
- Lumen à esquerda, inimigos à direita; topo: Vida, Contexto e efeitos de Lumen / nome e Vida dos inimigos.
- Painel inferior: abas **Ataques** (sem custo), **Habilidades** (gastam Contexto) e **Itens** (consumíveis),
  cartas de ação (teclas 1, 2, 3...) e **Passar turno** (+8 Contexto). Contexto recupera +3 por turno.
- Habilidades: **Checagem de Fatos** (remove Viés e Alucinação), **Limpeza de Dados** (dano extra em inimigos
  de dados sujos, remove envenenamento), **Consultar o Acervo** (cura buscando em fontes confiáveis = RAG).
- Efeitos: **Viés** (−25% de acerto), **Alucinação** (40% de atacar uma miragem), **Dados Envenenados**
  (−6 Vida por turno). Na primeira vez, um aviso explica o conceito real e abre a página do Códex.
- Atributos: Precisão = acerto e dano; Generalização = bônus de dano contra inimigos nunca vistos;
  Robustez = Vida e menos dano recebido; Contexto = mais "mana".
- Inimigos do Ato 1: Spamling (Alucinação), Duplicata (Viés), Fantasma de Ruído (envenena). Cada um tem página
  no Códex (categoria Inimigos).
- Vitória: Dados (XP), tokens e itens; a cada 100×nível de XP, sobe de nível, recupera tudo e ganha 2 pontos
  (distribuídos no Inventário). Derrota: volta à praça com metade da Vida e perde 10% dos tokens.
- No mapa: inimigos visíveis (`encounters` no JSON da área); um Spamling bloqueia a saída para o Rio Booleano.
- Regras em `game/scripts/battle/battle.gd` (testadas sem tela); dados em `game/data/battle/`.
- Arte provisória: fundo e Spamling recortados do conceito de batalha (`tools/make_battle_background.py`);
  Duplicata e Fantasma de Ruído usam o Spamling com efeito até a arte própria ser gerada.

### 3. Progressão (implementado)
- **Nível** sobe com Dados (XP): +2 pontos de atributo e **+1 Peso**.
- **Rede Neural** (árvore de habilidades, tecla **N**): 3 trilhas × 4 camadas de neurônios ligados por sinapses que
  acendem ao desbloquear. Cada neurônio custa 1 **Peso** (como uma IA aprende ajustando pesos) e ensina o conceito
  ("Na vida real"). Pesos: 1 inicial, +1 por nível, +1 da Adelace, +1 da missão da Elisa.
  - **Memória e Busca:** Embeddings → RAG → Contexto Longo → MCP (nova habilidade: Chamar Ferramenta).
  - **Treinamento:** Gradiente Descendente → Dropout → Fine-tuning → Aprendizado por Reforço.
  - **Confiança:** Verificação de Fontes → Dados Equilibrados → Red Teaming → Comitê de Modelos (nova habilidade).
  - Sinapses cruzadas: MCP exige Verificação de Fontes; Reforço exige RAG; Comitê exige Dropout.
- Dados em `game/data/skill_tree.json`; regras em `game/scripts/skills/skill_tree.gd`.
- Janela do personagem com abas (I/P/N): **Inventário**, **Personagem** (nível, XP, atributos, estatísticas, efeitos
  da Rede Neural) e **Rede Neural**; atalhos para Códex e Missões.

### 4. Equipamentos e inventário (implementado)
- Espaços: **Núcleo** (arma), **Camada** (armadura), **Filtro** (proteção), **Módulo** (acessório).
- Raridades com cor: Comum, Incomum, Raro, Épico e Lendário.
- Equipamentos somam bônus nos atributos (e mudam Vida, Contexto e Acerto); consumíveis recuperam Vida/Contexto.
- Cada item tem descrição e **"Na vida real"** (ex.: *Filtro Antispam*: filtros de spam são IAs treinadas com
  mensagens marcadas como spam ou não).
- Kit inicial: arma escolhida na criação (Lâmina de Luz ou Cajado de Dados), Manto de Token e 2 Pães de Pascoal.
- Itens chegam por **presentes nos diálogos** (`give_items`) e por **objetos para vasculhar** no mapa
  ("E · Vasculhar", `loot` no JSON da área, uma vez por save).
- Tela do inventário: tecla **I**, botão **Inventário** ou menu de pausa. Lumen no centro com os 4 espaços,
  atributos com bônus, grade de itens e detalhes com Equipar / Usar / Desequipar.
- Conteúdo em `game/data/items.json`; ícones recortados das pinturas por `tools/make_item_icons.py`.

### 5. Forja (criação e melhoria)
- Com a Almirante Hopperheim: melhorar e "depurar" equipamentos usando materiais.

### 6. Missões (implementado)
- Definidas em `game/data/quests.json` e movidas pelos mesmos marcadores (flags) dos diálogos e batalhas:
  a missão começa com `start_flag` e cada passo termina com seu `done_flag`.
- Painel "Missões" no mapa (principal ◆ e secundárias ◇), avisos de missão nova/concluída e **"!"** sobre quem
  tem algo novo a dizer (nós de diálogo comuns marcados com `repeat` não contam).
- Escolhas educativas têm `correct`; a primeira resposta de cada pergunta é registrada (acertos aparecem no fim do ato).
- **Principal "O Último Token":** falar com a Adelace → derrotar o Spamling da saída sudoeste → enfrentar a
  Spamhydra na Grota GIGO.
- **Secundária "A Primeira Voz" (Vovó Elisa):** perguntar ao Boolinho e à Hedra o que pensam dela e voltar.
  Ensina o **efeito ELIZA** (achar que a máquina entende porque responde como gente) e a conferir conselhos de
  IA com pessoas e fontes confiáveis. Recompensa: Lampião da Primeira Voz e 20 tokens.

### 6.1 Chefe e fim do Ato 1 (implementado)
- Saída sudoeste (depois do Spamling) → tela de viagem no mapa-múndi até a **Grota GIGO**.
- **Spamhydra:** começa com 3 cabeças. Atacar sem limpar faz nascer outra cabeça (até 7) e cura a chefe;
  cada cabeça é uma mordida a mais. **Limpeza de Dados** queima cabeças. Lição: treinar mais com dados sujos
  não resolve, é preciso limpar os dados (lixo entra, lixo sai). Simulação (`tests/balance_sim.tscn`): quem limpa
  vence ~100%; quem só ataca vence 15–45%.
- Vitória → tela **Fim do Ato 1**: história, conceitos aprendidos, nível, tempo, Códex, acertos e missões.

### 7. Códex (implementado)
- Enciclopédia em `game/data/codex.json`, em 3 categorias: **Conceitos de IA**, **Personagens** e **Lugares**.
- Cada página: explicação simples, caixa **"Na vida real"** e, para personagens e lugares, **"Inspirado em"**
  (a pessoa ou fato histórico real). Páginas de personagens mostram a pintura deles.
- Desbloqueio: termo `*destacado*` num diálogo abre a página que o lista em `terms`; conversar com alguém abre
  `char_<personagem>`; entrar numa área abre `place_<área>`. Aviso "Novo no Códex" no diálogo e no mapa.
- Páginas bloqueadas aparecem como "???" e o contador mostra "Páginas descobertas: X de Y". As novas ficam
  marcadas (●) até serem lidas. Abre com **C**, com o botão **Códex** (mostra quantas não lidas) ou pelo menu de pausa.
- Já existem páginas (bloqueadas) dos conceitos dos próximos atos: alucinação, overfitting, envenenamento de
  dados, câmara de eco e janela de contexto.
- Os testes garantem que todo termo destacado nos diálogos tem página e que todo personagem tem página.

### 8. Diálogos (implementado)
- Perto de um personagem aparece **"E · Conversar"**; **E / Espaço / Enter** ou **clique** nele (Lumen anda até lá).
- Tela: pintura de Lumen à esquerda e do personagem à direita (quem fala fica iluminado), balão com texto
  letra a letra, termos de IA destacados em ciano e escolhas numeradas (teclas 1, 2...).
- Conteúdo em `game/data/dialogues/<id>.json`; personagens (nome e pintura) em `game/data/characters.json`.
  Formato: `start`, `start_if` (fala diferente conforme o progresso), `nodes` com `speaker`, `text`, `next`,
  `choices` ou `end`, e efeitos `set_flags` / `give_tokens`. No texto: `{nome}` = nome do jogador; `*termo*` = destaque.
- Os testes validam todos os arquivos de diálogo (nós inexistentes, personagem desconhecido, `*` sem par).
- Conteúdo atual: perguntas ligadas à história, não a exemplos soltos. Adelace (token, dados, viés: o que uma IA
  que só bebeu do rio envenenado diz sobre Babbagem?), Pascoal (farinha barata do mercador magenta: lixo entra,
  lixo sai), Hollerina (etiquetas trocadas nos cartões de trigo: rotular dados), Boolinho (bits trocados no Rio
  Booleano: 0 e 1), Zusen (mensagem falsa pedindo a senha do farol: spam e golpes), Hedra (boato da ponte caída
  repetido por quinze vozes: checar a fonte), Von Neumar (onde o farol guarda as instruções: memória e processador),
  Vovó Elisa (efeito ELIZA, privacidade, conferir conselhos de IA), Soldado Atanásio (limpar antes de lutar).
- O nome escolhido pelo jogador entra com `{nome}` em diálogos, Códex e registros.

### 9. Salvamento
- Salvamento automático nos abrigos + salvamento manual.
- No navegador, salvo no armazenamento local.

## Críticas ao gênero que vamos evitar
- Missões repetitivas do tipo "vá de A até B e lute": nossas missões pedem **pensar** (escolher dados, checar fontes).
- Caminhadas longas: mapa pequeno e viagem rápida entre abrigos.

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
- Resolução base 1280×720, escala `canvas_items` (arte pintada, filtro linear).
- Código em inglês; textos do jogo em português.
