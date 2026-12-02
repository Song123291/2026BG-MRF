"""MD_MATLAB_SYNTAX_CHECK -- a static preflight for the MATLAB sources of the
repair round.

IT CATCHES THE "ADJACENT STRING LITERALS" TRAP:
    fprintf('a ' ...
            'b')          <-- SYNTAX ERROR in MATLAB
    fprintf(['a ' ...
             'b'])         <-- correct (the bracket concatenates)

and the same trap in every other argument position.

THE PROJECT HAS BEEN BITTEN BY MATLAB TRAPS BEFORE (see the round-protocol
skill and the matlab-trap-preflight skill); this check is narrow on purpose:
it does NOT try to be a MATLAB parser.  It joins the continuation lines into
LOGICAL LINES and then, for each logical line, checks whether a string
literal is followed -- with only whitespace between them -- by another
string literal.

EXIT CODE 0 = clean, 1 = at least one hit.
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)


def strip_comment(line):
    """Remove a trailing % comment (respecting single-quoted strings)."""
    out = []
    i = 0
    in_str = False
    while i < len(line):
        ch = line[i]
        if ch == "'":
            in_str = not in_str
            out.append(ch)
            i += 1
            continue
        if ch == "%" and not in_str:
            break
        out.append(ch)
        i += 1
    return "".join(out)


def logical_lines(text):
    """Yield (start_line_no, joined_code) for each logical line."""
    buf = []
    start = 1
    for no, raw in enumerate(text.split("\n"), 1):
        code = strip_comment(raw)
        if not buf:
            start = no
        if code.rstrip().endswith("..."):
            buf.append(code.rstrip()[:-3])
            continue
        buf.append(code)
        yield start, "\n".join(buf)
        buf = []
    if buf:
        yield start, "\n".join(buf)


STR = re.compile(r"'(?:[^']|'')*'")


def find_adjacent_strings(code):
    """Return the offsets of string literals that are followed by another
    string literal with only whitespace in between.

    MATLAB'S RULE: adjacent string literals separated only by whitespace are
    a SYNTAX ERROR when they sit in an ARGUMENT LIST (a parenthesis) or at
    the top level of a statement, but they are a valid HORIZONTAL
    CONCATENATION inside a square or curly bracket -- ['a' 'b'] is a 1x2 cell
    array, which is not what the author meant but is not a syntax error.
    So the innermost enclosing bracket decides.
    """
    hits = []
    stack = []          # the bracket stack
    spans = []
    i = 0
    while i < len(code):
        ch = code[i]
        if ch == "'":
            j = i + 1
            while j < len(code):
                if code[j] == "'":
                    if j + 1 < len(code) and code[j + 1] == "'":
                        j += 2
                        continue
                    break
                j += 1
            inner = stack[-1] if stack else ""
            spans.append((i, j + 1, inner))
            i = j + 1
            continue
        if ch in "([{":
            stack.append(ch)
        elif ch in ")]}":
            if stack:
                stack.pop()
        i += 1
    for k in range(len(spans) - 1):
        a0, a1, da = spans[k]
        b0, b1, db = spans[k + 1]
        if code[a1:b0].strip() == "" and da == db:
            # OK only inside a concatenation bracket
            if da in ("[", "{"):
                continue
            hits.append((a0, b0, da))
    return hits


def main():
    roots = [os.path.join(REPAIR, "src"), os.path.join(REPAIR, "tests"),
             os.path.join(REPAIR, "tools")]
    n_hit = 0
    n_files = 0
    for root in roots:
        if not os.path.isdir(root):
            continue
        for dirpath, dirnames, filenames in os.walk(root):
            for fn in sorted(filenames):
                if not fn.endswith(".m"):
                    continue
                p = os.path.join(dirpath, fn)
                n_files += 1
                text = open(p, encoding="utf-8", errors="replace").read()
                for start, code in logical_lines(text):
                    for a0, b0, depth in find_adjacent_strings(code):
                        n_hit += 1
                        rel = os.path.relpath(p, REPAIR).replace(os.sep, "/")
                        frag = code[max(0, a0 - 30):b0 + 30].replace("\n", " ")
                        print("HIT  %s:%d  (innermost bracket %r)\n     %s"
                              % (rel, start, depth, frag.strip()))
    print("\nchecked %d .m files, %d adjacent-string hits" % (n_files, n_hit))
    sys.exit(1 if n_hit else 0)


if __name__ == "__main__":
    main()
