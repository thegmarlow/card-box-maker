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
worn_allowance = 5;    // % extra stack height: worn, bowed cards stack thicker than new ones
slide_clearance = 0.2; // per side, lid inner to base outer
detent_interference = 0.5; // how far ridges overlap the lid wall; raise = tighter snap
snap_preload = 0.15;   // how far the closed lid still presses the ridge; raise if it rattles, lower if it won't seat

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
// ---- snaps: wedge ridges on the base's long walls click into grooves inside the lid ----
// Ridge profile (side view): 30 deg lead-in flank on top (easy to slide the lid on), a short crest,
// then a 45 deg catch flank underneath. The lid's lip snaps off the crest onto the catch flank: that
// sudden release is the click, and the steeper flank makes opening firmer than closing.
// No rattle: the groove sits snap_preload above the ridge, so the catch flank still presses the lip
// when closed. That 45 deg wedge pulls the lid down onto the base rim and pushes both long walls
// out equally, centring it. The tapered ridge ends wedge the groove ends the same way, centring it
// lengthwise. Everything else in the groove has clearance, so only the wedges touch.
// No slits: the lid's free bottom edge flexes along its length between the stiff corners.
// Prints without supports: the catch flank is a 45 deg overhang on the base, and the lid's groove
// roof is 45 deg too (lid prints upside down).
interf   = detent_interference;
ridge_p  = slide_clearance + interf;            // ridge protrusion from base wall
detent_z = 1.4;                                 // where the catch flank starts; lid lip below the groove ~1.75 mm
crest    = 0.4;                                 // 2 layers; shorter = crisper click
lead_k   = tan(60);                             // rise per mm of the 30 deg lead-in flank
ridge_top = detent_z + ridge_p + crest + ridge_p*lead_k;
groove_depth_gap = 0.1;                         // clearance past the crest
groove_top_gap = 0.3;                           // clearance above the lead-in flank
detent_len = 16;                                // longer ridge = more grip
grip_r   = min(10, base_h*0.7);                 // lid finger notches (long sides)
grip_fillet = 2;
detent_x = max(cl/4, grip_r + grip_fillet + detent_len/2 + 2); // two per long wall, clear of grip notches
notch_r  = min(11, cw/4);                       // base card notches (short ends, full height + into floor)
edge_round = wall/2 - 0.05;                     // rounds the notched wall ends to a full bullnose

echo(str("Cards: ", cw, "x", cl, " x", cn, " @", ct, " mm"));
echo(str("Base ", base_out.x, " x ", base_out.y, " x ", base_h, " | Lid ", lid_out.x, " x ", lid_out.y, " x ", lid_h));
echo(str("Pocket ", pocket.x, " x ", pocket.y, " x ", pocket_d));
echo(str("Snap:interference ", interf, " mm, preload ", snap_preload, " mm, at x ", detent_x));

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

// Snap profiles in 2D: x = outward from the base's outer face, y = height. Extruded along the wall.
module ridge2d() polygon([[-1, detent_z], [0, detent_z], [ridge_p, detent_z + ridge_p],
  [ridge_p, detent_z + ridge_p + crest], [0, ridge_top], [-1, ridge_top]]);
// groove: catch flank raised by snap_preload (the wedge), extra room everywhere else
module groove2d() let(d = ridge_p + groove_depth_gap, z0 = detent_z + snap_preload, zt = detent_z + ridge_p + crest + groove_top_gap)
  polygon([[-1, z0 - 1], [d, z0 + d], [d, zt], [-1, zt + (d + 1)*lead_k]]);
module bar(len) rotate([90,0,90]) linear_extrude(len, center=true) children();
// 45 deg tapered ends: hull of the full profile with a flush stub that is ridge_p longer each end
module tapered(len, reach) hull() {
  bar(len - 2*reach) children();
  bar(len) intersection() { children(); translate([-1, -50]) square([1, 100]); }
}
// groove is snap_preload shorter each end so the tapered ends wedge too
module snaps(groove=false) for (sx=[-1,1], m=[0,1]) mirror([0,m,0]) translate([sx*detent_x, base_out.y/2, 0])
  if (groove) tapered(detent_len - 2*snap_preload, ridge_p + groove_depth_gap) groove2d();
  else tapered(detent_len, ridge_p) ridge2d();

// ---------- parts ----------
module base() {
  difference() {
    union() {
      chbox(base_out, r_base, base_h, cb=foot, ct_=0.4); // top chamfer = lid lead-in
      snaps();                                           // added before the pocket cut so they never poke inside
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
    snaps(groove=true);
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
// fit check: closed lid vs base is only the snap wedge slivers (empty with snap_preload=0);
// section through a snap for inspection
else if (part == "overlap") intersection() { base(); lid(); }
else if (part == "section") projection(cut=true) rotate([0,90,0]) translate([-detent_x,0,0]) { base(); lid(); }
