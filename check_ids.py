#!/usr/bin/env python3
"""Confere referências cruzadas do projeto: falas, sons, músicas, itens, missões e objetivos.
Uso: python3 -I check_ids.py <pasta_do_projeto>"""
import os, re, sys

root = sys.argv[1]
src = {}
for r, _, fs in os.walk(os.path.join(root, "scripts")):
    for f in fs:
        if f.endswith(".gd"):
            p = os.path.join(r, f)
            src[os.path.relpath(p, root)] = open(p, encoding="utf-8").read()
allsrc = "\n".join(src.values())
errors = []

# --- falas
dlg = src["scripts/dialogue/dialogues.gd"]
dialogue_ids = set(re.findall(r'^\t"([a-z_0-9]+)": \[', dlg, re.M))
used = set(re.findall(r'(?:Spot\.say\([^,]+,\s*|Dialogues\.get_lines\(|_say\(|_talk\()"([a-z_0-9]+)"', allsrc))
npc = src["scripts/npc/npc.gd"]
used |= set(re.findall(r'"((?:dalva|hera|otavio|bento|cora|tobias|pip)_[a-z_]+)"', npc))
used |= set(re.findall(r'"(egg_[a-z_0-9]+|days_[a-z_]+|castelo_[a-z_]+)"', allsrc))
for u in sorted(used):
    if u not in dialogue_ids:
        errors.append(f"fala usada mas não definida: {u}")
for d in sorted(dialogue_ids):
    if d not in used and not d.startswith(("dalva_", "hera_", "otavio_", "bento_", "cora_", "tobias_", "pip_")):
        print(f"aviso: fala definida mas não usada: {d}")

# --- áudio
audio_dir = os.path.join(root, "assets", "audio")
files = set(os.listdir(audio_dir))
for s in set(re.findall(r'Audio\.sfx\("([a-z_0-9]+)"', allsrc)):
    if f"sfx_{s}.wav" not in files:
        errors.append(f"som não existe: sfx_{s}.wav")
for m in set(re.findall(r'play_music\("([a-z_0-9]+)"', allsrc)):
    if f"music_{m}.wav" not in files:
        errors.append(f"música não existe: music_{m}.wav")

# --- itens
items = src["scripts/data/items.gd"]
item_ids = set(re.findall(r'^\t"([a-z_0-9]+)": \{', items, re.M))
for i in set(re.findall(r'add_item\("([a-z_0-9]+)"', allsrc)) | set(re.findall(r'remove_item\("([a-z_0-9]+)"', allsrc)):
    if i not in item_ids:
        errors.append(f"item não definido: {i}")
for ing in re.findall(r'"item": "([a-z_0-9]+)"', allsrc):
    if ing not in item_ids:
        errors.append(f"item de ingrediente não definido: {ing}")

# --- missões e objetivos
qd = src["scripts/data/quest_data.gd"]
quests = {}
for m in re.finditer(r'^\t"([a-z_0-9]+)": \{(.*?)^\t\},', qd, re.M | re.S):
    quests[m.group(1)] = set(re.findall(r'"id": "([a-z_0-9]+)"', m.group(2)))
for q, o in re.findall(r'add_progress\("([a-z_0-9]+)",\s*"([a-z_0-9]+)"', allsrc):
    if q not in quests or o not in quests[q]:
        errors.append(f"objetivo inexistente: {q}.{o}")
for q, o in re.findall(r'objective_done\("([a-z_0-9]+)",\s*"([a-z_0-9]+)"', allsrc):
    if q not in quests or o not in quests[q]:
        errors.append(f"objetivo inexistente: {q}.{o}")
consts = dict(re.findall(r'const ([A-Z_]+) := "([a-z_0-9]+)"', src["scripts/autoload/quest_manager.gd"]))
for qc, o in re.findall(r'(?:add_progress|objective_done)\(Quests\.([A-Z_]+),\s*"([a-z_0-9]+)"', allsrc):
    q = consts.get(qc)
    if q is None or q not in quests or o not in quests[q]:
        errors.append(f"objetivo inexistente: Quests.{qc}.{o}")
for q in re.findall(r'Quests\.(?:start|is_active|is_done|state)\("([a-z_0-9]+)"', allsrc):
    if q not in quests:
        errors.append(f"missão inexistente: {q}")
for k in re.findall(r'"kill": "([a-z_0-9]+)"', qd):
    if k not in re.findall(r'^\t"([a-z_0-9]+)": \{', src["scripts/enemies/enemy.gd"], re.M):
        errors.append(f"kill sem inimigo: {k}")
for q in re.findall(r'"([a-z_0-9]+)"', re.search(r'const ORDER.*?\]', qd, re.S).group(0)):
    if q not in quests:
        errors.append(f"ORDER cita missão inexistente: {q}")

# --- etapas do guia
guide = src["scripts/data/quest_guide.gd"]
steps = re.findall(r'\{"id": "([a-z_]+)", "text"', guide)
cases = set(re.findall(r'^\t\t"([a-z_]+)":$', guide, re.M))
for s in steps:
    if s not in cases:
        errors.append(f"etapa do guia sem regra em step_done: {s}")

# --- ações de input
inp = src["scripts/autoload/input_setup.gd"]
for a in set(re.findall(r'is_action_pressed\("([a-z_]+)"', allsrc)) | set(re.findall(r'is_action_just_pressed\("([a-z_]+)"', allsrc)):
    if a.startswith("ui_"):
        continue
    if f'"{a}"' not in inp:
        errors.append(f"ação de input sem registro: {a}")

# --- contagens
print(f"falas: {len(dialogue_ids)}  itens: {len(item_ids)}  missões: {len(quests)}  etapas do guia: {len(steps)}")
for e in errors:
    print("ERRO", e)
print("Resumo:", len(errors), "erro(s)")
sys.exit(1 if errors else 0)
