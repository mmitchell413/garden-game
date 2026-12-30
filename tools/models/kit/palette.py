"""The named colors. Use these before you mix a new one, so that pieces from different scripts match.

A name with several colors is for things that should vary, such as leaves: color = LEAF[i % 3].

The game's shader pulls browns, clay and dull reds towards honey oak, also on parts that are not wood. BRICK, ROSE,
CLAY and OAK all look browner there than here. HAT_RED stays red."""
# Wood, from dark to pale
DARK = "6c3b2b"
WALNUT = "8a5637"  # Furniture. BARK is for bark
OAK = "ab673e"
PINE = "c98a50"
HONEY = "d49251"
PALE_WOOD = "e2bd84"

# Bark, twigs and willow
BARK = "85563a"
TWIG_BARK = "7d5a40"
HAZEL = "96704c"
WILLOW = "b98f4c"
WILLOW_DARK = "8a6a38"
BAMBOO = "d2b566"
BAMBOO_GREEN = "9fae5c"

# Metal
BRASS = "e1ad62"
IRON = "464553"
RUST_IRON = "634938"

# Cloth, paint and rope
CREAM = "fff0be"  # A buttery cream, for piping and petals
PAPER = "f7ebd3"  # The cream of the style brief, for paper and pale paint
LINEN = "f3e4c3"
ROPE = "f2d397"
MUSTARD = "dfa544"
GOLD = "e3aa4c"  # Hardly differs from MUSTARD, which is the one to use
BUTTER = "f2c45a"
ROSE = "d98a7c"
BRICK = "b9503c"
HAT_RED = "c8473a"  # Hats, ripe fruit and paint that has to stay red
MULBERRY = "8a4f68"
PLUM = "5b4a68"
LAVENDER = "a995c9"
WASHED_BLUE = "a9d3e0"
SLATE = "5f7f93"
TEAL = "39796e"
SAGE = "8aa07c"
DEEP_SAGE = "7d9472"
JADE = "689453"
KALE = "4b7548"  # Deep foliage
MINT = "9cc588"
FLEECE = ("f3e8d0", "e9dabd", "f8f0de")

# Clay, earth, stone and water
CLAY = "c67a52"
CLAY_DARK = "9c573d"
EARTH = "5d4538"
RIVER = ("a59a8b", "c7baa4", "9d97a0")
PEBBLES = ("c9bda9", "a9a49e", "cfa98a", "e0d6c4", "8f979c")
WATER = "86b0b4"
SHELLS = (("f0d2b8", "d99a7c"), ("f3e6cf", "d8b48c"), ("e6b49c", "bf7a62"), ("e9dcc8", "a98f80"))

# Painted boards that take turns
CREAMY = ("f1e3c4", "eadab8", "f5e9ce", "e6d5b2")

# Plants
LEAF = ("6f9345", "8fae50", "7da04a")
BLADES = ("6f9345", "8aa650", "7a9c4b")
LAWN = ("9fc056", "aecb62", "8fb04c", "b6d06e")
MOSS = ("779643", "9dad56", "aec063")
STRAW = ("dcb25c", "e8c678", "c9994a", "d4a650")
CONE = ("9b6238", "b5774a", "86522f")
