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
card_gap = 0.5;        // per side around cards
headroom = 0.6;        // extra stack height (decks swell / vary)
slide_clearance = 0.2; // per side, lid inner to base outer
detent_interference = 0.3; // how far ridges overlap the lid wall; raise = tighter snap
max_strain = 0.006;        // cap on tab root strain; interference is reduced automatically to respect it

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
pocket_d = cn*ct + headroom;
base_h   = floor_t + pocket_d;
r_pocket = 2;                                   // card corners are ~3 mm, so 2 clears them
base_out = pocket + [2,2]*wall;    r_base = r_pocket + wall;
lid_in   = base_out + [2,2]*slide_clearance; r_lid_in = r_base + slide_clearance;
lid_out  = lid_in + [2,2]*lid_wall; r_lid = r_lid_in + lid_wall;
lid_h    = base_h + lid_top;                    // lid ceiling rests on base rim, bottoms flush

foot     = 0.4;                                 // elephant-foot chamfer on bed-side edges
// ---- snap tabs: cantilevers in the lid wall, root at the slit tops, ridge load near the free tip ----
// Detents sit at the very bottom: the ridge only touches the lid in the last ~3 mm of travel.
// Tab bending stress runs across the print layers (lid prints top-down), PLA's weakest direction,
// so peak root strain is capped at max_strain (~1/3 of printed PLA's ~1.8% yield) for fatigue life.
tab_w    = 12;                                  // tab width between slits; wider = stronger, same strain
detent_z = 2.6;                                 // ridge centre above the bed; leaves ~1 mm catch lip under the groove
// At fixed strain, tab force = E·w·t²·ε/(6a): the SHORTEST arm that keeps full interference within
// max_strain gives the firmest click. Full interference (0.3) stays large vs ~±0.1 print error.
// Capped so a 4 mm solid band remains under the lid ceiling.
tab_len  = min(base_h - 4, detent_z + sqrt(1.5*lid_wall*detent_interference/max_strain));
slit_w   = 0.8;                                 // 2 extrusion widths, prints reliably
slit_end_d = 1.6;                               // keyhole at slit top: lowers stress concentration at the tab root corners
tab_arm  = tab_len - detent_z;                  // lever from root to ridge contact
interf   = max(0, min(detent_interference, max_strain*tab_arm*tab_arm/(1.5*lid_wall))); // ε = 1.5·t·δ/a²
ridge_p  = slide_clearance + interf;            // ridge protrusion from base wall
ridge_r  = 1.2;                                 // ridge arc radius; larger = flatter bump
// Groove = ridge profile grown by groove_clearance and dropped by groove_drop, so when closed the
// ridge's top flank bears on the groove's top flank (pulls lid down onto the rim, no rattle) and
// the tab relaxes to straight. Layer steps are 0.2 mm, so the drop is half a layer.
groove_clearance = 0.1;
groove_drop = 0.1;
detent_len = 8;
grip_r   = min(10, base_h*0.7);                 // lid finger notches (long sides)
grip_fillet = 2;
detent_x = max(cl/4, grip_r + grip_fillet + tab_w/2 + slit_w + 2); // two per long wall, clear of grip notches
notch_r  = min(11, cw/4);                       // base card notches (short ends, full height + into floor)
edge_round = wall/2 - 0.05;                     // rounds the notched wall ends to a full bullnose

echo(str("Cards: ", cw, "x", cl, " x", cn, " @", ct, " mm"));
echo(str("Base ", base_out.x, " x ", base_out.y, " x ", base_h, " | Lid ", lid_out.x, " x ", lid_out.y, " x ", lid_h));
// Snap estimate (rigid-root cantilever, conservative). E ~3.2 GPa printed PLA, mu ~0.3 PLA on PLA.
// Pull-off peak: lid lip rides the ridge arc; at arc angle phi the tab is deflected d(phi) and the
// wedge multiplies tab force by (mu + tan phi)/(1 - mu tan phi).
tab_k = 3200*tab_w*pow(lid_wall,3)/(4*pow(tab_arm,3));   // N/mm at the ridge
pull  = 4*tab_k*max([for (phi=[1:1:60]) let(d = ridge_r*cos(phi) - (ridge_r - interf))
          if (d > 0) d*(0.3 + tan(phi))/(1 - 0.3*tan(phi))]);
echo(str("Snap: tab arm ", tab_arm, " mm, interference ", interf, " mm, root strain ",
         round(15000*lid_wall*interf/(tab_arm*tab_arm))/100, "%, ~", round(pull), " N to open/close, at x ", detent_x));
// ponytail: short boxes (< ~18 mm) can't fit a long enough tab; they get a weak click. Fix would be a taller lid band.
if (interf < detent_interference - 0.001) echo("WARNING: box is short, interference reduced to keep tab strain under max_strain (weaker click)");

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
    chbox(base_out, r_base, base_h, cb=foot, ct_=0.4);   // top chamfer = lid lead-in
    translate([0,0,floor_t]) linear_extrude(pocket_d + 1) round_in(edge_round) { rrect(pocket, r_pocket); notch2d(); }
    // full-height card notches through both short ends and into the floor, to reach under the bottom card
    translate([0,0,-1]) linear_extrude(base_h + 2) round_in(edge_round) notch2d();
  }
  detents();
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
    // flex-tab slits either side of each groove, open at the bottom edge, keyhole ends to spread stress
    for (sx=[-1,1], sy=[-1,1], dx=[-1,1])
      translate([sx*detent_x + dx*(tab_w + slit_w)/2, sy*(lid_in.y + lid_wall)/2, 0]) {
        translate([-slit_w/2, -(lid_wall + 2)/2, -1]) cube([slit_w, lid_wall + 2, tab_len + 1]);
        translate([0,0,tab_len]) rotate([90,0,0]) cylinder(d=slit_end_d, h=lid_wall + 2, center=true, $fn=24);
      }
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
