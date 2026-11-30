defmodule MilkywayApi.Repo.Migrations.ChangeRegistratorMemberReferenceToMembers do
  use Ecto.Migration

  def up do
    execute("""
    DO $$
    BEGIN
      IF to_regclass('public.registrator') IS NULL THEN
        RETURN;
      END IF;

      UPDATE registrator AS r
      SET member_id = m.id
      FROM users AS u
      JOIN members AS m ON m.email = u.email
      WHERE r.member_id = u.id;
    END
    $$;
    """)

    execute("""
    DO $$
    BEGIN
      IF to_regclass('public.registrator') IS NULL THEN
        RETURN;
      END IF;

      DELETE FROM registrator AS r
      WHERE NOT EXISTS (
        SELECT 1
        FROM members AS m
        WHERE m.id = r.member_id
      );
    END
    $$;
    """)

    execute("""
    DO $$
    BEGIN
      IF to_regclass('public.registrator') IS NULL THEN
        RETURN;
      END IF;

      ALTER TABLE registrator DROP CONSTRAINT IF EXISTS registrator_member_id_fkey;
      ALTER TABLE registrator
      ADD CONSTRAINT registrator_member_id_fkey
      FOREIGN KEY (member_id)
      REFERENCES members(id)
      ON DELETE CASCADE;
    END
    $$;
    """)
  end

  def down do
    execute("""
    DO $$
    BEGIN
      IF to_regclass('public.registrator') IS NULL THEN
        RETURN;
      END IF;

      UPDATE registrator AS r
      SET member_id = u.id
      FROM members AS m
      JOIN users AS u ON u.email = m.email
      WHERE r.member_id = m.id;
    END
    $$;
    """)

    execute("""
    DO $$
    BEGIN
      IF to_regclass('public.registrator') IS NULL THEN
        RETURN;
      END IF;

      DELETE FROM registrator AS r
      WHERE NOT EXISTS (
        SELECT 1
        FROM users AS u
        WHERE u.id = r.member_id
      );
    END
    $$;
    """)

    execute("""
    DO $$
    BEGIN
      IF to_regclass('public.registrator') IS NULL THEN
        RETURN;
      END IF;

      ALTER TABLE registrator DROP CONSTRAINT IF EXISTS registrator_member_id_fkey;
      ALTER TABLE registrator
      ADD CONSTRAINT registrator_member_id_fkey
      FOREIGN KEY (member_id)
      REFERENCES users(id)
      ON DELETE CASCADE;
    END
    $$;
    """)
  end
end
