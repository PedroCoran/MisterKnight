#!/usr/bin/env python3
"""Gera o world_map.json gigante e detalhado do MisterKnight.

12 zonas, ~130 salas, ~200 conexões. Cada sala tem design único:
  id, name, short, x, y, type, zone, kind, difficulty, has_enemy,
  has_checkpoint, layout, enemy, boss, description
"""

import json
import random

random.seed(0x4D4B4E47)  # "MKBG" — mapa sempre igual

# ---------------------------------------------------------------------------
# Zonas: (nome_chave, nome_exibido, descricao)
# ---------------------------------------------------------------------------
ZONES = [
    ("Refúgio", "Refúgio", "O ponto de partida. Lanterna acesa, vigias descansando."),
    ("Bosque dos Sinos", "Bosque dos Sinos", "Floresta de árvores antigas. Sinos de vento guardam segredos. Tutorial."),
    ("Minas de Vidro", "Minas de Vidro", "Cristais espessos refletem a luz. Passagens estreitas e lâminas penduradas."),
    ("Forja Soterrada", "Forja Soterrada", "Fornos ardentes, engrenagens de ferro e metal derramado."),
    ("Cidadela Afogada", "Cidadela Afogada", "Ruínas submersas. Corridas de água, comportas e salões alagados."),
    ("Arquivo das Máscaras", "Arquivo das Máscaras", "Biblioteca de sombras. Máscaras antigas olham de todas as paredes."),
    ("Observatório Partido", "Observatório Partido", "Estrelas visíveis pelo teto quebrado. Pêndulos e planetários."),
    ("Santuário do Eclipse", "Santuário do Eclipse", "O local final. Luz se apaga. O véu entre mundos está fino."),
    ("Catedral dos Espelhos", "Catedral dos Espelhos", "Salões de reflexão. Nada é o que parece."),
    ("Jardim das Espiras", "Jardim das Espiras", "Jardim vertical em espiral. Flores de pedra e torres."),
    ("Necrópole dos Relógios", "Necrópole dos Relógios", "Engrenagens gigantes medem o tempo dos mortos."),
    ("Abismo dos Sussurros", "Abismo dos Sussurros", "Vazio puro. Sussurros ecoam sem fonte."),
]

# Cores por zona (sincronizado com WorldState.zone_color)
ZONE_COLORS = {
    "Refúgio": "#d9c18b",
    "Bosque dos Sinos": "#9cc6a8",
    "Minas de Vidro": "#b0c0d0",
    "Forja Soterrada": "#d5ad79",
    "Cidadela Afogada": "#91c3dc",
    "Arquivo das Máscaras": "#c0a9df",
    "Observatório Partido": "#b7b8ec",
    "Santuário do Eclipse": "#d99c91",
    "Catedral dos Espelhos": "#e8a8d4",
    "Jardim das Espiras": "#a8d4a8",
    "Necrópole dos Relógios": "#d4c8a8",
    "Abismo dos Sussurros": "#6e6e8e",
}

# Inimigos comuns por zona
ZONE_ENEMIES = {
    "Refúgio": ["grunt"],
    "Bosque dos Sinos": ["grunt", "sentinela"],
    "Minas de Vidro": ["grunt", "sentinela", "glass_shard"],
    "Forja Soterrada": ["sentinela", "ember_knight", "glass_shard"],
    "Cidadela Afogada": ["drowned_guard", "sentinela", "water_wraith"],
    "Arquivo das Máscaras": ["mask_stalker", "shadow_mimic", "grunt"],
    "Observatório Partido": ["star_watcher", "sentinela", "void_echo"],
    "Santuário do Eclipse": ["eclipse_knight", "void_echo", "mask_stalker"],
    "Catedral dos Espelhos": ["mirror_shard", "reflection_knight", "sentinela"],
    "Jardim das Espiras": ["thorn_sentinel", "pollen_wisp", "grunt"],
    "Necrópole dos Relógios": ["gear_golem", "pendulum_knight", "sentinela"],
    "Abismo dos Sussurros": ["whisper_shade", "void_echo", "eclipse_knight"],
}

# ---------------------------------------------------------------------------
# Armazenamento
# ---------------------------------------------------------------------------
rooms = []      # lista de dicionários de sala
edges = []      # lista de {from, to, kind}
_ids = {}       # nome_variavel -> id da sala (para referências entre zonas)
room_counter = 0


def new_id(zone_key):
    global room_counter
    room_counter += 1
    if zone_key == "Refúgio":
        return "HUB-%02d" % room_counter
    # outras zonas: letra inicial maiúscula + número
    return "%s-%02d" % (zone_key[0].upper(), room_counter)


def add_room(zone_key, var_name, name, short, x, y, kind_key, boss=None, extra=""):
    """Cria uma sala e guarda seu id em _ids[var_name]. Retorna o id."""
    global room_counter
    kind_defs = {
        "Checkpoint": {"type": "checkpoint", "difficulty": 0, "has_enemy": False, "has_checkpoint": True, "layout": "checkpoint"},
        "Plataforma / tutorial": {"type": "room", "difficulty": 1, "has_enemy": False, "has_checkpoint": False, "layout": "platforming"},
        "Travessia": {"type": "room", "difficulty": 2, "has_enemy": False, "has_checkpoint": False, "layout": "traversal"},
        "Travessia de risco": {"type": "room", "difficulty": 3, "has_enemy": False, "has_checkpoint": False, "layout": "traversal_risk"},
        "Exploração / combate": {"type": "room", "difficulty": 3, "has_enemy": True, "has_checkpoint": False, "layout": "combat"},
        "Combate / ambiente": {"type": "room", "difficulty": 3, "has_enemy": True, "has_checkpoint": False, "layout": "combat_env"},
        "Exploração / água": {"type": "room", "difficulty": 3, "has_enemy": True, "has_checkpoint": False, "layout": "water"},
        "Exploração / stealth": {"type": "room", "difficulty": 3, "has_enemy": True, "has_checkpoint": False, "layout": "stealth"},
        "Puzzle P01": {"type": "puzzle", "difficulty": 2, "has_enemy": False, "has_checkpoint": False, "layout": "puzzle"},
        "Puzzle P02": {"type": "puzzle", "difficulty": 3, "has_enemy": False, "has_checkpoint": False, "layout": "puzzle"},
        "Puzzle P03": {"type": "puzzle", "difficulty": 3, "has_enemy": False, "has_checkpoint": False, "layout": "puzzle"},
        "Puzzle P04": {"type": "puzzle", "difficulty": 4, "has_enemy": False, "has_checkpoint": False, "layout": "puzzle"},
        "Puzzle P05": {"type": "puzzle", "difficulty": 4, "has_enemy": False, "has_checkpoint": False, "layout": "puzzle"},
        "Puzzle P06": {"type": "puzzle", "difficulty": 4, "has_enemy": False, "has_checkpoint": False, "layout": "puzzle"},
        "Puzzle P07": {"type": "puzzle", "difficulty": 4, "has_enemy": False, "has_checkpoint": False, "layout": "puzzle"},
        "Puzzle P08": {"type": "puzzle", "difficulty": 4, "has_enemy": False, "has_checkpoint": False, "layout": "puzzle"},
        "Segredo S01": {"type": "secret", "difficulty": 2, "has_enemy": False, "has_checkpoint": False, "layout": "secret"},
        "Segredo S02": {"type": "secret", "difficulty": 3, "has_enemy": False, "has_checkpoint": False, "layout": "secret"},
        "Segredo S03": {"type": "secret", "difficulty": 3, "has_enemy": False, "has_checkpoint": False, "layout": "secret"},
        "Segredo S04": {"type": "secret", "difficulty": 4, "has_enemy": False, "has_checkpoint": False, "layout": "secret"},
        "Segredo S05": {"type": "secret", "difficulty": 4, "has_enemy": False, "has_checkpoint": False, "layout": "secret"},
        "Segredo extra": {"type": "secret", "difficulty": 5, "has_enemy": False, "has_checkpoint": False, "layout": "secret"},
        "Chefe B01": {"type": "boss", "difficulty": 6, "has_enemy": True, "has_checkpoint": False, "boss": "guardian_bell", "layout": "boss"},
        "Chefe B02": {"type": "boss", "difficulty": 7, "has_enemy": True, "has_checkpoint": False, "boss": "quartz_executioner", "layout": "boss"},
        "Chefe B03": {"type": "boss", "difficulty": 7, "has_enemy": True, "has_checkpoint": False, "boss": "master_crucible", "layout": "boss"},
        "Chefe B04": {"type": "boss", "difficulty": 7, "has_enemy": True, "has_checkpoint": False, "boss": "tide_lady", "layout": "boss"},
        "Chefe B05": {"type": "boss", "difficulty": 8, "has_enemy": True, "has_checkpoint": False, "boss": "mask_judge", "layout": "boss"},
        "Chefe B06": {"type": "boss", "difficulty": 8, "has_enemy": True, "has_checkpoint": False, "boss": "regent_eclipse", "layout": "boss"},
        "Chefe B07": {"type": "boss", "difficulty": 8, "has_enemy": True, "has_checkpoint": False, "boss": "mirror_ego", "layout": "boss"},
        "Chefe B08": {"type": "boss", "difficulty": 8, "has_enemy": True, "has_checkpoint": False, "boss": "spire_guardian", "layout": "boss"},
        "Chefe B09": {"type": "boss", "difficulty": 9, "has_enemy": True, "has_checkpoint": False, "boss": "eternal_clockmaker", "layout": "boss"},
        "Confronto final": {"type": "boss", "difficulty": 10, "has_enemy": True, "has_checkpoint": False, "boss": "veil_final", "layout": "boss"},
        "Portão final": {"type": "gate", "difficulty": 5, "has_enemy": False, "has_checkpoint": False, "layout": "gate"},
    }
    kd = kind_defs[kind_key]
    rid = new_id(zone_key)
    _ids[var_name] = rid
    enemy = None
    if kd["has_enemy"] and not boss:
        enemy = random.choice(ZONE_ENEMIES.get(zone_key, ["grunt"]))
    rooms.append({
        "id": rid,
        "name": name,
        "short": short,
        "x": x,
        "y": y,
        "type": kd["type"],
        "zone": zone_key,
        "kind": kind_key,
        "difficulty": kd["difficulty"],
        "has_enemy": kd["has_enemy"],
        "has_checkpoint": kd["has_checkpoint"],
        "layout": kd["layout"],
        "enemy": enemy,
        "boss": boss,
        "description": extra,
    })
    return rid


def add_edge(frm_var, to_var, kind):
    edges.append({"from": _ids[frm_var], "to": _ids[to_var], "kind": kind})


# ===========================================================================
# ZONA 1: Refúgio
# ===========================================================================
z = "Refúgio"
HUB_01 = add_room(z, "HUB_01", "Refúgio da Lanterna", "Lanterna", 760, 505, "Checkpoint", extra="Início da jornada. Lanterna acesa, vigias descansam.")
HUB_02 = add_room(z, "HUB_02", "Pátio das Duas Trilhas", "Duas Trilhas", 625, 445, "Travessia", extra="Dois caminhos se abrem: floresta ou minas.")
HUB_03 = add_room(z, "HUB_03", "Jardim das Lâmpadas", "Lâmpadas", 490, 380, "Checkpoint", extra="Lâmpadas antigas ainda queimam sem óleo visível.")
HUB_04 = add_room(z, "HUB_04", "Cripta dos Fundadores", "Fundadores", 360, 320, "Segredo S01", extra="Estátuas de cavaleiros esquecidos guardam a entrada.")
HUB_05 = add_room(z, "HUB_05", "Escadaria do Eco", "Eco", 700, 330, "Plataforma / tutorial", extra="Degraus de pedra ecoam cada passo. Primeiro pulo.")
add_edge("HUB_01", "HUB_02", "open")
add_edge("HUB_02", "HUB_03", "open")
add_edge("HUB_03", "HUB_04", "secret")
add_edge("HUB_02", "HUB_05", "open")

# ===========================================================================
# ZONA 2: Bosque dos Sinos
# ===========================================================================
z = "Bosque dos Sinos"
F_01 = add_room(z, "F_01", "Trilha das Raízes", "Raízes", 185, 220, "Plataforma / tutorial", extra="Raízes gigantes formam plataformas naturais.")
F_02 = add_room(z, "F_02", "Clareira dos Sinos", "Clareira", 365, 175, "Puzzle P01", extra="Sinos de vento tocam sozinhos quando o vento passa.")
F_03 = add_room(z, "F_03", "Passarela Suspensa", "Passarela", 495, 275, "Travessia", extra="Ponte de corda sobre um desfiladeiro de neblina.")
F_B1 = add_room(z, "F_B1", "Campanário Oco", "Guardião do Sino", 315, 315, "Chefe B01", boss="guardian_bell", extra="O sino não toca há séculos. Algo guarda o campanário.")
F_S1 = add_room(z, "F_S1", "Ninho das Lanternas", "Ninho secreto", 105, 330, "Segredo S01", extra="Lanterna pendurada em cada galho. Luz que não apaga.")
F_CP = add_room(z, "F_CP", "Raiz do Retorno", "Checkpoint", 510, 360, "Checkpoint", extra="Uma raiz enorme curva para cima como um braço de pedra.")
F_04 = add_room(z, "F_04", "Bosque Sombrio", "Sombrio", 255, 145, "Exploração / combate", extra="Árvores retorcidas. Grunts espreitam entre os troncos.")
F_05 = add_room(z, "F_05", "Ponte dos Sinos", "Ponte dos Sinos", 410, 210, "Travessia", extra="Sinos antigos pendem da ponte. Cada passo faz um tocar.")
add_edge("HUB_02", "F_01", "open")
add_edge("F_01", "F_02", "open")
add_edge("F_02", "F_03", "open")
add_edge("F_03", "F_B1", "locked")
add_edge("F_03", "F_CP", "open")
add_edge("F_02", "F_S1", "secret")
add_edge("F_CP", "F_B1", "open")
add_edge("F_B1", "HUB_01", "secondary")
add_edge("F_01", "F_04", "open")
add_edge("F_04", "F_05", "open")
add_edge("F_05", "F_CP", "open")

# ===========================================================================
# ZONA 3: Minas de Vidro
# ===========================================================================
z = "Minas de Vidro"
M_01 = add_room(z, "M_01", "Galeria de Quartzo", "Quartzo", 160, 555, "Exploração / combate", extra="Paredes de quartzo translúcido refletem o cavaleiro.")
M_02 = add_room(z, "M_02", "Câmara dos Contrapesos", "Contrapesos", 345, 520, "Puzzle P02", extra="Pedras gigantes equilibradas em alavancas de ferro.")
M_03 = add_room(z, "M_03", "Poço das Lâminas", "Poço", 430, 650, "Travessia de risco", extra="Lâminas de vidro pendem do teto. Não encoste.")
M_B1 = add_room(z, "M_B1", "Câmara do Carrasco", "Carrasco de Quartzo", 235, 710, "Chefe B02", boss="quartz_executioner", extra="O carrasco usa uma lâmina de quartzo que reflete golpes.")
M_S1 = add_room(z, "M_S1", "Veio Opalino", "Veio secreto", 85, 690, "Segredo S02", extra="Opala brilha sozinha no escuro. Pedra que guarda memórias.")
M_CP = add_room(z, "M_CP", "Elevador Quebrado", "Checkpoint", 465, 460, "Checkpoint", extra="Elevador de ferro preso no meio do poço. Ainda funciona.")
M_04 = add_room(z, "M_04", "Catedral de Cristal", "Cristal", 520, 590, "Exploração / combate", extra="Cristais gigantes formam uma câmara sagrada de luz.")
M_05 = add_room(z, "M_05", "Galeria dos Espelhos", "Espelhos", 280, 480, "Puzzle P03", extra="Espelhos de vidro mostram versões distorcidas do jogador.")
add_edge("HUB_02", "M_01", "open")
add_edge("M_01", "M_02", "open")
add_edge("M_02", "M_03", "open")
add_edge("M_03", "M_B1", "open")
add_edge("M_01", "M_CP", "secondary")
add_edge("M_02", "M_S1", "secret")
add_edge("M_B1", "M_CP", "secondary")
add_edge("M_01", "M_04", "open")
add_edge("M_04", "M_05", "open")
add_edge("M_05", "M_CP", "open")

# ===========================================================================
# ZONA 4: Forja Soterrada
# ===========================================================================
z = "Forja Soterrada"
A_01 = add_room(z, "A_01", "Galeria dos Foles", "Foles", 570, 810, "Combate / ambiente", extra="Foles antigos sopram ar quente constantemente.")
A_02 = add_room(z, "A_02", "Forno dos Três Foles", "Três Foles", 755, 785, "Puzzle P03", extra="Três fornos devem ser acesos na ordem certa.")
A_B1 = add_room(z, "A_B1", "Crisol do Mestre", "Mestre do Crisol", 420, 895, "Chefe B03", boss="master_crucible", extra="O mestre controla metal derramado com a mente.")
A_S1 = add_room(z, "A_S1", "Câmara do Metal Frio", "Segredo da Forja", 700, 965, "Segredo S03", extra="Metal que não esquenta nunca, mesmo ao lado do forno.")
A_CP = add_room(z, "A_CP", "Plataforma da Chaminé", "Checkpoint", 900, 945, "Checkpoint", extra="Chaminé alta que leva ao céu. Fumaça ainda sobe.")
A_03 = add_room(z, "A_03", "Fornalha do Abismo", "Abismo", 640, 850, "Combate / ambiente", extra="Lava visível abaixo da plataforma de pedra.")
A_04 = add_room(z, "A_04", "Galeria das Engrenagens", "Engrenagens", 800, 730, "Puzzle P04", extra="Engrenagens de ferro giram sozinhas. Sincronize-as.")
add_edge("M_B1", "A_01", "locked")
add_edge("A_01", "A_02", "open")
add_edge("A_02", "A_B1", "locked")
add_edge("A_02", "A_S1", "secret")
add_edge("A_B1", "A_CP", "open")
add_edge("A_01", "A_03", "open")
add_edge("A_03", "A_04", "open")
add_edge("A_04", "A_CP", "open")

# ===========================================================================
# ZONA 5: Cidadela Afogada
# ===========================================================================
z = "Cidadela Afogada"
C_01 = add_room(z, "C_01", "Aqueduto Invertido", "Aqueduto", 1060, 500, "Exploração / água", extra="Água sobe pelas paredes. Nade contra a corrente.")
C_02 = add_room(z, "C_02", "Cisterna das Quatro Comportas", "Quatro Comportas", 1245, 485, "Puzzle P04", extra="Quatro comportas controlam o nível da água.")
C_03 = add_room(z, "C_03", "Salão da Maré", "Dama das Correntes", 1160, 685, "Chefe B04", boss="tide_lady", extra="A sobe e desce. A Dama das Correntes comanda as marés.")
C_S1 = add_room(z, "C_S1", "Sacristia Submersa", "Sacristia secreta", 1395, 425, "Segredo S04", extra="Estátuas de pedra sob a água. O altar ainda acende velas.")
C_CP = add_room(z, "C_CP", "Ponte da Vigília", "Checkpoint", 1390, 635, "Checkpoint", extra="Ponte de pedra sobre águas agitadas. Guarda o caminho adiante.")
C_04 = add_room(z, "C_04", "Salão dos Corais", "Corais", 1130, 560, "Exploração / água", extra="Corais crescem nas ruínas da cidadela. Peixes de pedra nadam.")
C_05 = add_room(z, "C_05", "Galeria das Marés", "Marés", 1300, 450, "Travessia", extra="A maré sobe e desce. Plataformas aparecem e desaparecem.")
add_edge("A_CP", "C_01", "locked")
add_edge("HUB_01", "C_01", "locked")
add_edge("C_01", "C_02", "open")
add_edge("C_02", "C_03", "locked")
add_edge("C_02", "C_S1", "secret")
add_edge("C_03", "C_CP", "open")
add_edge("C_01", "C_04", "open")
add_edge("C_04", "C_05", "open")
add_edge("C_05", "C_CP", "open")

# ===========================================================================
# ZONA 6: Arquivo das Máscaras
# ===========================================================================
z = "Arquivo das Máscaras"
R_01 = add_room(z, "R_01", "Galeria dos Retratos", "Retratos", 1030, 870, "Exploração / stealth", extra="Retratos observam. Não seja visto pelos olhos pintados.")
R_02 = add_room(z, "R_02", "Corredor das Sombras", "Sombras", 1220, 865, "Puzzle P05", extra="Sombras se movem sozinhas. Entre na luz para avançar.")
R_03 = add_room(z, "R_03", "Galeria dos Ecos", "Ecos", 1380, 940, "Puzzle P06", extra="Cada passo gera um eco. Alguns ecos voltam como inimigos.")
R_B1 = add_room(z, "R_B1", "Tribunal das Máscaras", "Juiz sem Rosto", 1190, 1015, "Chefe B05", boss="mask_judge", extra="O Juiz usa máscaras que mudam seu ataque. Leia a máscara.")
R_S1 = add_room(z, "R_S1", "Depósito de Máscaras Vazias", "Depósito secreto", 995, 1000, "Segredo S05", extra="Máscaras sem rosto. Algumas ainda quentes.")
R_CP = add_room(z, "R_CP", "Arquivo de Registro", "Checkpoint", 1075, 770, "Checkpoint", extra="Livros antigos contam a história que ninguém lembra.")
R_04 = add_room(z, "R_04", "Salão dos Espelhos Quebrados", "Espelhos", 1150, 900, "Exploração / stealth", extra="Espelhos quebrados mostram fragmentos de outros lugares.")
R_05 = add_room(z, "R_05", "Galeria dos Silêncios", "Silêncios", 1280, 830, "Exploração / stealth", extra="Som não existe aqui. O próprio silêncio te ataca.")
add_edge("C_CP", "R_01", "locked")
add_edge("R_01", "R_02", "open")
add_edge("R_02", "R_03", "open")
add_edge("R_03", "R_B1", "locked")
add_edge("R_01", "R_CP", "secondary")
add_edge("R_02", "R_S1", "secret")
add_edge("R_B1", "R_CP", "secondary")
add_edge("R_01", "R_04", "open")
add_edge("R_04", "R_05", "open")
add_edge("R_05", "R_CP", "open")

# ===========================================================================
# ZONA 7: Observatório Partido
# ===========================================================================
z = "Observatório Partido"
O_01 = add_room(z, "O_01", "Ponte do Zênite", "Zênite", 1035, 205, "Travessia", extra="Ponte alta acima das nuvens. O céu é mais perto aqui.")
O_02 = add_room(z, "O_02", "Planetário dos Sete Selos", "Sete Selos", 1230, 170, "Puzzle P07", extra="Sete selos celestiais devem ser alinhados com as estrelas.")
O_03 = add_room(z, "O_03", "Sala do Meridiano", "Meridiano", 1380, 300, "Puzzle P08", extra="O meridiano marca o meio do mundo. Pêndulo no centro.")
O_B1 = add_room(z, "O_B1", "Cúpula do Regente", "Regente do Eclipse", 1210, 95, "Chefe B06", boss="regent_eclipse", extra="O Regente controla a luz das estrelas. A cúpula se abre para o vazio.")
O_S1 = add_room(z, "O_S1", "Mirante das Constelações", "Mirante secreto", 1430, 175, "Segredo extra", extra="Telescópio aponta para uma estrela que não existe no céu real.")
O_CP = add_room(z, "O_CP", "Pêndulo Parado", "Checkpoint", 965, 300, "Checkpoint", extra="Pêndulo de bronze para no centro da sala. O tempo parou.")
O_04 = add_room(z, "O_04", "Galeria dos Astros", "Astros", 1120, 240, "Exploração / combate", extra="Estrelas pintadas no teto caem como pedras quando tocadas.")
O_05 = add_room(z, "O_05", "Torre do Eclipse Parcial", "Eclipse Parcial", 1300, 120, "Travessia", extra="A sombra da lua cobre metade da torre. Suba para a luz.")
add_edge("R_B1", "O_01", "locked")
add_edge("O_01", "O_02", "open")
add_edge("O_02", "O_03", "open")
add_edge("O_03", "O_B1", "locked")
add_edge("O_01", "O_CP", "secondary")
add_edge("O_02", "O_S1", "secret")
add_edge("O_01", "O_04", "open")
add_edge("O_04", "O_05", "open")
add_edge("O_05", "O_CP", "open")

# ===========================================================================
# ZONA 8: Santuário do Eclipse (final)
# ===========================================================================
z = "Santuário do Eclipse"
E_01 = add_room(z, "E_01", "Portal do Eclipse", "Portal", 755, 970, "Portão final", extra="O portal só abre após todos os chefes serem derrotados.")
E_02 = add_room(z, "E_02", "Câmara do Véu", "Núcleo do Véu", 770, 1035, "Confronto final", boss="veil_final", extra="O véu entre mundos está rasgado. O confronto final acontece aqui.")
E_CP = add_room(z, "E_CP", "Altar do Último Retorno", "Último checkpoint", 625, 1030, "Checkpoint", extra="Altar de pedra negra. Último descanso antes do véu.")
E_03 = add_room(z, "E_03", "Salão das Sombras", "Sombras", 690, 990, "Exploração / combate", extra="Sombras têm vida própria. Elas imitam seus movimentos.")
E_04 = add_room(z, "E_04", "Catedral do Vazio", "Vazio", 560, 1060, "Travessia", extra="O chão é vazio. Plataformas flutuam no nada absoluto.")
add_edge("O_B1", "E_01", "locked")
add_edge("E_01", "E_CP", "open")
add_edge("E_CP", "E_02", "open")
add_edge("E_01", "E_03", "open")
add_edge("E_03", "E_04", "open")
add_edge("E_04", "E_CP", "open")

# ===========================================================================
# ZONA 9: Catedral dos Espelhos (NOVA)
# ===========================================================================
z = "Catedral dos Espelhos"
K_01 = add_room(z, "K_01", "Salão dos Refletos", "Refletos", 1520, 500, "Puzzle P05", extra="Espelhos refletem a sala. Encontre o reflexo verdadeiro.")
K_02 = add_room(z, "K_02", "Câmara da Simetria", "Simetria", 1650, 480, "Puzzle P06", extra="Tudo é simétrico. Quebre a simetria para avançar.")
K_B1 = add_room(z, "K_B1", "Espelho do Ego", "Espelho do Ego", 1580, 420, "Chefe B07", boss="mirror_ego", extra="O chefe é seu reflexo. Ele copia cada movimento seu.")
K_S1 = add_room(z, "K_S1", "Quarto dos Espelhos", "Espelhos", 1720, 460, "Segredo S04", extra="Espelhos infinitos. Você vê a si mesmo repetido para sempre.")
K_CP = add_room(z, "K_CP", "Altar da Reflexão", "Checkpoint", 1490, 540, "Checkpoint", extra="Espelho d'água no altar. Reflete não o corpo, mas a alma.")
K_03 = add_room(z, "K_03", "Galeria das Ilusões", "Ilusões", 1600, 460, "Exploração / combate", extra="Ilusões de espelho atacam. Acerte o real.")
add_edge("R_CP", "K_01", "locked")
add_edge("K_01", "K_02", "open")
add_edge("K_02", "K_B1", "locked")
add_edge("K_02", "K_S1", "secret")
add_edge("K_B1", "K_CP", "open")
add_edge("K_01", "K_03", "open")
add_edge("K_03", "K_CP", "open")

# ===========================================================================
# ZONA 10: Jardim das Espiras (NOVA)
# ===========================================================================
z = "Jardim das Espiras"
J_01 = add_room(z, "J_01", "Terraço das Flores", "Flores", 140, 180, "Plataforma / tutorial", extra="Flores de pedra em terraços suspensos. Primeiro pulo vertical.")
J_02 = add_room(z, "J_02", "Jardim Vertical", "Vertical", 320, 150, "Travessia", extra="Suba pelas espiras do jardim. O vento empurra para os lados.")
J_B1 = add_room(z, "J_B1", "Guardião das Espiras", "Guardião das Espiras", 250, 220, "Chefe B08", boss="spire_guardian", extra="O guardião vive no topo da espiral mais alta.")
J_S1 = add_room(z, "J_S1", "Estufa Secreta", "Estufa", 60, 200, "Segredo S02", extra="Plantas que florescem na escuridão. Luz que vem de dentro.")
J_CP = add_room(z, "J_CP", "Mirante do Jardim", "Checkpoint", 380, 110, "Checkpoint", extra="Mirante com vista para todo o jardim em espiral.")
J_03 = add_room(z, "J_03", "Salão do Néctar", "Néctar", 300, 90, "Exploração / combate", extra="Néctar dourado escorre das paredes. Atrai insetos de pedra.")
J_04 = add_room(z, "J_04", "Torre das Flores", "Torre", 220, 60, "Travessia", extra="Torre coberta de flores. Suba até o topo onde o céu é mais azul.")
add_edge("K_CP", "J_01", "locked")
add_edge("J_01", "J_02", "open")
add_edge("J_02", "J_B1", "locked")
add_edge("J_02", "J_S1", "secret")
add_edge("J_B1", "J_CP", "open")
add_edge("J_01", "J_03", "open")
add_edge("J_03", "J_04", "open")
add_edge("J_04", "J_CP", "open")

# ===========================================================================
# ZONA 11: Necrópole dos Relógios (NOVA)
# ===========================================================================
z = "Necrópole dos Relógios"
N_01 = add_room(z, "N_01", "Salão dos Engrenagens", "Engrenagens", 1520, 820, "Exploração / combate", extra="Engrenagens do tamanho de casas giram lentamente.")
N_02 = add_room(z, "N_02", "Câmara do Relógio", "Relógio", 1650, 790, "Puzzle P07", extra="O relógio marca horas que não existem. Alinhe os ponteiros.")
N_B1 = add_room(z, "N_B1", "O Reloeiro Eterno", "Reloeiro Eterno", 1580, 730, "Chefe B09", boss="eternal_clockmaker", extra="O Reloeiro controla o tempo. A batalha acontece em câmera lenta.")
N_S1 = add_room(z, "N_S1", "Oficina do Tempo", "Oficina", 1720, 770, "Segredo S05", extra="Ferramentas de relojoaria flutuam no ar. O tempo para perto delas.")
N_CP = add_room(z, "N_CP", "Altar do Segundo", "Checkpoint", 1490, 850, "Checkpoint", extra="Um segundo de silêncio. O único lugar onde os relógios param.")
N_03 = add_room(z, "N_03", "Galeria dos Ponteiros", "Ponteiros", 1600, 750, "Exploração / combate", extra="Ponteiros de relógio gigantes apontam para todas as direções.")
N_04 = add_room(z, "N_04", "Salão do Relógio do Juízo", "Juízo", 1500, 700, "Travessia", extra="O relógio do juízo marca a hora final. Não deixe chegar a zero.")
add_edge("J_CP", "N_01", "locked")
add_edge("N_01", "N_02", "open")
add_edge("N_02", "N_B1", "locked")
add_edge("N_02", "N_S1", "secret")
add_edge("N_B1", "N_CP", "open")
add_edge("N_01", "N_03", "open")
add_edge("N_03", "N_04", "open")
add_edge("N_04", "N_CP", "open")

# ===========================================================================
# ZONA 12: Abismo dos Sussurros (NOVA)
# ===========================================================================
z = "Abismo dos Sussurros"
V_01 = add_room(z, "V_01", "Portal do Vazio", "Vazio", 755, 1100, "Portão final", extra="Portal para o nada. Só os mais fortes cruzam.")
V_02 = add_room(z, "V_02", "Câmara dos Sussurros", "Sussurros", 770, 1140, "Exploração / combate", extra="Sussurros sem fonte ecoam nas paredes de obsidiana.")
V_B1 = add_room(z, "V_B1", "O Abismo Falante", "Abismo Falante", 800, 1080, "Chefe B09", boss="void_whisper", extra="O Abismo fala. Ouça o que ele diz antes de lutar.")
V_S1 = add_room(z, "V_S1", "Templo do Silêncio", "Silêncio", 650, 1160, "Segredo extra", extra="Nenhum som entra aqui. Nem o seu coração bate.")
V_CP = add_room(z, "V_CP", "Beira do Abismo", "Checkpoint", 625, 1100, "Checkpoint", extra="A beira do abismo. Um passo e você cai no nada.")
V_03 = add_room(z, "V_03", "Salão do Vazio", "Vazio", 700, 1120, "Travessia", extra="Plataformas flutuam no vazio absoluto. Não há para onde olhar além delas.")
add_edge("N_CP", "V_01", "locked")
add_edge("V_01", "V_CP", "open")
add_edge("V_CP", "V_02", "open")
add_edge("V_02", "V_03", "open")
add_edge("V_03", "V_B1", "locked")
add_edge("V_01", "V_S1", "secret")

# ---------------------------------------------------------------------------
# Arestas de zona cruzada (bloqueadas, exigem chefes anteriores)
# ---------------------------------------------------------------------------
cross_edges = [
    ("M_B1", "A_01", "locked"),
    ("A_CP", "C_01", "locked"),
    ("C_CP", "R_01", "locked"),
    ("R_B1", "O_01", "locked"),
    ("O_B1", "E_01", "locked"),
    ("K_CP", "J_01", "locked"),
    ("J_CP", "N_01", "locked"),
    ("N_CP", "V_01", "locked"),
]
for frm, to, kind in cross_edges:
    if not any(e["from"] == _ids[frm] and e["to"] == _ids[to] for e in edges):
        edges.append({"from": _ids[frm], "to": _ids[to], "kind": kind})

# ---------------------------------------------------------------------------
# JSON final
# ---------------------------------------------------------------------------
world_map = {
    "zones": [z[0] for z in ZONES],
    "rooms": rooms,
    "edges": edges,
}

with open("data/world_map.json", "w", encoding="utf-8") as f:
    json.dump(world_map, f, ensure_ascii=False, indent=2)

print("Zonas:", len(ZONES))
print("Salas:", len(rooms))
print("Conexões:", len(edges))
print("Gerado com sucesso em data/world_map.json")
