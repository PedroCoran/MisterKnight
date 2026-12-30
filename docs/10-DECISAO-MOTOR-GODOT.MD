# Decisão — motor: ficar no Godot

Data: 29/12/2026 · Status: aceita

## Contexto

Surgiu a ideia de abandonar o Godot e migrar para engine/linguagem própria
("maior liberdade de programação"). Avaliação com números: o projeto já tem
~5.5k linhas de GDScript (40 arquivos), 18 cenas, co-op ENet com RPCs/
synchronizers, saves testados (smoke verde) e o editor de salas @tool —
tudo funcionando. Reescrever para uma engine própria custaria meses de
trabalho solo só para voltar à paridade, estacionando o jogo no processo.
As dores reais até aqui (chave de gravidade no project.godot, nametag,
barra de HP, posicionamento de portas) eram de configuração/design/fluxo —
nenhuma era limitação do engine.

## Decisão

Ficar no Godot 4.8. A liberdade se amplia DENTRO do motor, nesta ordem:

1. **GDScript** — estado atual; 100% da lógica do jogo já é código próprio.
2. **Plugins @tool** — ferramentas sob medida (o editor de salas crafted é o
   primeiro exemplo; `addons/room_editor/`).
3. **Shaders** — efeitos visuais personalizados sem tocar no motor.
4. **C# (.NET) ou GDExtension (C++/Rust)** — para sistemas novos que
   pedirem linguagem/performage diferentes.
5. **Fork do motor (MIT)** — apenas se o engine em si se tornar teto real;
   o jogo permanece.

Não reescrever a engine; não embutir nova linguagem de scripting por ora.
Se surgir vontade de aprender construção de engine/linguagem, fazer como
projeto paralelo separado, sem colocar o jogo em risco.

## Consequências

- Foco em conteúdo e game feel (salas, encontros, tuning, level design) —
  onde a qualidade do jogo nasce.
- Ideias de "reescrever do zero" passam pelo teste de custo: meses de
  trabalho vs. benefício real sobre o jogo.