# BIZBOT-FLOOR-STUDIO-CONTRACT-001 • measured section plan v1

Saleh approved the integrated floor editor and protected merge on 2026-12-14.
D-079 scopes the contract to the current section of a restaurant branch.
The work covers the storage RPC, shared model, renderer, Dashboard layout
editor and POS/Kiosk projections. It excludes payments, fiscal documents,
occupancy mutations, pairing, Android releases and production data changes.

## Contract

Per-section versioned presentation-only JSON. Owner Dashboard save via public.set_table_section_plan(p_organization_id uuid, p_client_request_id uuid, p_section_id uuid, p_expected_revision int, p_plan jsonb) returns ok, revision or conflict; plan=null revert. app.list_tables sections += floor_plan object|null, floor_plan_revision int default 0. app.pos_tables and app.kiosk_tables envelope += floor_plans map section_id -> plan only for authorized sections represented by returned tables. Old clients, old plans & unmapped tables still work. No changes to canonical IDs, orders, seats, status/links, permissions, or normalized legacy coordinates. Plan JSON exact keys v:1,w:200..5000,h:200..5000 (cm),shape:0..3,turn:0..3,span/depth/offset:0..5000 integer cm (before turn, 0 offset for L),floor:0..11,depth3d:bool,walls:[{x,y,l,t,v}] cm positive length>=30, thickness 6..40, v=0 horizontal/1 vertical, from left/top, max20; objects:[{k,x,y,rot,z,power,tone,angle,reach,label}] k0..30, center x/y cm, rot0..3, z percent 50..160, power0..100,tone0..2,angle -50..50,reach 80..480, label short <=12 only for k14 else empty, max80; tables:{<real uuid>:{x,y,rot,a,m,chair,tint,leather}} center cm, rot0..3 shape a0..8 material m0..11 chair0..3 tint/leather integers 0..16777215 (0=auto) max150. All fields required. Positions inside w/h. 0,0 table means parked, reachable via list. No customer data. Avoid unvalidated freeform text.

The reference point of a wall is the left or top end of its centreline.
The origin is physical top left in all languages. The perimeter is clockwise
and never follows text direction. The cutout is relative to the unturned room.
Shape codes mean rectangle, L, U and T. A table body occupies 166 cm square
including its chairs. New or parked tables remain accessible outside the
custom map. Invalid v1 payloads fall back to the legacy projection. A designer
must reload after a revision conflict. Saving a layout does not create an
order, create an operational table, or change a live table state.

## Acceptance

Verify isolation by organization, branch, device and session, stale revision,
bad dimensions, replay and rollback. Exercise RTL, physical coordinates,
reprojection, collision/parking, free-standing walls, old response fallback,
and selection of real table IDs on both devices. Publishing the database
migration, changing a production alias or shipping a new APK are separate
release actions.

