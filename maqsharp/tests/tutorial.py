#!/usr/bin/env python3
"""Checks the sessions of TUTORIAL.md against the tool.

The blocks that start with ```maqsharp contain commands, after the prompt Q#>, and their outputs.

Usage: python3 tests/tutorial.py            compare the outputs with those of the tool
       python3 tests/tutorial.py --update   write the outputs, and examples/tutorial.txt
"""
import os, re, subprocess, sys

MAQ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILE = os.path.join(MAQ, "TUTORIAL.md")
BLOCK = re.compile(r"(```maqsharp\n)(.*?)(```)", re.S)
text = open(FILE, encoding="utf-8").read()


def commands(block):
    lines = [l for l in block.split("\n") if l.strip()]
    prompted = [l[4:].strip() for l in lines if l.startswith("Q#> ")]
    return prompted or [l.strip() for l in lines]


def tidy(line):
    """The tool prints terms with some extra spaces."""
    line = re.sub(r" (?=[)\],:])", "", line)
    line = re.sub(r"(?<=\w) (?=\[\d)", "", line)
    line = re.sub(r"\)(?=\. \|)", ") ", line)
    line = re.sub(r"\)(?=q\b)", ") ", line)
    line = re.sub(r"\bq (?=\[)", "q", line)
    return line.replace("tup (", "tup(").replace("qb (", "qb(")


cmds = [c for m in BLOCK.finditer(text) for c in commands(m[2])]
out = subprocess.run(["maude", "-no-banner", "-no-advise", "-no-wrap", "-allow-files", "examples/symbolic.maude",
                      "qsharp-io.maude"], cwd=MAQ, env=dict(os.environ, PWD=MAQ), input="\n".join(cmds) + "\nquit\n",
                     capture_output=True, text=True).stdout
answers = [a.strip("\n") for a in out.split("Q#> ")[1:]]
assert len(answers) == len(cmds) + 1, (len(answers), len(cmds))
results = iter([[tidy(l.rstrip()) for l in a.split("\n") if l.strip()] for a in answers])


def session(m):
    return m[1] + "\n".join("\n".join(["Q#> " + c] + next(results)) for c in commands(m[2])) + "\n" + m[3]


new = BLOCK.sub(session, text)
if "--update" in sys.argv:
    open(FILE, "w", encoding="utf-8").write(new)
    with open(os.path.join(MAQ, "examples", "tutorial.txt"), "w") as f:
        f.write("--- the commands of TUTORIAL.md\n" + "\n".join(cmds) + "\n")
    print("%d commands written" % len(cmds))
elif new != text:
    a, b = text.split("\n"), new.split("\n")
    for x, y in zip(a, b):
        if x != y:
            print("DIFFERENT\n  tutorial:", x, "\n  tool:    ", y)
            break
    sys.exit(1)
else:
    print("%d commands of TUTORIAL.md: all the outputs are correct" % len(cmds))
