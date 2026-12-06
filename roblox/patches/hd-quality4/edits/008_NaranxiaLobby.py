SCRIPT = 'NaranxiaLobby'
WHY = 'The yard tells the clients its box (attributes Centre and Yard on the model): the camera of a hero in the lobby stays inside it, since the roofs and the decor are not seen by the camera\'s ray (only the floor, the walls and the towers are).'
TEST = 'In the lobby, walk to a corner and turn the view all round, zoom out: the camera never sits inside a tower roof or behind a wall.'
EDITS = [
 ('\tL.Name = "NaranxiaLobby"\n\tpcall(function() L.ModelStreamingMode',
  '\tL.Name = "NaranxiaLobby"\n'
  '\t-- hd-quality4: the box a camera may be in (half sizes over the walk of 45 x 33; up to 27 studs over the floor, under the tower roofs)\n'
  '\tL:SetAttribute("Centre", LOBBY)\n'
  '\tL:SetAttribute("Yard", Vector3.new(46, 27, 34))\n'
  '\tpcall(function() L.ModelStreamingMode'),
]
