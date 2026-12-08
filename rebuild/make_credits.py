"""The credits the game shows and ships, made from CREDITS.md (the one place they are written).

    python make_credits.py                    writes game/data/credits.json, which the Credits screen reads
    python make_credits.py --txt CREDITS.txt  and the file that goes beside the exe

Part 1 of CREDITS.md is what players see and Part 3 the licence texts that must go with the game; Part 2 is
our own record of where things came from and stays at home. ENGINE_NOTICES.txt is the engine's own list of
the third-party work built into it (game/tools/engine_notices.gd writes it; game_check says when it is stale).
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def parts():
    """CREDITS.md cut at its '## Part n' headings: {1: text, 2: text, 3: text}, headings left off."""
    found = {}
    part = 0
    with open(os.path.join(HERE, "CREDITS.md"), encoding="utf-8") as file:
        for line in file.read().splitlines():
            if line.startswith("## Part "):
                part = int(line[len("## Part "):].split(":")[0])
                found[part] = []
            elif part:
                found[part].append(line)
    return {number: "\n".join(lines).strip() + "\n" for number, lines in found.items()}


def plain(text):
    """Markdown headings as plain titles."""
    lines = []
    for line in text.splitlines():
        if line.startswith("### "):
            title = line[4:]
            lines += [title, "-" * len(title)]
        else:
            lines.append(line)
    return "\n".join(lines).strip() + "\n"


def main():
    cut = parts()
    shown = {"credits": plain(cut[1]), "licences": plain(cut[3])}
    with open(os.path.join(HERE, "game", "data", "credits.json"), "w", encoding="utf-8", newline="\n") as file:
        json.dump(shown, file, indent="\t", ensure_ascii=False)
        file.write("\n")
    if "--txt" in sys.argv:
        with open(os.path.join(HERE, "ENGINE_NOTICES.txt"), encoding="utf-8") as file:
            notices = file.read()
        with open(sys.argv[sys.argv.index("--txt") + 1], "w", encoding="utf-8", newline="\r\n") as file:
            file.write("RustRig: credits and licences\n=============================\n\n" + shown["credits"]
                    + "\n\nLicences\n========\n\n" + shown["licences"]
                    + "\n\nThird-party work built into the Godot Engine\n============================================\n\n" + notices)


if __name__ == "__main__":
    main()
