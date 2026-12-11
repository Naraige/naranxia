set -e
O=/home/claude/rpshots/gif
for k in 0 1 2 3; do python3 build.py anims $k an$k.json >/dev/null && python3 render.py an$k.json $O/anim-$((k+1)).gif 24 $O/anim-$((k+1)).png; done
