"""Writes scripts/GMDialogue_plurals from Yarn Spinner's NumberPlurals.cs (MIT licence, rules from Unicode CLDR 42).
    python tools/gen_plurals.py <NumberPlurals.cs>"""
import re, sys, pathlib
src = open(sys.argv[1], encoding='utf-8-sig').read()
out = pathlib.Path(__file__).resolve().parent.parent / 'source/GMDialogue_gml/scripts/GMDialogue_plurals/GMDialogue_plurals.gml'

def tokens(s):
    return re.findall(r'\d+|[a-z]+|&&|\|\||==|>=|<=|[()!%]', s)

def parse(t):
    """C# order: && before ||. Every step gets its own parentheses, so that GameMaker can't read it another way."""
    def atom():
        x = t.pop(0)
        if x == '!': return '!' + atom()
        if x == '(':
            r = either(); assert t.pop(0) == ')'
            return r
        return x
    def mod():
        a = atom()
        while t and t[0] == '%':
            t.pop(0); a = '(%s mod %s)' % (a, atom())
        return a
    def comp():
        a = mod()
        if t and t[0] in ('==', '>=', '<='):
            o = t.pop(0); a = '(%s %s %s)' % (a, o, mod())
        return a
    def both():
        r = [comp()]
        while t and t[0] == '&&': t.pop(0); r.append(comp())
        return r[0] if len(r) == 1 else '(' + ' && '.join(r) + ')'
    def either():
        r = [both()]
        while t and t[0] == '||': t.pop(0); r.append(both())
        return r[0] if len(r) == 1 else '(' + ' || '.join(r) + ')'
    r = either(); assert not t, t
    return r

rules = {}
for m in re.finditer(r'PluralCase Get(\w+)PluralCase_(\d+)\(double number\)(.*?)\n        \}', src, re.S):
    body, rows = m.group(3), []
    for c in re.finditer(r'if \((.*)\)\s*\{\s*return PluralCase\.(\w+);', body):
        if c.group(1) == 'true': rows.append((None, c.group(2)))
        else: rows.append((parse(tokens(c.group(1))), c.group(2)))
    first = next((k for k, r in enumerate(rows) if r[0] is None), len(rows))
    rules[int(m.group(2))] = rows[:first + 1]
langs = {'Cardinal': [], 'Ordinal': []}
for m in re.finditer(r'if \((localeCode == .*)\)\s*\{\s*return Get(\w+)PluralCase_(\d+)', src):
    langs[m.group(2)].append((int(m.group(3)), re.findall(r'"(\w+)"', m.group(1))))
o = ['// GMDialogue: which plural form a language uses for a number. Written by tools/gen_plurals.py: do not edit.',
     '// Internal: nothing in this file is meant to be called by a game.',
     "// The rules are Unicode CLDR 42's, as Yarn Spinner has them: see LICENSE-THIRD-PARTY.txt.", '',
     'global.__dialogue_plural_rules = [__dialogue_plural_table(['] 
def table(l): return ',\n'.join('\t%d, "%s"' % (n, ' '.join(c)) for n, c in l)
o += [table(langs['Cardinal']) + '\n]), __dialogue_plural_table([', table(langs['Ordinal']) + '\n])];', '',
 'function __dialogue_plural_table(_list) {', '\tvar _r = {}, i, j, _w;', '\tfor (i = 0; i < array_length(_list); i += 2) {', '\t\t_w = string_split(_list[i + 1], " ");',
 '\t\tfor (j = 0; j < array_length(_w); j++) _r[$ __DIALOGUE_KEY + _w[j]] = _list[i];', '\t}', '\treturn _r;', '}', '',
 '/// "ZERO", "ONE", "TWO", "FEW", "MANY" or "OTHER". _language: "en", "en-US", "pt-BR"...',
 'function __dialogue_plural(_language, _number, _ordinal) {',
 '\tvar _rules = global.__dialogue_plural_rules[_ordinal ? 1 : 0], _r = _rules[$ __DIALOGUE_KEY + _language];',
 '\tif (_r == undefined) _r = _rules[$ __DIALOGUE_KEY + string_split(string_replace_all(_language, "_", "-"), "-")[0]];',
 '\tif (_r == undefined) return "OTHER";',
 '\tvar n = abs(_number), i = _number < 0 ? ceil(_number) : floor(_number), f = 0, v = 0, _t = __dialogue_number_text(_number), _at = string_pos(".", _t);',
 '\tif (_at > 0 && string_pos("E", _t) == 0) {', '\t\t_t = string_delete(_t, 1, _at);', '\t\tv = string_length(_t);', '\t\tf = real(_t);', '\t}', '\tvar t = f;',
 '\tswitch (_r) {']
for n in sorted(rules):
    o.append('\t\tcase %d:' % n)
    for c, k in rules[n]:
        o.append('\t\t\t' + ('return "%s";' % k.upper() if c is None else 'if %s return "%s";' % (c if c.startswith('(') else '(' + c + ')', k.upper())))
o += ['\t}', '\treturn "OTHER";', '}', '']
out.parent.mkdir(parents=True, exist_ok=True)
open(out, 'w', encoding='utf-8', newline='\n').write('\n'.join(o))
print(len(rules), 'rules', sum(len(c) for _, c in langs['Cardinal']), 'languages')
