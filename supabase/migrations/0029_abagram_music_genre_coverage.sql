-- AbaGram Music genre coverage. Additive constraint update; no rows are deleted.
ALTER TABLE public.songs DROP CONSTRAINT IF EXISTS songs_genre_check;
ALTER TABLE public.songs
  ADD CONSTRAINT songs_genre_check CHECK (
    genre IN (
      'Amapiano','Gospel','Afrobeat','Deep/Soulful House','Hip Hop',
      'Maskandi','R&B','Old School','Traditional','House','Gqom','Afro House'
    )
  );
ALTER TABLE public.dj_mixes
  DROP CONSTRAINT IF EXISTS dj_mixes_genre_check;
ALTER TABLE public.dj_mixes
  ADD CONSTRAINT dj_mixes_genre_check CHECK (
    genre IN (
      'Amapiano','Gospel','Afrobeat','Deep/Soulful House','Hip Hop',
      'Maskandi','R&B','Old School','Traditional','House','Gqom','Afro House'
    )
  ) NOT VALID;
ALTER TABLE public.dj_mixes VALIDATE CONSTRAINT dj_mixes_genre_check;
NOTIFY pgrst, 'reload schema';
