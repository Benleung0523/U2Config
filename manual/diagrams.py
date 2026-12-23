"""手掣的三張標註圖(正面、背面、頂部):形狀和標籤位置。embed.py 會把 manual.json 裡的 diagram 區塊換成這裡的資料,
Mac 和 Linux 兩邊用同一份資料各自畫出來。

座標是 440 單位寬的邏輯座標。正面的外形和按鍵位置取自 MiguelSanzBr/8bitdo-ultimate2-linux(MIT)的
gui/geometry.py;背面和頂部是照官方說明書的圖自己畫的簡化示意圖,比例只是大約。

形狀:{"k": poly|line|circle|rrect|text, "p": 座標, "id": 可選(標籤用來點亮它), "style": body|part|ink|detail|ring|led|muted}
pad:左、上、右、下留給標籤的空位;左右是螢幕上的點數(文字大小固定,不跟著圖縮放),上下是邏輯單位。
標籤:{"id", "label", "side": l|r|t|b(文字在線的哪一端), "path": 由文字到目標的折線, "parts": 要點亮的形狀 id}
"""

BODY = [(105, 18), (132, 20), (138, 26), (171, 24), (301, 26), (305, 21), (310, 19), (340, 18), (368, 25), (395, 43),
        (396, 52), (406, 60), (417, 82), (428, 128), (439, 227), (439, 260), (435, 285), (428, 301), (418, 313),
        (403, 321), (388, 326), (367, 304), (333, 248), (320, 235), (299, 229), (131, 230), (120, 234), (111, 241),
        (74, 303), (52, 326), (49, 326), (29, 318), (15, 306), (7, 293), (2, 275), (0, 229), (10, 136), (20, 88),
        (30, 66), (36, 57), (44, 52), (44, 43), (49, 39), (75, 24)]
W = 440
LB = [(44, 48), (44, 43), (49, 39), (75, 24), (105, 18), (132, 20), (138, 26), (112, 28), (82, 33), (60, 40)]
LT = [(52, 36), (62, 22), (84, 8), (116, 3), (140, 8), (146, 22), (120, 22), (80, 26)]
L4 = [(138, 26), (138, 26), (139, 17), (145, 11), (154, 11), (162, 15), (167, 21), (169, 26), (169, 26)]
GRIPS = [[(60, 168), (36, 233), (26, 280), (34, 318)], [(380, 168), (404, 233), (414, 280), (406, 318)],
         [(84, 306), (118, 250), (136, 240), (304, 240), (322, 250), (356, 306)]]


def mirror(pts):
    return [(W - x, y) for x, y in pts]


def flat(pts):
    return [v for p in pts for v in p]


def poly(pts, style="part", id=None, smooth=True):
    return {"k": "poly", "p": flat(pts), "smooth": smooth, "style": style, **({"id": id} if id else {})}


def line(pts, style="detail"):
    return {"k": "line", "p": flat(pts), "smooth": True, "style": style}


def circle(x, y, r, style="part", id=None):
    return {"k": "circle", "p": [x, y, r], "style": style, **({"id": id} if id else {})}


def rrect(x1, y1, x2, y2, r, style="part", id=None):
    return {"k": "rrect", "p": [x1, y1, x2, y2, r], "style": style, **({"id": id} if id else {})}


def text(x, y, t, fs=9, style="ink"):
    return {"k": "text", "p": [x, y], "t": t, "fs": fs, "style": style}


def pin(id, label, side, path, parts):
    return {"id": id, "label": label, "side": side, "path": flat(path), "parts": parts}


def dpad(cx, cy, arm=38, half=14):
    """十字鍵:一個十字形的多邊形,內角重複一次,平滑後仍然是尖角"""
    pts = []
    for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
        for x, y in ((-half, -arm), (half, -arm), (half, -half), (half, -half)):
            pts.append((cx - y * dx - x * dy, cy + x * dx - y * dy))
    return pts


def shoulders():
    return [poly(LT, id="lt"), poly(mirror(LT), id="rt")]


def front():
    s = shoulders() + [poly(BODY, "body"), poly(LB, id="lb"), poly(mirror(LB), id="rb"),
                       poly(L4, id="l4"), poly(mirror(L4), id="r4")]
    s += [line(g) for g in GRIPS]
    for name, (x, y) in (("L", (93, 106)), ("R", (281, 177))):
        s += [circle(x, y, 37, "ring", "ring" + name), circle(x, y, 29, "part", "stick" + name), circle(x, y, 13, "detail")]
    s.append(poly(dpad(159, 175), id="dpad"))
    for name, (x, y) in (("Y", (347, 73)), ("A", (347, 136)), ("X", (316, 104)), ("B", (379, 104))):
        s += [circle(x, y, 15, "part", "abxy"), text(x, y, name, 12)]
    s += [circle(162, 67, 10, "part", "minus"), text(162, 67, "−", 11), circle(277, 67, 10, "part", "plus"),
          text(277, 67, "+", 11), circle(220, 67, 14, "part", "home"), text(220, 67.5, "♥", 11),
          circle(190, 99, 10, "part", "square"), rrect(186, 95, 194, 103, 1.5, "ink"),
          circle(250, 99, 10, "part", "star"), text(250, 99, "★", 9),
          circle(220, 99, 2.2, "led", "mapled"), rrect(207, 113, 233, 125, 6, "part", "profbtn")]
    s += [circle(220, y, 2, "led", "profled") for y in (147, 156, 165)]
    pins = [
        pin("minus", "− 鍵", "l", [(-8, 67), (151, 67)], ["minus"]),
        pin("stickL", "左搖桿(按下是 L3)", "l", [(-8, 100), (80, 104)], ["stickL"]),
        pin("ring", "火環(搖桿燈環)", "l", [(-8, 130), (61, 127)], ["ringL", "ringR"]),
        pin("square", "■ 方形鍵", "l", [(-8, 152), (128, 152), (183, 106)], ["square"]),
        pin("dpad", "十字鍵", "l", [(-8, 180), (124, 178)], ["dpad"]),
        pin("home", "Home 鍵・狀態燈", "t", [(220, -8), (220, 52)], ["home"]),
        pin("mapled", "映射燈", "r", [(448, 30), (262, 30), (223, 96)], ["mapled"]),
        pin("plus", "+ 鍵", "r", [(448, 54), (300, 54), (286, 62)], ["plus"]),
        pin("abxy", "A B X Y", "r", [(448, 104), (395, 104)], ["abxy"]),
        pin("star", "★ 星鍵", "r", [(448, 160), (335, 160), (258, 105)], ["star"]),
        pin("stickR", "右搖桿(按下是 R3)", "r", [(448, 188), (300, 183)], ["stickR"]),
        pin("profbtn", "設定檔鍵", "r", [(448, 222), (240, 222), (226, 127)], ["profbtn"]),
        pin("profled", "設定檔燈(三顆)", "b", [(220, 262), (220, 170)], ["profled"]),
    ]
    return {"w": 440, "h": 330, "pad": [132, 34, 132, 4], "shapes": s, "pins": pins}


def back():
    paddle = [(112, 152), (140, 150), (148, 158), (148, 178), (136, 184), (126, 200), (118, 212), (106, 210),
              (102, 196), (104, 172)]
    s = shoulders() + [poly(BODY, "body"), poly(LB), poly(mirror(LB)), poly(L4), poly(mirror(L4))]
    s += [line(g) for g in GRIPS]
    s += [rrect(140, 69, 170, 79, 5, "part", "trigsw"), circle(163, 74, 6, "part", "trigsw"),
          rrect(270, 69, 300, 79, 5, "part", "trigsw"), circle(277, 74, 6, "part", "trigsw"),
          poly(paddle, id="pr"), text(125, 176, "PR", 9), poly(mirror(paddle), id="pl"), text(315, 176, "PL", 9),
          rrect(208, 162, 232, 174, 6, "part", "mode"), circle(226, 168, 5, "part", "mode"),
          text(197, 168, "藍牙", 6.5, "muted"), text(246, 168, "2.4G", 6.5, "muted")]
    s += [circle(x, 190, 4, "detail") for x in (204, 220, 236)]
    pins = [
        pin("trigsw", "扳機模式開關(左右各一)", "r", [(448, 74), (302, 74)], ["trigsw"]),
        pin("pr", "PR 背鍵", "l", [(-8, 180), (103, 180)], ["pr"]),
        pin("pl", "PL 背鍵", "r", [(448, 180), (337, 180)], ["pl"]),
        pin("mode", "模式開關(藍牙 / 2.4G)", "l", [(-8, 226), (182, 226), (211, 175)], ["mode"]),
    ]
    return {"w": 440, "h": 330, "pad": [132, 8, 132, 4], "shapes": s, "pins": pins}


def top():
    s = [rrect(20, 30, 420, 170, 60, "body"),
         rrect(50, 44, 165, 88, 12, "part", "rb"), text(107, 66, "RB", 11),
         rrect(50, 96, 146, 150, 12, "part", "rt"), text(98, 123, "RT", 11),
         rrect(154, 96, 190, 124, 7, "part", "r4"), text(172, 110, "R4", 8),
         rrect(275, 44, 390, 88, 12, "part", "lb"), text(333, 66, "LB", 11),
         rrect(294, 96, 390, 150, 12, "part", "lt"), text(342, 123, "LT", 11),
         rrect(250, 96, 286, 124, 7, "part", "l4"), text(268, 110, "L4", 8),
         rrect(176, 62, 188, 68, 3, "detail"), rrect(256, 62, 268, 68, 3, "detail"),
         circle(196, 65, 2.5, "led", "power"), rrect(206, 60, 234, 70, 5, "part", "usb"), rrect(211, 63.5, 229, 66.5, 1.5, "ink"),
         circle(246, 65, 5.5, "part", "pair"), circle(246, 65, 2.5, "detail"),
         text(220, 152, "▲ 這一側是正面(搖桿那一面)", 7.5, "muted")]
    pins = [
        pin("rb", "RB 肩鍵", "l", [(-8, 66), (52, 66)], ["rb"]),
        pin("rt", "RT 扳機", "l", [(-8, 123), (52, 123)], ["rt"]),
        pin("r4", "R4", "l", [(-8, 186), (150, 186), (170, 125)], ["r4"]),
        pin("lb", "LB 肩鍵", "r", [(448, 66), (388, 66)], ["lb"]),
        pin("lt", "LT 扳機", "r", [(448, 123), (388, 123)], ["lt"]),
        pin("l4", "L4", "r", [(448, 186), (290, 186), (270, 125)], ["l4"]),
        pin("power", "電源燈", "t", [(128, -4), (194, 63)], ["power"]),
        pin("usb", "USB-C 插口", "t", [(220, -4), (220, 59)], ["usb"]),
        pin("pair", "配對鍵", "t", [(312, -4), (249, 61)], ["pair"]),
    ]
    return {"w": 440, "h": 200, "pad": [132, 30, 132, 4], "shapes": s, "pins": pins}


VIEWS = {"front": front, "back": back, "top": top}


def expand(block):
    """manual.json 裡的 {"type": "diagram", "view": ..., "pins": [可選,只標這幾個並點亮]} → 完整的圖"""
    d = VIEWS[block["view"]]()
    only = block.get("pins")
    out = {"type": "diagram", "title": block.get("title"), "text": block.get("text"), "w": d["w"], "h": d["h"],
           "pad": d["pad"], "shapes": d["shapes"], "pins": d["pins"], "lit": []}
    if only:
        known = {p["id"] for p in d["pins"]}
        assert set(only) <= known, (block["view"], set(only) - known)
        out["pins"] = [p for p in d["pins"] if p["id"] in only]
        out["lit"] = sorted({i for p in out["pins"] for i in p["parts"]})
    return {k: v for k, v in out.items() if v is not None}
