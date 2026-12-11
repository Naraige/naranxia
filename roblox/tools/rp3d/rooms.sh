set -e
echo start > rooms.log
O=/home/claude/rpshots/gif
for r in hall throne banquet chapel library council gallery kitchen dungeon tower salon bedroom treasury forge tavern market armoury training infirmary baths carpentry tailorshop scriptorium alchemy jeweler music ballroom royal wintergarden crypt cellar bakery antechamber trophies magetower archives bannertower cistern secret corridor; do
  python3 build.py room $r s_$r.json >/dev/null && python3 render.py s_$r.json $O/salle-$r.gif 30 $O/salle-$r.png && echo $r >> rooms.log
done
