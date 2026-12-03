# Didática — o que e como o Tokenborn ensina

**Público-alvo:** ensino médio e público geral. Linguagem simples, sem matemática, com exemplos do dia a dia.

## Princípios

1. **Mecânica = conceito.** O jogador sente o conceito antes de ler sobre ele (ex.: sofrer *Alucinação*
   em batalha e só depois ler o que é alucinação de IA).
2. **Explicação curta e opcional.** Diálogos têm no máximo 3 frases; o detalhe fica no Códex.
3. **Conectar com a vida real.** Cada página do Códex tem um exemplo real e simples.
4. **Fixar com escolhas.** Missões secundárias pedem que o jogador aplique o conceito (ex.: escolher
   qual conjunto de dados é mais justo).

## Objetivos de aprendizagem

Ao terminar o jogo, o jogador deve conseguir explicar com as próprias palavras:

| # | Conceito | Mecânica no jogo | Ato |
|---|---|---|---|
| 1 | IA aprende com exemplos (dados) | Lumen evolui coletando Dados | 1 |
| 2 | Qualidade dos dados ("lixo entra, lixo sai") | Inimigos de Spam; item *Dataset Curado* | 1 |
| 3 | O que é um token | Moeda do jogo e custo das habilidades | 1 |
| 4 | Rotulagem de dados | Missões de classificar itens corretamente | 2 |
| 5 | Viés nos dados | Efeito de status **Viés**; missão da Vidente das Faces | 2 |
| 6 | Desinformação e checagem de fatos | Habilidade **Checagem de Fatos**; chefe Clickbaron | 2 |
| 7 | Overfitting x generalização | Arco do General Overfyr; atributo **Generalização** | 3 |
| 8 | Envenenamento de dados | Efeito **Dados Envenenados** (dano por turno) | 3 |
| 9 | Alucinação | Efeito **Alucinação** (ataca o alvo errado) | 4 |
| 10 | Janela de contexto / memória | Recurso **Contexto** (a "mana") | 4 |
| 11 | Câmaras de eco | Mecânica da Torre do Eco | 5 |
| 12 | Supervisão humana e ética | Escolhas finais; Ordem de Dartmoor | 5 |
| 13 | História da computação | Aliados inspirados em pioneiros reais | Todos |

## Mapeamento de sistemas (rascunho)

### Atributos
| Atributo | Efeito no jogo | Conceito |
|---|---|---|
| **Precisão** | Dano e chance de acerto | Quanto a IA acerta |
| **Generalização** | Bônus contra inimigos novos | Aprender de verdade em vez de decorar |
| **Robustez** | Defesa e resistência a efeitos | Resistir a dados ruins e ataques |
| **Contexto** | Pontos para usar habilidades | Quanto a IA "lembra" de uma vez |

### Efeitos de status
| Efeito | No jogo | Conceito |
|---|---|---|
| **Viés** | Reduz a Precisão contra certos alvos | Dados que não representam todos |
| **Alucinação** | Ataca um alvo aleatório | IA inventando respostas |
| **Dados Envenenados** | Dano a cada turno | Envenenamento de dados |
| **Eco** | Repete a última ação, sem escolha | Câmara de eco |

### Habilidades (exemplos)
| Habilidade | Efeito | Conceito |
|---|---|---|
| **Checagem de Fatos** | Remove Viés e Alucinação | Verificar fontes |
| **Consultar o Acervo** | Cura com base no conhecimento coletado | Buscar em fontes confiáveis (RAG) |
| **Comitê de Modelos** | Invoca IAs aliadas | *Ensemble*: várias opiniões |
| **Dropout** | Esquiva temporária | Técnica contra overfitting |

## Onde o conteúdo está no jogo (implementado)
- **Diálogos** (`game/data/dialogues/`): conceitos apresentados em conversa, com perguntas de escolha.
- **Códex** (`game/data/codex.json`): 26 páginas: conceitos de IA, personagens inspirados em pioneiros
  reais da computação e lugares. Cada página tem um exemplo "Na vida real".
- **Criação de personagem:** cada atributo explica o conceito real ("Na vida real").

## Avaliação da aprendizagem (para o relatório da disciplina)

- **Questionário antes e depois** (5 a 10 perguntas) aplicado a jogadores de teste.
- **Registro no jogo:** quantas páginas do Códex foram lidas e quantas escolhas educativas o jogador acertou.
