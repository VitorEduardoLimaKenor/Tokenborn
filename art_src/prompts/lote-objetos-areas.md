Gere imagens para o jogo educativo "Tokenborn" usando sua ferramenta de geração de imagens (Gemini). Não escreva código e não edite nenhum arquivo do repositório além dos que criar em art_src/generated/.

## Estilo obrigatório
- Pintura digital 2D feita à mão, fantasia sombria, pinceladas visíveis, contornos escuros de tinta, névoa. NÃO pixel art, NÃO 3D, NÃO cartoon liso, NÃO ícone vetorial.
- Referências (abra e siga de perto): docs/arte-conceitual/exploracao.png (cidade: É A REFERÊNCIA PRINCIPAL de objetos e áreas: mesma câmera de cima em 3/4), art_src/areas/rio.png (área já aprovada: mesma escala e pinceladas), game/assets/sprites/objects/cart.png e crates.png (objetos já aprovados: mesmo acabamento).
- Toques digitais em CIANO (#3ff0e0). Corrupção em MAGENTA (#ff3d8b).

## A) Objetos do mapa — PRIORIDADE
Objeto inteiro e SOZINHO (NENHUMA mão, braço ou pessoa segurando), mesma perspectiva de cima em 3/4 de exploracao.png, centralizado com margem, FUNDO LISO CINZA-CLARO uniforme (#d0d0d0), sem chão, sem sombra projetada, sem texto, quadrado 1:1, mínimo 1024 px.
1. chest.png — baú de madeira escura com reforços e cantoneiras de ferro e fechadura de latão, FECHADO, com uma fresta de luz ciano escapando da tampa.
2. chest_open.png — O MESMO baú da imagem 1 (mesma madeira, mesmo ferro, mesmo ângulo e tamanho), agora ABERTO: tampa levantada para trás, interior de madeira escura vazio com um resto de brilho ciano no fundo. Use a imagem 1 como referência direta para ficar idêntico.
3. registro.png — pequeno pedestal de pedra antiga com musgo, com uma tábua/tablet de pedra inclinada em cima, gravada com linhas e símbolos que brilham ciano (um registro/diário antigo de dados).
4. lever.png — alavanca antiga de ferro e madeira presa numa base de pedra, com engrenagens pequenas, braço da alavanca para a ESQUERDA.
5. lever_on.png — A MESMA alavanca da imagem 4, braço para a DIREITA e as engrenagens com um brilho ciano.
6. lost_card.png — um único cartão perfurado de papel antigo, PEQUENO e caído no chão (sem mão), amarelado e um pouco amassado, caído e inclinado, com os furinhos visíveis e um leve brilho ciano nas bordas.
7. lamp_post.png — poste de rua de ferro forjado com lanterna cujo cristal brilha CIANO (sem fogo).
8. bench.png — banco de praça de madeira escura e ferro forjado.

## A2) Ícones de itens e cartas de habilidade (para a tela de batalha)
Ícones de itens: objeto sozinho, SEM mãos, centralizado, FUNDO LISO CINZA-CLARO #d0d0d0, quadrado 1:1, mínimo 1024 px, mesmo estilo pintado.
15. icon_bread.png — um pão redondo rústico de casca dourada, com um leve vapor.
16. icon_clean_data.png — um pequeno pacote/caixinha de madeira e latão com cartões de dados limpos dentro, brilhando ciano.
Cartas de habilidade: MESMO formato, moldura e estilo das cartas da parte de baixo de docs/arte-conceitual/batalha.png (carta vertical com moldura de pedra/metal e símbolo ciano pintado no centro), proporção 3:4, sem texto.
17. card_staff.png — símbolo: cajado com orbe de dados brilhando.
18. card_mcp.png — símbolo: plugue/conector ligando a uma engrenagem (ferramenta conectada).
19. card_ensemble.png — símbolo: três cabeças/silhuetas de IA lado a lado votando (três pontos de luz unidos).
20. card_filter.png — símbolo: escudo-filtro (funil) bloqueando envelopes.
21. card_lantern.png — símbolo: lampião com chama ciano.
22. card_calc.png — símbolo: engrenagens de calculadora mecânica com um alvo.

## B) Áreas de exploração
Vista de CIMA em 3/4 IGUAL à de exploracao.png e art_src/areas/rio.png (MESMA ESCALA de art_src/areas/rio.png: a ponte e as árvores com o mesmo tamanho relativo), 16:9 no MAIOR tamanho possível (mínimo 1376x768). SEM personagens, SEM criaturas, SEM interface, SEM texto. Caminhos de terra, pedra ou tábuas BEM VISÍVEIS e LARGOS; NÃO pinte papéis, envelopes ou cartas soltos no chão (ficam grandes demais para os personagens) nem brilhos fora da água; bordas com mato, rochas ou água (onde não se anda).
9. area_brejo.png — Brejo do Ruído Branco: pântano enevoado com poças paradas, passarelas largas de tábuas, árvores mortas retorcidas, juncos altos; caminho principal da esquerda (meio) para a direita (meio); um caminho estreito secundário some entre juncos altos na parte de cima; pontinhos de estática cinza sobre a água.
10. area_grota.png — Grota GIGO (entrada): ravina escura de rocha na beira do rio; montes de lixo de dados (papéis, envelopes, cartões rasgados, sucata, cabos); água turva com manchas MAGENTA; caminho largo de pedras de baixo até a boca de uma caverna no alto, de onde sai brilho magenta.
11. area_hollerith.png — Montes Hollerith: colinas rochosas cujas camadas de rocha parecem pilhas gigantes de cartões perfurados; trilha larga em zigue-zague de baixo para cima; cabana de pedra arruinada; entrada escura de caverna no alto.

## C) Fundos de batalha (vista LATERAL igual a docs/arte-conceitual/batalha.png, 16:9, mínimo 1376x768, terço de baixo com chão plano, SEM personagens, SEM criaturas, SEM interface, SEM texto)
12. battle_bg_rio.png — margem do rio de dados ciano com a ponte de madeira ao fundo, juncos, névoa.
13. battle_bg_brejo.png — pântano enevoado, árvores mortas, poças, estática cinza no ar.
14. battle_bg_hollerith.png — trilha rochosa entre camadas de cartões perfurados gigantes, céu nublado.

## Entrega
- Gere na ordem: 1, 2, 3, 15, 16, 17, 18, 19, 20, 21, 22, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14. Salve em PNG em art_src/generated/ com exatamente esses nomes (substitua se já existirem; não apague outros arquivos).
- Anote em art_src/generated/LEIAME-objetos.md (arquivo novo) uma tabela: arquivo, prompt exato usado, observações.
- Se uma imagem sair errada (personagens ou criaturas nas áreas/fundos, interface, texto, perspectiva diferente das referências, cenário atrás de um objeto, cara de 3D, pixel art ou ícone), gere de novo, no máximo 2 tentativas extras.
- Se a cota acabar no meio, entregue o que gerou e diga quais faltaram.
- Não faça commit nem push. Ao terminar, informe a lista de arquivos gerados e o que deu certo ou errado em cada um.
