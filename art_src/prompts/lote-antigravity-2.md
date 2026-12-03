Gere imagens para o jogo educativo "Tokenborn" usando sua ferramenta de geração de imagens (Gemini). Não escreva código e não edite nenhum arquivo do repositório além dos que criar em art_src/generated/.

## Estilo obrigatório
- Pintura digital 2D feita à mão, fantasia sombria, pinceladas visíveis, contornos escuros de tinta, névoa. NÃO pixel art, NÃO 3D, NÃO cartoon liso, NÃO ícone vetorial.
- Referências (abra e siga de perto): docs/arte-conceitual/exploracao.png (cidade: É A REFERÊNCIA PRINCIPAL de objetos e áreas: mesma câmera de cima em 3/4), art_src/areas/rio.png (área já aprovada: mesma escala e pinceladas), game/assets/sprites/objects/cart.png e crates.png (objetos já aprovados: mesmo acabamento).
- Toques digitais em CIANO (#3ff0e0). Corrupção em MAGENTA (#ff3d8b).

## PRIORIDADE MÁXIMA (gere primeiro, nesta ordem)
P1. area_grota.png — COVIL DA SPAMHYDRA na Grota GIGO. Vista de CIMA em 3/4 IGUAL a docs/arte-conceitual/exploracao.png e art_src/areas/rio.png (mesma escala de art_src/areas/rio.png), 16:9 no maior tamanho possível (mínimo 1376x768), SEM personagens, SEM criaturas, SEM interface, SEM texto. Ravina escura de rocha à beira do rio; um caminho LARGO de pedras e terra ENTRA PELO ALTO da imagem (topo, lado esquerdo) e DESCE até uma clareira de rocha grande no centro-baixo (onde a chefe vai ficar); montes de lixo de dados (papéis amassados pequenos, cartões rasgados, sucata, cabos) acumulados NAS BORDAS; água turva com manchas MAGENTA; boca escura de caverna com brilho magenta no fundo da clareira. Não pinte papéis grandes soltos no caminho.
P2. atanasio.png — NPC: Soldado Atanásio, soldado jovem ferido da cidade de Babbagem, gibão acolchoado marrom rasgado, braço enfaixado com bandagem suja, segurando uma lança como apoio, capacete de ferro simples, expressão cansada e preocupada. Corpo inteiro, em pé apoiado na lança, três-quartos VIRADO PARA A ESQUERDA, fundo liso cinza-claro #d0d0d0, sem cenário, sem texto, retrato 2:3. Mesmo estilo de game/assets/sprites/npcs/zusen.png e pascoal.png.
P3. battle_bg_grota.png já existe (não gere).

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
- Gere na ordem: P1, P2, 1, 2, 3, 9, 7, 8, 11, 12, 13, 14. NÃO gere os itens 4, 5, 6 nem 10 (outro agente faz). A área 10 (area_grota) foi substituída por P1. Salve em PNG em art_src/generated/ com exatamente esses nomes (substitua se já existirem; não apague outros arquivos).
- Anote em art_src/generated/LEIAME-objetos-antigravity.md (arquivo novo) uma tabela: arquivo, prompt exato usado, observações.
- Se uma imagem sair errada (personagens ou criaturas nas áreas/fundos, interface, texto, perspectiva diferente das referências, cenário atrás de um objeto, cara de 3D, pixel art ou ícone), gere de novo, no máximo 2 tentativas extras.
- Se a cota acabar no meio, entregue o que gerou e diga quais faltaram.
- Não faça commit nem push. Ao terminar, informe a lista de arquivos gerados e o que deu certo ou errado em cada um.
