-- Grocery Tracker · Receipts: photos, lines, and the names the app remembers
-- Run once in Supabase: SQL Editor → New query → paste all → Run.
-- Needs 001-008 first. Safe to run again.
--
-- How it works (design/RECEIPTS.md):
--   1. the phone uploads the photos and calls set_receipt_photos()
--   2. the phone calls the Edge Function read-receipt; that one reads the photos with AI and saves the result here
--   3. the phone hears about it through live updates on "receipts"
--   4. read-receipt then links new products to the items in the household's list, and the phone hears about that too
-- Amounts and names are only changed through the functions below, so the rules are the same for everybody.

-- ===== RECEIPTS =====
-- state: new = photos are there, not read yet · reading · failed · twice = the same receipt may exist already · ready
create table if not exists public.receipts (
  id uuid primary key,                                         -- made on the phone, so a retry can't add it twice
  household_id uuid not null references public.households(id) on delete cascade,
  added_by uuid default auth.uid() references auth.users(id) on delete set null,
  state text not null default 'new' check (state in ('new', 'reading', 'failed', 'twice', 'ready')),
  failed_reason text,
  twin_id uuid references public.receipts(id) on delete set null,  -- the receipt that looks the same
  photos text[] not null check (cardinality(photos) between 1 and 30),
  store text check (char_length(store) <= 60),
  bought_on date,
  bought_at time(0),
  printed_total numeric(10,2) check (printed_total >= 0),      -- null = the total isn't in the photos
  printed_items int check (printed_items >= 0),                -- null = not printed, or not in the photos
  reading_id bigint,                                           -- the last reading; an older one may not save anything
  read_started_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists receipts_household_idx on public.receipts (household_id, bought_on desc);

create table if not exists public.receipt_lines (
  id uuid primary key default gen_random_uuid(),
  receipt_id uuid not null references public.receipts(id) on delete cascade,
  position int not null,                                       -- the order on the paper
  product_key text not null,                                   -- how the app recognises the product, see product_key()
  barcode text,
  printed text not null,                                       -- as on the paper, mostly Greek
  ai_name text not null,                                       -- what the AI called it this time; name is what the app shows
  name text not null check (char_length(name) between 1 and 100),
  category_id text not null references public.categories(id),
  unit text not null check (unit in ('pcs', 'kg')),
  quantity numeric(10,3) not null check (quantity > 0),
  price numeric(10,2) not null check (price >= 0),
  discount numeric(10,2) not null default 0 check (discount >= 0),
  paid numeric(10,2) not null,
  unclear boolean not null default false                       -- the AI wasn't sure what it is, and nobody has answered yet
);
create index if not exists receipt_lines_receipt_idx on public.receipt_lines (receipt_id, position);
create index if not exists receipt_lines_product_idx on public.receipt_lines (product_key);

-- ===== THE APP'S MEMORY: ONE NAME FOR EACH PRODUCT =====
-- The AI doesn't always give a product the same name. So the first name is kept, and a name that a person
-- corrected or confirmed always wins (confirmed = true).
create table if not exists public.product_names (
  household_id uuid not null references public.households(id) on delete cascade,
  product_key text not null,
  name text not null check (char_length(name) between 1 and 100),
  category_id text not null references public.categories(id),
  confirmed boolean not null default false,
  printed text,                                                -- these two only to see what the AI gets wrong, see ai_mistakes
  ai_name text,
  updated_at timestamptz not null default now(),
  primary key (household_id, product_key)
);
create index if not exists product_names_shared_idx on public.product_names (product_key) where confirmed;

-- ===== WHICH ITEM OF THE LIST A PRODUCT BELONGS TO =====
-- "Fresh milk 2 L" on the receipt is "Milk" in the list. An item can have many products, a product has one item.
--   item_id                 linked. confirmed = a person chose it, and then the AI never changes it
--   only options            the AI wasn't sure: the app asks "Which item is this?" and shows these one or two items
--   confirmed, no item_id   "Not in my list": never asked again
--   no row                  nothing in the list fits. The AI looks again the next time the product is bought.
-- A row whose items are all deleted from the list counts as no row.
create table if not exists public.product_items (
  household_id uuid not null references public.households(id) on delete cascade,
  product_key text not null,
  item_id uuid references public.items(id) on delete cascade,
  options uuid[] not null default '{}' check (cardinality(options) <= 2),
  confirmed boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (household_id, product_key),
  check (item_id is not null or confirmed or cardinality(options) > 0)
);

-- ===== IS IT THE SAME PRODUCT IN ANOTHER SHOP? =====
-- Only for things sold by weight: every shop has its own code for its bananas. The same barcode is always the same product.
-- One question for each product, made by ask_same_products(): is product_key the same as other_key, which was bought before
-- in another shop? same = null: not answered yet. Yes: the app compares their prices.
create table if not exists public.same_products (
  household_id uuid not null references public.households(id) on delete cascade,
  product_key text not null,
  other_key text not null check (other_key <> product_key),
  same boolean,
  updated_at timestamptz not null default now(),
  primary key (household_id, product_key)
);

-- ===== WHAT EACH READING COST, AND HOW MANY A DAY =====
-- Only numbers, nothing about what was bought. Also the brake: every reading costs money.
create table if not exists public.receipt_readings (
  id bigint generated always as identity primary key,
  receipt_id uuid references public.receipts(id) on delete set null,
  household_id uuid references public.households(id) on delete set null,
  user_id uuid references auth.users(id) on delete set null,
  photos int not null,
  started_at timestamptz not null default now(),
  seconds numeric(6,1),
  cost_usd numeric(10,6) not null default 0,
  result text                                                  -- null = still busy, or it was stopped halfway
);
create index if not exists receipt_readings_day_idx on public.receipt_readings (started_at);

-- A long receipt is read in groups of photos. The answers wait here until all groups are done.
create table if not exists public.receipt_parts (
  receipt_id uuid not null references public.receipts(id) on delete cascade,
  part int not null,
  answer jsonb not null,
  primary key (receipt_id, part)
);

-- ===== HOW THE APP RECOGNISES A PRODUCT =====
-- By barcode: it's the same in every shop. The last digit follows from the others, so a misread one is noticed.
-- Codes that start with 2 belong to the shop itself (weighed products, sometimes with the weight inside): then by text.
create or replace function public.product_key(p_barcode text, p_printed text) returns text
language plpgsql immutable as $$
declare
  v_sum int := 0;
  v_text text;
begin
  if p_barcode ~ '^([013-9][0-9]{7}|[013-9][0-9]{12})$' then
    for i in 1..length(p_barcode) loop
      v_sum := v_sum + substr(p_barcode, length(p_barcode) - i + 1, 1)::int * case when i % 2 = 0 then 3 else 1 end;
    end loop;
    if v_sum % 10 = 0 then
      return p_barcode;
    end if;
  end if;
  -- Greek and Latin letters that look the same become one letter: the AI reads "ΒΑJ" one time and "BAJ" the next
  v_text := translate(upper(coalesce(p_printed, '')), 'ΆΈΉΊΌΎΏΪΫΑΒΕΖΗΙΚΜΝΟΡΣΤΥΧ', 'AEHIOYΩIYABEZHIKMNOPSTYX');
  return 'text:' || left(regexp_replace(v_text, '[^A-Z0-9Α-Ω]', '', 'g'), 60);
end $$;

-- The shops of which prices are shared. The person can type any shop name in Edit receipt, and other people must never see that text.
-- The same list is in the Edge Function read-receipt (SHOPS).
create or replace function public.known_shop(p_store text) returns text
language sql immutable as $$
  select name from unnest(array['Sklavenitis', 'Alphamega', 'Lidl', 'Metro', 'Papantoniou', 'Poplife', 'Athienitis']) as name
  where regexp_replace(lower(p_store), '[^a-z]', '', 'g') like lower(name) || '%';
$$;

-- The name for each product: what this household confirmed, otherwise what at least two other households agree on,
-- otherwise what this household calls a product with the same printed text (the barcode can be misread, now or the last time),
-- otherwise the name this household saw first. Other households only ever show up as that shared name.
create or replace function public.known_products(p_household uuid, p_keys text[], p_printed text[])
returns table (product_key text, name text, category_id text)
language sql stable security definer set search_path = public as $$
  with wanted as (
    select distinct on (u.k) u.k, public.product_key(null, u.printed) as t from unnest(p_keys, p_printed) as u(k, printed)
  ),
  shared as (
    select distinct on (n.product_key) n.product_key, n.name, n.category_id
    from public.product_names n join wanted w on w.k = n.product_key
    where n.confirmed and n.household_id <> p_household
    group by n.product_key, n.name, n.category_id
    having count(*) >= 2
    order by n.product_key, count(*) desc, max(n.updated_at) desc
  ),
  -- Two sizes of a yoghurt can have the same printed text. So only when there is one possible name, and never from one
  -- good barcode to another: those are two products.
  same_text as (
    select w.k, min(n.name) as name, min(n.category_id) as category_id
    from wanted w join public.product_names n
      on n.household_id = p_household and n.product_key <> w.k and public.product_key(null, n.printed) = w.t
    where w.t <> 'text:'
    group by w.k
    having count(distinct (n.name, n.category_id)) = 1 and (w.k like 'text:%' or bool_and(n.product_key like 'text:%'))
  ),
  found as (
    select w.k, case when own.confirmed then 1 when s.name is not null then 2 when t.name is not null then 3 else 4 end as source,
           own.name as own_name, own.category_id as own_category, s.name as shared_name, s.category_id as shared_category,
           t.name as text_name, t.category_id as text_category
    from wanted w
    left join public.product_names own on own.household_id = p_household and own.product_key = w.k
    left join shared s on s.product_key = w.k
    left join same_text t on t.k = w.k
    where coalesce(own.name, s.name, t.name) is not null
  )
  select k, case source when 2 then shared_name when 3 then text_name else own_name end,
         case source when 2 then shared_category when 3 then text_category else own_category end
  from found;
$$;

create or replace function public.remember_product(
  p_household uuid, p_key text, p_name text, p_category text, p_confirmed boolean, p_printed text, p_ai_name text
) returns void
language sql security definer set search_path = public as $$
  insert into public.product_names as n (household_id, product_key, name, category_id, confirmed, printed, ai_name)
  select p_household, p_key, p_name, p_category, p_confirmed, p_printed, p_ai_name
  where p_key <> 'text:'                                       -- no barcode and no text: nothing to recognise it by
  on conflict (household_id, product_key) do update
    set name = excluded.name, category_id = excluded.category_id, confirmed = true,
        printed = excluded.printed, ai_name = excluded.ai_name, updated_at = now()
    where excluded.confirmed;                                  -- an AI name never replaces anything
$$;

-- Is at least one of these items still in the list?
create or replace function public.any_item_left(p_items uuid[]) returns boolean
language sql stable set search_path = public as $$
  select exists (select 1 from public.items where id = any (p_items) and deleted_at is null);
$$;

-- What a household buys by weight, only the products that are linked to an item in the list
create or replace function public.weighed_products(p_household uuid)
returns table (product_key text, item_id uuid, name text, shops text[], first_day date, last_day date)
language sql stable security definer set search_path = public as $$
  select l.product_key, p.item_id, lower((array_agg(l.name order by r.created_at desc))[1]),
         array_agg(distinct coalesce(public.known_shop(r.store), lower(r.store))),
         min(coalesce(r.bought_on, r.created_at::date)), max(coalesce(r.bought_on, r.created_at::date))
  from public.receipt_lines l
  join public.receipts r on r.id = l.receipt_id and r.household_id = p_household and r.store is not null
  join public.product_items p on p.household_id = p_household and p.product_key = l.product_key
  join public.items i on i.id = p.item_id and i.deleted_at is null
  where l.unit = 'kg' and l.product_key like 'text:_%'
  group by l.product_key, p.item_id;
$$;

-- "Like it" = linked to the same item in the list. So Bananas from two shops lead to a question, and nobody has to search.
-- Two products of one shop are never the same. Of several, the one with the same name goes first, then the one bought last.
create or replace function public.ask_same_products(p_household uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from public.same_products s
   where s.household_id = p_household and s.same is null
     and not exists (select 1 from public.weighed_products(p_household) a join public.weighed_products(p_household) b using (item_id)
                     where a.product_key = s.product_key and b.product_key = s.other_key);
  insert into public.same_products (household_id, product_key, other_key)
  select distinct on (new.product_key) p_household, new.product_key, old.product_key
    from public.weighed_products(p_household) new
    join public.weighed_products(p_household) old
      on old.item_id = new.item_id and not old.shops && new.shops
     and (old.first_day, old.product_key) < (new.first_day, new.product_key)
   order by new.product_key, old.name = new.name desc, old.last_day desc
  on conflict (household_id, product_key) do nothing;
end $$;

-- ===== CALLED BY THE APP =====
-- A new receipt, or more photos for one that is there. The photos are uploaded first:
--   {household_id}/{receipt_id}/{number}-{random}.jpg        for the AI, longest side 2000 px
--   {household_id}/{receipt_id}/{number}-{random}-small.jpg  to look at, longest side 1000 px
create or replace function public.set_receipt_photos(p_receipt uuid, p_household uuid, p_photos text[]) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_member(p_household) then
    raise exception 'Not a member';
  end if;
  if coalesce(cardinality(p_photos), 0) not between 1 and 30 then
    raise exception 'Between 1 and 30 photos';
  end if;
  if exists (select 1 from unnest(p_photos) as p
             where p is null or p !~ ('^' || p_household::text || '/' || p_receipt::text || '/[0-9]{1,2}-[A-Za-z0-9_]{6,40}\.jpg$')) then
    raise exception 'Bad photo path';
  end if;
  insert into public.receipts as r (id, household_id, photos) values (p_receipt, p_household, p_photos)
  on conflict (id) do update set photos = excluded.photos, updated_at = now()
    where r.household_id = p_household and r.state <> 'reading';
  if not found then
    raise exception 'Receipt is busy';                         -- or it belongs to somebody else; no need to say which
  end if;
end $$;

-- Edit product, and "Yes, it's right" (then with the values as they are)
create or replace function public.save_receipt_line(
  p_line uuid, p_name text, p_category text, p_quantity numeric, p_price numeric, p_discount numeric
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_line public.receipt_lines;
  v_household uuid;
  v_name text := btrim(coalesce(p_name, ''));
begin
  select l.* into v_line from public.receipt_lines l where l.id = p_line;
  select household_id into v_household from public.receipts where id = v_line.receipt_id for update;
  if v_household is null or not public.is_member(v_household) then
    raise exception 'Not found';
  end if;
  update public.receipt_lines set
    name = v_name, category_id = p_category, unclear = false,
    quantity = p_quantity, price = p_price, discount = p_discount,
    -- Shops round the weight times the price their own way. So the printed amount stays until a number is changed.
    paid = case when (p_quantity, p_price, p_discount) = (quantity, price, discount) then paid
                else round(p_quantity * p_price, 2) - p_discount end
  where id = p_line;
  -- The same product on another line of this receipt gets the same name
  if v_line.product_key <> 'text:' then
    update public.receipt_lines set name = v_name, category_id = p_category, unclear = false
     where receipt_id = v_line.receipt_id and product_key = v_line.product_key and id <> p_line;
  end if;
  perform public.remember_product(v_household, v_line.product_key, v_name, p_category, true, v_line.printed, v_line.ai_name);
  update public.receipts set updated_at = now() where id = v_line.receipt_id;
end $$;

-- The answer to "Which item is this?", and "Change" at "Item in your list". Without an item: "Not in my list".
-- It counts for the product on every receipt, old and new. A new item must be in Supabase first (sync_items).
create or replace function public.set_product_item(p_household uuid, p_key text, p_item uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_member(p_household) then
    raise exception 'Not a member';
  end if;
  if p_key = 'text:' or not exists (select 1 from public.receipt_lines l join public.receipts r on r.id = l.receipt_id
                                    where r.household_id = p_household and l.product_key = p_key) then
    raise exception 'Product not found';
  end if;
  if p_item is not null and not exists (select 1 from public.items
                                        where id = p_item and household_id = p_household and deleted_at is null) then
    raise exception 'Item not found';
  end if;
  insert into public.product_items (household_id, product_key, item_id, confirmed) values (p_household, p_key, p_item, true)
  on conflict (household_id, product_key) do update
    set item_id = excluded.item_id, options = '{}', confirmed = true, updated_at = now();
  perform public.ask_same_products(p_household);
end $$;

-- The answer to "Is this the same product?". "Later" stores nothing.
create or replace function public.set_same_product(p_household uuid, p_key text, p_other text, p_same boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_member(p_household) then
    raise exception 'Not a member';
  end if;
  update public.same_products set same = p_same, updated_at = now()
   where household_id = p_household and product_key = p_key and other_key = p_other and p_same is not null;
  if not found then
    raise exception 'Question not found';                      -- it's about another product by now: fetch it again
  end if;
end $$;

-- Prices from receipts of other households: the newest normal price in each shop, only for products this person's household
-- bought too. Never whose receipt it was. For Analytics, "In each supermarket"; the phone keeps the answer for offline.
-- Returns [{ key, store, unit, price, date }]
create or replace function public.prices_from_others() returns jsonb
language sql stable security definer set search_path = public as $$
  with own as (select household_id from public.household_members where user_id = auth.uid()),
  wanted as (
    select distinct l.product_key from public.receipt_lines l join public.receipts r on r.id = l.receipt_id
    where r.household_id in (select household_id from own)
      and (l.product_key not like 'text:%' or (l.unit = 'kg' and l.product_key <> 'text:'))
  ),
  newest as (
    select distinct on (l.product_key, public.known_shop(r.store))
           l.product_key as key, public.known_shop(r.store) as store, l.unit, l.price, r.bought_on as date
    from wanted w
    join public.receipt_lines l on l.product_key = w.product_key and l.price > 0
     and (l.unit = 'kg' or l.product_key not like 'text:%')    -- by text only for things sold by weight, or two sizes get mixed up
    join public.receipts r on r.id = l.receipt_id and r.state = 'ready' and r.household_id not in (select household_id from own)
     and r.bought_on between current_date - 183 and current_date + 1  -- six months, like the chart
     and public.known_shop(r.store) is not null
    -- Only from receipts that add up: a price that was read wrong would mislead other people
    where r.printed_total = (select sum(x.paid) from public.receipt_lines x where x.receipt_id = r.id)
    order by l.product_key, public.known_shop(r.store), r.bought_on desc, r.bought_at desc nulls last, l.position
  )
  select coalesce(jsonb_agg(to_jsonb(newest)), '[]') from newest;
$$;

create or replace function public.delete_receipt_line(p_line uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_receipt uuid;
begin
  select r.id into v_receipt from public.receipt_lines l join public.receipts r on r.id = l.receipt_id
   where l.id = p_line and public.is_member(r.household_id);
  if v_receipt is null then
    raise exception 'Not found';
  end if;
  delete from public.receipt_lines where id = p_line;
  update public.receipts set updated_at = now() where id = v_receipt;
  perform public.ask_same_products((select household_id from public.receipts where id = v_receipt));
end $$;

-- "Proceed anyway", when the receipt may exist already. twin_id stays, so the app doesn't ask again.
create or replace function public.keep_receipt(p_receipt uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  update public.receipts set state = 'ready', updated_at = now()
   where id = p_receipt and state = 'twice' and public.is_member(household_id);
  if not found then
    raise exception 'Not found';
  end if;
end $$;

-- ===== CALLED BY THE EDGE FUNCTION ONLY =====
-- Starts a reading, or says why not. At most p_limit receipts in a day for a household and for a person. The day starts at
-- midnight in Cyprus. A receipt that failed on our side doesn't count, and reading the same receipt again doesn't either.
-- But every reading costs money, so there is also a limit nobody normally reaches: twice as many readings.
create or replace function public.start_reading(p_receipt uuid, p_user uuid, p_limit int) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_receipt public.receipts;
  v_reading bigint;
  v_others int;
  v_readings int;
begin
  select r.* into v_receipt from public.receipts r
    join public.household_members m on m.household_id = r.household_id and m.user_id = p_user
   where r.id = p_receipt for update of r;
  if v_receipt.id is null then
    raise exception 'Not found';
  end if;
  -- A reading that was stopped halfway never ends by itself. The server stops everything after 150 seconds.
  if v_receipt.state = 'reading' and v_receipt.read_started_at > now() - interval '160 seconds' then
    raise exception 'Already reading';
  end if;
  -- A deleted receipt has no receipt_id any more; it still counts, or deleting would make room for more
  select count(distinct coalesce(receipt_id::text, id::text))
           filter (where receipt_id is distinct from p_receipt and coalesce(result, '') not in ('failed', 'too_slow')),
         count(*)
    into v_others, v_readings
    from public.receipt_readings
   where started_at >= date_trunc('day', now() at time zone 'Asia/Nicosia') at time zone 'Asia/Nicosia'
     and (household_id = v_receipt.household_id or user_id = p_user);
  if v_others >= p_limit or v_readings >= 2 * p_limit then
    raise exception 'Too many today';
  end if;
  insert into public.receipt_readings (receipt_id, household_id, user_id, photos)
    values (p_receipt, v_receipt.household_id, p_user, cardinality(v_receipt.photos)) returning id into v_reading;
  delete from public.receipt_parts where receipt_id = p_receipt;
  -- The privacy policy promises it: after 12 months nobody can see any more whose reading it was
  update public.receipt_readings set receipt_id = null, household_id = null, user_id = null
   where started_at < now() - interval '12 months' and coalesce(receipt_id, household_id, user_id) is not null;
  update public.receipts
     set state = 'reading', reading_id = v_reading, read_started_at = now(), failed_reason = null, updated_at = now()
   where id = p_receipt;
  return jsonb_build_object('reading', v_reading, 'photos', to_jsonb(v_receipt.photos));
end $$;

create or replace function public.note_reading(p_reading bigint, p_cost numeric, p_result text) returns void
language sql security definer set search_path = public as $$
  update public.receipt_readings
     set cost_usd = cost_usd + coalesce(p_cost, 0),
         result = coalesce(p_result, result),
         seconds = case when result is null then extract(epoch from now() - started_at) else seconds end  -- linking comes later
   where id = p_reading;
$$;

-- Keeps the answer of one group. Only the last group gets all answers back; the others get null.
create or replace function public.finish_part(p_receipt uuid, p_reading bigint, p_part int, p_parts int, p_answer jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  -- The lock makes the groups wait for each other, so two can't both think that they are the last
  perform 1 from public.receipts where id = p_receipt and reading_id = p_reading and state = 'reading' for update;
  if not found then
    return null;
  end if;
  insert into public.receipt_parts (receipt_id, part, answer) values (p_receipt, p_part, p_answer)
    on conflict (receipt_id, part) do update set answer = excluded.answer;
  if (select count(*) from public.receipt_parts where receipt_id = p_receipt) < p_parts then
    return null;
  end if;
  return (select jsonb_agg(answer order by part) from public.receipt_parts where receipt_id = p_receipt);
end $$;

-- p_head: { store, date, time, total, items }; empty ones are null.
-- p_lines: [{ barcode, printed, name, category, unit, quantity, price, discount, paid, sure }]
-- Returns { state, complete }, or null when the receipt was deleted or read again meanwhile.
create or replace function public.save_receipt(p_receipt uuid, p_reading bigint, p_head jsonb, p_lines jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_receipt public.receipts;
  v_twin uuid;
begin
  select * into v_receipt from public.receipts
   where id = p_receipt and reading_id = p_reading and state = 'reading' for update;
  if v_receipt.id is null then
    return null;
  end if;

  delete from public.receipt_lines where receipt_id = p_receipt;
  delete from public.receipt_parts where receipt_id = p_receipt;

  with read as (
    select l.*, n as position, public.product_key(l.barcode, l.printed) as key
    from rows from (jsonb_to_recordset(p_lines) as (barcode text, printed text, name text, category text, unit text,
      quantity numeric, price numeric, discount numeric, paid numeric, sure boolean)) with ordinality
      as l(barcode, printed, name, category, unit, quantity, price, discount, paid, sure, n)
  ),
  known as (select * from public.known_products(v_receipt.household_id,
    (select array_agg(key order by position) from read), (select array_agg(printed order by position) from read)))
  insert into public.receipt_lines
    (receipt_id, position, product_key, barcode, printed, ai_name, name, category_id, unit, quantity, price, discount, paid, unclear)
  select p_receipt, r.position, r.key, nullif(r.barcode, ''), left(r.printed, 100), r.name,
         coalesce(k.name, r.name), coalesce(k.category_id, r.category),
         r.unit, r.quantity, r.price, r.discount, r.paid,
         k.name is null and not r.sure
  from read r left join known k on k.product_key = r.key;

  -- The first name of a new product, so that it's called the same next time
  perform public.remember_product(v_receipt.household_id, l.product_key, l.name, l.category_id, false, l.printed, l.ai_name)
    from public.receipt_lines l where l.receipt_id = p_receipt and not l.unclear order by l.position;

  -- An empty value never replaces a good one: when photos are added later, the person may have typed it already
  update public.receipts set
    state = 'ready', failed_reason = null, updated_at = now(),
    store = coalesce(nullif(p_head->>'store', ''), store),
    bought_on = coalesce((p_head->>'date')::date, bought_on),
    bought_at = coalesce((p_head->>'time')::time, bought_at),
    printed_total = coalesce((p_head->>'total')::numeric, printed_total),
    printed_items = coalesce((p_head->>'items')::int, printed_items)
  where id = p_receipt returning * into v_receipt;

  -- The same receipt twice? Date, time and total say enough; the shop's name only counts when there is no time.
  if v_receipt.twin_id is null then
    select id into v_twin from public.receipts o
     where o.household_id = v_receipt.household_id and o.id <> p_receipt and o.state = 'ready'
       and o.bought_on = v_receipt.bought_on and o.printed_total = v_receipt.printed_total
       and (o.bought_at = v_receipt.bought_at
            or (o.bought_at is null and v_receipt.bought_at is null and lower(o.store) = lower(v_receipt.store)))
     order by o.created_at limit 1;
    if v_twin is not null then
      update public.receipts set state = 'twice', twin_id = v_twin where id = p_receipt;
    end if;
  end if;

  perform public.ask_same_products(v_receipt.household_id);
  return jsonb_build_object(
    'state', case when v_twin is null then 'ready' else 'twice' end,
    'complete', v_receipt.printed_total = (select sum(paid) from public.receipt_lines where receipt_id = p_receipt)
  );
end $$;

-- After the receipt is saved: the products that have no item yet, and the names in the household's list for the AI.
-- Only names: no notes and no counts. Null = nothing to link, so the AI isn't asked and the list goes nowhere.
create or replace function public.products_to_link(p_receipt uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  v_household uuid;
  v_products jsonb;
  v_items jsonb;
begin
  select household_id into v_household from public.receipts where id = p_receipt and state in ('ready', 'twice');
  select jsonb_agg(jsonb_build_object('key', product_key, 'name', name, 'printed', printed, 'category', category_id) order by position)
    into v_products
    from (select distinct on (l.product_key) l.* from public.receipt_lines l
          where l.receipt_id = p_receipt and l.product_key <> 'text:'
            and not exists (select 1 from public.product_items p
                            where p.household_id = v_household and p.product_key = l.product_key
                              and ((p.confirmed and p.item_id is null) or public.any_item_left(p.options || p.item_id)))
          order by l.product_key, l.position) as new;
  select jsonb_agg(jsonb_build_object('id', id, 'name', name) order by name) into v_items
    from public.items where household_id = v_household and deleted_at is null;
  if v_products is null or v_items is null then
    return null;
  end if;
  return jsonb_build_object('products', v_products, 'items', v_items);
end $$;

-- p_links: [{ key, items: [ids, the best first], sure }], only products for which the AI found something.
-- An answer that a person gave meanwhile stays.
create or replace function public.save_links(p_receipt uuid, p_links jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_household uuid;
begin
  select household_id into v_household from public.receipts where id = p_receipt;
  if v_household is null then
    return;                                                    -- deleted meanwhile
  end if;
  with given as (
    select l.key,
           -- When the name itself is unclear, the item can't be sure either: then it's always a question
           l.sure and not exists (select 1 from public.receipt_lines x
                                  where x.receipt_id = p_receipt and x.product_key = l.key and x.unclear) as sure,
           (select array_agg(i.id order by o.n) from unnest(l.items) with ordinality as o(id, n)
            join public.items i on i.id = o.id and i.household_id = v_household and i.deleted_at is null) as items
    from jsonb_to_recordset(p_links) as l(key text, items uuid[], sure boolean)
  )
  insert into public.product_items as p (household_id, product_key, item_id, options)
  select v_household, key, case when sure then items[1] end, case when sure then '{}' else items[1:2] end
  from given where items is not null
  on conflict (household_id, product_key) do update
    set item_id = excluded.item_id, options = excluded.options, confirmed = false, updated_at = now()
    where not (p.confirmed and p.item_id is null) and not public.any_item_left(p.options || p.item_id);
  perform public.ask_same_products(v_household);
  update public.receipts set updated_at = now() where id = p_receipt;
end $$;

-- A receipt that was read before keeps what it had
create or replace function public.fail_reading(p_receipt uuid, p_reading bigint, p_reason text) returns void
language sql security definer set search_path = public as $$
  update public.receipts r
     set state = case when exists (select 1 from public.receipt_lines l where l.receipt_id = r.id) then 'ready' else 'failed' end,
         failed_reason = p_reason, updated_at = now()
   where id = p_receipt and reading_id = p_reading and state = 'reading';
$$;

-- Delete account: the receipt photos of a household that goes with the account. Asked before delete_account_data(),
-- because afterwards the household is gone. The receipts themselves go by themselves (on delete cascade).
create or replace function public.account_receipt_photos(p_user uuid) returns text[]
language sql stable security definer set search_path = public as $$
  select coalesce(array_agg(o.name), '{}') from storage.objects o
  where o.bucket_id = 'receipts'
    and split_part(o.name, '/', 1) in (
      select m.household_id::text from public.household_members m
      where m.user_id = p_user
        and not exists (select 1 from public.household_members x where x.household_id = m.household_id and x.user_id <> p_user)
    );
$$;

-- ===== PRODUCTS WITH A QUESTION =====
-- "Which item is this?", or after that "Is this the same product?". So never two questions about a product at the same time.
create or replace view public.product_questions with (security_invoker = true) as
select household_id, product_key from public.product_items
where item_id is null and not confirmed and public.any_item_left(options)
union all
select s.household_id, s.product_key from public.same_products s
join public.product_items p on p.household_id = s.household_id and p.product_key = s.product_key
join public.items i on i.id = p.item_id and i.deleted_at is null
where s.same is null;

-- ===== WHAT THE LIST OF RECEIPTS SHOWS =====
-- The printed receipt is the truth: Complete = what was read adds up to the printed total.
create or replace view public.receipt_overview with (security_invoker = true) as
select r.id, r.household_id, r.added_by, r.state, r.failed_reason, r.twin_id, r.photos, r.store, r.bought_on, r.bought_at,
       r.printed_total, r.printed_items, r.read_started_at, r.created_at, r.updated_at,
       coalesce(r.printed_total, l.paid) as total,             -- shown, and counted in the month
       l.paid as read_total, l.items as read_items, l.discount, l.unclear,
       case when r.state <> 'ready' then null
            when r.printed_total is null then 'total_missing'
            when r.printed_total = l.paid then 'complete'
            when l.items < r.printed_items then 'items_missing'
            when l.items > r.printed_items then 'too_many_items'
            else 'amounts_differ' end as status
from public.receipts r
cross join lateral (
  select coalesce(sum(paid), 0) as paid, coalesce(sum(discount), 0) as discount,
         coalesce(sum(case when unit = 'kg' then 1 else quantity end), 0)::int as items,  -- every weighing is one item
         -- a question about its name, its item in the list or the same product in another shop: a line counts once
         count(*) filter (where unclear or product_key in (
           select q.product_key from public.product_questions q where q.household_id = r.household_id))::int as unclear
  from public.receipt_lines where receipt_id = r.id
) l;

-- ===== WHAT THE AI GETS WRONG (for Panos, in the dashboard) =====
-- Names that people corrected, the most frequent first, without who did it. A few times a year:
--   select * from ai_mistakes limit 100;
-- Give the result to Claude, to improve the prompt in the read-receipt function. Test it with the real receipts before using it.
create or replace view public.ai_mistakes with (security_invoker = true) as
select max(printed) as printed, max(ai_name) as ai_said, name as corrected_to, category_id, count(*) as households
from public.product_names
where confirmed and lower(name) <> lower(ai_name)
group by product_key, name, category_id
order by count(*) desc, max(updated_at) desc;

-- ===== WHO CAN SEE AND CHANGE WHAT =====
alter table public.receipts enable row level security;
alter table public.receipt_lines enable row level security;
alter table public.product_names enable row level security;     -- no rules: only the functions use it
alter table public.product_items enable row level security;
alter table public.same_products enable row level security;
alter table public.receipt_readings enable row level security;  -- no rules: you read it in the dashboard
alter table public.receipt_parts enable row level security;     -- no rules: only the functions use it

revoke all on public.receipts, public.receipt_lines, public.product_names, public.product_items, public.same_products, public.receipt_readings, public.receipt_parts,
  public.product_questions, public.receipt_overview, public.ai_mistakes from anon, authenticated;
grant select, delete on public.receipts to authenticated;
grant update (store, bought_on, bought_at, printed_total, printed_items) on public.receipts to authenticated;  -- Edit receipt
grant select on public.receipt_lines, public.receipt_overview, public.product_items, public.same_products, public.product_questions to authenticated;

drop policy if exists "receipts: members can view" on public.receipts;
create policy "receipts: members can view" on public.receipts
  for select to authenticated using (public.is_member(household_id));

drop policy if exists "receipts: members can edit" on public.receipts;
create policy "receipts: members can edit" on public.receipts
  for update to authenticated using (public.is_member(household_id)) with check (public.is_member(household_id));

drop policy if exists "receipts: members can delete" on public.receipts;
create policy "receipts: members can delete" on public.receipts
  for delete to authenticated using (public.is_member(household_id));

-- Whoever can see the receipt can see its lines
drop policy if exists "receipt lines: members can view" on public.receipt_lines;
create policy "receipt lines: members can view" on public.receipt_lines
  for select to authenticated using (exists (select 1 from public.receipts r where r.id = receipt_id));

drop policy if exists "product items: members can view" on public.product_items;
create policy "product items: members can view" on public.product_items
  for select to authenticated using (public.is_member(household_id));

drop policy if exists "same products: members can view" on public.same_products;
create policy "same products: members can view" on public.same_products
  for select to authenticated using (public.is_member(household_id));

-- After Edit receipt: the time of the change, for the other phones
create or replace function public.touch_receipt() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists receipts_touch on public.receipts;
create trigger receipts_touch before update on public.receipts
  for each row execute function public.touch_receipt();

-- After Delete receipt: no question about a product that is on no receipt any more. Only when the household is still there:
-- it can be the household itself that is being deleted.
create or replace function public.receipt_deleted() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from public.households where id = old.household_id) then
    perform public.ask_same_products(old.household_id);
  end if;
  return null;
end $$;
drop trigger if exists receipts_deleted on public.receipts;
create trigger receipts_deleted after delete on public.receipts
  for each row execute function public.receipt_deleted();

-- ===== PHOTO BUCKET (private) =====
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('receipts', 'receipts', false, 3145728, array['image/jpeg'])
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "receipt photos: members can view" on storage.objects;
create policy "receipt photos: members can view" on storage.objects
  for select to authenticated
  using (bucket_id = 'receipts' and public.is_member_path(name));

drop policy if exists "receipt photos: members can add" on storage.objects;
create policy "receipt photos: members can add" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'receipts' and public.is_member_path(name));

drop policy if exists "receipt photos: members can delete" on storage.objects;
create policy "receipt photos: members can delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'receipts' and public.is_member_path(name));

-- ===== LIVE UPDATES =====
-- "receipts": every change of a line also changes updated_at there. "product_items" and
-- "same_products" have their own changes.
do $$
begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'product_items') then
    alter publication supabase_realtime add table public.product_items;
  end if;
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'same_products') then
    alter publication supabase_realtime add table public.same_products;
  end if;
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'receipts') then
    alter publication supabase_realtime add table public.receipts;
  end if;
end $$;

-- ===== ACCESS TO THE FUNCTIONS =====
revoke all on function
  public.product_key(text, text), public.known_products(uuid, text[], text[]), public.remember_product(uuid, text, text, text, boolean, text, text),
  public.set_receipt_photos(uuid, uuid, text[]), public.save_receipt_line(uuid, text, text, numeric, numeric, numeric),
  public.delete_receipt_line(uuid), public.keep_receipt(uuid), public.set_product_item(uuid, text, uuid), public.any_item_left(uuid[]),
  public.set_same_product(uuid, text, text, boolean), public.prices_from_others(), public.known_shop(text),
  public.weighed_products(uuid), public.ask_same_products(uuid), public.receipt_deleted(),
  public.products_to_link(uuid), public.save_links(uuid, jsonb),
  public.start_reading(uuid, uuid, int), public.note_reading(bigint, numeric, text),
  public.finish_part(uuid, bigint, int, int, jsonb), public.save_receipt(uuid, bigint, jsonb, jsonb),
  public.fail_reading(uuid, bigint, text), public.account_receipt_photos(uuid)
  from public, anon, authenticated;
grant execute on function
  public.set_receipt_photos(uuid, uuid, text[]), public.save_receipt_line(uuid, text, text, numeric, numeric, numeric),
  public.delete_receipt_line(uuid), public.keep_receipt(uuid), public.set_product_item(uuid, text, uuid), public.any_item_left(uuid[]),
  public.set_same_product(uuid, text, text, boolean), public.prices_from_others() to authenticated;
grant execute on function
  public.start_reading(uuid, uuid, int), public.note_reading(bigint, numeric, text),
  public.finish_part(uuid, bigint, int, int, jsonb), public.save_receipt(uuid, bigint, jsonb, jsonb),
  public.fail_reading(uuid, bigint, text), public.account_receipt_photos(uuid),
  public.products_to_link(uuid), public.save_links(uuid, jsonb) to service_role;

-- ===== CHECK =====
-- Should show one row: 7 | 6 | 3 | true
select (select count(*) from pg_tables where schemaname = 'public' and rowsecurity
          and tablename in ('receipts', 'receipt_lines', 'product_names', 'product_items', 'same_products', 'receipt_readings', 'receipt_parts')) as tables_locked,
       (select count(*) from pg_policies where schemaname = 'public' and tablename in ('receipts', 'receipt_lines', 'product_items', 'same_products')) as rules,
       (select count(*) from pg_policies where schemaname = 'storage' and policyname like 'receipt photos:%') as photo_rules,
       not has_function_privilege('authenticated', 'public.save_receipt(uuid, bigint, jsonb, jsonb)', 'execute') as server_only;
