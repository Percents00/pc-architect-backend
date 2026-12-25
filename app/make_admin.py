"""Назначить администратором существующего пользователя по email."""
import argparse
import os

import psycopg


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("email")
    args = parser.parse_args()
    with psycopg.connect(os.environ["DATABASE_URL"]) as db:
        result = db.execute("UPDATE users SET is_staff = true WHERE lower(email) = lower(%s) AND is_active",
                            (args.email.strip(),))
        if result.rowcount != 1:
            raise SystemExit("Укажите email одной активной учётной записи.")
    print("Права администратора выданы. Обновите страницу сайта.")


if __name__ == "__main__":
    main()
