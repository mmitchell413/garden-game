"""Field guide palettes. Row order and the original asset IDs are save-compatible.
Names with spaces use underscores. Plumages depict one typical adult colour form.
"""

# Common name, species, back, breast, tail, bill colour, face pattern, silhouette.
BIRDS = """
Northern_cardinal Cardinalis_cardinalis ce3d39 ed4539 992937 f46b32 mask crest
Carolina_wren Thryothorus_ludovicianus 9d572e f1c186 754028 483630 brow wren
Common_kingfisher Alcedo_atthis 168fb4 f39b42 137599 34313b king spear
Blue_jay Cyanocitta_cristata 548ccf f7f1e3 31589a 373340 jay crest
European_greenfinch Chloris_chloris 898f43 b9bd48 585638 d99c78 plain finch
Purple_finch Haemorhous_purpureus a45066 e18b99 734944 7b5147 brow finch
Horned_lark Eremophila_alpestris a58b6c f8e190 583e32 493632 lark horns
Great_tit Parus_major 838a42 ffd74c 525d66 34303a tit round
Bohemian_waxwing Bombycilla_garrulus a18d83 b8a798 594f54 383037 wax crest
European_bee-eater Merops_apiaster a55430 53bdb8 3e8488 3a3030 eater spear
Orchard_oriole Icterus_spurius 37303b b85b31 322935 362937 hood slim
Snow_bunting Plectrophenax_nivalis 393741 fffdf1 473e45 39313a snow finch
Rose-breasted_grosbeak Pheucticus_ludovicianus 322f39 f04453 312b35 f8c4a8 hood finch
White-throated_dipper Cinclus_cinclus 4d5260 fff7e7 413737 39333b dip short
Willow_warbler Phylloscopus_trochilus 8c9149 f1e595 676337 765235 brow slim
Eurasian_jay Garrulus_glandarius b88875 e4b999 39313b 3a3235 moustache round
Black-capped_chickadee Poecile_atricapillus 79818b f5dfbe 46424a 37313a tit round
Indigo_bunting Passerina_cyanea 3062bc 4c93df 294a92 665f6b plain finch
American_goldfinch Spinus_tristis f4c328 ffdf32 342e36 e2904b cap finch
Cedar_waxwing Bombycilla_cedrorum b6895f f2d17a 595058 36313a wax crest
Common_redstart Phoenicurus_phoenicurus 74777d eb793d d9602b 373036 redstart slim
Budgerigar Melopsittacus_undulatus 6eae43 84c74e 336e74 e5c173 budgie hook
Red-breasted_nuthatch Sitta_canadensis 6887a5 e88842 475465 414353 stripe short
House_finch Haemorhous_mexicanus 936b54 e95645 6f5247 776458 red finch
Steller's_jay Cyanocitta_stelleri 3264af 356bc3 254391 302c35 hood crest
Eurasian_hoopoe Upupa_epops c68854 f3b878 37313b 443437 plain fan
White_wagtail Motacilla_alba 959ba3 fff8ea 343039 373336 tit long
European_starling Sturnus_vulgaris 3d5258 436963 473b52 f2b947 star slim
Baltimore_oriole Icterus_galbula 38303a ff9426 392f39 352e39 hood slim
Scarlet_tanager Piranga_olivacea e5372e f84a32 312b36 b99a78 plain round
"""

# Original six wing IDs keep their shader pattern numbers.
BUTTERFLIES = """
Common_blue Polyommatus_icarus 6695e1 b6d0ff blue
Clouded_yellow Colias_croceus f4bf29 f9dc60 lemon
Orange-tip Anthocharis_cardamines fa8424 fff9e6 rose
Peacock Aglais_io b53828 82402c peacock
Small_copper Lycaena_phlaeas f07a28 b96437 copper
Small_white Pieris_rapae fffce4 e0e5d3 snow
"""

# Ten moths, ten bees, ten dragonflies. Primary and secondary pigment.
BUGS = """
Luna_moth Actias_luna 9ce1a4 d8efa0
Rosy_maple_moth Dryocampa_rubicunda f588a6 ffe176
Cinnabar_moth Tyria_jacobaeae e23939 413640
White_ermine Spilosoma_lubricipeda fff8dc 483839
Garden_tiger Arctia_caja e45132 684334
Light_emerald Campaea_margaritaria aecf85 f6f4ca
Elephant_hawk-moth Deilephila_elpenor d75483 99924c
Magpie_moth Abraxas_grossulariata fff9ea f4b141
Polyphemus_moth Antheraea_polyphemus c88750 f0b876
Cecropia_moth Hyalophora_cecropia 6b4544 e65a3b
Western_honey_bee Apis_mellifera e9a543 c7e0e5
Blue_orchard_bee Osmia_lignaria 376683 b5d3e5
Red-tailed_bumblebee Bombus_lapidarius dd4a27 c9c8c8
Green_orchid_bee Euglossa_dilemma 2aa66f b6ddd4
Tawny_mining_bee Andrena_fulva c46329 f0dcc4
Blue-banded_bee Amegilla_cingulata 70cae3 bde5ef
Garden_bumblebee Bombus_hortorum f1c238 e1e1db
Violet_carpenter_bee Xylocopa_violacea 413749 7760ab
Tree_bumblebee Bombus_hypnorum b96130 c8dbe4
Early_bumblebee Bombus_pratorum eeb831 d4d8d8
Ruddy_darter Sympetrum_sanguineum d83532 e5e2ce
Broad-bodied_chaser Libellula_depressa 78b5e2 d3e6ec
Common_green_darner Anax_junius 45a653 b8ded8
Wandering_glider Pantala_flavescens f6ad33 f4e2b0
Roseate_skimmer Orthemis_ferruginea db65a2 e3d9e5
Flame_skimmer Libellula_saturata e65c28 ff9d36
Golden-ringed_dragonfly Cordulegaster_boltonii e4bf3b d9e5dc
Scarlet_darter Crocothemis_erythraea ee3932 f7d998
Widow_skimmer Libellula_luctuosa 8c9bc3 e4e9ef
Twelve-spotted_skimmer Libellula_pulchella 9eacc1 e5f1f4
"""

# Stable ID, common name, species, body, fins, depth, silhouette, game record limits, markings.
FISH = """
minnow Eurasian_minnow Phoxinus_phoxinus 8c9e72 918e5b .68 0 4 12 mottled
perch Yellow_perch Perca_flavescens c8bc50 f58a39 1 1 12 31 bars
petal Redside_dace Clinostomus_elongatus bdc5b7 947c69 .72 1 9 19 red
sun Pumpkinseed Lepomis_gibbosus 85b89a e98937 1.18 1 13 27 pumpkin
maple Common_carp Cyprinus_carpio b78b48 995b39 .92 3 22 54 scales
frost Rainbow_trout Oncorhynchus_mykiss 87a997 767777 .81 1 18 46 rainbow
blush Rainbow_shiner Notropis_chrosomus e77791 6eacd2 .71 1 6 15 stripe
melon Tiger_barb Puntigrus_tetrazona f5b44d e55b32 .95 2 9 19 tiger
acorn Stone_loach Barbatula_barbatula ac905e 886342 .62 3 10 17 mottled
ice Arctic_char Salvelinus_alpinus 728b90 df7953 .81 1 24 52 char
iris Three_spot_gourami Trichopodus_trichopterus 8eaacd 6683aa 1.08 2 12 24 twin
mango Bluegill Lepomis_macrochirus 769967 dd9737 1.21 1 17 34 gill
cider Brown_bullhead Ameiurus_nebulosus 937548 695540 .85 4 21 55 mottled
pearl Common_roach Rutilus_rutilus bbc1b9 d15d45 .86 2 10 26 silver
sprout Rosy_barb Pethia_conchonius ec8864 bf4f37 .87 1 7 16 spot
lagoon Buenos_Aires_tetra Psalidodon_anisitsi a5cad0 e76539 .84 2 5 11 spot
russet Common_rudd Scardinius_erythrophthalmus d8b572 e34430 1.02 1 15 38 scales
dusk Weather_loach Misgurnus_anguillicaudatus 9a794c 785736 .55 4 9 22 stripe
lotus Goldfish Carassius_auratus fca238 ef692a 1.08 2 25 61 gold
lime European_perch Perca_fluviatilis 8e9e4d e9662f 1.04 1 14 31 bars
pumpkin Redbreast_sunfish Lepomis_auritus 659087 e4552e 1.15 1 17 32 gill
silver Common_dace Leuciscus_leuciscus aabac3 878785 .71 1 9 20 silver
cress Spined_loach Cobitis_taenia cab071 926b44 .57 3 8 18 chain
coral Brook_trout Salvelinus_fontinalis 768451 d55537 .81 1 26 64 char
plum Blacknose_dace Rhinichthys_atratulus a98974 c27c50 .68 2 6 13 stripe
midnight Largemouth_bass Micropterus_salmoides 748956 68704d .96 1 16 40 stripe
daffodil Lemon_tetra Hyphessobrycon_pulchripinnis f6dd75 e1bb38 .87 2 4 10 lemon
blue Blue_catfish Ictalurus_furcatus 6c91ab 495e78 .83 4 20 51 silver
olive Tench Tinca_tinca 898545 574e39 1.02 3 17 39 olive
snow Lake_trout Salvelinus_namaycush 627c80 687176 .81 1 23 60 pale
rain Brown_trout Salmo_trutta b9a06b a27754 .81 1 21 44 trout
honeydew Grass_carp Ctenopharyngodon_idella a6a568 777652 .79 2 20 53 scales
brick Clown_loach Chromobotia_macracanthus f69938 df5733 .89 3 11 21 tiger
violet Black_crappie Pomoxis_nigromaculatus a2b6a2 707f70 1.17 2 16 33 mottled
"""


def rows(text):
    return [[word.replace("_", " ") for word in line.split()] for line in text.strip().splitlines()]


def slug(name):
    """The name of a model file or of the function that makes it."""
    return name.lower().replace("'", "").replace("-", "_").replace(" ", "_")
