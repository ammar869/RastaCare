import os
from pathlib import Path
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN
from pptx.enum.shapes import MSO_SHAPE
from pptx.oxml import parse_xml

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
ROOT = Path(__file__).resolve().parent.parent
ASSETS_BRAND = ROOT / "assets" / "branding"
ASSETS_GEN = Path(__file__).resolve().parent / "assets"
ASSETS_ICONS = ASSETS_GEN / "icons"
OUT_SOURCE_PPTX = Path(__file__).resolve().parent / "RDRPS_Source_Slides.pptx"

IMG_HERO = ASSETS_BRAND / "rdrps_hero.png"
IMG_LOGO = ASSETS_BRAND / "rdrps_logo.png"
IMG_BG_DAYLIGHT = ASSETS_GEN / "backdrop_daylight.png"
IMG_BG_GRID = ASSETS_GEN / "backdrop_warm_grid.png"
IMG_BG_EMERALD = ASSETS_GEN / "backdrop_soft_emerald.png"
IMG_PROBLEM = ASSETS_GEN / "problem_road.png"
IMG_ARCH = ASSETS_GEN / "architecture_gis.png"
IMG_PRIORITY = ASSETS_GEN / "visual_priority_engine.png"
IMG_MOBILE = ASSETS_GEN / "mobile_showcase.png"
IMG_FUTURE = ASSETS_GEN / "visual_smart_roads_future.png"

REQUIRED_IMAGES = [
    IMG_HERO, IMG_LOGO,
    IMG_BG_DAYLIGHT, IMG_BG_GRID, IMG_BG_EMERALD,
    IMG_PROBLEM, IMG_ARCH, IMG_PRIORITY, IMG_MOBILE, IMG_FUTURE,
]

# ---------------------------------------------------------------------------
# Warm Daylight Palette
# ---------------------------------------------------------------------------
C_BG = RGBColor(0xF8, 0xF7, 0xF4)
C_CARD = RGBColor(0xFF, 0xFF, 0xFF)
C_CARD_ALT = RGBColor(0xF3, 0xF1, 0xEC)
C_BORDER = RGBColor(0xE5, 0xE2, 0xDA)
C_INK = RGBColor(0x18, 0x18, 0x1B)
C_SLATE = RGBColor(0x3F, 0x3F, 0x46)
C_MUTED = RGBColor(0x71, 0x71, 0x7A)
C_AMBER = RGBColor(0xF5, 0x9E, 0x0B)
C_AMBER_DK = RGBColor(0xB4, 0x53, 0x09)
C_AMBER_BG = RGBColor(0xFE, 0xF3, 0xC7)
C_EMERALD = RGBColor(0x10, 0xB9, 0x81)
C_EMERALD_DK = RGBColor(0x04, 0x78, 0x57)
C_EMERALD_BG = RGBColor(0xD1, 0xFA, 0xE5)
C_CRIMSON = RGBColor(0xEF, 0x44, 0x44)
C_CRIMSON_DK = RGBColor(0xB9, 0x1C, 0x1C)
C_CRIMSON_BG = RGBColor(0xFE, 0xE2, 0xE2)
C_BLUE = RGBColor(0x25, 0x63, 0xEB)
C_BLUE_BG = RGBColor(0xDB, 0xEA, 0xFE)
C_DARK = RGBColor(0x1E, 0x29, 0x3B)
C_WHITE = RGBColor(0xFF, 0xFF, 0xFF)

FONT_HEAD = "Bahnschrift SemiBold"
FONT_BODY = "Aptos"


# ---------------------------------------------------------------------------
# OOXML Helpers
# ---------------------------------------------------------------------------
def add_morph_transition(slide, duration_ms=750, auto_advance_ms=None):
    sld = slide._element
    for tag in ("transition", "AlternateContent"):
        for child in list(sld):
            if child.tag.endswith(tag):
                sld.remove(child)
    adv_attr = f' advClick="0" advTm="{auto_advance_ms}"' if auto_advance_ms is not None else ""
    xml = f"""
    <mc:AlternateContent xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006"
                         xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"
                         xmlns:p14="http://schemas.microsoft.com/office/powerpoint/2010/main"
                         xmlns:p159="http://schemas.microsoft.com/office/powerpoint/2015/09/main">
      <mc:Choice Requires="p159">
        <p:transition spd="med" p14:dur="{duration_ms}"{adv_attr}>
          <p159:morph option="byObject"/>
        </p:transition>
      </mc:Choice>
      <mc:Fallback>
        <p:transition spd="med"{adv_attr}>
          <p:fade/>
        </p:transition>
      </mc:Fallback>
    </mc:AlternateContent>
    """
    sld.append(parse_xml(xml))


def add_soft_shadow(shape, blur_pt=12, dist_pt=4, alpha=14000):
    spPr = shape._element.spPr
    for child in list(spPr):
        if child.tag.endswith("effectLst"):
            spPr.remove(child)
    blur = int(blur_pt * 12700)
    dist = int(dist_pt * 12700)
    xml = f"""
    <a:effectLst xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">
      <a:outerShdw blurRad="{blur}" dist="{dist}" dir="5400000" algn="ctr" rotWithShape="0">
        <a:srgbClr val="18181B">
          <a:alpha val="{alpha}"/>
        </a:srgbClr>
      </a:outerShdw>
    </a:effectLst>
    """
    spPr.append(parse_xml(xml))


def set_shape_alpha(shape, alpha_pct):
    spPr = shape._element.spPr
    for fill in spPr.findall(".//{http://schemas.openxmlformats.org/drawingml/2006/main}srgbClr"):
        for ch in list(fill):
            if ch.tag.endswith("alpha"):
                fill.remove(ch)
        fill.append(parse_xml(
            f'<a:alpha xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" val="{int(alpha_pct * 1000)}"/>'
        ))


# ---------------------------------------------------------------------------
# Slide Chrome & Primitives
# ---------------------------------------------------------------------------
def set_bg(slide, backdrop_path=None, color=C_BG):
    bg = slide.background
    fill = bg.fill
    fill.solid()
    fill.fore_color.rgb = color
    if backdrop_path is not None:
        pic = slide.shapes.add_picture(str(backdrop_path), Inches(0), Inches(0), width=Inches(13.333), height=Inches(7.5))
        pic.name = "bg_backdrop"


def add_icon(slide, icon_name, left, top, size=0.5):
    path = ASSETS_ICONS / f"{icon_name}.png"
    if not path.exists():
        raise FileNotFoundError(f"Missing icon: {path}")
    return slide.shapes.add_picture(str(path), Inches(left), Inches(top), width=Inches(size), height=Inches(size))


def add_chrome(slide, section_num, section_label, slide_num, total_slides=15, is_appendix=False):
    rail_bg = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(0), Inches(0), Inches(13.333), Inches(0.08))
    rail_bg.fill.solid()
    rail_bg.fill.fore_color.rgb = C_BORDER
    rail_bg.line.fill.background()

    frac = 1.0 if is_appendix else min(1.0, max(0.06, slide_num / total_slides))
    rail_fg = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(0), Inches(0), Inches(13.333 * frac), Inches(0.08))
    rail_fg.fill.solid()
    rail_fg.fill.fore_color.rgb = C_AMBER if not is_appendix else C_DARK
    rail_fg.line.fill.background()

    pill = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(0.65), Inches(0.32), Inches(3.45), Inches(0.35))
    pill.adjustments[0] = 0.5
    pill.fill.solid()
    pill.fill.fore_color.rgb = C_AMBER_BG if not is_appendix else C_CARD_ALT
    pill.line.color.rgb = C_AMBER if not is_appendix else C_BORDER
    pill.line.width = Pt(1)
    tf = pill.text_frame
    tf.word_wrap = False
    tf.margin_left = Inches(0.14)
    tf.margin_right = Inches(0.14)
    tf.margin_top = Inches(0.02)
    tf.margin_bottom = Inches(0.02)
    p = tf.paragraphs[0]
    p.alignment = PP_ALIGN.LEFT
    r = p.add_run()
    r.text = f"SECTION 0{section_num}  ·  {section_label.upper()}" if not is_appendix else f"APPENDIX  ·  {section_label.upper()}"
    r.font.name = FONT_HEAD
    r.font.size = Pt(10.5)
    r.font.bold = True
    r.font.color.rgb = C_AMBER_DK if not is_appendix else C_SLATE

    ft = slide.shapes.add_textbox(Inches(0.65), Inches(7.06), Inches(9.2), Inches(0.28))
    p = ft.text_frame.paragraphs[0]
    r = p.add_run()
    r.text = "RaastaCare (RDRPS)  |  Road Damage Reporting & Repair Prioritization System"
    r.font.name = FONT_BODY
    r.font.size = Pt(9.5)
    r.font.color.rgb = C_MUTED

    pg = slide.shapes.add_textbox(Inches(11.6), Inches(7.06), Inches(1.1), Inches(0.28))
    p2 = pg.text_frame.paragraphs[0]
    p2.alignment = PP_ALIGN.RIGHT
    r2 = p2.add_run()
    r2.text = f"{slide_num:02d} / {total_slides:02d}" if not is_appendix else f"Q&A {slide_num}"
    r2.font.name = FONT_HEAD
    r2.font.size = Pt(10)
    r2.font.color.rgb = C_SLATE


def add_title_block(slide, title, subtitle=None, top=0.78):
    tb = slide.shapes.add_textbox(Inches(0.65), Inches(top), Inches(11.8), Inches(0.64))
    tf = tb.text_frame
    tf.word_wrap = True
    p = tf.paragraphs[0]
    r = p.add_run()
    r.text = title
    r.font.name = FONT_HEAD
    r.font.size = Pt(30)
    r.font.bold = True
    r.font.color.rgb = C_INK

    if subtitle:
        sb = slide.shapes.add_textbox(Inches(0.65), Inches(top + 0.54), Inches(11.6), Inches(0.42))
        tf2 = sb.text_frame
        tf2.word_wrap = True
        p2 = tf2.paragraphs[0]
        r2 = p2.add_run()
        r2.text = subtitle
        r2.font.name = FONT_BODY
        r2.font.size = Pt(14)
        r2.font.color.rgb = C_MUTED


def add_card(slide, left, top, width, height, name=None, fill=C_CARD, border=C_BORDER, radius=0.06, shadow=True):
    sh = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(left), Inches(top), Inches(width), Inches(height))
    if name:
        sh.name = name
    sh.adjustments[0] = radius
    sh.fill.solid()
    sh.fill.fore_color.rgb = fill
    if border:
        sh.line.color.rgb = border
        sh.line.width = Pt(1)
    else:
        sh.line.fill.background()
    if shadow:
        add_soft_shadow(sh)
    return sh


def add_accent_bar(slide, left, top, width, height, color=C_AMBER, name=None):
    sh = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(left), Inches(top), Inches(width), Inches(height))
    if name:
        sh.name = name
    sh.adjustments[0] = 0.5
    sh.fill.solid()
    sh.fill.fore_color.rgb = color
    sh.line.fill.background()
    return sh


def add_text(slide, left, top, width, height, text, size=14, bold=False, color=C_SLATE,
             align=PP_ALIGN.LEFT, font=FONT_BODY, name=None):
    tb = slide.shapes.add_textbox(Inches(left), Inches(top), Inches(width), Inches(height))
    if name:
        tb.name = name
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = Inches(0.02)
    tf.margin_right = Inches(0.02)
    tf.margin_top = Inches(0.02)
    tf.margin_bottom = Inches(0.02)
    p = tf.paragraphs[0]
    p.alignment = align
    r = p.add_run()
    r.text = text
    r.font.name = FONT_HEAD if bold else font
    r.font.size = Pt(size)
    r.font.bold = bold
    r.font.color.rgb = color
    return tb


def add_bullets(slide, left, top, width, height, items, size=13, color=C_SLATE, space_after=8):
    tb = slide.shapes.add_textbox(Inches(left), Inches(top), Inches(width), Inches(height))
    tf = tb.text_frame
    tf.word_wrap = True
    for i, item in enumerate(items):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.space_after = Pt(space_after)
        if isinstance(item, tuple):
            lead, body = item
            r1 = p.add_run()
            r1.text = f"▸  {lead}: "
            r1.font.name = FONT_HEAD
            r1.font.size = Pt(size)
            r1.font.bold = True
            r1.font.color.rgb = C_INK
            r2 = p.add_run()
            r2.text = body
            r2.font.name = FONT_BODY
            r2.font.size = Pt(size)
            r2.font.color.rgb = color
        else:
            r = p.add_run()
            r.text = f"▸  {item}"
            r.font.name = FONT_BODY
            r.font.size = Pt(size)
            r.font.color.rgb = color
    return tb


def add_pill(slide, left, top, width, height, text, bg_color, text_color, size=10.5, name=None):
    sh = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(left), Inches(top), Inches(width), Inches(height))
    if name:
        sh.name = name
    sh.adjustments[0] = 0.5
    sh.fill.solid()
    sh.fill.fore_color.rgb = bg_color
    sh.line.fill.background()
    tf = sh.text_frame
    tf.word_wrap = False
    tf.margin_left = Inches(0.08)
    tf.margin_right = Inches(0.08)
    tf.margin_top = Inches(0.02)
    tf.margin_bottom = Inches(0.02)
    p = tf.paragraphs[0]
    p.alignment = PP_ALIGN.CENTER
    r = p.add_run()
    r.text = text
    r.font.name = FONT_HEAD
    r.font.size = Pt(size)
    r.font.bold = True
    r.font.color.rgb = text_color
    return sh


def add_notes(slide, text):
    slide.notes_slide.notes_text_frame.text = text.strip()


# ---------------------------------------------------------------------------
# Helpers for the 2 Explanatory In-Slide Morph Pairs (8A->8B, 9A->9B)
# ---------------------------------------------------------------------------
def build_slide_8(slide, scored=False):
    set_bg(slide, backdrop_path=IMG_BG_GRID)
    add_chrome(slide, 3, "Backend & Prioritization", 8)
    add_title_block(slide, "Transparent Risk-Based Priority Engine (0–100)",
                    "Replaces guesswork with a configurable, auditable formula balancing severity, traffic, safety, and age.")

    add_card(slide, 0.65, 2.02, 6.2, 4.68)
    add_icon(slide, "gauge_crimson", 0.9, 2.2, size=0.44)
    add_text(slide, 1.44, 2.24, 5.1, 0.38, "Four Configurable Scoring Factors", size=16.5, bold=True, color=C_INK)

    factors = [
        ("Defect Severity", "Reported & admin-verified level (Low → Critical)", 0.40, C_CRIMSON),
        ("Road / Traffic Importance", "Highway, arterial, collector, or local weight from areas", 0.30, C_AMBER),
        ("Safety Risk Factor", "Near schools/hospitals, flooding, pedestrian exposure", 0.20, C_BLUE),
        ("Age & Confirmation Boost", "Duplicate confirmations and overdue SLA days", 0.10, C_EMERALD),
    ]
    for idx, (name_f, desc, pct, col) in enumerate(factors):
        y = 2.78 + idx * 0.94
        add_text(slide, 0.92, y, 4.3, 0.3, name_f, size=13.5, bold=True, color=C_INK)
        val_txt = f"{int(pct*100)}%" if scored else "0%"
        add_text(slide, 5.4, y, 1.15, 0.3, val_txt, size=13.5, bold=True, color=col if scored else C_MUTED, align=PP_ALIGN.RIGHT)
        add_text(slide, 0.92, y + 0.28, 5.65, 0.3, desc, size=11, color=C_MUTED)
        add_accent_bar(slide, 0.92, y + 0.62, 5.6, 0.14, color=C_CARD_ALT)
        # Morphing bar: grows from 0.25" neutral slate to full weighted color bar!
        bar_w = 5.6 * pct if scored else 0.35
        bar_c = col if scored else C_MUTED
        add_accent_bar(slide, 0.92, y + 0.62, bar_w, 0.14, color=bar_c, name=f"!!score-bar-{idx+1}")

    add_card(slide, 7.1, 2.02, 5.58, 4.68)
    slide.shapes.add_picture(str(IMG_PRIORITY), Inches(7.26), Inches(2.16), width=Inches(5.26))

    # Morphing Live Score Badge (changes shape, size & color from Pending Slate -> CRITICAL Crimson!)
    if not scored:
        add_pill(slide, 8.15, 5.48, 3.45, 0.56, "RAW REPORT  ·  UNSCORED", C_CARD_ALT, C_SLATE, size=12, name="!!priority-badge")
        add_text(slide, 7.3, 6.16, 5.15, 0.35, "Click to compute live weighted priority score →", size=11, color=C_MUTED, align=PP_ALIGN.CENTER)
    else:
        add_pill(slide, 7.32, 5.36, 5.12, 0.54, "COMPUTED SCORE:  88 / 100  ·  CRITICAL DISPATCH", C_CRIMSON, C_WHITE, size=12, name="!!priority-badge")
        tiers = [
            ("CRITICAL 80+", C_CRIMSON_BG, C_CRIMSON_DK),
            ("HIGH 60–79", C_AMBER_BG, C_AMBER_DK),
            ("MED 35–59", C_BLUE_BG, C_BLUE),
            ("LOW 0–34", C_EMERALD_BG, C_EMERALD_DK),
        ]
        for idx, (lbl, bgc, fgc) in enumerate(tiers):
            add_pill(slide, 7.32 + idx * 1.30, 6.06, 1.22, 0.36, lbl, bgc, fgc, size=9)


def build_slide_9(slide, completed=False):
    set_bg(slide, backdrop_path=IMG_BG_GRID)
    add_chrome(slide, 3, "Backend & Prioritization", 9)
    add_title_block(slide, "Deterministic Repair Lifecycle State Machine",
                    "Every status transition is validated server-side and recorded in an immutable status_history audit trail.")

    stages = [
        ("01", "Pending Review", "Citizen submits report + pin", C_AMBER_BG, C_AMBER_DK),
        ("02", "Verified", "Admin confirms & locks score", C_BLUE_BG, C_BLUE),
        ("03", "Assigned", "Supervisor dispatches crew", C_CARD_ALT, C_DARK),
        ("04", "In Progress", "Crew active on-site", C_AMBER_BG, C_AMBER_DK),
        ("05", "Completed", "Proof photo & closure", C_EMERALD_BG, C_EMERALD_DK),
    ]
    sw = 2.15
    sgap = 0.32
    for i, (num, label, desc, pbg, pfg) in enumerate(stages):
        x = 0.65 + i * (sw + sgap)
        is_active = (i == 4) if completed else (i == 0)
        border_c = (C_EMERALD if completed else C_AMBER) if is_active else C_BORDER
        add_card(slide, x, 2.22, sw, 2.02, border=border_c)
        add_pill(slide, x + 0.18, 2.4, 0.56, 0.32, num, pbg, pfg, size=10.5)
        add_text(slide, x + 0.18, 2.84, sw - 0.36, 0.36, label, size=15, bold=True, color=C_INK)
        add_text(slide, x + 0.18, 3.24, sw - 0.36, 0.85, desc, size=11.5, color=C_SLATE)
        if i < 4:
            add_text(slide, x + sw + 0.02, 3.0, 0.28, 0.4, "→", size=20, bold=True, color=C_AMBER, align=PP_ALIGN.CENTER)

    # Morphing Status Tracker Rail + Active Pill (glides from Stage 01 Amber -> Stage 05 Emerald!)
    add_accent_bar(slide, 0.65, 4.44, 12.03, 0.10, color=C_CARD_ALT)
    if not completed:
        add_accent_bar(slide, 0.65, 4.44, 2.15, 0.10, color=C_AMBER, name="!!lifecycle-fill")
        add_pill(slide, 0.65, 4.30, 2.15, 0.36, "●  STAGE 01: PENDING", C_AMBER, C_INK, size=9.5, name="!!lifecycle-pill")
    else:
        add_accent_bar(slide, 0.65, 4.44, 12.03, 0.10, color=C_EMERALD, name="!!lifecycle-fill")
        add_pill(slide, 10.53, 4.30, 2.15, 0.36, "✓  STAGE 05: COMPLETED", C_EMERALD, C_WHITE, size=9.5, name="!!lifecycle-pill")

    add_card(slide, 0.65, 4.92, 5.85, 1.72)
    add_accent_bar(slide, 0.65, 5.1, 0.09, 1.34, color=C_CRIMSON)
    add_icon(slide, "alert_crimson", 0.92, 5.08, size=0.44)
    add_text(slide, 1.48, 5.12, 4.8, 0.36, "Exception Paths & SLA Guardrails", size=15.5, bold=True, color=C_INK)
    add_bullets(slide, 0.94, 5.56, 5.3, 1.0, [
        "Duplicate / Rejected branches prevent wasted crew dispatch.",
        "Automatic Delayed-Task Flagging when target_date passes.",
    ], size=12, space_after=6)

    add_card(slide, 6.82, 4.92, 5.86, 1.72)
    add_accent_bar(slide, 6.82, 5.1, 0.09, 1.34, color=C_EMERALD)
    add_icon(slide, "check_emerald", 7.1, 5.08, size=0.44)
    add_text(slide, 7.66, 5.12, 4.8, 0.36, "Full Auditability (status_history)", size=15.5, bold=True, color=C_INK)
    add_bullets(slide, 7.12, 5.56, 5.3, 1.0, [
        "Logs actor_id, previous_status, next_status, timestamp & notes.",
        "Invalid jumps (e.g., Pending → Completed) blocked at API layer.",
    ], size=12, space_after=6)


# ---------------------------------------------------------------------------
# Build the 19 Source Slides (1..7, 8A, 8B, 9A, 9B, 10..17)
# ---------------------------------------------------------------------------
def build_source():
    missing = [str(p) for p in REQUIRED_IMAGES if not p.exists()]
    if missing:
        raise FileNotFoundError("Missing required presentation images:\n" + "\n".join(missing))

    prs = Presentation()
    prs.slide_width = Inches(13.333)
    prs.slide_height = Inches(7.5)
    blank = prs.slide_layouts[6]

    # SLIDE 1 — HERO TITLE
    s1 = prs.slides.add_slide(blank)
    set_bg(s1, backdrop_path=None, color=C_BG)
    s1.shapes.add_picture(str(IMG_HERO), Inches(0), Inches(0), width=Inches(13.333), height=Inches(7.5))
    scrim = s1.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(0), Inches(0), Inches(7.45), Inches(7.5))
    scrim.fill.solid()
    scrim.fill.fore_color.rgb = C_BG
    scrim.line.fill.background()
    set_shape_alpha(scrim, 93)
    add_accent_bar(s1, 0.0, 0.0, 0.14, 7.5, color=C_AMBER)
    s1.shapes.add_picture(str(IMG_LOGO), Inches(0.75), Inches(0.85), width=Inches(1.05))
    add_pill(s1, 1.98, 1.15, 2.75, 0.38, "SOFTWARE CONSTRUCTION  ·  PBL", C_AMBER_BG, C_AMBER_DK, size=10.5)
    add_text(s1, 0.75, 2.22, 6.2, 0.9, "RaastaCare", size=54, bold=True, color=C_INK)
    add_text(s1, 0.75, 3.22, 6.1, 0.95, "Road Damage Reporting &\nRepair Prioritization System", size=24, bold=True, color=C_AMBER_DK)
    add_text(s1, 0.75, 4.35, 5.9, 0.9,
             "A city-wide, map-enabled road maintenance platform combining public defect reporting, PostGIS spatial intelligence, and transparent risk-based repair prioritization.",
             size=14.5, color=C_SLATE)
    add_card(s1, 0.75, 5.65, 5.95, 1.15, fill=C_CARD, border=C_BORDER, radius=0.1)
    add_text(s1, 1.0, 5.82, 5.45, 0.35, "Military College of Signals (MCS), Rawalpindi  ·  NUST", size=13, bold=True, color=C_INK)
    add_text(s1, 1.0, 6.16, 5.45, 0.45, "Flutter  ·  MapLibre & OSM  ·  TypeScript Fastify  ·  Supabase PostGIS", size=11.5, color=C_MUTED)
    add_notes(s1, "[SECTION 1 — Presenter 1 | Target: 0:00–0:30]\nWelcome everyone. Today we present RaastaCare (RDRPS) — our Road Damage Reporting and Repair Prioritization System designed to scale across any city.")

    # SLIDE 2 — PROBLEM
    s2 = prs.slides.add_slide(blank)
    set_bg(s2, backdrop_path=IMG_BG_DAYLIGHT)
    add_chrome(s2, 1, "Problem & Vision", 2)
    add_title_block(s2, "Why Road Maintenance Fails Commuters Today",
                    "Municipal teams face limited budgets while road defects escalate silently across growing cities.")
    pains = [
        ("alert_crimson", C_CRIMSON, "Fragmented Reporting",
         "Complaints arrive via phone calls, social media, and paper — lacking exact GPS pins, photos, or tracking IDs."),
        ("gauge_crimson", C_AMBER, "Subjective Prioritization",
         "Without transparent risk scoring, high-traffic arterial hazards wait behind low-impact requests."),
        ("pin_amber", C_DARK, "Zero Visibility & Duplicates",
         "Commuters never know if a pothole was verified or fixed, while crews waste time on duplicate tickets."),
    ]
    for idx, (ico, col, head, body) in enumerate(pains):
        y = 1.98 + idx * 1.56
        add_card(s2, 0.65, y, 5.95, 1.36)
        add_accent_bar(s2, 0.65, y + 0.18, 0.08, 1.0, color=col)
        add_icon(s2, ico, 0.92, y + 0.36, size=0.62)
        add_text(s2, 1.72, y + 0.16, 4.65, 0.36, head, size=16, bold=True, color=C_INK)
        add_text(s2, 1.72, y + 0.54, 4.65, 0.72, body, size=12.5, color=C_SLATE)
    add_card(s2, 6.9, 1.98, 5.78, 4.48, fill=C_CARD, border=C_BORDER, radius=0.05)
    s2.shapes.add_picture(str(IMG_PROBLEM), Inches(7.04), Inches(2.12), width=Inches(5.5))
    add_text(s2, 7.05, 5.42, 5.45, 0.85,
             "Built for Every City: City-agnostic road network design — piloted with seeded areas across Rawalpindi (MCS Campus, Saddar) and Islamabad sectors.",
             size=12, color=C_SLATE)
    add_notes(s2, "[SECTION 1 — Presenter 1 | Target: 0:30–1:15]\nRoad damage causes vehicle wear, congestion, and serious safety hazards. RaastaCare replaces fragmented reporting and guesswork with geospatial workflows for any city.")

    # SLIDE 3 — 5 USER ROLES
    s3 = prs.slides.add_slide(blank)
    set_bg(s3, backdrop_path=IMG_BG_DAYLIGHT)
    add_chrome(s3, 1, "Problem & Vision", 3)
    add_title_block(s3, "One Unified Platform for Five User Roles",
                    "End-to-end role-based workflow connecting commuters, municipal triage, field crews, and city planners.")
    roles = [
        ("user_amber", "Citizen", "citizen", C_AMBER, C_AMBER_BG, C_AMBER_DK, "Pins road defects with photo & severity; tracks live status by Report ID."),
        ("shield_blue", "Admin", "admin", C_BLUE, C_BLUE_BG, C_BLUE, "Verifies reports, calibrates severity, flags duplicates & manages areas."),
        ("clipboard_crimson", "Supervisor", "supervisor", C_CRIMSON, C_CRIMSON_BG, C_CRIMSON_DK, "Reviews prioritized queue, dispatches crews & sets target SLA dates."),
        ("wrench_emerald", "Repair Crew", "crew", C_EMERALD, C_EMERALD_BG, C_EMERALD_DK, "Updates field progress (Assigned → Completed) with proof photos."),
        ("chart_dark", "City Planner", "planner", C_DARK, C_CARD_ALT, C_DARK, "Analyzes recurring hotspots, area-wise summaries & crew performance."),
    ]
    w, gap = 2.16, 0.305
    for i, (ico, title, key, bar_c, pill_bg, pill_fg, desc) in enumerate(roles):
        x = 0.65 + i * (w + gap)
        add_card(s3, x, 2.02, w, 3.15)
        add_accent_bar(s3, x + 0.2, 2.18, w - 0.4, 0.07, color=bar_c)
        add_icon(s3, ico, x + (w - 0.62) / 2, 2.38, size=0.62)
        add_text(s3, x + 0.14, 3.08, w - 0.28, 0.36, title, size=16.5, bold=True, color=C_INK, align=PP_ALIGN.CENTER)
        add_pill(s3, x + (w - 1.15) / 2, 3.48, 1.15, 0.28, key, pill_bg, pill_fg, size=9.5)
        add_text(s3, x + 0.16, 3.86, w - 0.32, 1.18, desc, size=11.5, color=C_SLATE, align=PP_ALIGN.CENTER)
        if i < 4:
            add_text(s3, x + w + 0.01, 3.35, 0.28, 0.4, "→", size=18, bold=True, color=C_AMBER, align=PP_ALIGN.CENTER)
    add_card(s3, 0.65, 5.45, 12.03, 1.3, fill=C_DARK, border=None, radius=0.14)
    pillars = [
        ("Single Source of Truth", "Every report gets a unique ID tracked from submission to verified completion."),
        ("Objective 0–100 Scoring", "Severity, traffic weight, safety risk & age eliminate subjective dispatch."),
        ("Strict Role Boundaries", "Supabase JWT + Fastify guards + PostgreSQL RLS protect every action."),
    ]
    for i, (h, b) in enumerate(pillars):
        px = 0.95 + i * 3.92
        add_accent_bar(s3, px, 5.66, 0.45, 0.06, color=C_AMBER)
        add_text(s3, px, 5.80, 3.65, 0.32, h, size=13.5, bold=True, color=C_WHITE)
        add_text(s3, px, 6.12, 3.65, 0.52, b, size=11, color=RGBColor(0xCB, 0xD5, 0xE1))
    add_notes(s3, "[SECTION 1 — Presenter 1 | Target: 1:15–2:00]\nFive user roles collaborate across one continuous workflow. Now handing over to Section 2 for the full architecture.")

    # SLIDE 4 — FULL ARCHITECTURE DIAGRAM
    s4 = prs.slides.add_slide(blank)
    set_bg(s4, backdrop_path=IMG_BG_GRID)
    add_chrome(s4, 2, "Architecture & Data", 4)
    add_title_block(s4, "Full System Architecture — End-to-End Overview",
                    "Complete 4-layer data flow connecting Flutter clients, OpenStreetMap, Fastify API, and Supabase PostGIS.")
    add_card(s4, 0.65, 1.98, 3.25, 4.72, fill=C_CARD, border=C_AMBER)
    add_icon(s4, "mobile_amber", 0.85, 2.15, size=0.46)
    add_text(s4, 1.4, 2.16, 2.35, 0.45, "Flutter Client\n(Mobile & Web)", size=14.5, bold=True, color=C_INK)
    for idx, (bh, bb) in enumerate([
        ("Role-Based UI", "Citizen · Admin · Supervisor · Crew · Planner"),
        ("MapLibre SDK", "Interactive pins, clustering & filters"),
        ("Offline Draft Queue", "Local Drift cache for weak-signal areas"),
    ]):
        by = 2.86 + idx * 1.18
        add_card(s4, 0.85, by, 2.85, 1.0, fill=C_CARD_ALT, border=C_BORDER, radius=0.1, shadow=False)
        add_text(s4, 1.0, by + 0.1, 2.55, 0.3, bh, size=12.5, bold=True, color=C_INK)
        add_text(s4, 1.0, by + 0.42, 2.55, 0.5, bb, size=10.5, color=C_SLATE)
    for ay, col, lbl in [(2.48, C_EMERALD, "Tiles"), (4.42, C_AMBER_DK, "HTTPS\n+ JWT")]:
        arr = s4.shapes.add_shape(MSO_SHAPE.RIGHT_ARROW, Inches(4.02), Inches(ay), Inches(0.48), Inches(0.22))
        arr.fill.solid()
        arr.fill.fore_color.rgb = col
        arr.line.fill.background()
        add_text(s4, 3.90, ay + 0.25, 0.72, 0.42, lbl, size=9, bold=True, color=col, align=PP_ALIGN.CENTER)
    add_card(s4, 4.62, 1.98, 3.72, 1.48, fill=C_CARD, border=C_EMERALD)
    add_icon(s4, "map_emerald", 4.82, 2.14, size=0.44)
    add_text(s4, 5.36, 2.14, 2.85, 0.44, "Map & Geo Services", size=14.5, bold=True, color=C_INK)
    add_pill(s4, 4.82, 2.74, 1.62, 0.46, "OpenStreetMap\nLiberty Tiles", C_EMERALD_BG, C_EMERALD_DK, size=9.5)
    add_pill(s4, 6.56, 2.74, 1.60, 0.46, "OSM Nominatim\nGeocoding", C_EMERALD_BG, C_EMERALD_DK, size=9.5)
    add_card(s4, 4.62, 3.68, 3.72, 3.02, fill=C_CARD, border=C_DARK)
    add_icon(s4, "server_dark", 4.82, 3.84, size=0.44)
    add_text(s4, 5.36, 3.84, 2.85, 0.44, "TypeScript Backend (Fastify)", size=14.5, bold=True, color=C_INK)
    for idx, (bh, bb) in enumerate([
        ("REST API + Zod", "JWT Auth Guard & Input Validation"),
        ("Priority Scoring Engine", "0–100 Risk Formula (4 Factors)"),
        ("State Machine & GeoService", "Lifecycle Guards + 25m Deduplication"),
    ]):
        by = 4.42 + idx * 0.72
        add_card(s4, 4.82, by, 3.32, 0.62, fill=C_CARD_ALT, border=C_BORDER, radius=0.12, shadow=False)
        add_text(s4, 4.96, by + 0.05, 3.05, 0.26, bh, size=11.5, bold=True, color=C_INK)
        add_text(s4, 4.96, by + 0.30, 3.05, 0.28, bb, size=10, color=C_SLATE)
    arr3 = s4.shapes.add_shape(MSO_SHAPE.RIGHT_ARROW, Inches(8.46), Inches(4.42), Inches(0.48), Inches(0.22))
    arr3.fill.solid()
    arr3.fill.fore_color.rgb = C_BLUE
    arr3.line.fill.background()
    add_text(s4, 8.34, 4.67, 0.72, 0.45, "SQL &\nSigned\nURLs", size=9, bold=True, color=C_BLUE, align=PP_ALIGN.CENTER)
    add_card(s4, 9.08, 1.98, 3.6, 4.72, fill=C_DARK, border=None)
    add_icon(s4, "database_blue", 9.28, 2.15, size=0.46)
    add_text(s4, 9.84, 2.16, 2.65, 0.45, "Supabase Cloud\nPlatform", size=14.5, bold=True, color=C_WHITE)
    for idx, (bh, bb) in enumerate([
        ("Supabase Auth (JWT)", "Role claims (citizen, admin, supervisor, crew, planner)"),
        ("PostgreSQL + PostGIS", "GEOGRAPHY(Point, 4326), ST_DWithin, RLS policies"),
        ("Storage (road-media)", "Private bucket for defect & repair proof photos"),
    ]):
        by = 2.86 + idx * 1.18
        add_card(s4, 9.28, by, 3.2, 1.0, fill=RGBColor(0x2A, 0x38, 0x4E), border=RGBColor(0x3B, 0x4C, 0x66), radius=0.1, shadow=False)
        add_text(s4, 9.44, by + 0.1, 2.9, 0.3, bh, size=12, bold=True, color=C_AMBER)
        add_text(s4, 9.44, by + 0.42, 2.9, 0.5, bb, size=10.5, color=RGBColor(0xE2, 0xE8, 0xF0))
    add_notes(s4, "[SECTION 2 — Presenter 2 | Target: 2:00–2:50]\nComplete 4-layer architecture: Flutter client -> OpenStreetMap + TypeScript Fastify API -> Supabase PostgreSQL/PostGIS & private Storage.")

    # SLIDE 5 — DATABASE & SECURITY
    s5 = prs.slides.add_slide(blank)
    set_bg(s5, backdrop_path=IMG_BG_GRID)
    add_chrome(s5, 2, "Architecture & Data", 5)
    add_title_block(s5, "Supabase PostgreSQL + PostGIS Schema & Security",
                    "Relational integrity paired with geospatial duplicate detection and private media storage.")
    for i, (ico, tname, desc, cols_txt) in enumerate([
        ("pin_amber", "road_reports", "Core defect entity with spatial coordinates, severity, score & lifecycle status.", "GEOGRAPHY(Point, 4326)  ·  priority_score  ·  status"),
        ("map_emerald", "areas & repair_teams", "City-agnostic area traffic weights (arterial/local) and field crew capacity.", "traffic_weight  ·  city_zone  ·  crew_specialty"),
        ("clipboard_crimson", "repair_assignments", "Links verified reports to repair crews with SLA deadlines & completion proof.", "team_id  ·  target_date  ·  is_delayed  ·  proof_url"),
        ("lock_dark", "status_history & profiles", "Immutable audit log of every state change plus role-mapped Auth profiles.", "actor_id  ·  prev_status → next_status  ·  role"),
    ]):
        x = 0.65 + (i % 2) * 3.72
        y = 2.02 + (i // 2) * 2.34
        add_card(s5, x, y, 3.52, 2.14)
        add_icon(s5, ico, x + 0.18, y + 0.18, size=0.46)
        add_pill(s5, x + 0.74, y + 0.24, 2.55, 0.34, tname, C_AMBER_BG, C_AMBER_DK, size=11)
        add_text(s5, x + 0.2, y + 0.76, 3.12, 0.78, desc, size=12, color=C_SLATE)
        add_card(s5, x + 0.18, y + 1.62, 3.16, 0.36, fill=C_CARD_ALT, border=None, radius=0.18, shadow=False)
        add_text(s5, x + 0.26, y + 1.67, 3.0, 0.26, cols_txt, size=9.5, bold=True, color=C_DARK, align=PP_ALIGN.CENTER)
    add_card(s5, 8.2, 2.02, 4.48, 4.48, fill=C_DARK, border=None)
    add_icon(s5, "shield_blue", 8.48, 2.26, size=0.52)
    add_text(s5, 9.12, 2.32, 3.3, 0.42, "PostGIS & RLS Security", size=17.5, bold=True, color=C_WHITE)
    tb = s5.shapes.add_textbox(Inches(8.48), Inches(3.02), Inches(3.92), Inches(3.25))
    tf = tb.text_frame
    tf.word_wrap = True
    for i, item in enumerate([
        "ST_DWithin(location, pin, 25) flags nearby duplicate reports within 25 meters automatically.",
        "Row-Level Security (RLS) restricts direct table access; writes flow through verified JWT routes.",
        "Private road-media bucket: photos upload via short-lived signed URLs — never public buckets.",
        "Hybrid Location: Supports GPS pins AND manual road/area entry for 100% reliability.",
    ]):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.space_after = Pt(12)
        r = p.add_run()
        r.text = f"✦  {item}"
        r.font.name = FONT_BODY
        r.font.size = Pt(12)
        r.font.color.rgb = RGBColor(0xE2, 0xE8, 0xF0)
    add_notes(s5, "[SECTION 2 — Presenter 2 | Target: 2:50–3:40]\nRelational schema with PostGIS spatial indexing, 25m duplicate detection, RLS policies, and signed road-media URLs.")

    # SLIDE 6 — LIVE SEEDED DATASET
    s6 = prs.slides.add_slide(blank)
    set_bg(s6, backdrop_path=IMG_BG_GRID)
    add_chrome(s6, 2, "Architecture & Data", 6)
    add_title_block(s6, "Live & Seeded Cloud Dataset on Supabase",
                    "Production cloud instance verified with pilot areas across Rawalpindi & Islamabad, repair crews, and active reports.")
    for i, (ico, num, label, sub, col) in enumerate([
        ("map_emerald", "9", "Seeded Pilot Areas", "Rawalpindi (MCS Campus, Saddar) & Islamabad (F-6, F-7, G-10, I-8, Blue Area, F-10, G-11)", C_AMBER),
        ("pin_amber", "6", "Seeded Live Reports", "RDR-2026-0091 through 0153 across multiple defect severities", C_CRIMSON),
        ("wrench_emerald", "3", "Active Repair Teams", "Specialized road maintenance crews ready for task dispatch", C_EMERALD),
        ("lock_dark", "1", "Private Media Bucket", "road-media bucket configured with signed upload/read policies", C_BLUE),
    ]):
        x = 0.65 + i * 3.06
        add_card(s6, x, 2.05, 2.86, 2.3)
        add_accent_bar(s6, x + 0.22, 2.22, 0.55, 0.07, color=col)
        add_icon(s6, ico, x + 2.15, 2.22, size=0.48)
        add_text(s6, x + 0.22, 2.42, 1.8, 0.72, num, size=42, bold=True, color=C_INK)
        add_text(s6, x + 0.22, 3.16, 2.4, 0.35, label, size=14, bold=True, color=C_INK)
        add_text(s6, x + 0.22, 3.52, 2.4, 0.74, sub, size=10.5, color=C_MUTED)
    add_card(s6, 0.65, 4.58, 12.03, 2.15)
    add_text(s6, 0.92, 4.74, 11.4, 0.36, "Verified Cloud Instance:  cbcfzgniymtdtqsszhmr.supabase.co", size=14, bold=True, color=C_INK)
    add_bullets(s6, 0.92, 5.18, 11.4, 1.4, [
        ("City-Agnostic Schema", "Any city can add its own areas, road traffic weights, and repair teams without code changes."),
        ("Migrations Executed", "001_init_schema.sql, 002_storage_bucket.sql, and seed.sql verified live on Supabase."),
        ("Demo Auth Account", "citizen@rdrps.pk wired with matching profiles row for end-to-end Flutter live read verification."),
    ], size=12.5, space_after=6)
    add_notes(s6, "[SECTION 2 — Presenter 2 | Target: 3:40–4:30]\nLive Supabase cloud database seeded with 9 pilot areas across Rawalpindi (MCS Campus, Saddar) and Islamabad, 3 repair crews, and 6 reports. Handing over to Section 3.")

    # SLIDE 7 — FASTIFY BACKEND
    s7 = prs.slides.add_slide(blank)
    set_bg(s7, backdrop_path=IMG_BG_GRID)
    add_chrome(s7, 3, "Backend & Prioritization", 7)
    add_title_block(s7, "Modular TypeScript & Fastify REST API",
                    "Strongly typed domain modules with Zod request validation, JWT auth, and clean route boundaries.")
    add_card(s7, 0.65, 2.02, 6.2, 4.68)
    add_icon(s7, "server_dark", 0.9, 2.2, size=0.44)
    add_text(s7, 1.44, 2.24, 5.1, 0.4, "7 Core Backend Modules (backend/src/)", size=17, bold=True, color=C_INK)
    for idx, (m, desc) in enumerate([
        ("health", "Liveness & DB connectivity probes"),
        ("uploads", "POST /api/v1/uploads/sign — private signed URLs"),
        ("areas", "City area metadata & traffic weights"),
        ("reports", "POST/GET /api/v1/reports + verify & duplicate check"),
        ("assignments", "POST /api/v1/assignments — crew dispatch & SLAs"),
        ("prioritization", "Deterministic 0–100 risk-scoring service"),
        ("state-machine", "Guarded status transitions & audit logging"),
    ]):
        y = 2.78 + idx * 0.53
        add_pill(s7, 0.92, y, 1.48, 0.34, m, C_AMBER_BG, C_AMBER_DK, size=10.5)
        add_text(s7, 2.52, y + 0.03, 4.15, 0.34, desc, size=12, color=C_SLATE)
    add_card(s7, 7.1, 2.02, 5.58, 4.68, fill=C_CARD_ALT)
    add_icon(s7, "shield_blue", 7.35, 2.2, size=0.44)
    add_text(s7, 7.9, 2.24, 4.5, 0.4, "Request Guardrails & Validation", size=17, bold=True, color=C_INK)
    for idx, (num, st, desc) in enumerate([
        ("01", "Bearer JWT Verification", "Validates Supabase JWT signature & extracts user role (citizen, admin, supervisor, crew, planner)."),
        ("02", "Zod Schema Validation", "Rejects malformed payloads, invalid coordinates, or out-of-range severities before DB touch."),
        ("03", "Domain Service Execution", "Runs PostGIS duplicate check, computes Priority Score, and enforces state-machine rules."),
        ("04", "Atomic Persistence", "Writes road_reports + status_history together and returns structured 201/200 JSON."),
    ]):
        y = 2.82 + idx * 0.92
        add_pill(s7, 7.38, y, 0.52, 0.36, num, C_DARK, C_WHITE, size=11)
        add_text(s7, 8.02, y - 0.02, 4.4, 0.32, st, size=13.5, bold=True, color=C_INK)
        add_text(s7, 8.02, y + 0.30, 4.4, 0.55, desc, size=11.5, color=C_SLATE)
    add_notes(s7, "[SECTION 3 — Presenter 3 | Target: 4:30–5:20]\n7 modular TypeScript Fastify services guarded by Bearer JWT verification and Zod validation.")

    # SLIDE 8A & 8B — PRIORITY ENGINE (EXPLANATORY IN-SLIDE MORPH!)
    s8a = prs.slides.add_slide(blank)
    build_slide_8(s8a, scored=False)
    add_notes(s8a, "[SECTION 3 — Presenter 3 | Target: 5:20–5:45]\nIntroduce the 4 scoring factors starting from an unscored report. Click once to trigger the live Morph animation computing the weighted 88/100 Critical score.")

    s8b = prs.slides.add_slide(blank)
    build_slide_8(s8b, scored=True)
    add_morph_transition(s8b, duration_ms=800)
    add_notes(s8b, "[SECTION 3 — Presenter 3 | Target: 5:45–6:10]\nAll four bars smoothly morph to their weights (40/30/20/10%) and the raw badge transforms into CRITICAL DISPATCH (88/100).")

    # SLIDE 9A & 9B — STATE MACHINE (EXPLANATORY IN-SLIDE MORPH!)
    s9a = prs.slides.add_slide(blank)
    build_slide_9(s9a, completed=False)
    add_notes(s9a, "[SECTION 3 — Presenter 3 | Target: 6:10–6:35]\nExplain the 5-stage deterministic lifecycle starting at Stage 01 Pending Review. Click once to watch the status tracker morph across all 5 stages to Completed.")

    s9b = prs.slides.add_slide(blank)
    build_slide_9(s9b, completed=True)
    add_morph_transition(s9b, duration_ms=850)
    add_notes(s9b, "[SECTION 3 — Presenter 3 | Target: 6:35–7:00]\nEvery state transition is logged in status_history while invalid jumps are blocked. Handing over to Section 4 for the Flutter app.")

    # SLIDE 10 — FLUTTER SHOWCASE
    s10 = prs.slides.add_slide(blank)
    set_bg(s10, backdrop_path=IMG_BG_EMERALD)
    add_chrome(s10, 4, "Flutter & Live Map", 10)
    add_title_block(s10, "Branded Citizen Hub & 5-Tab Navigation",
                    "Built with Flutter 3.50.2 for Android, iOS, and Web — designed for fast, frictionless field reporting.")
    add_card(s10, 0.65, 2.02, 6.45, 4.68)
    s10.shapes.add_picture(str(IMG_MOBILE), Inches(0.8), Inches(2.16), width=Inches(6.15))
    for i, (ico, col, head, body) in enumerate([
        ("mobile_amber", C_AMBER, "Full-Bleed Branded Hero & CTA", "CitizenHubScreen featuring 'Safer roads start here.' and a one-tap 'Report road damage' pill."),
        ("map_emerald", C_DARK, "5-Option Floating Pill Navigation", "Instant switching across Home, Map, center '+' Report Wizard, Community, and Profile."),
        ("database_blue", C_EMERALD, "Live Supabase Read Connected", "RdrpsLiveService authenticates against Supabase Auth and streams live road_reports + areas with offline fallback."),
    ]):
        y = 2.02 + i * 1.62
        add_card(s10, 7.38, y, 5.3, 1.44)
        add_accent_bar(s10, 7.38, y + 0.18, 0.08, 1.08, color=col)
        add_icon(s10, ico, 7.62, y + 0.4, size=0.56)
        add_text(s10, 8.32, y + 0.16, 4.18, 0.36, head, size=14.5, bold=True, color=C_INK)
        add_text(s10, 8.32, y + 0.54, 4.18, 0.78, body, size=12, color=C_SLATE)
    add_notes(s10, "[SECTION 4 — Presenter 4 | Target: 7:00–7:50]\nFlutter 3.50.2 Citizen Hub with branded hero, 5-tab floating pill navigation, and live Supabase Auth/Read connection.")

    # SLIDE 11 — MAPLIBRE + OSM
    s11 = prs.slides.add_slide(blank)
    set_bg(s11, backdrop_path=IMG_BG_EMERALD)
    add_chrome(s11, 4, "Flutter & Live Map", 11)
    add_title_block(s11, "Live MapLibre + OpenStreetMap Integration",
                    "Interactive vector mapping powered by OpenFreeMap Liberty tiles — works across any city with zero API fees.")
    add_card(s11, 0.65, 2.02, 5.85, 4.68)
    add_icon(s11, "map_emerald", 0.92, 2.22, size=0.52)
    add_pill(s11, 1.56, 2.3, 2.45, 0.34, "OsmReportsOverviewMap", C_AMBER_BG, C_AMBER_DK, size=10.5)
    add_text(s11, 0.92, 2.86, 5.3, 0.4, "Interactive City-Wide Explorer", size=18, bold=True, color=C_INK)
    add_bullets(s11, 0.92, 3.38, 5.3, 3.1, [
        ("3 Filter Modes", "Toggle seamlessly between Category, Severity, and Status."),
        ("Icon Filter Chips", "Horizontal scrollable chips for rapid defect filtering."),
        ("Custom Circular Markers", "Color-coded pins by severity and status across city road networks."),
        ("Built-in Search Bar", "Jump directly to areas, roads, or specific Report IDs."),
    ], size=13, space_after=12)
    add_card(s11, 6.82, 2.02, 5.86, 4.68)
    add_icon(s11, "pin_amber", 7.1, 2.22, size=0.52)
    add_pill(s11, 7.74, 2.3, 2.15, 0.34, "OsmPinPickerMap", C_EMERALD_BG, C_EMERALD_DK, size=10.5)
    add_text(s11, 7.1, 2.86, 5.3, 0.4, "Guided Report Wizard & Hybrid Pinning", size=18, bold=True, color=C_INK)
    add_bullets(s11, 7.1, 3.38, 5.3, 3.1, [
        ("Precision Pin Picker", "Tap or drag on live OSM streets to lock exact latitude/longitude."),
        ("Category & Severity", "Structured defect classification (Pothole, Crack, Drainage, Surface)."),
        ("Manual + GPS Hybrid", "Works reliably even with weak GPS via area & road name selectors."),
        ("Photo Evidence Ready", "Structured attachment flow designed for signed road-media uploads."),
    ], size=13, space_after=12)
    add_notes(s11, "[SECTION 4 — Presenter 4 | Target: 7:50–8:40]\nMapLibre + OpenStreetMap Liberty tiles with OsmReportsOverviewMap explorer and OsmPinPickerMap wizard.")

    # SLIDE 12 — COMMUNITY & IMPACT
    s12 = prs.slides.add_slide(blank)
    set_bg(s12, backdrop_path=IMG_BG_EMERALD)
    add_chrome(s12, 4, "Flutter & Live Map", 12)
    add_title_block(s12, "Community Engagement & Impact Tracking",
                    "Turning everyday commuters into active road-safety contributors through transparency and recognition.")
    for i, (ico, col, head, items) in enumerate([
        ("check_emerald", C_EMERALD, "Community Hub", [
            "Resolved Feed: Before/after wins showing completed repairs.",
            "Fix Together: Community upvoting & confirmation on local hazards.",
            "Top Contributors & Streaks: Gamified participation and recognition."]),
        ("user_amber", C_AMBER, "Personal Profile & Impact", [
            "Contributor Header: Real-time stats on submitted & resolved defects.",
            "My Reports & Saved: Track every Report ID from Pending to Completed.",
            "Impact Tab: Visualizes how user reports improved neighborhood road safety."]),
        ("mobile_amber", C_DARK, "Cross-Platform Web & Mobile", [
            "Compiled cleanly to Flutter Web (build/web) for instant Chrome preview.",
            "Responsive mobile viewport layout with tactile cards & crisp typography.",
            "Zero-crash offline sample fallback when network is unavailable."]),
    ]):
        x = 0.65 + i * 4.1
        add_card(s12, x, 2.08, 3.84, 4.58)
        add_accent_bar(s12, x + 0.24, 2.26, 0.65, 0.08, color=col)
        add_icon(s12, ico, x + 3.05, 2.24, size=0.52)
        add_text(s12, x + 0.24, 2.52, 2.7, 0.42, head, size=17, bold=True, color=C_INK)
        add_bullets(s12, x + 0.24, 3.12, 3.36, 3.3, items, size=12.5, space_after=14)
    add_notes(s12, "[SECTION 4 — Presenter 4 | Target: 8:40–9:30]\nCommunity tabs (Resolved, Fix Together, Top Contributors, Streaks) + Profile Impact tracking. Handing over to Section 5.")

    # SLIDE 13 — TESTING & VERIFICATION
    s13 = prs.slides.add_slide(blank)
    set_bg(s13, backdrop_path=IMG_BG_EMERALD)
    add_chrome(s13, 5, "Testing & Roadmap", 13)
    add_title_block(s13, "Verified Engineering Quality & Build Health",
                    "Automated tests, static analysis, and production builds verified across backend, mobile, and cloud.")
    for i, (ico, big, title, pbg, pfg, desc) in enumerate([
        ("check_emerald", "19 / 19", "Backend Vitest Tests Passed", C_EMERALD_BG, C_EMERALD_DK,
         "3 test suites covering priority scoring, state-machine transitions, and API validation. npm run typecheck & lint: 0 errors."),
        ("mobile_amber", "3 / 3", "Flutter Widget Tests Passed", C_AMBER_BG, C_AMBER_DK,
         "Verified after branding & hero wiring. flutter analyze on CitizenHubScreen: 0 errors. flutter build web succeeded."),
        ("database_blue", "100%", "Supabase Cloud Live", C_BLUE_BG, C_BLUE,
         "Schema migrations, private road-media bucket, 9 pilot areas (Rawalpindi & Islamabad), 3 crews, and 6 seeded reports live."),
    ]):
        x = 0.65 + i * 4.1
        add_card(s13, x, 2.05, 3.84, 3.48)
        add_pill(s13, x + 0.24, 2.28, 1.35, 0.32, "VERIFIED ✓", pbg, pfg, size=10.5)
        add_icon(s13, ico, x + 3.05, 2.24, size=0.52)
        add_text(s13, x + 0.24, 2.78, 3.36, 0.85, big, size=44, bold=True, color=C_INK)
        add_text(s13, x + 0.24, 3.68, 3.36, 0.38, title, size=15, bold=True, color=C_INK)
        add_text(s13, x + 0.24, 4.12, 3.36, 1.25, desc, size=12, color=C_SLATE)
    add_card(s13, 0.65, 5.78, 12.03, 0.92, fill=C_CARD_ALT)
    add_text(s13, 0.95, 5.95, 11.4, 0.6,
             "Documentation & Governance Complete:  Architecture Spec  ·  5 Component Specs  ·  Mobile Test Plan  ·  User Guide  ·  Phase 2 & Phase 3 Reports",
             size=13, bold=True, color=C_INK, align=PP_ALIGN.CENTER)
    add_notes(s13, "[SECTION 5 — Presenter 5 | Target: 9:30–10:20]\nVerified engineering metrics: 19/19 Vitest backend tests, 3/3 Flutter widget tests, clean web build, live Supabase cloud.")

    # SLIDE 14 — ROADMAP
    s14 = prs.slides.add_slide(blank)
    set_bg(s14, backdrop_path=IMG_BG_EMERALD)
    add_chrome(s14, 5, "Testing & Roadmap", 14)
    add_title_block(s14, "Transparent Next Steps & Nationwide Roadmap",
                    "Honest assessment of remaining integration steps and high-impact multi-city enhancements.")
    add_card(s14, 0.65, 2.02, 6.2, 2.24)
    add_pill(s14, 0.9, 2.2, 2.3, 0.3, "PHASE 1  ·  IMMEDIATE", C_AMBER_BG, C_AMBER_DK, size=10)
    add_bullets(s14, 0.9, 2.6, 5.75, 1.55, [
        ("Live DB Writes", "Add Postgres password in backend/.env & wire Flutter POST/PATCH mutations."),
        ("Real Camera & GPS", "Connect image_picker + compression to signed road-media uploads."),
        ("Repo Hygiene", "Clean legacy unused scaffold files for 0-warning full flutter analyze."),
    ], size=11.5, space_after=6)
    add_card(s14, 0.65, 4.44, 6.2, 2.24)
    add_pill(s14, 0.9, 4.62, 2.3, 0.3, "PHASE 2  ·  MULTI-CITY SCALE", C_EMERALD_BG, C_EMERALD_DK, size=10)
    add_bullets(s14, 0.9, 5.02, 5.75, 1.55, [
        ("AI Pothole Classification", "On-device vision model to auto-estimate defect size & severity."),
        ("Municipal ERP Webhooks", "Direct work-order sync with city authorities nationwide."),
        ("Push Alerts & Heatmaps", "Live completion alerts + seasonal monsoon wear heatmaps."),
    ], size=11.5, space_after=6)
    add_card(s14, 7.1, 2.02, 5.58, 4.66)
    s14.shapes.add_picture(str(IMG_FUTURE), Inches(7.24), Inches(2.16), width=Inches(5.3))
    add_text(s14, 7.28, 5.32, 5.2, 1.15,
             "Scalable by Design: Because mapping (OSM) and areas (PostGIS) are completely data-driven, RaastaCare can deploy to any city in minutes.",
             size=12, color=C_SLATE)
    add_notes(s14, "[SECTION 5 — Presenter 5 | Target: 10:20–11:10]\nImmediate Phase 1 write wiring + Phase 2 nationwide smart-city scale.")

    # SLIDE 15 — CLOSING
    s15 = prs.slides.add_slide(blank)
    set_bg(s15, backdrop_path=None, color=C_BG)
    s15.shapes.add_picture(str(IMG_HERO), Inches(0), Inches(0), width=Inches(13.333), height=Inches(7.5))
    scrim2 = s15.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(0), Inches(0), Inches(13.333), Inches(7.5))
    scrim2.fill.solid()
    scrim2.fill.fore_color.rgb = C_BG
    scrim2.line.fill.background()
    set_shape_alpha(scrim2, 86)
    add_accent_bar(s15, 0, 0, 13.333, 0.1, color=C_AMBER)
    s15.shapes.add_picture(str(IMG_LOGO), Inches(6.05), Inches(1.45), width=Inches(1.22))
    add_text(s15, 1.5, 2.95, 10.333, 0.85, "Safer roads start here.", size=46, bold=True, color=C_INK, align=PP_ALIGN.CENTER)
    add_text(s15, 2.0, 3.92, 9.333, 0.6, "RaastaCare (RDRPS)  ·  Thank You for Listening", size=20, bold=True, color=C_AMBER_DK, align=PP_ALIGN.CENTER)
    add_card(s15, 4.15, 4.88, 5.03, 0.88, fill=C_DARK, border=None, radius=0.45)
    add_text(s15, 4.15, 5.1, 5.03, 0.45, "Questions & Discussion", size=18, bold=True, color=C_WHITE, align=PP_ALIGN.CENTER)
    add_text(s15, 1.5, 6.45, 10.333, 0.4, "Military College of Signals (MCS), Rawalpindi  ·  NUST  ·  Software Construction (PBL)", size=12, color=C_SLATE, align=PP_ALIGN.CENTER)
    add_notes(s15, "[SECTION 5 — Presenter 5 | Target: 11:10–11:30]\nThank you for listening — we are now happy to answer your questions.")

    # SLIDE 16 — Q&A BACKUP 1
    s16 = prs.slides.add_slide(blank)
    set_bg(s16, backdrop_path=IMG_BG_DAYLIGHT)
    add_chrome(s16, 0, "Q&A Backup · Security & Spatial", 1, is_appendix=True)
    add_title_block(s16, "Q&A Deep-Dive: Security, RLS & PostGIS Deduplication",
                    "Defense-in-depth architecture ensuring data integrity and preventing spam or unauthorized edits.")
    add_card(s16, 0.65, 2.02, 5.85, 4.65)
    add_icon(s16, "lock_dark", 0.92, 2.22, size=0.48)
    add_text(s16, 1.52, 2.28, 4.7, 0.4, "Authentication & RLS Boundary", size=17, bold=True, color=C_INK)
    add_bullets(s16, 0.92, 2.86, 5.3, 3.5, [
        ("Supabase JWT", "Signed tokens carry sub + role metadata (citizen, admin, supervisor, crew, planner)."),
        ("Backend Gatekeeper", "All state transitions, priority scoring, and assignments require verified Bearer JWT."),
        ("PostgreSQL RLS", "Prevents direct unauthorized table writes even if anon key is inspected."),
        ("Private Storage", "road-media bucket blocks public listing; uploads use short-lived signed URLs."),
    ], size=12.5, space_after=12)
    add_card(s16, 6.82, 2.02, 5.86, 4.65)
    add_icon(s16, "pin_amber", 7.1, 2.22, size=0.48)
    add_text(s16, 7.7, 2.28, 4.7, 0.4, "PostGIS 25m Duplicate Prevention", size=17, bold=True, color=C_INK)
    add_bullets(s16, 7.1, 2.86, 5.3, 3.5, [
        ("Spatial Type", "Coordinates stored as GEOGRAPHY(Point, 4326) with GIST spatial indexing."),
        ("ST_DWithin Query", "Checks active reports within 25 meters on POST /api/v1/reports."),
        ("Confirmation Boost", "Instead of creating clutter, nearby confirmations can boost priority score."),
        ("Graceful Fallback", "Manual road_name + area_id still works if GPS is unavailable."),
    ], size=12.5, space_after=12)
    add_notes(s16, "[Q&A BACKUP SLIDE 1] Security, RLS & 25m duplicate detection deep-dive.")

    # SLIDE 17 — Q&A BACKUP 2
    s17 = prs.slides.add_slide(blank)
    set_bg(s17, backdrop_path=IMG_BG_DAYLIGHT)
    add_chrome(s17, 0, "Q&A Backup · Tech Trade-Offs", 2, is_appendix=True)
    add_title_block(s17, "Q&A Deep-Dive: Why This Technology Stack?",
                    "Deliberate engineering trade-offs chosen for cost, speed, and geospatial capability.")
    for i, (ico, head, body) in enumerate([
        ("mobile_amber", "Flutter vs. React Native", "Single codebase compiles cleanly to Android, iOS, and Chrome Web with consistent rendering and strong Dart typing."),
        ("map_emerald", "MapLibre + OSM vs. Google Maps", "Zero per-tile API billing, open street geometry for every city worldwide, and full custom styling via OpenFreeMap Liberty."),
        ("server_dark", "Fastify + TypeScript vs. Raw BaaS", "Centralizes complex risk-scoring formulas, state-machine guards, and Vitest unit tests outside client code."),
        ("database_blue", "Supabase PG + PostGIS vs. NoSQL", "Relational integrity for assignments & audit logs plus native PostGIS spatial queries (ST_DWithin) in one managed platform."),
    ]):
        x = 0.65 + (i % 2) * 6.18
        y = 2.05 + (i // 2) * 2.36
        add_card(s17, x, y, 5.85, 2.14)
        add_icon(s17, ico, x + 0.22, y + 0.22, size=0.46)
        add_text(s17, x + 0.82, y + 0.28, 4.8, 0.38, head, size=16, bold=True, color=C_INK)
        add_text(s17, x + 0.22, y + 0.86, 5.4, 1.1, body, size=12.5, color=C_SLATE)
    add_notes(s17, "[Q&A BACKUP SLIDE 2] Technology stack trade-offs deep-dive.")

    prs.save(str(OUT_SOURCE_PPTX))
    print(f"SUCCESS: Saved source slides {OUT_SOURCE_PPTX} ({len(prs.slides)} slides)")


if __name__ == "__main__":
    build_source()
