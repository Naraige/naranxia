#!/usr/bin/env python3
"""Luau block-balance checker: tokenises (strings, long strings, comments, interpolated strings), then matches
function/do/then/repeat ... end/until and () [] {}. Handles Luau if-expressions (if c then a else b, no end)
and 'for/while ... do'. Also counts top-level 'local' names of the main chunk. Usage: luacheck.py file.lua ..."""
import sys, re

def tokenize(s):
    i, n, line = 0, len(s), 1
    toks = []
    while i < n:
        c = s[i]
        if c == '\n': line += 1; i += 1; continue
        if c in ' \t\r': i += 1; continue
        if s.startswith('--', i):
            m = re.match(r'--\[(=*)\[', s[i:])
            if m:
                close = ']' + m.group(1) + ']'
                j = s.find(close, i)
                if j < 0: raise SyntaxError('unclosed long comment line %d' % line)
                line += s.count('\n', i, j); i = j + len(close); continue
            j = s.find('\n', i)
            i = n if j < 0 else j
            continue
        m = re.match(r'\[(=*)\[', s[i:])
        if m:
            close = ']' + m.group(1) + ']'
            j = s.find(close, i)
            if j < 0: raise SyntaxError('unclosed long string line %d' % line)
            line += s.count('\n', i, j); i = j + len(close); toks.append(('str', '', line)); continue
        if c in '"\'`':
            j = i + 1
            while j < n and s[j] != c:
                if s[j] == '\\': j += 1
                if j < n and s[j] == '\n':
                    if c != '`' and s[j - 1] != '\\': raise SyntaxError('newline in string line %d' % line)
                    line += 1
                j += 1
            if j >= n: raise SyntaxError('unclosed string line %d' % line)
            i = j + 1; toks.append(('str', '', line)); continue
        m = re.match(r'[A-Za-z_][A-Za-z0-9_]*', s[i:])
        if m: toks.append(('id', m.group(0), line)); i += len(m.group(0)); continue
        m = re.match(r'0[xX][0-9a-fA-F_]+|0[bB][01_]+|\d[\d_]*\.?[\d_]*([eE][+-]?\d+)?|\.\d+([eE][+-]?\d+)?', s[i:])
        if m and m.group(0): toks.append(('num', m.group(0), line)); i += len(m.group(0)); continue
        for op in ('...', '..=', '//=', '==', '~=', '<=', '>=', '..', '//', '+=', '-=', '*=', '/=', '%=', '^=', '::', '->'):
            if s.startswith(op, i): toks.append(('op', op, line)); i += len(op); break
        else:
            toks.append(('op', c, line)); i += 1
    return toks

def check(path):
    s = open(path, encoding='utf-8').read()
    toks = tokenize(s)
    stack = []  # (kind, line)
    toplocals = 0
    n = len(toks)
    VALUE_END = {')', ']', '}'}
    def prev_is_value(k):
        if k < 0: return False
        t = toks[k]
        if t[0] in ('str', 'num'): return True
        if t[0] == 'id': return t[1] not in ('and', 'or', 'not', 'return', 'then', 'else', 'elseif', 'do', 'in', 'local', 'if', 'while', 'until', 'repeat', 'function', 'end') or t[1] in ('end', 'nil', 'true', 'false')
        return t[1] in VALUE_END or t[1] == '...'
    for k, (ty, v, ln) in enumerate(toks):
        if ty == 'op':
            if v in '([{': stack.append((v, ln))
            elif v in ')]}':
                want = {')': '(', ']': '[', '}': '{'}[v]
                if not stack or stack[-1][0] != want: raise SyntaxError('%s: unmatched %s line %d (open: %s)' % (path, v, ln, stack[-1:] ))
                stack.pop()
            continue
        if ty != 'id': continue
        if v == 'function': stack.append(('function', ln))
        elif v == 'repeat': stack.append(('repeat', ln))
        elif v in ('for', 'while'): stack.append(('loophead', ln))
        elif v == 'do':
            if stack and stack[-1][0] == 'loophead': stack[-1] = ('do', stack[-1][1])
            else: stack.append(('do', ln))
        elif v == 'if':
            # statement if: at statement start; expression if: preceded by an operator / ( , = return etc.
            p = toks[k - 1] if k > 0 else None
            stmt = p is None or prev_is_value(k - 1) or (p[0] == 'id' and p[1] in ('then', 'else', 'do', 'end', 'repeat')) or (p[0] == 'op' and p[1] == ';')
            # 'else if' inside an if-expression is an expression; decide by enclosing frame
            if p and p[0] == 'id' and p[1] in ('then', 'else') and stack and stack[-1][0] == 'ifexpr_body': stmt = False
            stack.append(('ifstmt_head' if stmt else 'ifexpr_head', ln))
        elif v == 'then':
            if not stack or stack[-1][0] not in ('ifstmt_head', 'ifexpr_head'): raise SyntaxError('%s: stray then line %d (open: %s)' % (path, ln, stack[-1:]))
            k0 = stack[-1]
            stack[-1] = ('if' if k0[0] == 'ifstmt_head' else 'ifexpr_body', k0[1])
        elif v == 'elseif':
            if not stack or stack[-1][0] not in ('if', 'ifexpr_body'): raise SyntaxError('%s: stray elseif line %d (open: %s)' % (path, ln, stack[-1:]))
            stack[-1] = ('ifstmt_head' if stack[-1][0] == 'if' else 'ifexpr_head', stack[-1][1])
        elif v == 'else':
            if not stack or stack[-1][0] not in ('if', 'ifexpr_body'): raise SyntaxError('%s: stray else line %d (open: %s)' % (path, ln, stack[-1:]))
            if stack[-1][0] == 'ifexpr_body': stack.pop()  # the expression ends with its else value
        elif v == 'end':
            if not stack or stack[-1][0] not in ('function', 'do', 'if'): raise SyntaxError('%s: stray end line %d (open: %s)' % (path, ln, stack[-1:]))
            stack.pop()
        elif v == 'until':
            if not stack or stack[-1][0] != 'repeat': raise SyntaxError('%s: stray until line %d (open: %s)' % (path, ln, stack[-1:]))
            stack.pop()
        elif v == 'local' and not stack:
            # top-level local: count the names (local function f / local a, b, c)
            if toks[k + 1][1] == 'function': toplocals += 1
            else:
                j = k + 1; cnt = 0
                while True:
                    if toks[j][0] == 'id': cnt += 1; j += 1
                    if toks[j][1] == ':':  # type annotation: skip to , or = or next statement (simple types only)
                        j += 1
                        while toks[j][1] not in (',', '=') and toks[j][2] == toks[j - 1][2]: j += 1
                    if toks[j][1] == ',': j += 1; continue
                    break
                toplocals += cnt
    if stack: raise SyntaxError('%s: unclosed %s' % (path, stack[-3:]))
    return toplocals, len(toks)

if __name__ == '__main__':
    bad = 0
    for p in sys.argv[1:]:
        try:
            tl, nt = check(p)
            print('OK   %-44s tokens %6d  top-level locals %d' % (p.split('/')[-1], nt, tl))
        except SyntaxError as e:
            bad = 1; print('FAIL', e)
    sys.exit(bad)
