# Usage: python instrument.py <copy-of-project-dir>
# Wraps every script's _process/_draw/_physics_process in a timer that reports to main.prof_add (shown by -- --bench).
# Run it on a COPY of the project folder only.
import re, glob, os, sys
root = sys.argv[1]
for p in glob.glob(os.path.join(root, 'scripts', '*.gd')):
    name = os.path.basename(p)[:-3]
    if name == 'bench':
        continue
    s = open(p, encoding='utf-8').read()
    for fn in ('_process', '_draw', '_physics_process'):
        m = re.search(r'^func %s\((\w*)(:\s*\w+)?\)( -> void)?:' % fn, s, re.M)
        if not m:
            continue
        arg = m.group(1)
        s = s[:m.start()] + s[m.start():].replace('func %s(' % fn, 'func __w%s(' % fn, 1)
        sig = ('%s: float' % arg) if (fn != '_draw' and arg) else ''
        s += ('\nfunc %s(%s) -> void:\n\tvar __t := Time.get_ticks_usec()\n\t__w%s(%s)\n'
              '\tvar __m = Engine.get_main_loop().root.get_node_or_null("Main")\n\tif __m != null:\n'
              '\t\t__m.prof_add("%s.%s", Time.get_ticks_usec() - __t)\n') % (fn, sig, fn, arg, name, fn)
    open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('instrumented')
