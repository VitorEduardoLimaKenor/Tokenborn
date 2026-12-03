Gere imagens para o jogo educativo "Tokenborn" usando sua ferramenta de geração de imagens (Gemini). Não escreva código e não edite nenhum arquivo do repositório além dos que criar em art_src/generated/.

## Objetivo
A chefe Spamhydra muda de arte conforme o número de cabeças na batalha (de 1 a 5). Preciso de CINCO versões da MESMA criatura, idênticas em tudo menos no número de pescoços/cabeças.

## Referência obrigatória
- art_src/generated/spamhydra.png — a Spamhydra já aprovada (5 cabeças). Abra com read_file e passe como imagem de referência em TODAS as gerações. Use-a como base: mesmo corpo massivo de lixo de dados (papéis, envelopes, cartões perfurados rasgados, cabos, sucata), mesmas cores, mesmas rachaduras de glitch MAGENTA (#ff3d8b), mesma pose, mesmo ângulo (virada para a ESQUERDA), mesmo tamanho e enquadramento, mesma pintura digital 2D feita à mão com pinceladas visíveis e contornos escuros.
- art_src/generated/spamhydra_head.png — o desenho das cabeças (envelopes amassados, selos de cera, olhos e boca brilhando magenta).

## Imagens (quadrado 1:1, mínimo 1024 px, criatura inteira centralizada com margem, FUNDO LISO CINZA-CLARO uniforme #d0d0d0, sem chão, sem sombra projetada, sem cenário, sem texto)
1. spamhydra_1.png — a MESMA Spamhydra com UMA ÚNICA cabeça/pescoço; no lugar dos outros pescoços, tocos queimados e cauterizados com brasas ciano (limpos pela Limpeza de Dados). Parece enfraquecida.
2. spamhydra_2.png — a mesma, com DUAS cabeças e três tocos queimados.
3. spamhydra_3.png — a mesma, com TRÊS cabeças e dois tocos queimados. (É como a luta começa.)
4. spamhydra_4.png — a mesma, com QUATRO cabeças e um toco queimado.
5. spamhydra_5.png — a mesma, com CINCO cabeças, todas inteiras, a mais ameaçadora (pode ser a própria referência retocada só para ficar consistente com as outras).

Os pescoços devem sair do corpo nos MESMOS lugares em todas as versões (um pescoço que existe na versão 2 existe também na 3, 4 e 5), para que a troca de arte na batalha pareça a mesma criatura ganhando ou perdendo cabeças.

## Entrega
- Gere na ordem 3, 1, 2, 4, 5. Salve em PNG em art_src/generated/ com exatamente esses nomes.
- Anote em art_src/generated/LEIAME-hydra.md (arquivo novo) uma tabela: arquivo, prompt exato usado, observações.
- Se uma imagem sair errada (número de cabeças diferente do pedido, criatura diferente da referência, virada para a direita, cenário, texto, 3D ou pixel art), gere de novo, no máximo 2 tentativas extras.
- Se o serviço de imagem der erro 3 vezes seguidas, pare e diga qual foi o erro.
- Não faça commit nem push. Ao terminar, informe os arquivos gerados e o que deu certo ou errado em cada um.
