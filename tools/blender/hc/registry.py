"""Model registry: @model('name') on a function returning {node: Geo} or a list of tiers."""
MODELS = {}


def model(name, group='misc', ground=True, dist=1.6, paint=True, maxlen=0.7, floor=0.12, strength=1.0):
    def deco(fn):
        MODELS[name] = dict(fn=fn, group=group, ground=ground, dist=dist, paint=paint, maxlen=maxlen, floor=floor, strength=strength)
        return fn
    return deco
