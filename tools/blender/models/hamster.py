"""The hamster. One smooth body mesh plus rigid limbs; every clip is played by hamster.gdshader.

Channel use differs from the world meshes:
  UV.y (glow)  1 = absolute colour, 0 = fur (COLOR.r belly mask, .g patch mask, .b dorsal stripe)
  UV2.x (amp)  body part id     UV2.y (tint) cloth colour mask
"""
from hc.kit import *
from hc.registry import model

BODY, HEAD, ARM_L, ARM_R, LEG_L, LEG_R, TAIL, EYE, TOOL, CARRY = range(10)
SKIN = '#f4a79d'


def part(g, pid, absolute=True):
    g.A[:] = pid
    g.E[:] = 1.0 if absolute else 0.0
    return g


def body_sdf(p):
    d = sd_ell(p, (0, 0.27, -0.01), (0.285, 0.262, 0.262))
    d = smin(d, sd_ell(p, (0, 0.612, 0.0), (0.262, 0.212, 0.232)), 0.09)
    for s in (-1, 1):
        d = smin(d, sd_ell(p, (s * 0.158, 0.528, 0.080), (0.150, 0.128, 0.142)), 0.075)
        d = smin(d, sd_ell(p, (s * 0.145, 0.125, 0.045), (0.135, 0.12, 0.145)), 0.06)
    d = smin(d, sd_ell(p, (0, 0.545, 0.205), (0.092, 0.064, 0.068)), 0.05)
    return d


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def surf(x, y):
    """Front surface point of the head at (x, y)."""
    z = 0.4
    for _ in range(40):
        z -= float(body_sdf(np.array([[x, y, z]]))[0]) * 0.8
    return z


def make(res=0.068, detail=True):
    """Fur markings and blush are painted per pixel from the rest pose, so the mesh can stay light."""
    parts = [part(sdf(body_sdf, (-0.40, -0.02, -0.36), (0.40, 0.92, 0.36), res), BODY, False)]
    sg, rg = (9, 6) if detail else (6, 4)
    for s, al, ll in ((1, ARM_L, LEG_L), (-1, ARM_R, LEG_R)):
        arm = tube([(s * 0.205, 0.425, 0.045), (s * 0.268, 0.355, 0.105), (s * 0.258, 0.285, 0.165)], [0.07, 0.066, 0.05], 7 if detail else 5, (0, 0, 0))
        parts.append(part(arm, al, False))
        parts.append(part(ball(0.047, SKIN, sg - 1, rg - 1, sy=0.85, sz=1.1).move(s * 0.252, 0.262, 0.187), al))
        parts.append(part(ball(0.1, SKIN, sg, rg - 1, sx=0.82, sy=0.5, sz=1.32).move(s * 0.13, 0.043, 0.085), ll))
        ear = ball(0.092, (0, 0, 0), sg + 2, rg, sz=0.42).rx(-8).rz(-s * 26).ry(s * 16).move(s * 0.192, 0.788, -0.02)
        parts.append(part(ear, HEAD, False))
        parts.append(part(ball(0.064, SKIN, sg, rg - 1, sz=0.42).rx(-8).rz(-s * 26).ry(s * 16).move(s * 0.199, 0.783, 0.008), HEAD))
        ex, ey = s * 0.128, 0.632
        ez = surf(ex, ey)
        parts.append(part(ball(0.048, '#231a20', 10 if detail else 7, 7 if detail else 4, sy=1.16, sz=0.55).ry(s * 24).rx(-4).move(ex, ey, ez - 0.004).gloss(1.0), EYE))
        if detail:
            for r_, dx, dy in ((0.0165, 0.014, 0.022), (0.008, -0.012, -0.018)):
                parts.append(part(ball(r_, '#ffffff', 6, 4, sz=0.5).move(ex + dx, ey + dy, surf(ex + dx * 0.6, ey + dy) + 0.0215), EYE))
    nz = surf(0, 0.575)
    parts.append(part(ball(0.031, '#e27c7c', 7, 5, sy=0.72, sz=0.7).move(0, 0.578, nz + 0.004).gloss(0.6), HEAD))
    if detail:
        m = [(-0.054, 0.534), (-0.032, 0.516), (-0.009, 0.524), (0, 0.543), (0.009, 0.524), (0.032, 0.516), (0.054, 0.534)]
        parts.append(part(tube([(x, y, surf(x, y) + 0.003) for x, y in m], 0.0068, 4, '#6b4440', round_caps=False), HEAD))
        for s in (-1, 1):
            parts.append(part(box(0.021, 0.027, 0.012, '#fffaf0', b=0, base=False).move(s * 0.0115, 0.505, surf(0, 0.505) + 0.006), HEAD))
    parts.append(part(ball(0.045, (0, 0, 0), 6, 4).move(0, 0.19, -0.275), TAIL, False))
    return join(parts)


@model('hamster', 'hamster', ground=False, dist=0.35, paint=False, maxlen=0, floor=0.35)
def hamster():
    return {'near': make(), 'far': make(0.125, False)}
