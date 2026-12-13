-- BIZBOT-WEB-FULFILLMENT-002-PRINT. Kitchen paper identifies a delivery by
-- its display name. Contact numbers and driver details stay off kitchen routes.
-- Existing queued snapshots are immutable. Only subsequent dispatches change.
begin;
do $patch$
declare
  fn regprocedure;
  src text;
  anchor text;
  revised text;
begin
  -- Keep the existing projections, scopes, volatility, search paths and ACLs.
  -- Require exactly one match on each v92 definition, or abort the rollout.
  for fn, anchor, revised in
    select x.fn, x.anchor, x.revised from (values
      ('app.redact_money(jsonb)'::regprocedure,
       $old$and k in ('customer_name','customer_phone')$old$,
       $new$and k = 'customer_phone'$new$),
      ('app.kitchen_dispatch_payload_initial(uuid,uuid)'::regprocedure,
       $old$'customer_display_name', case when o.fulfillment is null
      then nullif(left(btrim(coalesce(o.customer_name, '')), 80), '') end,$old$,
       $new$'customer_display_name', nullif(left(btrim(coalesce(o.customer_name, '')), 80), ''),$new$),
      ('app.kitchen_dispatch_payload_order_edit(uuid,uuid,uuid,jsonb)'::regprocedure,
       $old$'customer_display_name', case when o.fulfillment is null
      then nullif(left(btrim(coalesce(o.customer_name, '')), 80), '') end,$old$,
       $new$'customer_display_name', nullif(left(btrim(coalesce(o.customer_name, '')), 80), ''),$new$),
      ('app.kitchen_dispatch_payload_round(uuid,uuid,uuid)'::regprocedure,
       $old$'fulfillment', o.fulfillment,$old$,
       $new$'fulfillment', o.fulfillment,
    'customer_display_name', case when o.fulfillment = 'delivery'
      then nullif(left(btrim(coalesce(o.customer_name, '')), 80), '') end,
    'order_note', nullif(left(btrim(coalesce(o.notes, '')), 500), ''),$new$),
      ('app.kitchen_dispatch_payload_void(uuid,uuid,text)'::regprocedure,
       $old$'fulfillment', o.fulfillment,$old$,
       $new$'fulfillment', o.fulfillment,
    'customer_display_name', case when o.fulfillment = 'delivery'
      then nullif(left(btrim(coalesce(o.customer_name, '')), 80), '') end,
    'order_note', nullif(left(btrim(coalesce(o.notes, '')), 500), ''),$new$)
    ) as x(fn,anchor,revised)
  loop
    src := replace(pg_get_functiondef(fn),chr(13),'');
    anchor := replace(anchor,chr(13),'');
    revised := replace(revised,chr(13),'');
    if cardinality(string_to_array(src,anchor)) <> 2 then
      raise exception 'Unexpected kitchen projection %',fn;
    end if;
    execute replace(src,anchor,revised);
  end loop;
end $patch$;
commit;
