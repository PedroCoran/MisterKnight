# Diagnóstico contínuo — mapa e primeira fase

Última atualização: 28/12/2026

Este documento acompanha a inspeção do jogo rodando e o polimento feito nesta
sessão. A ideia é preservar o contexto técnico mesmo se a automação da tela
for interrompida.

## Problemas observados na inspeção visual

| Problema | Evidência | Status |
|---|---|---|
| A câmera revelava áreas cinzas fora da sala ao seguir o jogador no piso | Na primeira fase, a área jogável terminava antes do limite inferior da janela | Corrigido nesta tarefa: clamp baseado no tamanho real da viewport |
| O objetivo da sala não ficava claro depois do fade do título | A sala mostrava plataformas, baú e moedas, mas nenhuma instrução contextual | Corrigido nesta tarefa: painel de objetivo por tipo de sala |
| Plataformas tinham pouca diferenciação visual | Vários trechos usavam o mesmo bloco de ruína sem leitura de borda | Em andamento: acabamento com trim de cor de zona; ainda precisa de variações de tiles |
| Salas de risco não comunicavam o perigo antes do contato | O layout existia no JSON, mas não havia armadilha visual reutilizável | Corrigido nesta tarefa: lâminas ambientais em `traversal_risk`, `combat_env` e `water` |
| A primeira fase era segura demais para ensinar o loop de ação | `HUB-01` é checkpoint e não tinha desafio além de navegação | Corrigido: tutorial curto no `HUB-01` com estações de ataque (Dummy), parry (Dummy telegrafado) e travessia (plataformas + moedas), cada uma com placa |

## Lacunas do projeto que continuam abertas

- A maior parte dos inimigos/bosses exclusivos descritos no mapa ainda não tem
  uma cena própria; quando a cena não existe, a sala usa `Dummy` com aviso.
- O mapa tem 82 salas e layouts distintos, mas ainda precisa de revisão manual
  sala a sala para validar ritmo, distância de salto e posição das saídas.
  — Sistema de salas crafted pronto (`data/crafted_rooms.json` + editor
  visual `design/editor.html` + guia `design/00-guia-level-design.md`).
  A fatia "Duas Trilhas" (HUB-02/B-06/M-14) foi LIMPA em 28/12 a pedido —
  recomeço do zero com salas criadas no editor; specs históricas em
  `design/01-fatia-duas-trilhas.md`. Moedas agora só vêm de inimigos
  mortos (drop) e baús — nunca soltas no level.
- Ainda faltam variações de tiles/sprites para evitar repetição entre zonas;
  as melhorias atuais reutilizam corretamente os assets já versionados.
- Não há teste automatizado de captura visual; a verificação de UI continua
  sendo feita com o jogo aberto e com smoke/integration tests headless.
- Falta fechar a progressão de habilidades (dash, parry avançado, habilidades
  de exploração) antes de balancear os desafios finais.

## Verificação planejada

1. Rodar smoke test e cenas de integração. — **Feito (28/12): `SMOKE TEST: OK`
   e `room.tscn` headless sem erros de script.**
2. Abrir novamente o jogo e confirmar que o piso não revela o exterior.
   — Pendente de conferência visual (o clamp por viewport elimina a causa;
   com viewport 1920×1080 e zoom 1 a câmera trava no centro da sala).
3. Validar visualmente uma sala de checkpoint, uma de travessia de risco e uma
   de combate ambiental. — Pendente de conferência visual.
4. Fazer revisão de qualidade do diff e registrar qualquer regressão aqui.
   — **Feito (28/12); resultados na seção abaixo.**

## Revisão de qualidade do diff — 28/12/2026

Achados da revisão das mudanças de câmera/trim/lâminas/painel de objetivo:

- `WARNING: 2 ObjectDB instances were leaked at exit` nos logs headless **é
  pré-existente** (também presente em logs anteriores à mudança) e é artefato do
  encerramento forçado (`--quit-after`), não uma regressão.
- `RoomChallenge`: o `@export label` ("PERIGO") era definido mas nunca desenhado.
  Corrigido: agora um `Label` visível aparece acima das lâminas.
- Colisões conferidas e corretas: as lâminas usam `collision_mask = 1`, que
  alcança o corpo do `Player` (layer padrão 1); o filtro `body is Player`
  exclui plataformas/dummies. O `Dummy` tem `Hurtbox` na layer 32 (alvo do
  `AttackHitbox` do player, mask 32) e `Hitbox` com mask 8 (encontra o
  `Hurtbox` do player, layer 8) — ataque e parry de treino funcionam.
- Dano das lâminas usa a convenção `take_damage(amount, source)`; como o
  `RoomChallenge` não tem `on_parried`, um parry no hazard só anula o dano
  (sem stagger) — aceitável para armadilha ambiental.
- Painel de objetivo: todas as 82 salas do `world_map.json` têm o campo
  `description`, então o texto nunca fica vazio; posição (48,148) fica abaixo
  da barra de vida (que termina em y≈103) e não sobrepõe o HUD.
- Tutorial do `HUB-01`: as estações ficam fora das zonas de colisão das portas
  (o hub só tem portas à esquerda — `HUB-02` open e `B-09` secondary — e à
  direita — `C-29` locked) e o dummy de ataque fica a 280px do spawn (600),
  além do alcance de 170px do dummy, para não agredir o jogador ao nascer.
- Pendência que continua em aberto: variações de tiles/sprites (o trim de cor
  de zona mitiga, mas não substitui arte própria por zona).
