Gere imagens para o jogo educativo "Tokenborn" usando sua ferramenta de geração de imagens (Gemini). Não escreva código e não edite nenhum arquivo do repositório além dos que criar em art_src/generated/.

## Estilo obrigatório
- Pintura digital 2D feita à mão, fantasia sombria, pinceladas visíveis, contornos escuros de tinta, névoa. NÃO pixel art, NÃO 3D, NÃO cartoon liso, NÃO ícone vetorial.
- Referências (abra e siga de perto): docs/arte-conceitual/exploracao.png (cidade: É A REFERÊNCIA PRINCIPAL de objetos e áreas: mesma câmera de cima em 3/4), art_src/areas/rio.png (área já aprovada: mesma escala e pinceladas), game/assets/sprites/objects/cart.png e crates.png (objetos já aprovados: mesmo acabamento).
- Toques digitais em CIANO (#3ff0e0). Corrupção em MAGENTA (#ff3d8b).

## PRIORIDADE MÁXIMA (gere primeiro, nesta ordem)
P1. area_grota.png — COVIL DA SPAMHYDRA na Grota GIGO. Vista de CIMA em 3/4 IGUAL a docs/arte-conceitual/exploracao.png e art_src/areas/rio.png (mesma escala de art_src/areas/rio.png), 16:9 no maior tamanho possível (mínimo 1376x768), SEM personagens, SEM criaturas, SEM interface, SEM texto. Ravina escura de rocha à beira do rio; um caminho LARGO de pedras e terra ENTRA PELO ALTO da imagem (topo, lado esquerdo) e DESCE até uma clareira de rocha grande no centro-baixo (onde a chefe vai ficar); montes de lixo de dados (papéis amassados pequenos, cartões rasgados, sucata, cabos) acumulados NAS BORDAS; água turva com manchas MAGENTA; boca escura de caverna com brilho magenta no fundo da clareira. Não pinte papéis grandes soltos no caminho.
P2. atanasio.png — NPC: Soldado Atanásio, soldado jovem ferido da cidade de Babbagem, gibão acolchoado marrom rasgado, braço enfaixado com bandagem suja, segurando uma lança como apoio, capacete de ferro simples, expressão cansada e preocupada. Corpo inteiro, em pé apoiado na lança, três-quartos VIRADO PARA A ESQUERDA, fundo liso cinza-claro #d0d0d0, sem cenário, sem texto, retrato 2:3. Mesmo estilo de game/assets/sprites/npcs/zusen.png e pascoal.png.


## Entrega
- Gere SÓ P1 e P2. Não passe imagens de referência como anexo se der erro (descreva o estilo no texto).
- Salve em PNG em art_src/generated/ com esses nomes. Anote prompts em art_src/generated/LEIAME-covil.md.
- Se o serviço de imagem der erro 3 vezes seguidas, pare e diga qual foi o erro.
- Não faça commit nem push.
