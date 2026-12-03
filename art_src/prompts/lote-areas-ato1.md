Gere imagens para o jogo educativo "Tokenborn" usando sua ferramenta de geração de imagens (Gemini). Não escreva código e não edite nenhum arquivo do repositório além dos que criar em art_src/generated/. Outro agente está gerando outras imagens na mesma pasta ao mesmo tempo: NÃO mexa em arquivos que não sejam os seus e NÃO edite art_src/generated/LEIAME.md (use o arquivo de notas indicado abaixo).

## Estilo obrigatório
- Pintura digital 2D feita à mão, fantasia sombria, pinceladas visíveis, névoa, paleta dessaturada (verdes-acinzentados, azuis frios, marrons) com toques digitais em CIANO (#3ff0e0). Corrupção/vilões em MAGENTA (#ff3d8b). NÃO pixel art, NÃO 3D, NÃO cartoon liso.
- Referências no repositório (abra e siga de perto o estilo e a perspectiva):
  - docs/arte-conceitual/exploracao.png (cidade de Babbagem: É A REFERÊNCIA PRINCIPAL das áreas: mesma câmera de cima em 3/4, mesma escala, mesmas pinceladas)
  - docs/arte-conceitual/batalha.png (fundos de batalha laterais)
  - docs/arte-conceitual/tela-inicial.png, game/assets/sprites/characters/lumen_blade.png

## A) Áreas de exploração (4 imagens)
Vista de CIMA em 3/4 (quase isométrica) IGUAL à de exploracao.png, formato 16:9 no MAIOR tamanho possível (mínimo 1376x768). SEM personagens, SEM criaturas, SEM interface/HUD, SEM texto. Caminhos de terra ou pedra BEM VISÍVEIS e largos, por onde um personagem pequeno vai andar; bordas da imagem com mato, rochas ou água (lugares onde não se anda).
1. area_rio.png — Margem do Rio Booleano: um rio largo de água escura com correntes de dados brilhando CIANO atravessa a imagem na diagonal (de cima à esquerda para baixo à direita); no meio, uma ponte de madeira e pedra (a Ponte do Bit) cruzando o rio; um caminho de terra vem do canto inferior esquerdo, passa pela ponte e segue para o canto superior direito; margens com grama, juncos, pedras, alguns papéis e envelopes rasgados no chão; embaixo da ponte, na margem, um pequeno recanto escondido com pedras.
2. area_brejo.png — Brejo do Ruído Branco: pântano enevoado com poças de água parada, passarelas de tábuas de madeira, árvores mortas e retorcidas, juncos altos; um caminho principal serpenteia da esquerda para a direita; um caminho secundário estreito some no meio dos juncos altos na parte de cima; pequenos pontos de estática/chiado cinza flutuando sobre a água.
3. area_hollerith.png — Montes Hollerith: colinas rochosas onde as camadas de rocha parecem pilhas gigantes de cartões perfurados de papel antigo; uma trilha de montanha em zigue-zague sobe de baixo para cima; uma cabana de pedra arruinada; a entrada escura de uma caverna no alto; cartões perfurados espalhados.
4. area_grota.png — Grota GIGO (entrada): ravina escura de rocha na beira do rio; montes de lixo de dados (papéis, envelopes, cartões rasgados, sucata, cabos) acumulados; a água do rio aqui é turva com manchas MAGENTA; um caminho de pedras vai de baixo até a boca de uma caverna no alto, de onde sai um brilho magenta.

## B) Fundos de batalha (3 imagens)
Vista LATERAL igual à de docs/arte-conceitual/batalha.png, 16:9, mínimo 1376x768, terço de baixo com chão plano para o combate, SEM personagens, SEM criaturas, SEM interface, SEM texto.
5. battle_bg_rio.png — margem do rio de dados ciano com a ponte de madeira ao fundo, juncos, névoa.
6. battle_bg_brejo.png — pântano enevoado com árvores mortas e poças, estática cinza no ar.
7. battle_bg_hollerith.png — trilha rochosa entre camadas de cartões perfurados gigantes, céu nublado.

## C) Inimigos novos (3 imagens)
Criatura inteira, VIRADA PARA A ESQUERDA, centralizada com margem, sobre FUNDO LISO CINZA-CLARO uniforme (#d0d0d0), sem cenário, sem chão, sem sombra, sem texto, quadrado 1:1, mínimo 1024 px. Brilho só MAGENTA.
8. lacuna.png — Lacuna: criatura humanoide magra e pálida cheia de BURACOS vazios no corpo (como dados faltando), partes do corpo simplesmente ausentes, bordas dos buracos com brilho magenta, olhar vazio.
9. raspador.png — Raspador: robô aranha de metal enferrujado, do tamanho de um cachorro grande, com várias garras e braços que agarram papéis, cartas, fotos e chaves; uma bolsa nas costas transbordando de coisas roubadas; olho-lente magenta.
10. outlier.png — Outlier (mini-chefe): golem gigante e desproporcional de rocha e cartões perfurados, um braço enorme e o outro pequeno, muito maior que os outros inimigos, rachaduras com brilho magenta.

## D) Objetos do mapa (2 imagens)
Mesma perspectiva de cima em 3/4 de exploracao.png, objeto inteiro centralizado, FUNDO LISO CINZA-CLARO #d0d0d0, sem chão, sem sombra, sem texto, quadrado 1:1.
11. chest.png — baú de madeira escura com reforços de ferro, fechado, com uma fresta de luz ciano.
12. registro.png — pequeno pedestal de pedra com uma tábua/tablet antigo de dados brilhando ciano em cima (um diário/registro).

## Entrega
- Ordem de geração: 1, 8, 9, 10, 2, 4, 11, 12, 3, 5, 6, 7.
- Salve em PNG em art_src/generated/ com exatamente esses nomes.
- Anote em art_src/generated/LEIAME-areas.md (arquivo novo) uma tabela: arquivo, prompt exato usado, observações.
- Se uma imagem sair errada (personagens ou criaturas nas áreas/fundos, interface, texto, perspectiva diferente de exploracao.png nas áreas, criatura virada para a direita, cenário atrás da criatura, cara de 3D ou pixel art), gere de novo, no máximo 2 tentativas extras.
- Se a cota acabar no meio, entregue o que gerou e diga quais faltaram.
- Não faça commit nem push. Ao terminar, informe a lista de arquivos gerados e o que deu certo ou errado em cada um.
