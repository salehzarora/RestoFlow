-- BIZBOT-WEB-FULFILLMENT-002-NOTES
-- sync_push / submit_order already persist notes. Include the original
-- instructions on the authorized per-order POS read so another cashier, or
-- a later reprint, sees the same note as the kitchen. Keep bulk reads free
-- of private notes. Retain the existing PIN/device checks and function ACL.
begin;

do $migration$
declare
  src text := replace(pg_get_functiondef(
    'app.pos_order_detail(uuid,uuid,uuid)'::regprocedure), chr(13), '');
  anchor constant text := $anchor$'customer_phone',       o.customer_phone,$anchor$;
begin
  if cardinality(string_to_array(src, anchor)) <> 2
     or strpos(src, '''order_note''') <> 0 then
    raise exception 'Unexpected pos_order_detail order projection';
  end if;
  execute replace(src, anchor, anchor || $projection$
           'order_note',           nullif(left(btrim(coalesce(o.notes, '')), 500), ''),$projection$);
end
$migration$;

commit;
