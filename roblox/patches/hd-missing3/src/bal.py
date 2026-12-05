import re, sys
KW = {"function","if","do","repeat","end","until","while","for","then","else","elseif","return","local","and","or","not","break","continue","in"}
STMT_END = {"end","then","do","else","repeat","break","continue",";"}
def toks(s):
    i, n = 0, len(s); line = 1
    while i < n:
        c = s[i]
        if c == "\n": line += 1; i += 1; continue
        if c.isspace(): i += 1; continue
        if s.startswith("--", i):
            m = re.match(r"--\[(=*)\[", s[i:])
            if m:
                e = s.find("]" + m.group(1) + "]", i)
                if e < 0: raise SystemExit(f"unclosed long comment line {line}")
                line += s.count("\n", i, e); i = e + len(m.group(1)) + 2; continue
            e = s.find("\n", i); i = n if e < 0 else e; continue
        m = re.match(r"\[(=*)\[", s[i:])
        if m:
            e = s.find("]" + m.group(1) + "]", i)
            if e < 0: raise SystemExit(f"unclosed long string line {line}")
            line += s.count("\n", i, e); i = e + len(m.group(1)) + 2; yield ("str", line); continue
        if c in "\"'`":
            j = i + 1
            while j < n and s[j] != c:
                if s[j] == "\\": j += 1
                elif s[j] == "\n" and c != "`": raise SystemExit(f"newline in string line {line}")
                j += 1
            if j >= n: raise SystemExit(f"unclosed string line {line}")
            i = j + 1; yield ("str", line); continue
        m = re.match(r"[A-Za-z_][A-Za-z_0-9]*", s[i:])
        if m:
            w = m.group(0); i += len(w); yield (w if w in KW else "id", line); continue
        m = re.match(r"0[xX][0-9a-fA-F_]+|\d[\d_]*\.?\d*(?:[eE][+-]?\d+)?|\.\d+", s[i:])
        if m: i += len(m.group(0)); yield ("num", line); continue
        yield (c, line); i += 1
def check(path):
    s = open(path).read()
    st = []; prev = None; br = []
    for t, line in toks(s):
        if t in "([{": br.append((t, line))
        elif t in ")]}":
            if not br or {"(":")","[":"]","{":"}"}[br[-1][0]] != t: return f"bracket mismatch line {line}"
            br.pop()
        elif t == "function": st.append(("function", line))
        elif t == "if":
            if prev is None or prev in STMT_END or prev in ("id","str","num",")","]","}"): st.append(("if", line))
        elif t in ("do", "repeat"): st.append((t, line))
        elif t == "end":
            if not st: return f"extra end line {line}"
            if st[-1][0] == "repeat": return f"end closes repeat line {line}"
            st.pop()
        elif t == "until":
            if not st or st[-1][0] != "repeat": return f"until without repeat line {line}"
            st.pop()
        prev = t
    if st: return f"unclosed {st[-1]}"
    if br: return f"unclosed bracket {br[-1]}"
    return "OK"
for p in sys.argv[1:]: print(check(p), p)
