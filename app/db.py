import os
from collections.abc import Iterator

import psycopg
from psycopg import Connection
from psycopg.rows import dict_row


def connection() -> Iterator[Connection]:
    # Each endpoint controls when a write transaction commits.
    with psycopg.connect(os.environ["DATABASE_URL"], row_factory=dict_row,
                         autocommit=True, connect_timeout=5) as db:
        yield db
