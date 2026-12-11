set -e
O=/home/claude/rpshots/gif
for r in hall throne banquet chapel library council gallery kitchen dungeon tower salon bedroom treasury forge; do
  python3 build.py room $r s_$r.json >/dev/null && python3 render.py s_$r.json $O/salle-$r.gif 30 $O/salle-$r.png
done
for k in 0 1 2 3 4 5; do python3 build.py armours $k a$k.json >/dev/null && python3 render.py a$k.json $O/armures-$((k+1)).gif 36 $O/armures-$((k+1)).png; done
for k in 0 1 2 3 4 5 6; do python3 build.py weapons $k w$k.json >/dev/null && python3 render.py w$k.json $O/armes-$((k+1)).gif 36 $O/armes-$((k+1)).png; done
