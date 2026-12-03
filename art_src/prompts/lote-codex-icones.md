Gere imagens para o jogo educativo "Tokenborn" usando a sua ferramenta de geração de imagens. Não escreva código e não edite nenhum arquivo do repositório além dos que criar em art_src/generated/.

## Estilo obrigatório
- Pintura digital 2D feita à mão, fantasia sombria, pinceladas visíveis, contornos escuros de tinta, névoa. NÃO pixel art, NÃO 3D, NÃO cartoon liso, NÃO ícone vetorial.
- Referências (abra e siga de perto): docs/arte-conceitual/exploracao.png (cidade: É A REFERÊNCIA PRINCIPAL de objetos e áreas: mesma câmera de cima em 3/4), art_src/areas/rio.png (área já aprovada: mesma escala e pinceladas), game/assets/sprites/objects/cart.png e crates.png (objetos já aprovados: mesmo acabamento).
- Toques digitais em CIANO (#3ff0e0). Corrupção em MAGENTA (#ff3d8b).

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

## A3) Objetos
Objeto inteiro e SOZINHO (sem mãos), perspectiva de cima em 3/4 como docs/arte-conceitual/exploracao.png, centralizado, FUNDO LISO CINZA-CLARO #d0d0d0, sem chão, sem sombra, sem texto, quadrado 1:1, mínimo 1024 px.
4. lever.png — alavanca antiga de ferro e madeira presa numa base de pedra, com engrenagens pequenas, braço para a ESQUERDA.
5. lever_on.png — a MESMA alavanca, braço para a DIREITA e engrenagens com brilho ciano.
6. lost_card.png — um único cartão perfurado de papel antigo, pequeno, caído no chão, amarelado, furinhos visíveis, leve brilho ciano nas bordas.

## Entrega
- Ordem: 15, 16, 17, 18, 19, 20, 21, 22, 4, 5, 6.
- Salve em PNG em art_src/generated/ com exatamente esses nomes (não apague nem edite outros arquivos; outro agente trabalha na mesma pasta ao mesmo tempo).
- Anote em art_src/generated/LEIAME-codex.md uma tabela: arquivo, prompt usado, observações.
- Se a geração de imagens não estiver disponível para você, diga isso claramente e pare.
- Não faça commit nem push. Ao terminar, liste os arquivos gerados.
