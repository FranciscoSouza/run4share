cd "$(dirname $0)"; rm -rf local; mkdir -p local shots
python3 - <<'P'
import re
src=open('gen.py').read().split("# ================= layout")[0].replace("LOCAL=False","LOCAL=True").replace("os.path.abspath(__file__)","'%s/x'"%__import__('os').getcwd())
g={}; exec(src,g)
for n,(w,h,t,b,d) in g['F'].items(): open(f'local/{n}.html','w').write(g['page'](n,w,h,t,b,d).replace('<x-dc>','').replace('</x-dc>','').replace('<helmet>','').replace('</helmet>',''))
open('local/list','w').write('\n'.join(f'{n} {w} {h}' for n,(w,h,*_) in g['F'].items())+'\n')
P
while read n w h; do [ -n "$1" ] && ! echo "$n" | grep -qE "$1" && continue; "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless --allow-file-access-from-files --hide-scrollbars --virtual-time-budget=4000 --window-size=$w,$h --force-device-scale-factor=1 --screenshot=$PWD/shots/$n.png "file://$PWD/local/$n.html" 2>/dev/null; done < local/list
ls shots
