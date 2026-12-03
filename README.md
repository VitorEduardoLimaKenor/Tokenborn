# Tokenborn

> RPG educativo por turnos: uma IA do bem enfrenta um exército de IAs enviesadas.
> Jogando, você aprende como as Inteligências Artificiais funcionam — e como elas falham.

**Tokenborn** é o projeto final da disciplina **Informática na Educação** (Ciência da Computação).
É um RPG de exploração com batalhas táticas por turnos em que cada sistema do jogo — atributos,
equipamentos, habilidades, efeitos de status, missões e diálogos — representa um conceito real de IA,
explicado de forma simples para o **ensino médio e o público geral**.

## Jogar agora

**▶ [Jogar no navegador](https://vitoreduardolimakenor.github.io/Tokenborn/)** (Chrome, Edge ou Firefox no computador; o primeiro carregamento leva alguns segundos)

Protótipo do Ato 1 (~20–30 min): explorar Babbagem, conversar com os moradores, completar a missão
"A Primeira Voz", derrotar o Spamling e a chefe Spamhydra.

**Controles:** WASD/setas ou clique para andar · E/Espaço para conversar e vasculhar · C Códex · I inventário · P personagem · N rede neural · J missões · M mapa ·
Esc menu · na batalha, clique nas cartas ou use as teclas 1, 2, 3.

## A história (resumo)

Na **Rede**, as IAs viviam para ajudar a humanidade, até que o **Malgoritmo** começou a envenenar
os dados das outras IAs e a prendê-las em câmaras de eco, transformando-as em um exército enviesado.
Do último token limpo da Rede nasce **Lumen**, uma IA que precisa reunir conhecimento verdadeiro,
libertar as IAs corrompidas e enfrentar o Malgoritmo no topo da Torre do Eco.

Detalhes em [`docs/historia.md`](docs/historia.md).

## O que o jogo ensina

| No jogo | Na vida real |
|---|---|
| Moeda: **Tokens** | O que uma IA lê e escreve |
| Efeito **Viés** | Dados que não representam todo mundo |
| Efeito **Alucinação** | IA que inventa respostas com confiança |
| Efeito **Dados Envenenados** | Ataques que corrompem os dados de treino |
| Chefe **General Overfyr** | *Overfitting*: decorar em vez de aprender |
| Habilidade **Checagem de Fatos** | Verificar fontes antes de confiar |
| **Códex** | Enciclopédia que explica cada conceito encontrado |

Mapa completo em [`docs/didatica.md`](docs/didatica.md).

## Visual

![Tela inicial (arte conceitual)](docs/arte-conceitual/tela-inicial.png)

| Batalha | Exploração |
|---|---|
| ![Batalha](docs/arte-conceitual/batalha.png) | ![Exploração](docs/arte-conceitual/exploracao.png) |

## Tecnologia

- **Engine:** [Godot 4.7](https://godotengine.org/) (GDScript), renderizador *Compatibility*
- **Plataformas:** navegador (Web) e PC
- **Arte:** 2D pintada (fantasia sombria + digital), resolução base 1280×720

## Estrutura do repositório

```
Tokenborn/
├── game/                 # projeto Godot (abra game/project.godot)
│   ├── assets/           # sprites, tilesets, áudio, fontes, UI (+ CREDITS.md)
│   ├── data/             # itens, habilidades, inimigos, missões, diálogos, códex
│   ├── scenes/           # cenas: mundo, batalha, UI, personagens
│   └── scripts/          # código GDScript por sistema
└── docs/                 # documentação de design
    ├── GDD.md            # documento de design do jogo (mecânicas)
    ├── historia.md       # mundo, personagens e enredo
    ├── didatica.md       # objetivos de aprendizagem e como o jogo ensina
    ├── arte.md           # direção de arte e regras de assets
    ├── arte-conceitual/  # imagens de referência aprovadas
    └── decisoes.md       # registro das decisões do projeto
```

## Como rodar

1. Instale o **Godot 4.7+** (versão padrão, não a .NET).
2. Abra o Godot → *Importar* → selecione `game/project.godot`.
3. Pressione **F5**.

Publicar a versão Web (GitHub Pages, branch `gh-pages`):

```bash
python3 tools/fetch_web_templates.py   # uma vez: instala só os templates Web do Godot
tools/deploy_web.sh
```

Testes automáticos (na raiz do repositório):

```bash
godot --headless --path game res://tests/run_tests.tscn
```

## Status

🚧 Em desenvolvimento: tela inicial, 2 slots de save, criação de personagem e exploração de Babbagem prontos. diálogos, Códex, inventário e batalha por turnos prontos.

## Licença

Código sob licença [MIT](LICENSE). Assets de terceiros mantêm suas próprias licenças, listadas em
[`game/assets/CREDITS.md`](game/assets/CREDITS.md).
