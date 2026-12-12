-- BIZBOT-WEB-DELIVERY-001. Keep the existing Dashboard scopes, cursor,
-- payment predicates and local business-day boundaries. Only the reporting
-- projection splits takeaway from delivery. Canonical order_type stays unchanged.
begin;
do $delivery$
declare
  fn regprocedure;
  original text;
  revised text;
  fragment record;
begin
  for fn in select unnest(array[
    'app.overview_orders(uuid,uuid,uuid,text,date,date,boolean)'::regprocedure,
    'app.owner_overview_breakdown(uuid,uuid,uuid,text,date,date)'::regprocedure,
    'app.owner_sales_series(uuid,uuid,uuid,text,date,date)'::regprocedure,
    'app.owner_order_detail(uuid,uuid,uuid,uuid)'::regprocedure,
    'app.owner_order_history(uuid,uuid,uuid,text,text,text,text,text,integer,text,date,date)'::regprocedure,
    'app.owner_active_orders(uuid,uuid,uuid,text,text,text,text,integer,text,text,text)'::regprocedure
  ])
  loop
    original := replace(pg_get_functiondef(fn), E'\r\n', E'\n');
    revised := original;
    for fragment in select replace(needle,E'\r\n',E'\n') as needle, replacement from (values
      ('overview_orders', 'o.status, o.order_type, o.receipt_number',
       $s$o.status, coalesce(o.fulfillment, o.order_type) as order_type, o.receipt_number$s$),
      ('owner_sales_series', 'o.order_type,', 'coalesce(o.fulfillment, o.order_type) as order_type,'),
      ('owner_order_detail', $s$'order_type',           o.order_type,$s$,
       $s$'order_type',           coalesce(o.fulfillment, o.order_type),$s$),
      ('owner_order_detail', $s$jsonb_build_object(
      'order_id',             o.id,$s$,
       $s$jsonb_strip_nulls(jsonb_build_object('delivery_fee_minor',o.delivery_fee_minor)) || jsonb_build_object(
      'order_id',             o.id,$s$),
      ('owner_order_history', 'o.order_type,', 'coalesce(o.fulfillment, o.order_type) as order_type, o.delivery_fee_minor,'),
      ('owner_order_history', 'or o.order_type = p_order_type', 'or coalesce(o.fulfillment, o.order_type) = p_order_type'),
      ('owner_order_history', $s$jsonb_agg(jsonb_build_object(
               'order_id',$s$,
       $s$jsonb_agg(jsonb_strip_nulls(jsonb_build_object('delivery_fee_minor',n.delivery_fee_minor)) || jsonb_build_object(
               'order_id',$s$),
      ('owner_active_orders', 'o.order_type,', 'coalesce(o.fulfillment, o.order_type) as order_type, o.delivery_fee_minor,'),
      ('owner_active_orders', $s$p_order_type not in ('dine_in', 'takeaway')$s$,
       $s$p_order_type not in ('dine_in', 'takeaway', 'delivery')$s$),
      ('owner_active_orders', $s$jsonb_agg(jsonb_build_object(
               'order_id',$s$,
       $s$jsonb_agg(jsonb_strip_nulls(jsonb_build_object('delivery_fee_minor',n.delivery_fee_minor)) || jsonb_build_object(
               'order_id',$s$),
      ('owner_overview_breakdown',
       $s$select order_type, currency_code, count(*) as order_count, sum(net_minor)::bigint as net_minor
    from billed group by order_type, currency_code$s$,
       $s$select b.order_type, b.currency_code, count(*) as order_count, sum(b.net_minor)::bigint as net_minor,
           sum(d.delivery_fee_minor)::bigint as delivery_fee_minor,
           sum(d.grand_total_minor)::bigint as delivery_total_minor
    from billed b
    left join public.orders d on b.order_type='delivery' and d.id=b.id
      and d.organization_id=p_organization_id and d.branch_id=b.branch_id and d.fulfillment='delivery'
    group by b.order_type, b.currency_code$s$),
      ('owner_overview_breakdown','jsonb_agg(to_jsonb(t) order by t.order_type',
       'jsonb_agg(jsonb_strip_nulls(to_jsonb(t)) order by t.order_type')
    ) as edits(name,needle,replacement)
    where name=(select proname from pg_proc where oid=fn)
    loop
      if cardinality(string_to_array(revised,fragment.needle)) <> 2 then
        raise exception 'Dashboard delivery projection changed for % (%).',fn,fragment.needle;
      end if;
      revised := replace(revised,fragment.needle,fragment.replacement);
    end loop;
    if revised=original then raise exception 'Missing projection for %',fn; end if;
    execute revised;
  end loop;
end;
$delivery$;
commit;
