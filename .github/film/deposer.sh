# Dépose photos et film sur la branche : $1 = résultat xcresult, $2 = film, $3 = nom
set -x
N=0; for R in "$1" /tmp/ri.xcresult; do N=$((N+1)); [ -e "$R" ] || continue
xcrun xcresulttool export attachments --path "$R" --output-path /tmp/photos$N
python3 - "/tmp/photos$N" <<'P'
import json,os,shutil,sys
d=sys.argv[1];o='.github/film/sortie';os.makedirs(o,exist_ok=True)
for t in json.load(open(d+'/manifest.json')):
    for a in t['attachments']:
        n=a['suggestedHumanReadableName']
        if n.startswith('Screen Recording'): shutil.copy(d+'/'+a['exportedFileName'],o+'/enregistrement.mp4')
        if n.endswith('.png') and '-' in n[:3]: shutil.copy(d+'/'+a['exportedFileName'],o+'/'+n.split('_')[0]+'.png')
P
done
find ~/Library/Containers /private/var/folders -name 'rafale-*.png' -exec cp {} .github/film/sortie/ \; 2>/dev/null
[ -f "$2" ] && cp "$2" ".github/film/sortie/$3"
git config user.name Claude; git config user.email noreply@anthropic.com
git add -f .github/film/sortie; if [ -f App/LentilleIOS.metallib ]; then git add -f App/LentilleIOS.metallib App/Lentille.metallib; fi
git commit -m "Film de contrôle [skip ci]"; git stash -u || true
for i in 1 2 3 4; do git pull --rebase origin claude/project-thread-gd51zg && git push origin HEAD:claude/project-thread-gd51zg && break; sleep 5; done
