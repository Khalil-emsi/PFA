"""Create the tables and fill them with fake data. Safe to run at every start."""
import os
import random

import psycopg
from werkzeug.security import generate_password_hash

FIRST = ["Amina", "Yassine", "Salma", "Omar", "Lina", "Karim", "Nadia", "Hugo", "Emma", "Louis"]
LAST = ["Alaoui", "Bennani", "Martin", "Dubois", "Tazi", "Moreau", "Idrissi", "Petit"]
DEPARTMENTS = ["Finance", "RH", "IT", "Ventes"]
EMPLOYEES = 200


def main() -> None:
    rng = random.Random(42)  # same data on every machine, so results stay comparable
    with psycopg.connect(os.environ["DATABASE_URL"]) as connection:
        connection.execute(
            "CREATE TABLE IF NOT EXISTS users (username text PRIMARY KEY, password_hash text NOT NULL)"
        )
        connection.execute(
            "CREATE TABLE IF NOT EXISTS employees (id int PRIMARY KEY, name text, department text, salary int)"
        )
        connection.execute(
            "INSERT INTO users VALUES (%s, %s)"
            " ON CONFLICT (username) DO UPDATE SET password_hash = EXCLUDED.password_hash",
            (os.environ["APP_USER"], generate_password_hash(os.environ["APP_PASSWORD"])),
        )
        rows = [
            (i, f"{rng.choice(FIRST)} {rng.choice(LAST)}", rng.choice(DEPARTMENTS),
             rng.randrange(6000, 30000, 100))
            for i in range(1, EMPLOYEES + 1)
        ]
        with connection.cursor() as cursor:
            cursor.executemany(
                "INSERT INTO employees VALUES (%s, %s, %s, %s) ON CONFLICT (id) DO NOTHING", rows
            )


if __name__ == "__main__":
    main()
