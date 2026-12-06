# 033 outfit texture (NaranxiaServer palAttr, NaranxiaUnitMesh fabric/famTex)
- Server writes on every unit mesh the colours its faces wear ("rrggbb:n,..."), baked copies too (computed from data at copy).
- Client: each item colour of the kingdom/metal roles takes the nearest outfit colour (hue and saturation must agree); named colours
  (bone, red crest, black) keep their own unless almost the same. Faces get a 64x64 picture of the outfit's shades of that colour,
  one game pixel = 8x8 texels (crisp), StudsPerTile = 8 px.
- Verified in Studio Play: knight helms in the knight's pixel greys and gold trim, hood and capes in his tabard blue, fur in browns.
