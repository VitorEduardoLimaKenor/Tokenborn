Gere imagens para o jogo educativo "Tokenborn" usando sua ferramenta de geração de imagens (Gemini). Não escreva código e não edite nenhum arquivo do repositório além dos que criar em art_src/generated/.

## Estilo obrigatório
- Pintura digital 2D feita à mão, fantasia sombria, pinceladas visíveis. NÃO pixel art, NÃO 3D, NÃO cartoon liso.
- Referências de estilo no repositório: docs/arte-conceitual/tela-inicial.png, docs/arte-conceitual/batalha.png, docs/arte-conceitual/exploracao.png, game/assets/sprites/characters/lumen_blade.png, game/assets/sprites/npcs/pascoal.png.
- Os inimigos são IAs corrompidas: brilho MAGENTA (#ff3d8b) e efeitos de glitch. O ciano (#3ff0e0) é dos heróis; nos inimigos use só magenta.
- Criaturas e objetos: inteiros, centralizados com margem, sobre FUNDO LISO CINZA-CLARO uniforme (#d0d0d0), sem cenário, sem chão, sem sombra projetada, sem texto, formato quadrado 1:1, mínimo 1024 px. Criaturas VIRADAS PARA A ESQUERDA (vista lateral/três-quartos).
- Fundos de batalha: vista LATERAL, 16:9, mínimo 1376x768, terço de baixo com chão plano para o combate (esquerda e direita), SEM personagens, SEM criaturas, SEM interface, SEM barras, SEM texto.

## Imagens (gere nesta ordem; as primeiras são as mais importantes)
1. spamhydra.png — CHEFE: Spamhydra, hidra grande e ameaçadora com CINCO pescoços longos e serpentinos; cada cabeça feita de envelopes de carta amassados, papéis com selos e sucata, com olhos e bocas brilhando magenta; corpo massivo de lixo de dados (papéis, cartões perfurados rasgados, cabos, sucata) com rachaduras de glitch magenta. Deve parecer um chefe épico.
2. spamhydra_head.png — UMA cabeça isolada da Spamhydra (mesmo estilo da imagem 1), com o começo do pescoço.
3. duplicata.png — Duplicata: criatura humanoide magra feita de cópias sobrepostas de si mesma, como várias silhuetas de papel cinza empilhadas e levemente deslocadas (efeito de cópia repetida), contornos duplicados, brilho magenta nas fendas.
4. ruido.png — Fantasma de Ruído: espectro flutuante feito de chiado de estática e pontinhos de ruído (como TV fora do ar), forma de fantasma com capuz rasgado, sem pernas, olhos magenta, partículas cinza e magenta se desfazendo nas bordas.
5. battle_bg_grota.png — fundo de batalha da Grota GIGO: grota escura de rocha na beira de um rio, montes de lixo de dados (papéis, envelopes, cartões, sucata), água turva com reflexos magenta, névoa.
6. battle_bg_babbagem.png — fundo de batalha da saída sudoeste da cidade de Babbagem à noite: caminho de pedras e grama no primeiro plano, cercas de madeira, casas de madeira e pedra com engrenagens ao fundo à esquerda, névoa azulada, tochas, ao longe à direita um brilho de rio de dados ciano.
7. lamp_post.png — poste de rua de ferro forjado com lanterna cujo cristal brilha CIANO (sem fogo), na perspectiva de cima em 3/4 de docs/arte-conceitual/exploracao.png.
8. bench.png — banco de praça de madeira escura e ferro forjado, mesma perspectiva.

## Entrega
- Salve em PNG em art_src/generated/ com exatamente esses nomes (crie a pasta se não existir; não apague nada que já esteja lá).
- Acrescente ao arquivo art_src/generated/LEIAME.md uma seção nova com a tabela: arquivo, prompt exato usado, observações.
- Se uma imagem sair errada (personagem no fundo de batalha, interface, texto, criatura virada para a direita, cenário atrás da criatura, cara de 3D ou pixel art), gere de novo, no máximo 2 tentativas extras.
- Se a cota acabar no meio, entregue o que gerou e diga quais faltaram.
- Não faça commit nem push. Ao terminar, informe a lista de arquivos gerados e o que deu certo ou errado em cada um.
