# Diagnóstico contínuo — mapa e primeira fase

Última atualização: 26/12/2026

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
| A primeira fase era segura demais para ensinar o loop de ação | `HUB-01` é checkpoint e não tinha desafio além de navegação | Pendente: criar uma sequência tutorial curta com parry, ataque e travessia |

## Lacunas do projeto que continuam abertas

- A maior parte dos inimigos/bosses exclusivos descritos no mapa ainda não tem
  uma cena própria; quando a cena não existe, a sala usa `Dummy` com aviso.
- O mapa tem 82 salas e layouts distintos, mas ainda precisa de revisão manual
  sala a sala para validar ritmo, distância de salto e posição das saídas.
- Ainda faltam variações de tiles/sprites para evitar repetição entre zonas;
  as melhorias atuais reutilizam corretamente os assets já versionados.
- Não há teste automatizado de captura visual; a verificação de UI continua
  sendo feita com o jogo aberto e com smoke/integration tests headless.
- Falta fechar a progressão de habilidades (dash, parry avançado, habilidades
  de exploração) antes de balancear os desafios finais.

## Verificação planejada

1. Rodar smoke test e cenas de integração.
2. Abrir novamente o jogo e confirmar que o piso não revela o exterior.
3. Validar visualmente uma sala de checkpoint, uma de travessia de risco e uma
   de combate ambiental.
4. Fazer revisão de qualidade do diff e registrar qualquer regressão aqui.
