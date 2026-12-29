"""The shared library for making models. See docs/modeling.md for how to use it.

    core      vectors, paint, mix, smooth, Model
    relief    Relief, the mesh to start every model with
    palette   the named colors
    marks     what a part is made of, for the shader
    place     planes, turns, circles, curves
    shapes    balls, hoops, sheets, cut shapes
    wood      boards, timbers, turned legs, drawers, logs, twigs, bamboo
    plants    flowers, leaves, grass, moss, fruit, cones
    motifs    carved and painted motifs
    rope      rope, cord, weaving
    cloth     cushions, pads, cloth, wool
    pottery   pots, cups, soil, jar lids
    stone     stones, pebbles, hollow trunks
    shells    scallops and whelks
    files     save and run

Modules of the kit never import a model script. cloth and stone, and what uses them, need bpy.
"""
