"""Cria um índice compacto da API do Godot 4.4 a partir do extension_api.json."""
import json, sys
src, dst = sys.argv[1], sys.argv[2]
api = json.load(open(src, encoding='utf-8'))
out = {"classes": {}, "builtins": {}, "utility": {}, "singletons": [s["name"] for s in api["singletons"]],
       "global_enum_values": [], "global_enum_names": []}

def margs(m):
    a = m.get("arguments", [])
    req = sum(1 for x in a if "default_value" not in x)
    return [req, len(a), bool(m.get("is_vararg", False))]

for c in api["classes"]:
    members = {}
    for m in c.get("methods", []):
        members[m["name"]] = {"k": "m", "a": margs(m), "virtual": bool(m.get("is_virtual", False))}
    for p in c.get("properties", []):
        members[p["name"]] = {"k": "p"}
    for s in c.get("signals", []):
        members[s["name"]] = {"k": "s"}
    for k in c.get("constants", []):
        members[k["name"]] = {"k": "c"}
    enums = []
    for e in c.get("enums", []):
        enums.append(e["name"])
        members[e["name"]] = {"k": "e"}
        for v in e["values"]:
            members[v["name"]] = {"k": "c"}
    out["classes"][c["name"]] = {"inherits": c.get("inherits"), "members": members}

for c in api["builtin_classes"]:
    members = {}
    for m in c.get("methods", []):
        members[m["name"]] = {"k": "m", "a": margs(m)}
    for p in c.get("members", []):
        members[p["name"]] = {"k": "p"}
    for k in c.get("constants", []):
        members[k["name"]] = {"k": "c"}
    for e in c.get("enums", []):
        members[e["name"]] = {"k": "e"}
        for v in e["values"]:
            members[v["name"]] = {"k": "c"}
    out["builtins"][c["name"]] = {"members": members}

for u in api["utility_functions"]:
    out["utility"][u["name"]] = margs(u)
for e in api["global_enums"]:
    out["global_enum_names"].append(e["name"])
    for v in e["values"]:
        out["global_enum_values"].append(v["name"])
json.dump(out, open(dst, "w"), ensure_ascii=False, separators=(",", ":"))
print("classes", len(out["classes"]), "builtins", len(out["builtins"]), "utility", len(out["utility"]))
