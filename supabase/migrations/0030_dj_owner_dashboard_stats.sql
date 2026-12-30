-- Private DJ dashboard aggregates. DJs only receive totals for their own profile.
CREATE OR REPLACE FUNCTION public.get_my_dj_dashboard()
RETURNS TABLE (
  dj_id uuid,
  total_mixes bigint,
  pending_mixes bigint,
  approved_mixes bigint,
  rejected_mixes bigint,
  total_plays bigint,
  total_likes bigint,
  total_followers bigint
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    d.id,
    (SELECT count(*) FROM public.dj_mixes m WHERE m.dj_id = d.id),
    (SELECT count(*) FROM public.dj_mixes m WHERE m.dj_id = d.id AND m.moderation_status = 'pending'),
    (SELECT count(*) FROM public.dj_mixes m WHERE m.dj_id = d.id AND m.moderation_status = 'approved'),
    (SELECT count(*) FROM public.dj_mixes m WHERE m.dj_id = d.id AND m.moderation_status IN ('rejected','removed','blocked')),
    (SELECT count(*) FROM public.dj_mix_plays p JOIN public.dj_mixes m ON m.id = p.mix_id WHERE m.dj_id = d.id),
    (SELECT count(*) FROM public.dj_mix_likes l JOIN public.dj_mixes m ON m.id = l.mix_id WHERE m.dj_id = d.id),
    (SELECT count(*) FROM public.dj_follows f WHERE f.dj_id = d.id)
  FROM public.dj_profiles d
  WHERE d.user_id = auth.uid();
$$;

REVOKE ALL ON FUNCTION public.get_my_dj_dashboard() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_dj_dashboard() TO authenticated;
