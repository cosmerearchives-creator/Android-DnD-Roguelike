extends RefCounted
## Old Sewers, floor 2. The layout is read from the concept picture one metre
## cell at a time: '.' is rock, 'f' dry floor, 'w' shallow water. Positions are in
## the picture's pixels, the same as sewer_level.gd, so the picture can be
## checked against the game directly. Cell (0,0) of ROWS is cell (X0,Z0).

const X0:=-65
const Z0:=-36

const ROWS:PackedStringArray=[
	".......................................................................................................................",
	".......................................................................................................................",
	".............................fffff....................................................ff...............................",
	"............................fffffff.............................fffffff.........fffffffff..............................",
	"............................fffffff.............................ffffffff........ffffffffff.......ff....................",
	"...............................ffff......fff....................ffffffff........fffffffffff......ff....................",
	"................................fff.....fffffff.................ffffffff.......ffffffffffff.....fff....................",
	".................................ff.....fffffff................fffffffff.......ffff.......fffffffff...w................",
	".................................ff.....fffffff..............ffffffff..........fff..........fffffffffwww...............",
	".................................ffffffffffffff.............fffffffff.........fff................fffwwwwww.......f.....",
	"....................................fff....ff.........fffffffffffffff........ffff................ffwwwwwwww......ff....",
	"...........................................ff........ffffffffffffffffff.....fffff................ffffffwwwwf.....ff....",
	"...........................................ff.......ffffff....fffffff.......fff......ffffffff.....ffffffwwfff....ff....",
	".........................................ffffff....ffffff........fff........fff.....fffffffff....fffffff.ffffff.fff....",
	"....................................ffffffffff.....fffff.........fff........fff.....fffffffff....fff.........ffffff....",
	"...................................fffffffffff.....fffff.........ffff.......fff......fffffffff..ffff.........ffffff....",
	"..................................ffffffffffff......ffff.......fffffffff....fff.......ffffffffffffff...........ffff....",
	"........fffffff...................ffffffffffff.....fffff......ffffffffff....ffff............fff.................fff....",
	"........ffffffff..................ffffffffffffffffffffff.....ffffffffffff...fffff...............................fff....",
	".......fffffffff.....................fff...fffffff..ffff.....ffffffffffff.fff...ff......................ffff....fff....",
	".......fffffffff.....................ff..............ff......fff.....fffffff.....ff..........f..........fffff..ffff....",
	".......fffff.................ffff....................ff.......ff.....fffffff.....ffffffffffffff.........fffffffffff....",
	"........ffff................fffff....................ffff............ffffffff...ffffffffffffff.....fffffffffffffff.....",
	"..........f.........ff.ffffffffff...ff..............fffff...................ffffff..ff............fffffffffff..........",
	"..........ff.......fffffffffffffffwwff..........fffffff......................ffff.................f....fffff...........",
	"..........ff......ffffffffffffffffwwfff........ffffffff..ff..................fff..................f....................",
	"..........ff......fffff......fffffffffff.......ffffffff..ff......w...........fff.................ff....................",
	"..........ff......ffff.......fffffffffff.......ffffffffffff......ww..........fff.................f.....................",
	".........fff......fff.........fff.fff..........ffffffffffffff...fwww.........fff.........................f.............",
	".........fff......fff...........................fffffffffffffffffffff........fff..ww.................fffff.............",
	".........fff......fff...........................ffffffff......ffffffffff..fffffffffww....f..........ffffff.............",
	"........ffff......ffff...........................ffffff........ffffffff....fffffffffffffff..........ffffff..fffff......",
	".......fffff.....ffffffff..........w......ff.....ffffff.......fffff...............fffffff......fff..ffffff..fff........",
	"..fffffffffffffffffffffffffffff...wwwf.ffffffffffffffff.......fffff................fffff.......fffffffffff..ff.........",
	"..ffffffffffffffffffffffffffffffffwfffffffffffffffffffff.wwwwwwwfff................ffff.......ffffffffffff..fff....f...",
	"..ffffffffffffffffffffffffffffwfffwffffffffffffffffffffffwfwwwwwwww................fff.......ffffffffffff...fff....ff..",
	"..fffffff.......fffffffffffffwwffwwfffff..ffffffffffffffffff..wwwwwwwwf.ff.ffff.f..fff......fffffffffffff...fff.....f..",
	"..fffff..........ffffff.ffffwwwwwwfffff.........fffffffffff......fwwwwffffffffffffffff.....fffffffffffffff.ffff....fff.",
	"..................fff........fffwwfff...........fffffffffff.........fffffff....fffffff....fffffffffffffffffffff....fff.",
	"..................fff.........fffffff............fffffffff..........fffffff....fffffff....fffffffffffffffffffff..fffff.",
	"...................f..........fffffff..............ffffff..........fffffff.....fff........fffffffffffffffffffff..fffff.",
	"...................f.........ffffffff................fff.......................fff.........ffffffffffffffffffffffffff..",
	"..................ff.........ffffffff......f.........ff.......................ffff........fffffffffffffffffffffffffff..",
	".............ff...fff...fffffffffffff.....ffffffff...........................fffff.......ffffffffffffffffffffffffffff..",
	"............fffffffff...ffffff.....f.....fffffffff...........................ffff.......fffffffffffffffffffffffffffff..",
	"............ffffffffff...fffff...........ffffffffffffffffffffff............ffffff......ffffffffffffffffffffffffffffff..",
	".........ffffffffffff......f.............fffffffffffffffffffffff...........ffffff......ffffffffffffffffffffffffffffff..",
	"........fff........ff...............f....fffffffff........f....f...........fffffff..fffffffffffffffffffffffffffffffff..",
	"....f..fff.........ff..............ff...fffffffff.......................ffffffffffffffffffffffffffffffffffffffffffff...",
	"....fffff..........fff............ffff..ffffff........................fffffffffffffff..ff....fffffffffffffffffffffff...",
	".....fff...........ffff........fffffffffffffff........................fffffffffffff...........ffffffffffffffffffffff...",
	".....fff............ffffffffffffffffffffffffff........................ffff...fffff.....w......ffffffffffffffffffffff...",
	".....fff.............fffffffffffffffffffffff...........................fff...fff......www.......ffffffffffffffffffff...",
	"....ffff.........................fffffff.....................w.........fff....ff......www.........ffffffffffffff..ff...",
	"....ffff..........................fffff.....................wwwf.......fff....ff......ww...........ff.fffffffff...ff...",
	"....ffff............................ff......................wfw........ff....fff......www..............fffff......f....",
	"....ffff..www.......................ff.........ff...fff.....wff..............fff......www..............ffff............",
	"....fffffffwww......................ff........fff..ff..ff...fff.....f........fff......ffff.ww..........ffff............",
	"....ffffffffwww..........ffffffff..ffffffffffffff..ff..fffffffffff.fff.......ffff.fffffffffwww.w........fff............",
	"...........wwwfff........ffffffffffffffffff...ffffffffffffffffffffffff........ffffffffffffffwwwww......ffff............",
	"...........wfwffwf.......fffffff...fffffff..........ffffffffffffffffff................ffffffwwwww.w.....ff......f......",
	"...........wwwwwww.......fffffff...ff................fffffffffffffffff.................fffffwwwwwwwww...ff.....ff......",
	"...........wfffwww.......ffffff....ff................fffffffffffffffff..................fffffwwwwwwwwfffffffffffff.....",
	"..........ffffffwww....ffff........ff..............ffffffffffffffffffff.................fffffffffffffffffffffffffff....",
	"..........ffwfwwwwww..fffff........ff...........ffffffffffffffffffffff..................fffffffffffffffffffffffffff....",
	"............wwwwwwfwwffffff........fffffff......ffffffffffffffffffffff.......ffffff.....ffffffffffffffffffffffffff.....",
	".............fwffwf................ffffffff.....fffffffffffffffffffffff......fffffff....ffff..fffffffffffffffffff......",
	"..............ffff................fffffffff....fffffffffffffffffffffff.......fffffff....ffff...........ffffffff........",
	"...............................ffffffffffff....fff....fff..fffffffff.f.......fffffff....ffff...........ffffffff........",
	".............................ffffffffffffff................fffff.............ffffff.....fwwf...........fff.............",
	".............................ffff..ffffffff................fffff.............ffffff....ffwff.........fffff.............",
	"......................fffff..ff....ffffffff...............ffffffff...........fffffffffffwwf...........ffff.............",
	".......................ffff.fff....ffffffff............fffffffffff.........ffffffffffffwww.............ff..............",
	"......................fffff.fff........ffff............fffffffffffffffffffffffffffffwwwwf..............................",
	"......................ffffffffff.......ff................ffffffffffff.ff.fffffffffffwwff...............................",
	"......................ffffffffff..........................fffffffff.........fff........................................",
	".......................ffffffff........................................................................................",
	".......................................................................................................................",
	".......................................................................................................................",
	".......................................................................................................................",
]
const ENTRANCE:=Vector2(98,442)
const GATE:=Vector2(38,442)
const WAY_OUT:=Vector2(44,442)
const DESCEND:=Vector2(1348,583)
const TORCHES:=[[412,37],[1140,37],[555,63],[880,76],[1270,167],[1478,180],[711,206],[984,219],[568,245],[256,297],[100,271],[711,388],[984,388],[87,414],[373,440],[555,466],[230,492],[1491,518],[1231,531],[1036,557],[620,596],[425,648],[1413,648],[789,713],[48,726],[997,739],[620,765],[360,791],[1140,791],[1426,817],[230,856],[867,882],[724,882]]
## Round iron drains: [x, y, radius in metres].
const DRAINS:=[[242,443,2.0],[689,505,2.0],[1017,267,2.0],[1017,636,2.0],[463,670,2.0],[783,773,2.0],[1345,580,3.4]]
## Purple glow for the big chamber: [x, y].
const GLOWS:=[[1345,540],[1250,570],[1445,570],[1345,660]]
## Kobolds along the way to the chamber: [kind, x, y].
const SPAWNS:=[["Kobold",243,375],["Kobold",308,479],["Kobold",243,466],["Kobold",503,427],["Kobold",503,440],["Kobold",516,427],["Kobold",529,440],["Kobold",620,479],["Kobold",633,401],["Kobold",750,492],["Kobold",1049,557],["Kobold",1075,440],["Kobold",984,479],["Kobold",1049,609],["Kobold",1088,635],["Kobold",1036,622],["Kobold",1075,622],["Kobold",1218,648],["Kobold",1257,609],["Kobold",1244,661]]
