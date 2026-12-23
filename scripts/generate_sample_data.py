"""Generate made-up sample data shaped like a creator platform and HubSpot.

Every row is synthetic. Nothing here comes from Kit or any real creator.
Patterns are planted on purpose so the models have something to show;
the report presents them as "what the model would surface", not findings.

Usage: python scripts/generate_sample_data.py [output_dir]
"""
import csv
import random
import sys
from datetime import date, datetime, timedelta
from pathlib import Path

random.seed(42)
OUT = Path(sys.argv[1] if len(sys.argv) > 1 else "data/raw")
OUT.mkdir(parents=True, exist_ok=True)

START = date(2025, 1, 1)
AS_OF = date(2026, 12, 15)
DAYS = (AS_OF - START).days

NICHES = ["personal finance", "fitness", "cooking", "productivity", "design",
          "writing", "photography", "parenting", "careers", "travel"]
FIRST = ["Ada", "Ben", "Chi", "Dara", "Eve", "Femi", "Gus", "Hana", "Ivo", "Jo",
         "Kemi", "Lars", "Mia", "Nnamdi", "Ola", "Priya", "Quinn", "Rae", "Sol", "Tayo"]
LAST = ["Stone", "Vale", "Rivers", "Hart", "Lake", "Moss", "Reed", "Frost", "Wren", "Cole"]

# Sign-up sources. Weights are share of sign-ups; buy_rate is the planted
# chance that a subscriber from that source ever buys.
SOURCES = [
    # source_type, source_name, share, buy_rate, avg_clicks
    ("landing_page", "Podcast landing page", 0.12, 0.14, 4.0),
    ("form", "YouTube description form", 0.22, 0.05, 2.5),
    ("form", "Blog inline form", 0.18, 0.07, 2.0),
    ("landing_page", "Free guide landing page", 0.20, 0.04, 1.5),
    ("creator_network", "Creator Network", 0.16, None, 2.5),
    ("import", "Imported list", 0.07, 0.02, 0.8),
    ("api", "Webinar sign-up", 0.05, 0.12, 3.5),
]
PRODUCT_TYPES = [("ebook", 19, 39), ("course", 99, 399), ("paid_newsletter", 6, 12),
                 ("template_pack", 15, 49), ("coaching_session", 150, 300),
                 ("membership", 20, 40)]
TIERS = [1000, 3000, 5000, 8000, 10000, 15000, 20000, 25000, 35000, 45000, 55000]


def ts(d, lo=6, hi=23):
    return datetime(d.year, d.month, d.day, random.randint(lo, hi),
                    random.randint(0, 59), random.randint(0, 59))


def write(name, header, rows):
    with open(OUT / f"{name}.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)
    print(f"{name}: {len(rows)} rows")


# Creators ----------------------------------------------------------------
creators = []
for i in range(1, 41):
    growth = random.choice(["fast", "steady", "steady", "flat", "flat"])
    creators.append({
        "creator_id": i,
        "name": f"{random.choice(FIRST)} {random.choice(LAST)}",
        "niche": random.choice(NICHES),
        "joined": START - timedelta(days=random.randint(0, 900)),
        "growth": growth,
        "base_daily": random.uniform(0.5, 3),
        "plan": random.choice(["creator", "creator", "pro"]),
    })
creators[0].update(name="Ada Lane", niche="personal finance", growth="fast",
                   base_daily=4, plan="creator")  # featured in the report
write("creators", ["creator_id", "creator_name", "niche", "joined_kit_at", "plan_name"],
      [[c["creator_id"], c["name"], c["niche"], c["joined"].isoformat(), c["plan"]]
       for c in creators])

# Network partners: each creator gets 4 partners with different quality.
partners = {}
for c in creators:
    others = [o["creator_id"] for o in creators if o["creator_id"] != c["creator_id"]]
    picks = random.sample(others, 4)
    # The partner sending the most sign-ups is not the one whose readers buy most.
    partners[c["creator_id"]] = [(p, q) for p, q in zip(picks, [0.03, 0.15, 0.01, 0.10])]

# Products -----------------------------------------------------------------
products, prod_by_creator = [], {}
pid = 0
for c in creators:
    n = {"fast": random.randint(3, 6), "steady": random.randint(1, 4),
         "flat": random.randint(0, 2)}[c["growth"]]
    if c["creator_id"] == 1:
        n = 5
    prod_by_creator[c["creator_id"]] = []
    for _ in range(n):
        pid += 1
        ptype, lo, hi = random.choice(PRODUCT_TYPES)
        created = START + timedelta(days=random.randint(0, DAYS - 120))
        price = random.randint(lo, hi)
        products.append([pid, c["creator_id"], ptype, f"{ptype.replace('_', ' ').title()} {pid}",
                         price, created.isoformat()])
        prod_by_creator[c["creator_id"]].append((pid, price, created, ptype))
write("products", ["product_id", "creator_id", "product_type", "product_name",
                   "price_usd", "created_at"], products)

# Subscribers, sign-up form entries, clicks, purchases, refunds ------------
subs, entries, clicks, purchases, refunds = [], [], [], [], []
sid = eid = cid = pur = ref = 0
for c in creators:
    for d in range(DAYS):
        day = START + timedelta(days=d)
        mult = {"fast": 1 + 2.5 * d / DAYS, "steady": 1 + 0.6 * d / DAYS,
                "flat": 1.0}[c["growth"]]
        n_new = max(0, int(random.gauss(c["base_daily"] * mult, 2)))
        for _ in range(n_new):
            sid += 1
            src = random.choices(SOURCES, weights=[s[2] for s in SOURCES])[0]
            stype, sname, _, buy_rate, avg_clicks = src
            partner_id = None
            if stype == "creator_network":
                partner_id, buy_rate = random.choices(
                    partners[c["creator_id"]], weights=[4, 3, 2, 1])[0]
            sub_at = ts(day)
            unsub = None
            if random.random() < (0.35 if stype in ("import", "landing_page") else 0.2):
                u = day + timedelta(days=random.randint(3, 400))
                unsub = ts(u).isoformat() if u <= AS_OF else None
            subs.append([sid, c["creator_id"], sub_at.isoformat(), unsub])
            eid += 1
            entries.append([eid, sid, c["creator_id"], sub_at.isoformat(), stype, sname,
                            partner_id, random.choice(["youtube", "podcast", "google", "x", ""])
                            if stype != "import" else ""])
            # some later come back through a second form (first vs last source)
            if random.random() < 0.12:
                again = day + timedelta(days=random.randint(5, 300))
                if again <= AS_OF:
                    s2 = random.choice(SOURCES[:4])
                    eid += 1
                    entries.append([eid, sid, c["creator_id"], ts(again).isoformat(),
                                    s2[0], s2[1], None, ""])
            prods = [p for p in prod_by_creator[c["creator_id"]]]
            buys = prods and random.random() < buy_rate
            n_clicks = int(random.expovariate(1 / avg_clicks)) + (2 if buys else 0)
            for _ in range(n_clicks):
                cd = day + timedelta(days=int(random.expovariate(1 / 60)))
                if cd > AS_OF:
                    continue
                cid += 1
                is_prod = prods and random.random() < (0.6 if buys else 0.35)
                p = random.choice(prods) if is_prod else None
                clicks.append([cid, sid, c["creator_id"], ts(cd).isoformat(),
                               "product_page" if p else random.choice(["content", "content", "other"]),
                               p[0] if p else None])
            # a few non-buyers are warming up: repeat clicks on one product lately
            if prods and not buys and random.random() < 0.03:
                p = random.choice(prods)
                for _ in range(random.randint(2, 4)):
                    cd = AS_OF - timedelta(days=random.randint(0, 25))
                    if cd >= day:
                        cid += 1
                        clicks.append([cid, sid, c["creator_id"], ts(cd).isoformat(),
                                       "product_page", p[0]])
            if buys:
                for k in range(random.choice([1, 1, 1, 2, 3])):
                    p = random.choice(prods)
                    lag = int(random.expovariate(1 / (12 if stype in ("landing_page", "api") else 45)))
                    pd = max(day, p[2]) + timedelta(days=lag + 30 * k)
                    if pd > AS_OF:
                        continue
                    pur += 1
                    amount = p[1] if p[3] != "paid_newsletter" else p[1] * random.randint(1, 12)
                    purchases.append([pur, sid, c["creator_id"], p[0], ts(pd).isoformat(),
                                      f"{amount:.2f}", "USD"])
                    if random.random() < 0.06:
                        rd = pd + timedelta(days=random.randint(0, 14))
                        if rd <= AS_OF:
                            ref += 1
                            refunds.append([ref, pur, ts(rd).isoformat(), f"{amount:.2f}"])

write("subscribers", ["subscriber_id", "creator_id", "created_at", "unsubscribed_at"], subs)
write("subscriber_form_entries", ["entry_id", "subscriber_id", "creator_id", "entered_at",
                                  "source_type", "source_name", "referring_creator_id",
                                  "utm_source"], entries)
write("email_clicks", ["click_id", "subscriber_id", "creator_id", "clicked_at",
                       "link_type", "product_id"], clicks)
write("purchases", ["purchase_id", "subscriber_id", "creator_id", "product_id",
                    "purchased_at", "amount", "currency"], purchases)
write("refunds", ["refund_id", "purchase_id", "refunded_at", "amount"], refunds)

# HubSpot: owners, companies, daily deal extracts ---------------------------
owners = [[1, "Rep A"], [2, "Rep B"], [3, "Rep C"], [4, "Rep D"], [5, "Rep E"]]
write("hubspot_owners", ["owner_id", "owner_name"], owners)
write("hubspot_companies", ["company_id", "name", "kit_creator_id"],
      [[1000 + c["creator_id"], c["name"], c["creator_id"]] for c in creators])

STAGES = ["appointmentscheduled", "qualifiedtobuy", "presentationscheduled",
          "contractsent", "closedwon", "closedlost"]
EXTRACT_START = date(2026, 7, 1)
deals = []
did = 0
for c in creators:
    n = {"fast": random.randint(2, 5), "steady": random.randint(1, 3),
         "flat": random.randint(0, 2)}[c["growth"]]
    for _ in range(n):
        did += 1
        created = EXTRACT_START - timedelta(days=60) + timedelta(days=random.randint(0, 220))
        win = 0.55 if c["growth"] == "fast" else 0.25
        path, d = [], created
        for st in STAGES[:4]:
            path.append((st, d))
            d += timedelta(days=random.randint(3, 21 if c["growth"] == "fast" else 35))
            if random.random() < 0.25 and st != "appointmentscheduled":
                break
        path.append(("closedwon" if random.random() < win else "closedlost", d))
        deals.append({"deal_id": 5000 + did, "company_id": 1000 + c["creator_id"],
                      "owner": random.randint(1, 5), "created": created, "path": path,
                      "amount": random.choice([1500, 3000, 6000, 9000, 15000]),
                      "source": random.choice(["inbound_form", "outbound", "migration_request"])})

extracts = []
for d in range((AS_OF - EXTRACT_START).days + 1):
    day = EXTRACT_START + timedelta(days=d)
    for dl in deals:
        if dl["created"] > day:
            continue
        cur = [p for p in dl["path"] if p[1] <= day]
        stage, since = cur[-1]
        owner = dl["owner"]
        modified = since
        handover = dl["created"] + timedelta(days=25)
        if dl["deal_id"] % 7 == 0 and handover <= day:
            owner = (owner % 5) + 1  # ownership change, no stage change
            modified = max(since, handover)
        closed = stage in ("closedwon", "closedlost")
        extracts.append([day.isoformat(), dl["deal_id"], dl["company_id"], owner,
                         "sales_led", stage, dl["amount"], dl["source"],
                         datetime(dl["created"].year, dl["created"].month, dl["created"].day, 9).isoformat(),
                         since.isoformat() if closed else "",
                         datetime(modified.year, modified.month, modified.day, 12).isoformat()])
write("hubspot_deals_daily_extract",
      ["extracted_on", "deal_id", "company_id", "hubspot_owner_id", "pipeline", "dealstage",
       "amount", "deal_source", "createdate", "closedate", "hs_lastmodifieddate"], extracts)
