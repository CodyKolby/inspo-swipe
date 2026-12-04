-- Allow a fourth swipe decision: 'unavailable' (video deleted or won't play).
-- Used by the "Isn't loading" chip. Not a dislike; excluded from taste analysis.
-- Tapping it records the swipe and advances; undo / Move back restores the card.

alter table public.swipes drop constraint if exists swipes_decision_check;
alter table public.swipes add constraint swipes_decision_check
  check (decision = any (array['like'::text, 'superlike'::text, 'dislike'::text, 'unavailable'::text]));

alter table public.swipe_events drop constraint if exists swipe_events_decision_check;
alter table public.swipe_events add constraint swipe_events_decision_check
  check (decision is null or decision = any (array['like'::text, 'superlike'::text, 'dislike'::text, 'unavailable'::text]));

alter table public.hook_swipes drop constraint if exists hook_swipes_decision_check;
alter table public.hook_swipes add constraint hook_swipes_decision_check
  check (decision = any (array['like'::text, 'superlike'::text, 'dislike'::text, 'unavailable'::text]));

create or replace function public.tg_hook_swipe_status()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
begin
  if tg_op = 'DELETE' then
    update public.hooks set status = 'found' where id = old.hook_id and status in ('liked','disliked');
    return old;
  end if;
  if new.decision = 'unavailable' then
    update public.hooks set status = 'found' where id = new.hook_id and status in ('found','liked','disliked');
    return new;
  end if;
  update public.hooks set status = (case when new.decision = 'dislike' then 'disliked' else 'liked' end)::public.hook_status
   where id = new.hook_id and status in ('found','liked','disliked');
  return new;
end
$function$;
