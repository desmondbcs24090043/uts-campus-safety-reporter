-- =====================================================================
-- Migration 0007 : Status notes + report progress timeline
-- ---------------------------------------------------------------------
-- * Admins can add a short note when they change a report's status
--   (required when marking it Resolved). The student sees the note.
-- * report_status_history keeps one row per step the report has reached
--   (Pending, In Progress, Resolved) with the time and the note.
-- * Moving a report BACK (e.g. Resolved -> Pending) permanently deletes
--   the later steps, so the timeline only shows the path to the current
--   status. (Admin actions are still recorded in moderation_log.)
-- * Rows are written only by the triggers below; nobody can insert,
--   change or delete them through the API.
-- * The student's notification carries the note.
--
-- Safe to run more than once.
-- =====================================================================

-- 1. The note the admin writes with a status change ---------------------
alter table public.incident_reports
  add column if not exists status_note text;

alter table public.incident_reports
  drop constraint if exists incident_reports_status_note_length;
alter table public.incident_reports
  add constraint incident_reports_status_note_length
  check (status_note is null or char_length(status_note) <= 300);

comment on column public.incident_reports.status_note is
  'Note from the Campus Safety team for the latest status change (shown to the reporter).';

-- Admins may set it together with status (the admin-only UPDATE policy
-- still decides who can update at all).
grant update (status_note) on public.incident_reports to authenticated;

-- 2. Progress table ------------------------------------------------------
create table if not exists public.report_status_history (
  id         uuid primary key default gen_random_uuid(),
  report_id  uuid not null references public.incident_reports (id) on delete cascade,
  status     text not null check (status in ('pending', 'in_progress', 'resolved')),
  note       text check (note is null or char_length(note) <= 300),
  changed_at timestamptz not null default now()
);

create index if not exists report_status_history_report_idx
  on public.report_status_history (report_id, changed_at);

comment on table public.report_status_history is
  'Report progress shown to the reporter. Written only by triggers.';

alter table public.report_status_history enable row level security;
revoke all on public.report_status_history from anon, authenticated;
grant select on public.report_status_history to authenticated;

drop policy if exists "status history: reporter or admin reads"
  on public.report_status_history;
create policy "status history: reporter or admin reads"
  on public.report_status_history for select
  to authenticated
  using (
    (select public.is_admin())
    or exists (
      select 1 from public.incident_reports r
      where r.id = report_id
        and r.reporter_id = (select auth.uid())
    )
  );

-- 3. Before a status change: tidy the note, require it for Resolved -----
create or replace function public.check_status_note()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.status is distinct from old.status then
    new.status_note := nullif(btrim(coalesce(new.status_note, '')), '');
    -- A note left over from the previous change is not a new note.
    if new.status_note is not distinct from old.status_note then
      new.status_note := null;
    end if;
    if new.status = 'resolved' and new.status_note is null then
      raise exception 'A note is required when marking a report Resolved.'
        using errcode = 'check_violation';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists incident_reports_check_status_note on public.incident_reports;
create trigger incident_reports_check_status_note
  before update of status on public.incident_reports
  for each row execute function public.check_status_note();

-- 4. After insert / status change: keep the progress table up to date ---
create or replace function public.record_status_history()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rank_new int;
  v_rank_old int;
begin
  if tg_op = 'INSERT' then
    insert into public.report_status_history (report_id, status, changed_at)
    values (new.id, 'pending', new.created_at);
    return new;
  end if;

  if new.status is not distinct from old.status then
    return new;
  end if;

  v_rank_new := array_position(array['pending', 'in_progress', 'resolved'], new.status);
  v_rank_old := array_position(array['pending', 'in_progress', 'resolved'], old.status);

  -- Moving back: permanently remove the steps at or after the new status
  -- (the first "Pending" step, when the report was submitted, always stays).
  if v_rank_new < v_rank_old then
    delete from public.report_status_history h
    where h.report_id = new.id
      and h.status <> 'pending'
      and array_position(array['pending', 'in_progress', 'resolved'], h.status) >= v_rank_new;
  end if;

  if new.status <> 'pending' then
    insert into public.report_status_history (report_id, status, note)
    values (new.id, new.status, new.status_note);
  end if;
  return new;
end;
$$;

drop trigger if exists incident_reports_status_history on public.incident_reports;
create trigger incident_reports_status_history
  after insert or update of status on public.incident_reports
  for each row execute function public.record_status_history();

-- 5. Notifications now carry the note -----------------------------------
--    (same as migration 0004, plus the note and a message when a report
--    goes back to Pending)
create or replace function public.notify_report_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_label  text := initcap(replace(new.category, '_', ' '));
  v_status text;
begin
  if tg_op = 'INSERT' then
    insert into public.notifications (user_id, report_id, kind, title, message)
    values (new.reporter_id, new.id, 'received', 'Report received',
            'Your ' || v_label || ' report (' || new.report_code || ') has been recorded.');
  elsif tg_op = 'UPDATE' and new.status is distinct from old.status then
    v_status := case new.status when 'in_progress' then 'In Progress'
                                when 'resolved'    then 'Resolved'
                                else 'Pending' end;
    insert into public.notifications (user_id, report_id, kind, title, message)
    values (new.reporter_id, new.id,
            case new.status when 'pending' then 'received' else new.status end,
            case new.status when 'in_progress' then 'Report in progress'
                            when 'resolved'    then 'Report resolved'
                            else 'Report back to Pending' end,
            'Your ' || v_label || ' report (' || new.report_code || ') is now marked as '
              || v_status || '.'
              || coalesce(' ' || new.status_note, ''));
  end if;
  return new;
end;
$$;

-- 6. Existing reports: start their progress from what we know ------------
insert into public.report_status_history (report_id, status, changed_at)
select r.id, 'pending', r.created_at
from public.incident_reports r
where not exists (
  select 1 from public.report_status_history h where h.report_id = r.id
);

insert into public.report_status_history (report_id, status, changed_at)
select r.id, r.status, r.updated_at
from public.incident_reports r
where r.status <> 'pending'
  and not exists (
    select 1 from public.report_status_history h
    where h.report_id = r.id and h.status = r.status
  );
