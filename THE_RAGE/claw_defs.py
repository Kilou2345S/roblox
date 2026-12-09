# THE RAGE — définitions partagées des griffes (mains)
# Utilisé par build_model.py (géométrie) et build_rig.py (os des doigts).
# Les griffes sont longues, effilées et crochues vers le bas, conformes
# à la nouvelle référence (gantes-griffes énormes).

PALM_CENTER = (1.22, 0.012, 1.60)   # x multiplié par S (±1)
PALM_SCALE = (0.185, 0.06, 0.145)

# (nom, zoff à la base, longueur relative, écartement z par phalange, rayon base)
CLAWS = [
    ("Index", -0.085, 1.15, -0.020, 0.036),
    ("Middle", -0.028, 1.30, -0.006, 0.038),
    ("Ring", 0.030, 1.18, 0.006, 0.036),
    ("Pinky", 0.088, 0.92, 0.018, 0.032),
]

# longueurs de phalanges (multipliées par flen puis par S)
CLAW_SEGMENTS = [0.155, 0.135, 0.125]
# affûtage du rayon : base -> pointe (pointe quasi piquante)
CLAW_TAPER = [1.0, 0.72, 0.45, 0.05]
# crochet vers le bas (offset y cumulé par phalange, multiplié par S pour x, y direct)
CLAW_CURL = [0.020, 0.065, 0.135]

# pouce-griffe : 4 points en espace modèle (x multiplié par S)
THUMB_POINTS = [
    (1.16, -0.075, 1.50),
    (1.24, -0.150, 1.455),
    (1.31, -0.205, 1.400),
    (1.36, -0.245, 1.335),
]
THUMB_RADII = [0.040, 0.030, 0.019, 0.040 * 0.05]
