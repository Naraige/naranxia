# lualint: a small static check of Luau sources (unused locals, undeclared names, top-level redeclarations). Usage: python3 lualint.py FILES
import re, sys, os
KW = set("and break do else elseif end false for function if in local nil not or repeat return then true until while continue export type typeof".split())
GLOBALS = set("""game workspace script Instance Vector3 Vector2 CFrame Color3 UDim UDim2 Enum math string table task os print warn error pcall xpcall
select type tostring tonumber pairs ipairs next require setmetatable getmetatable rawget rawset rawequal unpack assert coroutine utf8 buffer bit32
TweenInfo NumberSequence NumberSequenceKeypoint ColorSequence ColorSequenceKeypoint NumberRange Random Ray RaycastParams Rect BrickColor
PhysicalProperties tick time wait delay spawn shared _G loadstring setfenv getfenv debug Region3 Font Content OverlapParams Axes Faces
gcinfo newproxy collectgarbage elapsedTime DateTime""".split())
def tokens(src):
    i, n, line = 0, len(src), 1
    out = []
    while i < n:
        c = src[i]
        if c == '\n': line += 1; i += 1; continue
        if c.isspace(): i += 1; continue
        if src.startswith('--', i):
            m = re.match(r'--\[(=*)\[', src[i:])
            if m:
                close = ']' + m.group(1) + ']'
                j = src.find(close, i + len(m.group(0)))
                j = n if j < 0 else j + len(close)
            else:
                j = src.find('\n', i); j = n if j < 0 else j
            line += src.count('\n', i, j); i = j; continue
        m = re.match(r'\[(=*)\[', src[i:])
        if m:
            close = ']' + m.group(1) + ']'
            j = src.find(close, i + len(m.group(0))); j = n if j < 0 else j + len(close)
            out.append(('str', '', line)); line += src.count('\n', i, j); i = j; continue
        if c in '"\'`':
            j = i + 1
            while j < n and src[j] != c:
                if src[j] == '\\': j += 1
                j += 1
            out.append(('str', '', line)); line += src.count('\n', i, j); i = j + 1; continue
        m = re.match(r'0[xX][0-9a-fA-F_]+|\d[\d_]*\.?\d*(?:[eE][+-]?\d+)?|\.\d+', src[i:])
        if m and (c.isdigit() or (c == '.' and i + 1 < n and src[i+1].isdigit())):
            out.append(('num', m.group(0), line)); i += len(m.group(0)); continue
        m = re.match(r'[A-Za-z_][A-Za-z0-9_]*', src[i:])
        if m:
            w = m.group(0); out.append(('kw' if w in KW else 'id', w, line)); i += len(w); continue
        m = re.match(r'\.\.\.|\.\.=?|[=~<>]=|::|->|[+\-*/%^#]=|.', src[i:])
        out.append(('op', m.group(0), line)); i += len(m.group(0))
    return out

def lint(path):
    src = open(path, encoding='utf-8').read()
    T = tokens(src)
    declared = {}   # name -> first decl line
    decls = []
    uses = {}
    depth = 0
    TYPES = set('Player Profile BillboardGui TextLabel DataStore any BasePart Sound number string boolean Instance Vector3 Model'.split())
    for k, (t, v, ln) in enumerate(T):
        if t == 'op' and v == '{': depth += 1
        if t == 'op' and v == '}': depth -= 1
        if t != 'id': continue
        if v in TYPES: continue
        prev = T[k-1] if k else ('', '', 0)
        nxt = T[k+1] if k + 1 < len(T) else ('', '', 0)
        if prev[1] in ('.', ':') : continue
        # table key  { name = ...  or , name = ...
        if nxt[1] == '=' and prev[1] in ('{', ',', ';') and depth > 0:
            continue
        # declarations
        isdecl = False
        if prev[1] == 'local' or (prev[1] == 'function' and k >= 2 and T[k-2][1] == 'local'):
            isdecl = True
        else:
            # local a, b, c  -> walk back over ", id" pairs to 'local'
            j = k - 1
            while j >= 1 and T[j][1] == ',' and T[j-1][0] == 'id': j -= 2
            if j >= 0 and T[j][1] in ('local', 'for'): isdecl = True
            # function params: function name(a, b)  /  function(a, b)
            j = k - 1
            while j >= 1 and T[j][1] == ',' and T[j-1][0] == 'id': j -= 2
            if j >= 1 and T[j][1] == '(':
                q = j - 1
                if T[q][1] == 'function': isdecl = True
                else:
                    while q >= 1 and T[q][0] == 'id' and T[q-1][1] in ('.', ':'): q -= 2
                    if q >= 1 and T[q][0] == 'id' and T[q-1][1] == 'function': isdecl = True
            # type annotation names after ':' in params are ids preceded by ':' -> skipped above
        if isdecl:
            decls.append((v, ln)); declared.setdefault(v, ln)
        else:
            uses.setdefault(v, []).append(ln)
    issues = []
    seen = {}
    for v, ln in decls:
        if v == '_' : continue
        if v in seen and seen[v] != ln: pass
        seen[v] = ln
    for v, ln in decls:
        if v.startswith('_'): continue
        if not uses.get(v): issues.append((ln, f'unused local "{v}"'))
    for v, lns in uses.items():
        if v not in declared and v not in GLOBALS:
            issues.append((lns[0], f'undeclared "{v}" ({len(lns)}x)'))
    # duplicate top-level local declarations of the same name (shadowing at the same indentation 0)
    tops = {}
    for line_no, text in enumerate(src.split('\n'), 1):
        m = re.match(r'local (?:function )?([A-Za-z_]\w*)\b', text)
        if m:
            tops.setdefault(m.group(1), []).append(line_no)
    for v, lns in tops.items():
        if len(lns) > 1: issues.append((lns[1], f'"{v}" declared again at top level (also line {lns[0]})'))
    return sorted(set(issues))

for p in sys.argv[1:]:
    iss = lint(p)
    print(f'== {os.path.basename(p)}: {len(iss)}')
    for ln, msg in iss: print(f'  {ln}: {msg}')
