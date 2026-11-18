import math, datetime as dt
def sun(day_index, lat, lon):
    # day_index: days since 1970-01-01 (local calendar date)
    n = day_index - 10957
    js = n - lon/360.0
    M = (357.5291 + 0.98560028*js) % 360
    Mr = math.radians(M)
    C = 1.9148*math.sin(Mr) + 0.02*math.sin(2*Mr) + 0.0003*math.sin(3*Mr)
    L = (M + C + 180 + 102.9372) % 360
    Lr = math.radians(L)
    jt = js + 0.0053*math.sin(Mr) - 0.0069*math.sin(2*Lr)
    sd = math.sin(Lr)*math.sin(math.radians(23.4397))
    cd = math.cos(math.asin(sd))
    p = math.radians(lat)
    cw = (math.sin(math.radians(-0.833)) - math.sin(p)*sd)/(math.cos(p)*cd)
    if cw > 1 or cw < -1: return None
    w = math.degrees(math.acos(cw))
    base = 946728000
    return int(round(base + (jt - w/360)*86400)), int(round(base + (jt + w/360)*86400))
def show(d, lat, lon):
    di = (d - dt.date(1970,1,1)).days
    r = sun(di, lat, lon)
    print(d, lat, lon, di, r, r and [dt.datetime.fromtimestamp(x, dt.timezone.utc).strftime('%H:%M:%S') for x in r])
show(dt.date(2024,6,21), 48.8566, 2.3522)   # Paris: 05:46 / 21:58 CEST -> 03:46 / 19:58 UTC
show(dt.date(2024,12,21), 40.7128, -74.006) # NYC: 07:16 / 16:32 EST -> 12:16 / 21:32 UTC
show(dt.date(2024,6,21), 78.22, 15.65)      # Longyearbyen midnight sun -> None
show(dt.date(2024,3,20), -33.8688, 151.2093) # Sydney: 07:01 / 19:10 AEDT -> 20:01 prev / 08:10 UTC
