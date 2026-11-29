"""Generates the FTB Quests files (config/ftbquests/quests) for tiers 1-3.

This file is the source of truth: edit the CHAPTERS below, run
    python -I scripts/gen_quests.py
and commit the generated SNBT. Do not edit quests in-game (the editor rewrites the files).
Texts are German (player-facing); ids are derived from the quest keys, so they stay stable.
"""
import hashlib
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "config" / "ftbquests" / "quests"
SPURS = {"numismatics:spur": 1, "numismatics:bevel": 8, "numismatics:sprocket": 16, "numismatics:cog": 64}
MAX_COINS_PER_PLAYER = 1024  # spurs; rewards are per player, ~10 players (Review Focus 5)


def qid(key):
    return hashlib.sha1(key.encode()).hexdigest()[:16].upper()


def item(i, n=1):
    return {"item": i, "count": n}


# Quest: key, title, description lines, task, reward coins (id, count), dependencies (keys), x, y
# task: ("item", item_id, count) | ("checkmark",) | ("structure", id_or_tag) | ("kill", entity)
CHAPTERS = [
    ("arrival", "Ankunft", "create:cogwheel", [
        ("welcome", "Willkommen!", ["Willkommen auf dem Server!", "Create steht im Mittelpunkt: Maschinen, Züge und später Luftschiffe.",
                                     "Bezahlt wird überall mit Münzen. Dorfbewohner, Händler und Auftragsbretter nehmen nur Münzen.",
                                     "Hier ist ein kleines Startgeld."], ("checkmark",), ("numismatics:cog", 2), [], 0, 0),
        ("alloy", "Andesitlegierung", ["Andesitlegierung ist das Herz der ersten Create-Stufe."], ("item", "create:andesite_alloy", 16), ("numismatics:bevel", 1), ["welcome"], 2, 0),
        ("water_wheel", "Erste Drehkraft", ["Ein Wasserrad liefert die erste Drehkraft für deine Maschinen."], ("item", "create:water_wheel", 1), ("numismatics:bevel", 1), ["alloy"], 4, -1),
        ("press", "Mechanische Presse", ["Pressen machen aus Barren Bleche."], ("item", "create:mechanical_press", 1), ("numismatics:bevel", 1), ["water_wheel"], 6, -1),
        ("mixer", "Mechanischer Mixer", ["Mixer und Becken: so entsteht später Messing."], ("item", "create:mechanical_mixer", 1), ("numismatics:bevel", 1), ["press"], 8, -1),
        ("village", "Ein Dorf besuchen", ["Dörfer sind deine Handelspartner. Jede Region kauft und verkauft andere Waren.",
                                          "Große Dörfer haben einen Ingenieur."], ("structure", "#minecraft:village"), ("numismatics:bevel", 2), ["welcome"], 2, 2),
        ("first_coins", "Erstes Geld", ["Verkaufe Waren an Dorfbewohner oder erfülle einen Auftrag am Auftragsbrett.",
                                        "Sobald du eine Spur-Münze verdient hast, ist der Anfang gemacht."], ("item", "numismatics:spur", 1), ("numismatics:bevel", 1), ["village"], 4, 2),
        ("blueprint", "Der Messing-Bauplan", ["Der Ingenieur in großen Dörfern verkauft den Messing-Bauplan.",
                                              "Mit ihm baust du Messinghände: Einsatzgeräte, Mechanische Arme und mehr.",
                                              "Am Werktisch wird der Bauplan nicht verbraucht. Mechanische Handwerkseinheiten können dieses Rezept nicht nutzen."], ("item", "kubejs:brass_blueprint", 1), ("numismatics:sprocket", 2), ["first_coins", "mixer"], 10, 1),
    ]),
    ("brass", "Messing & Mechanik", "create:brass_ingot", [
        ("brass", "Messing", ["Kupfer und Zink im beheizten Mixer ergeben Messing."], ("item", "create:brass_ingot", 16), ("numismatics:bevel", 2), [], 0, 0),
        ("hand", "Messinghand", ["Die Messinghand braucht den Bauplan vom Ingenieur."], ("item", "create:brass_hand", 1), ("numismatics:bevel", 2), ["brass"], 2, 0),
        ("deployer", "Einsatzgerät", ["Einsatzgeräte benutzen Werkzeuge und Items wie ein Spieler."], ("item", "create:deployer", 1), ("numismatics:bevel", 1), ["hand"], 4, -1),
        ("arm", "Mechanischer Arm", ["Arme sortieren und verteilen Items zwischen Maschinen."], ("item", "create:mechanical_arm", 1), ("numismatics:bevel", 2), ["hand"], 4, 1),
        ("precision", "Präzisionsgetriebe", ["Fließbandfertigung: das Präzisionsgetriebe entsteht in mehreren Schritten."], ("item", "create:precision_mechanism", 1), ("numismatics:sprocket", 2), ["deployer"], 6, -1),
        ("crafter", "Mechanische Handwerkseinheiten", ["Handwerkseinheiten bauen große Rezepte automatisch."], ("item", "create:mechanical_crafter", 4), ("numismatics:sprocket", 1), ["arm"], 6, 1),
        ("steam", "Dampfkraft", ["Eine Dampfmaschine liefert richtig viel Drehkraft."], ("item", "create:steam_engine", 1), ("numismatics:sprocket", 2), ["precision", "crafter"], 8, 0),
        ("seal", "Das Eisenbahnsiegel", ["Eisenbahnsiegel findest du in Truhen mittlerer und schwerer Dungeons.",
                                         "Jede Zugsteuerung verbraucht ein Siegel."], ("item", "kubejs:rail_seal", 1), ("numismatics:cog", 1), ["steam"], 10, 0),
    ]),
    ("trains", "Züge & Logistik", "create:controls", [
        ("track", "Gleise", ["Verbinde deine Basis mit den Dörfern."], ("item", "create:track", 64), ("numismatics:bevel", 1), [], 0, 0),
        ("station", "Bahnhof", ["Ein Bahnhof ist Start und Ziel deiner Züge.", "Für zwei Bahnhöfe brauchst du ein Präzisionslager vom Ingenieur."], ("item", "create:track_station", 1), ("numismatics:sprocket", 1), ["track"], 2, 0),
        ("controls", "Zugsteuerung", ["Die Zugsteuerung verbraucht ein Eisenbahnsiegel."], ("item", "create:controls", 1), ("numismatics:sprocket", 2), ["station"], 4, 0),
        ("first_ride", "Die erste Fahrt", ["Baue einen Zug und fahre mit ihm zu einem Dorf."], ("checkmark",), ("numismatics:cog", 1), ["controls"], 6, 0),
        ("schedule", "Fahrplan", ["Mit Fahrplänen fahren Züge von allein."], ("item", "create:schedule", 1), ("numismatics:sprocket", 1), ["first_ride"], 8, -1),
        ("signal", "Signale", ["Signale verhindern Zusammenstöße auf gemeinsamen Strecken."], ("item", "create:track_signal", 2), ("numismatics:bevel", 1), ["first_ride"], 8, 1),
        ("packager", "Paket-Logistik", ["Verpacker und Lagerticker verschicken Waren automatisch."], ("item", "create:packager", 1), ("numismatics:sprocket", 1), ["schedule"], 10, -1),
        ("trade_route", "Fernhandel", ["Kaufe Waren dort, wo sie billig sind, und verkaufe sie in einer Region, die sie braucht."], ("checkmark",), ("numismatics:cog", 1), ["signal"], 10, 1),
        ("lich", "Der Nacht-Lich", ["In kalten Regionen stehen Lich-Türme. Seelensterne von Untoten zeigen den Weg.",
                                   "Seine Beute ergibt den Himmelskompass, den Schlüssel zur Luftfahrt."], ("kill", "bosses_of_mass_destruction:lich"), ("numismatics:cog", 1), ["packager", "trade_route"], 12, 0),
    ]),
]


def snbt(value, indent=0):
    pad = "\t" * indent
    if isinstance(value, dict):
        inner = "\n".join(f"{pad}\t{k}: {snbt(v, indent + 1)}" for k, v in value.items())
        return "{\n" + inner + f"\n{pad}}}"
    if isinstance(value, list):
        if not value:
            return "[ ]"
        inner = "\n".join(f"{pad}\t{snbt(v, indent + 1)}" for v in value)
        return "[\n" + inner + f"\n{pad}]"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, float):
        return f"{value}d"
    if isinstance(value, int):
        return f"{value}L" if value > 2147483647 else str(value)
    if isinstance(value, str) and value.endswith("L") and value[:-1].isdigit():
        return value
    return '"' + str(value).replace("\\", "\\\\").replace('"', '\\"') + '"'


def build():
    ids, lang, coins_total = set(), {}, 0
    chapters = {}
    for order, (key, title, icon, quests) in enumerate(CHAPTERS):
        cid = qid(f"chapter:{key}")
        assert cid not in ids, f"duplicate chapter id {cid}"
        ids.add(cid)
        lang[f"chapter.{cid}.title"] = title
        qobjs = []
        for (qkey, qtitle, desc, task, reward, deps, x, y) in quests:
            full = f"{key}:{qkey}"
            q = qid(full)
            assert q not in ids, f"duplicate id {q}"
            ids.add(q)
            tid, rid = qid(full + ":task"), qid(full + ":reward")
            assert tid not in ids and rid not in ids, f"duplicate id in {full}"
            ids.update((tid, rid))
            if task[0] == "item":
                t = {"id": tid, "type": "item", "item": {"id": task[1], "count": 1}, "count": f"{task[2]}L"}
            elif task[0] == "structure":
                t = {"id": tid, "type": "structure", "structure": task[1]}
            elif task[0] == "kill":
                t = {"id": tid, "type": "kill", "entity": task[1], "value": "1L"}
            else:
                t = {"id": tid, "type": "checkmark"}
            coin, n = reward
            coins_total += SPURS[coin] * n
            obj = {"id": q, "x": float(x), "y": float(y), "tasks": [t],
                   "rewards": [{"id": rid, "type": "item", "item": {"id": coin, "count": n}}]}
            if deps:
                obj["dependencies"] = [qid(f"{key}:{d}") for d in deps]
            qobjs.append(obj)
            lang[f"quest.{q}.title"] = qtitle
            lang[f"quest.{q}.quest_desc"] = desc
        if order > 0:  # each chapter starts after the previous chapter's last quest
            prev_key, prev_quests = CHAPTERS[order - 1][0], CHAPTERS[order - 1][3]
            qobjs[0].setdefault("dependencies", []).append(qid(f"{prev_key}:{prev_quests[-1][0]}"))
        chapters[key] = {"id": cid, "filename": key, "group": "", "order_index": order,
                         "icon": {"id": icon, "count": 1}, "quests": qobjs}
    assert coins_total <= MAX_COINS_PER_PLAYER, f"quest coins {coins_total} spurs exceed {MAX_COINS_PER_PLAYER}"
    return chapters, lang, coins_total


def main():
    chapters, lang, coins_total = build()
    (OUT / "chapters").mkdir(parents=True, exist_ok=True)
    (OUT / "lang").mkdir(parents=True, exist_ok=True)
    data = {"version": 13, "default_reward_team": False, "default_consume_items": False,
            "default_autoclaim_rewards": "disabled", "fallback_locale": "de_de", "progression_mode": "linear",
            "icon": {"id": "create:cogwheel", "count": 1}}
    (OUT / "data.snbt").write_text(snbt(data) + "\n", encoding="utf-8", newline="\n")
    (OUT / "chapter_groups.snbt").write_text(snbt({"chapter_groups": []}) + "\n", encoding="utf-8", newline="\n")
    for old in (OUT / "chapters").glob("*.snbt"):
        old.unlink()
    for key, chapter in chapters.items():
        (OUT / "chapters" / f"{key}.snbt").write_text(snbt(chapter) + "\n", encoding="utf-8", newline="\n")
    (OUT / "lang" / "de_de.snbt").write_text(snbt(lang) + "\n", encoding="utf-8", newline="\n")
    quests = sum(len(c["quests"]) for c in chapters.values())
    print(f"{len(chapters)} chapters, {quests} quests, {coins_total} spurs of coin rewards per player")


if __name__ == "__main__":
    main()
