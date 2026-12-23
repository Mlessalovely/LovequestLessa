#!/usr/bin/env python3
"""Verificador estático do projeto Love Quest (GDScript 4.4).

Não substitui rodar o jogo no Godot. Ele confere:
  - caminhos res:// existentes;
  - classes, métodos, propriedades, sinais e constantes (projeto e API oficial do Godot 4.4);
  - quantidade de argumentos em chamadas;
  - membros que redeclaram algo já existente no Godot;
  - tipos usados em anotações;
  - ações de entrada, grupos e funções ligadas a sinais;
  - armadilhas conhecidas de inferência de tipo (":=" com Variant).
Uso: python3 -I check_project.py <pasta_do_projeto>
"""
import glob
import json
import os
import re
import sys

PROJ = os.path.abspath(sys.argv[1])
HERE = os.path.dirname(os.path.abspath(__file__))
IDX = json.load(open(os.path.join(HERE, "godot_api_index.json"), encoding="utf-8"))
B, BI, UT = IDX["classes"], IDX["builtins"], IDX["utility"]
SINGLETONS = set(IDX["singletons"])
GENUMS = set(IDX["global_enum_names"])

errors, warns = [], []


def err(f, n, msg):
    errors.append(f"ERRO  {os.path.relpath(f, PROJ)}:{n}: {msg}")


def warn(f, n, msg):
    warns.append(f"AVISO {os.path.relpath(f, PROJ)}:{n}: {msg}")


KEYWORDS = {"if", "elif", "while", "for", "match", "return", "and", "or", "not", "in", "await", "assert",
            "func", "signal", "super", "class", "var", "const", "static", "enum", "else", "is", "as",
            "preload", "load", "range", "len", "print", "str", "int", "float", "bool", "char", "typeof",
            "push_warning", "push_error", "print_debug", "get_stack", "is_instance_of", "convert",
            "inst_to_dict", "dict_to_inst", "type_exists", "weakref", "load_threaded_request"}

# ---------------------------------------------------------------- leitura

SRC = {}
for p in sorted(glob.glob(PROJ + "/**/*.gd", recursive=True)):
    SRC[p] = open(p, encoding="utf-8").read().split("\n")


def clean(line):
    """Remove strings e comentários de uma linha (mantém aspas vazias)."""
    out, i, q = [], 0, None
    while i < len(line):
        c = line[i]
        if q:
            if c == "\\":
                i += 2
                continue
            if c == q:
                q = None
                out.append(c)
            i += 1
            continue
        if c in "\"'":
            q = c
            out.append(c)
            i += 1
            continue
        if c == "#":
            break
        out.append(c)
        i += 1
    return "".join(out)


def split_args(s):
    args, depth, cur = [], 0, ""
    for ch in s:
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        if ch == "," and depth == 0:
            args.append(cur)
            cur = ""
        else:
            cur += ch
    if cur.strip():
        args.append(cur)
    return [a for a in args if a.strip()]


def sig_arity(params):
    ps = split_args(params)
    req = sum(1 for p in ps if "=" not in p)
    return [req, len(ps), False]


class PClass:
    def __init__(self, path):
        self.path = path
        self.name = None
        self.extends = None
        self.members = {}
        self.enums = {}
        self.vartypes = {}


PC = {}        # path -> PClass
BYNAME = {}    # class_name/autoload -> PClass

for path, lines in SRC.items():
    pc = PClass(path)
    for n, raw in enumerate(lines, 1):
        ln = clean(raw)
        m = re.match(r"class_name\s+(\w+)", ln)
        if m:
            pc.name = m.group(1)
        m = re.match(r"extends\s+(\w+)", ln)
        if m and pc.extends is None:
            pc.extends = m.group(1)
        m = re.match(r"(?:static\s+)?func\s+(\w+)\s*\((.*)\)", ln)
        if m:
            pc.members[m.group(1)] = {"k": "m", "a": sig_arity(m.group(2)), "line": n}
        m = re.match(r"(?:@\w+(?:\([^)]*\))?\s+)*(?:static\s+)?(?:var|const)\s+(\w+)", ln)
        if m:
            pc.members[m.group(1)] = {"k": "p", "line": n}
        m = re.match(r"signal\s+(\w+)", ln)
        if m:
            pc.members[m.group(1)] = {"k": "s", "line": n}
        m = re.match(r"enum\s+(\w+)\s*\{([^}]*)\}", ln)
        if m:
            vals = [v.strip().split("=")[0].strip() for v in m.group(2).split(",") if v.strip()]
            pc.enums[m.group(1)] = vals
            pc.members[m.group(1)] = {"k": "e", "line": n}
    PC[path] = pc
    if pc.name:
        BYNAME[pc.name] = pc

# autoloads
proj_text = open(os.path.join(PROJ, "project.godot"), encoding="utf-8").read()
AUTOLOADS = {}
sec = re.search(r"\[autoload\]\s*(.*?)(?:\n\[|\Z)", proj_text, re.S)
if sec:
    for m in re.finditer(r'^(\w+)="\*?res://([^"]+)"', sec.group(1), re.M):
        AUTOLOADS[m.group(1)] = os.path.join(PROJ, m.group(2))
for name, path in AUTOLOADS.items():
    if path not in PC:
        err(os.path.join(PROJ, "project.godot"), 0, f"autoload {name} aponta para arquivo inexistente: {path}")
    else:
        BYNAME[name] = PC[path]


# ----------------------------------------------------------- consulta de tipos

def builtin_chain(cls):
    while cls:
        yield cls
        cls = B.get(cls, {}).get("inherits")


def lookup(tname, member):
    """Retorna (info|None, conhecido:bool)."""
    if tname in BYNAME:
        pc = BYNAME[tname]
        seen = 0
        while pc and seen < 20:
            if member in pc.members:
                return pc.members[member], True
            ext = pc.extends
            if ext in BYNAME:
                pc = BYNAME[ext]
            else:
                for c in builtin_chain(ext):
                    if member in B.get(c, {}).get("members", {}):
                        return B[c]["members"][member], True
                return None, ext in B or ext is None
            seen += 1
        return None, True
    if tname in B:
        for c in builtin_chain(tname):
            if member in B[c]["members"]:
                return B[c]["members"][member], True
        return None, True
    if tname in BI:
        if member in BI[tname]["members"]:
            return BI[tname]["members"][member], True
        return None, True
    return None, False


def subclass_with(tname, member):
    for cname, cdef in B.items():
        if cname != tname and tname in builtin_chain(cname) and member in cdef["members"]:
            return cname
    for pc2 in PC.values():
        if pc2.name and pc2.name != tname and tname in [x.name for x in project_chain(pc2)] and member in pc2.members:
            return pc2.name
    return None


def known_type(t):
    return t in BYNAME or t in B or t in BI or t in GENUMS or t in ("Variant", "void")


def base_builtin_chain(pc):
    ext = pc.extends
    guard = 0
    while ext in BYNAME and guard < 20:
        ext = BYNAME[ext].extends
        guard += 1
    return ext


def project_chain(pc):
    out, guard = [], 0
    while pc and guard < 20:
        out.append(pc)
        pc = BYNAME.get(pc.extends)
        guard += 1
    return out


def check_arity(f, n, label, info, nargs):
    a = info.get("a")
    if not a or info.get("k") != "m":
        return
    req, tot = a[0], a[1]
    vararg = a[2] if len(a) > 2 else False
    if nargs < req or (not vararg and nargs > tot):
        err(f, n, f"{label}: {nargs} argumento(s), esperado {req}" + (f" a {tot}" if tot != req else ""))


# ----------------------------------------------------------- verificação por arquivo

ACTIONS = {"ui_accept", "ui_cancel", "ui_select", "ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev"}
ins = os.path.join(PROJ, "scripts/autoload/input_setup.gd")
if ins in SRC:
    for raw in SRC[ins]:
        for m in re.finditer(r'_(?:key|mouse)\("(\w+)"', raw):
            ACTIONS.add(m.group(1))

groups_added, groups_used = set(), []

TRAPS = [
    (re.compile(r":=\s*.*\.get\("), "':=' com .get() devolve Variant; use tipo explícito"),
    (re.compile(r":=\s*(?:.*[^\w.])?(max|min|abs|clamp|lerp|floor|ceil|round|sign|snapped|wrap)\("),
     "':=' com função genérica devolve Variant; use maxf/minf/absf/clampf/lerpf/floorf/...)"),
    (re.compile(r":=\s*.*\.(pick_random|front|back|pop_back|pop_front|min|max)\(\)"), "':=' com método que devolve Variant"),
    (re.compile(r":=\s*null\b"), "':=' com null não infere tipo"),
    (re.compile(r":=\s*[A-Za-z_][\w.]*\[[^\]]+\]\s*$"), "':=' com acesso por índice (Variant); use tipo explícito"),
]

TYPE_RX = [
    re.compile(r"(?:var|const)\s+\w+\s*:\s*([A-Z]\w*)"),
    re.compile(r"[(,]\s*\w+\s*:\s*([A-Z]\w*)"),
    re.compile(r"->\s*([A-Z]\w*)"),
    re.compile(r"\bas\s+([A-Z]\w*)"),
    re.compile(r"\bis\s+([A-Z]\w*)"),
]

for path, lines in SRC.items():
    pc = PC[path]
    chain = project_chain(pc)
    file_types = {}
    local_types = {}
    in_func = False
    local_enum_names = set(pc.enums)

    # redeclaração de membros do Godot / de ancestrais do projeto
    base = base_builtin_chain(pc)
    for mname, info in pc.members.items():
        if mname.startswith("_"):
            continue
        for anc in chain[1:]:
            if mname in anc.members and info["k"] != "m":
                err(path, info["line"], f"membro '{mname}' já existe em {anc.name or anc.path}")
        for c in builtin_chain(base):
            bm = B.get(c, {}).get("members", {}).get(mname)
            if bm and not (info["k"] == "m" and bm["k"] == "m"):
                err(path, info["line"], f"membro '{mname}' conflita com {c}.{mname} do Godot")
            if bm and info["k"] == "m" and bm["k"] == "m" and not bm.get("virtual"):
                warn(path, info["line"], f"função '{mname}' sobrescreve método {c}.{mname} do Godot")

    # tipos de variáveis de nível de arquivo
    for n, raw in enumerate(lines, 1):
        ln = clean(raw)
        if not ln or ln[0] in " \t":
            continue
        m = re.match(r"(?:@\w+\s+)*(?:static\s+)?var\s+(\w+)\s*:\s*([A-Z]\w*)", ln)
        if m and known_type(m.group(2)):
            file_types[m.group(1)] = m.group(2)
        m = re.match(r"(?:@\w+\s+)*(?:static\s+)?var\s+(\w+)\s*:?=\s*([A-Z]\w*)\.new\(", ln)
        if m and known_type(m.group(2)):
            file_types[m.group(1)] = m.group(2)

    for n, raw in enumerate(lines, 1):
        ln = clean(raw)
        stripped = ln.strip()
        if not stripped:
            continue

        # escopo de função
        fm = re.match(r"(?:static\s+)?func\s+\w+\s*\((.*?)\)\s*(?:->\s*\S+)?\s*:", ln)
        if fm and not ln.startswith((" ", "\t")):
            local_types = {}
            for p in split_args(fm.group(1)):
                pm = re.match(r"\s*(\w+)\s*:\s*([A-Z]\w*)", p)
                if pm and known_type(pm.group(2)):
                    local_types[pm.group(1)] = pm.group(2)
            in_func = True
        for lm in re.finditer(r"\bvar\s+(\w+)\s*:\s*([A-Z]\w*)", ln):
            if known_type(lm.group(2)):
                local_types[lm.group(1)] = lm.group(2)
        for lm in re.finditer(r"\bvar\s+(\w+)\s*:?=\s*([A-Z]\w*)\.new\(", ln):
            if known_type(lm.group(2)):
                local_types[lm.group(1)] = lm.group(2)
        for lm in re.finditer(r"\bvar\s+(\w+)\s*:=\s*.*\bas\s+([A-Z]\w*)\s*$", ln):
            if known_type(lm.group(2)):
                local_types[lm.group(1)] = lm.group(2)
        for lm in re.finditer(r"\bvar\s+(\w+)\s*:\s*\w+\s*=\s*.*\bas\s+([A-Z]\w*)\s*$", ln):
            pass  # o tipo declarado já foi lido acima

        types = dict(file_types)
        types.update(local_types)

        # armadilhas de inferência
        for rx, msg in TRAPS:
            if rx.search(ln):
                warn(path, n, msg + f"  [{stripped[:90]}]")

        # tipos usados em anotações
        if not stripped.startswith("class_name"):
            for rx in TYPE_RX:
                for tm in rx.finditer(ln):
                    t = tm.group(1)
                    if not known_type(t) and t not in local_enum_names:
                        # permite enums do próprio arquivo e constantes
                        err(path, n, f"tipo desconhecido '{t}'")

        # res:// existentes
        for m in re.finditer(r'res://[^"\'\s)]+', raw):
            rp = os.path.join(PROJ, m.group(0)[6:])
            if "%" not in m.group(0) and not os.path.exists(rp):
                err(path, n, f"caminho inexistente: {m.group(0)}")

        # grupos
        for m in re.finditer(r'add_to_group\("(\w+)"\)', raw):
            groups_added.add(m.group(1))
        for m in re.finditer(r'(?:get_nodes_in_group|get_first_node_in_group|is_in_group|call_group)\("(\w+)"', raw):
            groups_used.append((path, n, m.group(1)))

        # ações de entrada
        for m in re.finditer(r'(?:is_action_pressed|is_action_just_pressed|is_action_released|get_action_strength)\("(\w+)"', raw):
            if m.group(1) not in ACTIONS:
                err(path, n, f"ação de entrada inexistente: {m.group(1)}")
        for m in re.finditer(r'get_(?:vector|axis)\(([^)]*)\)', raw):
            for a in re.findall(r'"(\w+)"', m.group(1)):
                if a not in ACTIONS:
                    err(path, n, f"ação de entrada inexistente: {a}")

        # linhas de definição: tira o nome para não virar "chamada"
        body = re.sub(r"^\s*(?:static\s+)?func\s+\w+", "func ", ln)
        body = re.sub(r"^\s*signal\s+\w+", "signal ", body)

        # Classe.membro / variável.membro
        for m in re.finditer(r"(?<![\w.$@%])([A-Za-z_]\w*)\.([A-Za-z_]\w*)(\()?", body):
            recv, member, paren = m.group(1), m.group(2), m.group(3)
            tname = None
            if recv in local_enum_names and recv not in types:
                if member not in pc.enums[recv]:
                    err(path, n, f"enum {recv} não tem {member}")
                continue
            if recv in types:
                tname = types[recv]
            elif recv == "self":
                tname = pc.name or None
                if tname is None:
                    continue
            elif recv in BYNAME and recv not in pc.members:
                tname = recv
            elif (recv in B or recv in BI or recv in SINGLETONS) and recv[0].isupper() and recv not in pc.members:
                tname = recv
            else:
                continue
            if member == "new":
                continue
            info, known = lookup(tname, member)
            if not known:
                continue
            if info is None:
                sub = subclass_with(tname, member)
                if sub:
                    warn(path, n, f"{tname}.{member}: acesso 'inseguro' (existe em {sub}); ok se houver checagem de tipo antes")
                else:
                    err(path, n, f"{tname}.{member} não existe")
                continue
            if paren and info["k"] == "m":
                # argumentos (apenas se parênteses fecham na mesma linha)
                start = m.end()
                depth, i = 1, start
                while i < len(body) and depth:
                    depth += {"(": 1, ")": -1}.get(body[i], 0)
                    i += 1
                if depth == 0:
                    check_arity(path, n, f"{recv}.{member}()", info, len(split_args(body[start:i - 1])))
            if paren and info["k"] in ("p", "c") and tname in BYNAME and info["k"] == "p":
                pass

        # chamadas "soltas": foo(args)
        for m in re.finditer(r"(?<![\w.$@%\"'])([a-z_]\w*)\(", body):
            name = m.group(1)
            if name in KEYWORDS or name in ("func", "signal"):
                continue
            start = m.end()
            depth, i = 1, start
            while i < len(body) and depth:
                depth += {"(": 1, ")": -1}.get(body[i], 0)
                i += 1
            nargs = len(split_args(body[start:i - 1])) if depth == 0 else None
            found = None
            for c in chain:
                if name in c.members:
                    found = c.members[name]
                    break
            if found is None:
                for c in builtin_chain(base):
                    if name in B.get(c, {}).get("members", {}):
                        found = B[c]["members"][name]
                        break
            if found is None and name in UT:
                found = {"k": "m", "a": UT[name]}
            if found is None:
                if name in BI or name in B:
                    continue
                warn(path, n, f"chamada a função não encontrada: {name}()")
            elif nargs is not None and found.get("k") == "m":
                check_arity(path, n, f"{name}()", found, nargs)
            elif found.get("k") == "p":
                pass  # Callable guardado em variável

        # funções ligadas a sinais
        for m in re.finditer(r"\.connect\(\s*([a-z_]\w*)\s*[,)]", ln):
            fn = m.group(1)
            if not any(fn in c.members for c in chain):
                err(path, n, f"connect() usa função inexistente: {fn}")
        for m in re.finditer(r"\.connect\(\s*([a-z_]\w*)\.bind\(", ln):
            fn = m.group(1)
            if not any(fn in c.members for c in chain):
                err(path, n, f"connect(bind) usa função inexistente: {fn}")

for path, n, g in groups_used:
    if g not in groups_added:
        warn(path, n, f"grupo '{g}' é consultado mas nunca recebe nós")

# ------------------------------------------------- arquivos de cena e configuração
for p in glob.glob(PROJ + "/**/*.tscn", recursive=True) + glob.glob(PROJ + "/*.godot") + glob.glob(PROJ + "/*.cfg"):
    for n, raw in enumerate(open(p, encoding="utf-8").read().split("\n"), 1):
        for m in re.finditer(r'res://[^"\s]+', raw):
            if not os.path.exists(os.path.join(PROJ, m.group(0)[6:])):
                err(p, n, f"caminho inexistente: {m.group(0)}")

print(f"Arquivos .gd verificados: {len(SRC)}   classes: {len(BYNAME)}   autoloads: {len(AUTOLOADS)}")
for w in warns:
    print(w)
for e in errors:
    print(e)
print(f"\nResumo: {len(errors)} erro(s), {len(warns)} aviso(s)")
sys.exit(1 if errors else 0)
