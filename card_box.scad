// Parametric card box: base tray + full-height slide-over lid with snap detents.
// Tuned for PLA, 0.4 mm nozzle, 0.2 mm layers. Open in OpenSCAD > Window > Customizer.

/* [Cards] */
// Game sizes live in catalog.csv (pick them in the app); here you set the numbers directly
card_width = 63.5;     // mm
card_length = 88.9;    // mm
card_thickness = 0.32; // mm, typical board-game stock 0.30-0.35
card_count = 54;

/* [Name] */
name = "";
font = "Liberation Sans:style=Bold";  // bundled with OpenSCAD (desktop and WebAssembly)
text_size = 0;  // mm, 0 = auto fit
deboss_depth = 0.6;

/* [Fit - PLA calibration knobs] */
card_gap = 1.0;        // per side around cards: worn cards fray, splay and print sizes are nominal
headroom = 1.0;        // fixed extra height above the stack
worn_allowance = 10;   // % extra stack height: worn, bowed cards stack ~10% thicker than new ones
slide_clearance = 0.2; // per side, lid inner to base outer
detent_interference = 0.5; // how far ridges overlap the lid wall; raise = tighter snap

/* [Walls] */
wall = 1.6;       // base wall (4 perimeters)
floor_t = 1.2;    // base floor (6 layers)
lid_wall = 1.6;
lid_top = 1.6;

/* [Output] */
part = "assembly"; // [assembly, exploded, base, lid]

/* [Hidden] */
$fa = 6; $fs = 0.3;
eps = 0.01;
cw = min(card_width, card_length); cl = max(card_width, card_length); ct = card_thickness; cn = card_count;

// ---------- derived geometry (X = card length, Y = card width) ----------
pocket   = [cl + 2*card_gap, cw + 2*card_gap];
pocket_d = cn*ct*(1 + worn_allowance/100) + headroom;
base_h   = floor_t + pocket_d;
r_pocket = 2;                                   // card corners are ~3 mm, so 2 clears them
base_out = pocket + [2,2]*wall;    r_base = r_pocket + wall;
lid_in   = base_out + [2,2]*slide_clearance; r_lid_in = r_base + slide_clearance;
lid_out  = lid_in + [2,2]*lid_wall; r_lid = r_lid_in + lid_wall;
lid_h    = base_h + lid_top;                    // lid ceiling rests on base rim, bottoms flush

foot     = 0.4;                                 // elephant-foot chamfer on bed-side edges
// ---- snaps: ridges on the base's long walls click into matching grooves inside the lid ----
// Detents sit at the very bottom, so the ridge only rubs the lid in the last few mm of travel.
// No slits: the lid's free bottom edge flexes along its length between the stiff corners. That bends
// the wall along the print layers (PLA's strong direction), at roughly 0.3% strain for 0.5 mm.
detent_z = 3.2;                                 // ridge centre above the bed; leaves ~1 mm catch lip under the groove
interf   = detent_interference;
ridge_p  = slide_clearance + interf;            // ridge protrusion from base wall
ridge_r  = 1.5;                                 // ridge arc radius; larger = broader, grippier bump
// Groove = ridge profile grown by groove_clearance and dropped by groove_drop, so when closed the
// ridge's top flank bears on the groove's top flank (pulls lid down onto the rim, no rattle) and
// the wall relaxes to straight. Layer steps are 0.2 mm, so the drop is half a layer.
groove_clearance = 0.1;
groove_drop = 0.1;
detent_len = 16;                                // longer ridge = more grip
grip_r   = min(10, base_h*0.7);                 // lid finger notches (long sides)
grip_fillet = 2;
detent_x = max(cl/4, grip_r + grip_fillet + detent_len/2 + 2); // two per long wall, clear of grip notches
notch_r  = min(11, cw/4);                       // base card notches (short ends, full height + into floor)
edge_round = wall/2 - 0.05;                     // rounds the notched wall ends to a full bullnose

echo(str("Cards: ", cw, "x", cl, " x", cn, " @", ct, " mm"));
echo(str("Base ", base_out.x, " x ", base_out.y, " x ", base_h, " | Lid ", lid_out.x, " x ", lid_out.y, " x ", lid_h));
echo(str("Snap: interference ", interf, " mm, at x ", detent_x));

// ---------- helpers ----------
module rrect(size, r) offset(r) square([size.x - 2*r, size.y - 2*r], center=true);

// rounded box with optional chamfer at bottom (cb) and top (ct_)
module chbox(size, r, h, cb=0, ct_=0) hull() {
  if (cb > 0) linear_extrude(eps) rrect(size - [2,2]*cb, r - cb);
  translate([0,0,cb]) linear_extrude(h - cb - ct_) rrect(size, r);
  if (ct_ > 0) translate([0,0,h-eps]) linear_extrude(eps) rrect(size - [2,2]*ct_, r - ct_);
}

// rounds the concave corners of a 2D cut shape = rounds the convex corners it leaves in the part
module round_in(f) offset(r=-f) offset(delta=f) children();

// top-view card notches: circle centred on each pocket end (cuts wall + floor) plus a band outside the face
module notch2d() for (sx=[-1,1]) {
  translate([sx*pocket.x/2, 0]) circle(notch_r);
  translate([sx*(base_out.x/2 + 5), 0]) square([10, 2*notch_r + 6], center=true);
}

// Pill-shaped ridge/groove: hull of two spheres whose centres sit (ridge_r - ridge_p) inside the
// base wall, so the ridge stands ridge_p proud with an arc profile and domed ends.
// grow > 0 and dz < 0 give the matching groove in the lid.
module detents(grow=0, dz=0)
  for (sx=[-1,1], sy=[-1,1]) translate([sx*detent_x, sy*(base_out.y/2 - (ridge_r - ridge_p)), detent_z + dz])
    hull() for (dx=[-1,1]) translate([dx*(detent_len/2 - ridge_r), 0, 0]) sphere(ridge_r + grow);

// ---------- parts ----------
module base() {
  difference() {
    union() {
      chbox(base_out, r_base, base_h, cb=foot, ct_=0.4); // top chamfer = lid lead-in
      detents();                                         // added before the pocket cut so they never poke inside
    }
    translate([0,0,floor_t]) linear_extrude(pocket_d + 1) round_in(edge_round) { rrect(pocket, r_pocket); notch2d(); }
    // full-height card notches through both short ends and into the floor, to reach under the bottom card
    translate([0,0,-1]) linear_extrude(base_h + 2) round_in(edge_round) notch2d();
  }
}

module lid() {
  difference() {
    chbox(lid_out, r_lid, lid_h, ct_=foot);               // top is the bed side when printing
    translate([0,0,-1]) linear_extrude(base_h + 1) rrect(lid_in, r_lid_in);
    // lead-in flare at the opening
    hull() {
      translate([0,0,-eps]) linear_extrude(eps) rrect(lid_in + [1.2,1.2], r_lid_in + 0.6);
      translate([0,0,0.6]) linear_extrude(eps) rrect(lid_in, r_lid_in);
    }
    detents(groove_clearance, -groove_drop);
    // semicircular finger notches on both long sides, corners at the bottom edge filleted
    rotate([90,0,0]) linear_extrude(lid_out.y + 2, center=true) round_in(grip_fillet) {
      circle(grip_r);
      translate([0,-5]) square([2*grip_r + 20, 10], center=true);
    }
    if (name != "") translate([0,0,lid_h - deboss_depth]) linear_extrude(deboss_depth + 1)
      text(name, size=ts(), font=font, halign="center", valign="center");
  }
}
function ts() = text_size > 0 ? text_size : min(lid_out.y*0.3, lid_out.x*0.8/(0.68*len(name)));

// print orientation: base floor-down, lid top-down
if (part == "base") base();
else if (part == "lid") translate([0,0,lid_h]) rotate([180,0,0]) lid();
else if (part == "exploded") { base(); translate([0, lid_out.y + 10, 0]) lid(); }
else if (part == "assembly") { base(); %lid(); }
// fit check: closed lid vs base must be empty; section through a detent for inspection
else if (part == "overlap") intersection() { base(); lid(); }
else if (part == "section") projection(cut=true) rotate([0,90,0]) translate([-detent_x,0,0]) { base(); lid(); }
