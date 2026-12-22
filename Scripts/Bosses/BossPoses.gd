class_name BossPoses
extends RefCounted
## How each boss of regions 21-32 throws each of his own blows (Dec 22, the owner: every power has its
## own movement). A blow is three poses: held all through it, gathered (follows wind 0..1) and let go
## (follows strike 1..0). The names are the channels BossRig reads; what is not named stays at rest.

const OF := {
	"quarry": {
		"boulders": [{}, {"nx": -270, "ny": -30, "lean": 0.12, "hop": 24, "head": -0.1}, {"nx": 190, "ny": -430, "lean": -0.2, "hop": -20}],
		"slam": [{}, {"nx": -200, "ny": -480, "fx": -60, "fy": -450, "lean": -0.24, "hop": -30, "head": -0.3}, {"nx": 130, "fx": 130, "lean": 0.17, "hop": 44, "head": 0.3}],
		"waves": [{}, {"nx": -210, "fx": -190, "lean": 0.13, "hop": 34, "head": 0.2}, {"nx": 210, "fx": 200, "lean": -0.06, "hop": -10, "head": -0.2}],
		"rain": [{}, {"nx": -70, "ny": -190, "fx": -50, "fy": -230, "lean": -0.34, "hop": -40, "head": -0.55}, {"ny": -70, "fy": -110, "lean": -0.2, "head": -0.8}],
		"rush": [{"lean": 0.1, "head": 0.25, "hop": 20}, {"nx": 60, "fx": 70, "lean": 0.1, "head": 0.3, "hop": 36}, {"head": -0.5, "lean": -0.14}]},
	"steppe": {
		"bars": [{}, {"la": -0.32, "hy": -130, "hx": 20, "hop": -30}, {"la": -0.32, "hy": 110, "hx": 20, "hop": 60, "lean": 0.12}],
		"sweep": [{}, {"hx": -200, "hy": 70, "la": -1.85, "lean": -0.3, "hop": 50}, {"hx": 150, "hy": 110, "la": 1.4, "lean": 0.34, "fore": 110}],
		"rain": [{}, {"hx": -60, "hy": -240, "la": -0.35, "lean": -0.24, "head": -0.5}, {"hx": 90, "hy": 60, "la": 1.7, "lean": 0.2}],
		"volley": [{"la": 1.25, "hop": 60, "fore": 80}, {"hx": -120, "hy": -40, "head": 0.1}, {"hx": 70, "lean": -0.08}],
		"rush": [{"la": 1.25, "lean": 0.24, "hop": 70}, {"hx": -150, "hop": 40, "fore": -60}, {"hx": 200, "lean": 0.16, "fore": 120}]},
	"stapler": {
		"volley": [{"rear": -0.22}, {"op": 0.4}, {"op": -0.1, "x": -34, "rear": -0.06}],
		"rush": [{"op": 0.25, "y": 8}, {"op": 0.5, "x": -110, "tail": 1.0}, {"op": -0.3, "x": 130}],
		"thorns": [{}, {"rear": -0.62, "op": 0.12, "y": -20}, {"rear": 0.2, "x": 40, "y": 26}],
		"slam": [{}, {"rear": -0.34, "op": 0.7, "tail": 1.0}, {"y": 30, "tail": -1.0}],
		"gates": [{}, {"op": 1.02, "x": -30, "tail": 0.6}, {"op": -0.06, "x": 60, "rear": 0.05}]},
	"sharpener": {
		"inhale": [{"open": 1.0, "core": 0.9, "spin": -13.0}, {"size": 0.1}, {"open": -0.8}],
		"spin": [{"spin": 22.0, "open": 0.3, "fork": 0.7}, {"y": 14}, {"y": -20}],
		"boomerang": [{}, {"open": 0.8, "spin": -9.0, "x": -50, "core": 0.4}, {"open": -0.4, "x": 60, "spin": 16.0}],
		"rush": [{"spin": 9.0, "fork": 0.4}, {"spin": 22.0, "x": -40, "size": -0.05}, {"x": 40}],
		"burst": [{}, {"size": 0.2, "open": 1.0, "core": 1.2, "shake": 1.0}, {"size": -0.17, "core": -0.4, "spin": 26.0}]},
	"folded": {
		"swarm": [{}, {"wu": 0.95, "span": -0.38, "n1": 0.6, "n2": 0.8, "hop": 26}, {"wu": -1.0, "span": 0.1, "n1": -0.4, "hop": -50}],
		"swoop": [{"wu": 0.55, "lean": 0.24, "n2": 0.9, "legs": -60}, {"wu": -0.9, "lean": -0.4, "hop": -40}, {"wu": 0.3, "legs": 100}],
		"bars": [{}, {"n1": -0.6, "n2": 0.25, "n3": -0.7, "head": -1.1, "wu": 0.3, "hop": 10}, {"n1": 0.7, "n2": 1.6, "n3": 0.7, "head": 0.4}],
		"volley": [{}, {"wu": -0.95, "lean": -0.2, "hop": -26}, {"wu": 1.15, "lean": 0.22, "hop": 34, "n2": 0.5}],
		"slashes": [{"hop": -20}, {"nu": -1.15, "lean": 0.16, "n2": -0.3}, {"nu": 1.7, "lean": -0.24, "n2": 0.8}]},
	"pinboard": {
		"volley": [{}, {"ly": -260, "ry": -260, "lx": 80, "rx": -80, "mask": 0.25}, {"lx": 420, "rx": 60, "ly": -110, "ry": -110, "sway": 0.16}],
		"slashes": [{}, {"lx": 360, "rx": -360, "ly": -120, "ry": -160, "hop": 14}, {"lx": -120, "rx": 130, "ly": -20, "ry": -60, "hop": -24}],
		"slam": [{}, {"ly": -400, "ry": -400, "hop": -70, "mask": -0.3}, {"ly": 90, "ry": 90, "hop": 90, "mask": 0.3}],
		"sweep": [{}, {"lx": -80, "rx": -420, "ly": 20, "ry": 40, "sway": 0.4}, {"lx": 520, "rx": 130, "ly": 60, "ry": 60, "sway": -0.4}],
		"rain": [{}, {"lx": 130, "rx": -130, "ly": -430, "ry": -430, "mask": -0.5}, {"lx": 130, "rx": -130, "ly": -40, "ry": -40, "hop": -80}]},
	"postal": {
		"swarm": [{}, {"fins": 1.5, "hx": -90, "hy": 40}, {"fins": -1.0, "hx": 60, "hy": -30}],
		"blink": [{}, {"coil": 1.0, "fins": -0.6}, {"coil": -0.2, "fins": 0.6}],
		"gates": [{}, {"hx": -230, "hy": -60, "amp": 0.9, "rot": -0.2}, {"hx": 230, "hy": 20, "amp": -0.8}],
		"mines": [{"amp": 0.5}, {"hy": 150, "rot": 0.5}, {"hy": -110, "rot": -0.5, "fins": 0.8}],
		"rain": [{}, {"hy": -230, "hx": -140, "rot": -1.15, "amp": 0.3}, {"hy": -40, "rot": 0.4}]},
	"glacier": {
		"thorns": [{}, {"hy": -210, "hx": -10, "ha": -0.3, "face": -0.04}, {"hy": 110, "hx": 20, "face": 0.05, "crown": 0.5}],
		"rain": [{}, {"crown": 1.0, "hop": -46, "lid": 1.0, "hy": 90, "fy": 90}, {"crown": -0.6, "hop": 26}],
		"burst": [{}, {"lid": 1.0, "hx": -80, "fx": 80, "hy": -60, "fy": -60, "ha": -0.5, "fa": 0.5, "hop": 20}, {"hx": 80, "fx": -70, "ha": 0.8, "fa": -0.8, "crown": 0.8, "hop": -30}],
		"waves": [{}, {"hx": -60, "ha": -0.5, "hy": -30, "face": -0.07}, {"hx": 100, "ha": 1.35, "hy": 10, "face": 0.08}],
		"boulders": [{}, {"hx": -80, "hy": -420, "ha": -0.7, "lid": 0.6}, {"hx": 70, "hy": -120, "ha": 1.15}],
		"sweep": [{}, {"fx": -60, "fy": -260, "fa": -0.5, "face": 0.08, "lid": 0.5}, {"fx": 130, "fy": -40, "fa": 1.3, "face": -0.08}]},
	"highlighter": {
		"bars": [{}, {"tail": 0.35, "bend": -0.4, "pen": -0.7, "hop": -40}, {"tail": 0.1, "bend": 0.1, "pen": 0.7, "hop": 40}],
		"slashes": [{"hop": 24}, {"tail": -0.45, "pen": -0.9}, {"tail": 0.5, "bend": 0.1, "pen": 1.2, "x": 30}],
		"echo": [{}, {"hop": 130, "tail": -0.4, "head": 0.4}, {"hop": -70, "head": -0.3, "tail": 0.4}],
		"spiral": [{"hop": -100, "whirl": 1.0}, {"bend": -0.12}, {"bend": 0.06}],
		"rush": [{"hop": 50, "tail": -0.5}, {"hop": 50, "x": -110, "head": 0.3, "front": 130}, {"x": 150, "hop": -20, "front": -40}]},
	"observatory": {
		"mines": [{"orb": 1.5}, {"bx": 60, "by": -170, "hy": 26}, {"bx": 170, "hy": -14}],
		"hands": [{"bx": 300, "by": -500, "orb": 3.0}, {"hy": 30}, {"hy": -20}],
		"burst": [{}, {"ax": -90, "bx": 90, "hy": 120, "size": -0.25, "orb": 5.0}, {"hy": -40, "size": 0.45}],
		"spin": [{"ax": 150, "bx": -150, "orb": 7.0, "size": 0.12}, {"hy": 40}, {"hy": -20}],
		"rain": [{}, {"bx": 70, "by": -1080, "hx": -60, "hy": 40}, {"bx": 130, "by": 6, "hx": 50}]},
	"scissors": {
		"slashes": [{}, {"nu": -1.2, "na": -4.3, "fu": 0.5, "fa": -0.2, "lean": -0.3}, {"nu": 0.55, "na": -1.9, "fu": -0.7, "fa": -3.4, "lean": 0.3, "x": 80}],
		"swoop": [{"nu": -1.7, "na": 0.7, "fu": -1.5, "fa": 0.6, "lean": 0.5}, {"lean": -0.7, "hop": 40}, {"nu": 1.9, "na": -2.7, "fu": 1.7, "fa": -2.6}],
		"boomerang": [{}, {"nu": -1.9, "na": 0.9, "lean": -0.36, "hop": 24}, {"nu": 0.5, "na": -2.2, "lean": 0.38, "x": 70}],
		"blink": [{}, {"nu": -0.75, "na": -4.0, "fu": -0.45, "fa": -3.6, "hop": 50}, {"nu": -0.2, "na": -1.4, "fu": 0.3, "fa": -2.6}],
		"sweep": [{}, {"nu": 0.75, "na": 0.9, "fu": 0.6, "fa": 0.8, "lean": 0.2, "x": -90, "hop": 60}, {"nu": 0.45, "na": -2.2, "fu": 0.35, "fa": -2.0, "lean": 0.4, "x": 120, "hop": 50}]},
	"typewriter": {
		"rain": [{"keys": 0.6}, {"fan": 0.4, "tilt": -0.03}, {"fwd": 0.5, "fan": -0.2, "hop": 14}],
		"volley": [{"keys": 1.0, "fan": 0.1}, {"cx": -60}, {"fwd": 1.0, "cx": 40}],
		"bars": [{"bell": 1.0}, {"cx": -170, "paper": 0.1}, {"cx": 170, "tilt": 0.05}],
		"slam": [{}, {"hop": -60, "tilt": -0.12, "fan": 0.4}, {"hop": 26, "tilt": 0.06, "fan": -0.25}],
		"swarm": [{"keys": 0.5}, {"paper": 0.5, "fan": -0.1}, {"paper": -0.45, "fan": 0.2}],
		"waves": [{}, {"tilt": -0.2, "hop": -20, "bell": 1.0}, {"tilt": 0.09, "hop": 18, "cx": 120}]},
}
