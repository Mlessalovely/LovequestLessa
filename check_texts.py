#!/usr/bin/env python3
"""Confere, caractere por caractere, se a carta e o título final do jogo são idênticos ao texto pedido.
Uso: python3 -I check_texts.py <pasta_do_projeto> <arquivo_do_pedido.txt>
O pedido deve conter a carta entre aspas e a linha '# Feliz Natal, Vanessa.'."""
import re, sys

proj, req = sys.argv[1], sys.argv[2]
code = open(f"{proj}/scripts/data/story_text.gd", encoding="utf-8").read()
text = open(req, encoding="utf-8").read()

def const(name):
    m = re.search(rf'const {name} := "(.*)"\n', code)
    return m.group(1) if m else None

start = text.index('"Talvez esse futuro')
end = text.index('❤️"', start) + len('❤️')
letter = text[start + 1:end]
paras = [p.strip() for p in letter.split("\n\n") if p.strip()]
want = {"LETTER_1": paras[0], "LETTER_2": paras[1], "LETTER_3": paras[2]}
m = re.search(r'^# Feliz Natal, Vanessa\.$', text, re.M)
want["FINAL_MARKDOWN"] = m.group(0) if m else None
want["FINAL_TITLE"] = want["FINAL_MARKDOWN"][2:] if m else None

bad = 0
for k, v in want.items():
    got = const(k)
    ok = got == v
    print(("OK   " if ok else "ERRO ") + k + ("" if ok else f"\n   pedido: {v!r}\n   jogo:   {got!r}"))
    bad += 0 if ok else 1

# a tela final e a carta devem usar as constantes (nenhum texto solto)
for f, needle in (("scripts/ui/ending_screen.gd", "StoryText.FINAL_TITLE"),
                  ("scripts/ui/letter_screen.gd", "StoryText.LETTER_1"),
                  ("scripts/ui/letter_screen.gd", "StoryText.LETTER_2"),
                  ("scripts/ui/letter_screen.gd", "StoryText.LETTER_3")):
    used = needle in open(f"{proj}/{f}", encoding="utf-8").read()
    print(("OK   " if used else "ERRO ") + f"{f} usa {needle}")
    bad += 0 if used else 1
print("Resumo:", bad, "erro(s)")
sys.exit(1 if bad else 0)
