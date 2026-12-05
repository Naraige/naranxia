async () => {
  await new Promise(r => setTimeout(r, 2500));
  const out = {};
  const S = 32;
  const c = document.createElement("canvas"); c.width = S; c.height = S;
  const g = c.getContext("2d");
  for (const k of Object.keys(IC)) {
    const ic = IC[k];
    if (!ic || !ic.width) continue;
    g.clearRect(0, 0, S, S);
    g.imageSmoothingEnabled = true; g.imageSmoothingQuality = "high";
    try { g.drawImage(ic, 0, 0, S, S); } catch (e) { continue; }
    const d = g.getImageData(0, 0, S, S).data;
    let s = "";
    for (let i = 0; i < d.length; i++) s += String.fromCharCode(d[i]);
    out[k] = btoa(s);
  }
  return JSON.stringify(out);
}
