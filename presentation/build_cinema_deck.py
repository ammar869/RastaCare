import math
from pathlib import Path
from pptx import Presentation
from pptx.util import Inches
from pptx.dml.color import RGBColor

from build_deck import (
    build_slide_8,
    build_slide_9,
    add_morph_transition,
    add_notes,
)

ROOT_PRES = Path(__file__).resolve().parent
RENDER_DIR = ROOT_PRES / "rendered_slides"
OUT_FINAL = ROOT_PRES / "RDRPS_Presentation.pptx"

SW = 13.333
SH = 7.5
GAP_X = 0.28
GAP_Y = 0.22

C_CANVAS_GRID = RGBColor(0xDC, 0xD9, 0xD0)

# ---------------------------------------------------------------------------
# Varied 4x5 Spatial Grid (Right, Diagonal, Up, Wide Sweeps — 100% Back-Safe!)
# Zero auto-advance (advTm="0") slides anywhere -> Left Arrow ALWAYS goes back cleanly!
# ---------------------------------------------------------------------------
GRID_COORDS = {
    1:  (0, 0),  # Title
    2:  (1, 0),  # -> Right
    3:  (2, 1),  # -> Diagonal Down-Right
    4:  (0, 2),  # -> Section 2 (with Zoom-Out Handoff Overview!)
    5:  (0, 1),  # -> Straight Up
    6:  (2, 0),  # -> Diagonal Up-Right Leap
    7:  (3, 2),  # -> Section 3 (with Zoom-Out Handoff Overview!)
    8:  (2, 2),  # -> Left (Priority Engine 8A -> 8B native morph)
    9:  (1, 3),  # -> Diagonal Down-Left (State Machine 9A -> 9B native morph)
    10: (3, 4),  # -> Section 4 (with Zoom-Out Handoff Overview!)
    11: (3, 3),  # -> Straight Up
    12: (1, 2),  # -> Wide Diagonal Up-Left
    13: (0, 4),  # -> Section 5 (with Zoom-Out Handoff Overview!)
    14: (1, 4),  # -> Right
    15: (2, 3),  # -> Diagonal Up-Right Finale
    16: (2, 4),  # -> Straight Down (Q&A 1)
    17: (0, 3),  # -> Wide Diagonal Up-Left (Q&A 2)
}

# Section handoff pairs that get a clean manual-click Zoom-Out Overview beat (NO auto-advance trap!)
SECTION_HANDOFFS = {(3, 4), (6, 7), (9, 10), (12, 13)}

BASE_CELL_IMAGE = {
    (0, 0): 1,
    (1, 0): 2,
    (2, 1): 3,
    (0, 2): 4,
    (0, 1): 5,
    (2, 0): 6,
    (3, 2): 7,
    (2, 2): 9,   # 8B scored
    (1, 3): 11,  # 9B completed
    (3, 4): 12,
    (3, 3): 13,
    (1, 2): 14,
    (0, 4): 15,
    (1, 4): 16,
    (2, 3): 17,
    (2, 4): 18,
    (0, 3): 19,
    (3, 0): 4,
    (3, 1): 12,
    (1, 1): 16,
}

LOGICAL_NOTES = {
    1:  "[SECTION 1 — Presenter 1 | Target: 0:00–0:30]\nWelcome everyone. Today we present RaastaCare (RDRPS) — our Road Damage Reporting and Repair Prioritization System designed to scale across any city.",
    2:  "[SECTION 1 — Presenter 1 | Target: 0:30–1:15]\nRoad damage causes vehicle wear, congestion, and serious safety hazards. RaastaCare replaces fragmented reporting and guesswork with geospatial workflows for any city.",
    3:  "[SECTION 1 — Presenter 1 | Target: 1:15–2:00]\nFive user roles collaborate across one continuous workflow. Click Next to zoom out for the Section 2 handoff.",
    4:  "[SECTION 2 — Presenter 2 | Target: 2:00–2:50]\nComplete 4-layer architecture: Flutter client -> OpenStreetMap + TypeScript Fastify API -> Supabase PostgreSQL/PostGIS & private Storage.",
    5:  "[SECTION 2 — Presenter 2 | Target: 2:50–3:40]\nRelational schema with PostGIS spatial indexing, 25m duplicate detection, RLS policies, and signed road-media URLs.",
    6:  "[SECTION 2 — Presenter 2 | Target: 3:40–4:30]\nLive Supabase cloud database seeded with 9 pilot areas across Rawalpindi (MCS Campus, Saddar) and Islamabad, 3 repair crews, and 6 reports. Click Next for Section 3 handoff.",
    7:  "[SECTION 3 — Presenter 3 | Target: 4:30–5:20]\n7 modular TypeScript Fastify services guarded by Bearer JWT verification and Zod validation.",
    10: "[SECTION 4 — Presenter 4 | Target: 7:00–7:50]\nFlutter 3.50.2 Citizen Hub with branded hero, 5-tab floating pill navigation, and live Supabase Auth/Read connection.",
    11: "[SECTION 4 — Presenter 4 | Target: 7:50–8:40]\nMapLibre + OpenStreetMap Liberty tiles with OsmReportsOverviewMap explorer and OsmPinPickerMap wizard.",
    12: "[SECTION 4 — Presenter 4 | Target: 8:40–9:30]\nCommunity tabs (Resolved, Fix Together, Top Contributors, Streaks) + Profile Impact tracking. Click Next for Section 5 handoff.",
    13: "[SECTION 5 — Presenter 5 | Target: 9:30–10:20]\nVerified engineering metrics: 19/19 Vitest backend tests, 3/3 Flutter widget tests, clean web build, live Supabase cloud.",
    14: "[SECTION 5 — Presenter 5 | Target: 10:20–11:10]\nImmediate Phase 1 write wiring + Phase 2 nationwide smart-city scale.",
    15: "[SECTION 5 — Presenter 5 | Target: 11:10–11:30]\nThank you for listening — we are now happy to answer your questions.",
    16: "[Q&A BACKUP SLIDE 1] Security, RLS & 25m duplicate detection deep-dive.",
    17: "[Q&A BACKUP SLIDE 2] Technology stack trade-offs deep-dive.",
}


def img_for_cell(c, r, override=None):
    if override and (c, r) in override:
        idx = override[(c, r)]
    else:
        idx = BASE_CELL_IMAGE[(c % 4, r % 5)]
    path = RENDER_DIR / f"slide_{idx:02d}.jpg"
    if not path.exists():
        raise FileNotFoundError(f"Missing exported slide image: {path}")
    return path


def bounding_cells(coords_list, pad=1):
    min_c = min(c for c, _ in coords_list) - pad
    max_c = max(c for c, _ in coords_list) + pad
    min_r = min(r for _, r in coords_list) - pad
    max_r = max(r for _, r in coords_list) + pad
    return [(c, r) for c in range(min_c, max_c + 1) for r in range(min_r, max_r + 1)]


def place_grid_tiles(slide, cells, cam_col, cam_row, scale, override=None):
    bg = slide.background
    bg.fill.solid()
    bg.fill.fore_color.rgb = C_CANVAS_GRID

    tile_w = SW * scale
    tile_h = SH * scale
    step_x = (SW + GAP_X) * scale
    step_y = (SH + GAP_Y) * scale
    cx = SW / 2.0
    cy = SH / 2.0

    for (c, r) in cells:
        left = cx + (c - cam_col) * step_x - tile_w / 2.0
        top = cy + (r - cam_row) * step_y - tile_h / 2.0
        pic = slide.shapes.add_picture(
            str(img_for_cell(c, r, override)),
            Inches(left),
            Inches(top),
            width=Inches(tile_w),
            height=Inches(tile_h),
        )
        pic.name = f"!!tile_{c}_{r}"


def build_cinema():
    assert len(set(GRID_COORDS.values())) == len(GRID_COORDS), "Duplicate grid coordinates!"

    prs = Presentation()
    prs.slide_width = Inches(SW)
    prs.slide_height = Inches(SH)
    blank = prs.slide_layouts[6]

    order = list(range(1, 18))

    for idx, cur in enumerate(order):
        c_cur, r_cur = GRID_COORDS[cur]
        prev_id = order[idx - 1] if idx > 0 else cur
        next_id = order[idx + 1] if idx < len(order) - 1 else cur
        prev_coord = GRID_COORDS[prev_id]
        next_coord = GRID_COORDS[next_id]

        dist_in = math.hypot(c_cur - prev_coord[0], r_cur - prev_coord[1])
        pad_in = 2 if (prev_id, cur) in SECTION_HANDOFFS or dist_in > 1.5 else 1
        dist_out = math.hypot(next_coord[0] - c_cur, next_coord[1] - r_cur)
        pad_out = 2 if (cur, next_id) in SECTION_HANDOFFS or dist_out > 1.5 else 1
        glide_dur = 750 if dist_in > 1.5 else 650

        # ---- SPECIAL CASE: Slide 8 (Native In-Slide Morph 8A -> 8B, 100% Back-Safe!) ----
        if cur == 8:
            s8a = prs.slides.add_slide(blank)
            build_slide_8(s8a, scored=False)
            add_morph_transition(s8a, duration_ms=650)
            add_notes(s8a, "[SECTION 3 — Presenter 3 | Target: 5:20–5:45]\nIntroduce the 4 scoring factors starting from an unscored report. Click once to trigger the live Morph animation computing the weighted 88/100 Critical score.")

            s8b = prs.slides.add_slide(blank)
            build_slide_8(s8b, scored=True)
            add_morph_transition(s8b, duration_ms=800)
            add_notes(s8b, "[SECTION 3 — Presenter 3 | Target: 5:45–6:10]\nAll four bars smoothly morph to their weights (40/30/20/10%) and the raw badge transforms into CRITICAL DISPATCH (88/100).")
            continue

        # ---- SPECIAL CASE: Slide 9 (Native In-Slide Morph 9A -> 9B, 100% Back-Safe!) ----
        if cur == 9:
            s9a = prs.slides.add_slide(blank)
            build_slide_9(s9a, completed=False)
            add_morph_transition(s9a, duration_ms=650)
            add_notes(s9a, "[SECTION 3 — Presenter 3 | Target: 6:10–6:35]\nExplain the 5-stage deterministic lifecycle starting at Stage 01 Pending Review. Click once to watch the status tracker morph across all 5 stages to Completed.")

            s9b = prs.slides.add_slide(blank)
            build_slide_9(s9b, completed=True)
            add_morph_transition(s9b, duration_ms=850)
            add_notes(s9b, "[SECTION 3 — Presenter 3 | Target: 6:35–7:00]\nEvery state transition is logged in status_history while invalid jumps are blocked. Click Next for Section 4 handoff.")

            # Section 4 Zoom-Out Overview Handoff (manual click — 100% Back-Safe!)
            cells_ho = bounding_cells([(c_cur, r_cur), next_coord], pad=2)
            mid_c = (c_cur + next_coord[0]) / 2.0
            mid_r = (r_cur + next_coord[1]) / 2.0
            s_ho = prs.slides.add_slide(blank)
            place_grid_tiles(s_ho, cells_ho, mid_c, mid_r, scale=0.38, override={(c_cur, r_cur): 11})
            add_morph_transition(s_ho, duration_ms=650)
            add_notes(s_ho, "[SECTION 4 HANDOFF OVERVIEW]\nCamera zoomed out between Section 3 and Section 4. Next presenter clicks Next to zoom straight into Flutter & Live Map.")
            continue

        # ---- STANDARD GRID SLIDE (100% Back-Safe Direct Morph Glide!) ----
        cells_in_set = set(bounding_cells([prev_coord, (c_cur, r_cur)], pad=pad_in))
        cells_out_set = set(bounding_cells([(c_cur, r_cur), next_coord], pad=pad_out))
        cells_stop = sorted(cells_in_set | cells_out_set)

        s_stop = prs.slides.add_slide(blank)
        place_grid_tiles(s_stop, cells_stop, c_cur, r_cur, scale=1.0)
        if idx > 0:
            add_morph_transition(s_stop, duration_ms=glide_dur)
        if cur in LOGICAL_NOTES:
            add_notes(s_stop, LOGICAL_NOTES[cur])

        # Manual-click Zoom-Out Overview for Section Handoffs (3->4, 6->7, 12->13) — 100% Back-Safe!
        if (cur, next_id) in SECTION_HANDOFFS:
            cells_ho = bounding_cells([(c_cur, r_cur), next_coord], pad=2)
            mid_c = (c_cur + next_coord[0]) / 2.0
            mid_r = (r_cur + next_coord[1]) / 2.0
            s_ho = prs.slides.add_slide(blank)
            place_grid_tiles(s_ho, cells_ho, mid_c, mid_r, scale=0.38)
            add_morph_transition(s_ho, duration_ms=650)
            sec_map = {4: "Section 2 (Architecture & Data)", 7: "Section 3 (Backend & Prioritization)", 13: "Section 5 (Testing & Roadmap)"}
            add_notes(s_ho, f"[SECTION HANDOFF OVERVIEW -> {sec_map.get(next_id, 'Next Section')}]\nCamera zoomed out for presenter handoff. Next presenter clicks Next to zoom smoothly into their section.")

    saved_path = None
    for candidate in [OUT_FINAL, ROOT_PRES / "RDRPS_Presentation_v2.pptx", ROOT_PRES / "RDRPS_Presentation_v3.pptx"]:
        try:
            prs.save(str(candidate))
            saved_path = candidate
            break
        except PermissionError:
            continue
    print(f"SUCCESS: Built 100% Back-Safe 2D-Grid Deck -> {saved_path} ({len(prs.slides)} slides, ZERO auto-advance traps)")


if __name__ == "__main__":
    build_cinema()
