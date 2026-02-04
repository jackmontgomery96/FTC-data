"""
Tests for `scripts.pre_validate_compiled_view`.

Best-practices applied in this file:
 - Module-level docstring describing purpose
 - Use of an `autouse` fixture to reset module globals before each test
 - Clear, concise inline comments for each test explaining intent
 - Small, focused fake connection objects to avoid network access

These tests exercise reading compiled SQL, name extraction, semicolon
validation, and the behaviour of `validate_view` under success and
error conditions.
"""

import os
import pytest
from scripts import pre_validate_compiled_view as pv


@pytest.fixture(autouse=True)
def reset_pv_globals():
    """Reset module-level counters in `pv` before each test.

    Using an `autouse` fixture ensures tests are isolated and we don't
    need to call a reset helper in every test body.
    """
    pv.total_views = 0
    pv.view_with_errors = 0
    pv.view_with_semicolon = 0
    yield

def test_read_compiled_sql_file_not_found():
    """read_compiled_sql should raise when the path does not exist."""
    with pytest.raises(FileNotFoundError):
        pv.read_compiled_sql("nonexistent_path.sql")

def test_read_compiled_sql_trailing_semicolon_removed(tmp_path):
    """Trailing semicolon and surrounding whitespace should be removed."""
    p = tmp_path / "view.sql"
    p.write_text("  SELECT 1;   \n")
    result = pv.read_compiled_sql(str(p))
    assert result == "SELECT 1"

def test_get_view_name_returns_filename_without_extension():
    """get_view_name should return the filename without the .sql extension."""
    assert pv.get_view_name("/some/path/my_view.sql") == "my_view"
    assert pv.get_view_name("another_view.sql") == "another_view"

def test_validate_compiled_sql_raises_on_semicolon():
    """validate_compiled_sql must raise ValueError for trailing semicolons."""
    with pytest.raises(ValueError):
        pv.validate_compiled_sql("SELECT 1;", "v")

def test_validate_compiled_sql_no_raise(caplog):
    """No exception should be raised for valid compiled SQL (no trailing semicolon)."""
    pv.validate_compiled_sql("SELECT 1", "v")

def test_validate_view_success_calls_execute_string(tmp_path):
    """When compiled SQL is valid, `execute_string` should be called with the SQL.

    We use a small fake connection object to capture the SQL passed to
    `execute_string`, keeping the test fast and network-free.
    """
    # create compiled sql file without trailing semicolon
    p = tmp_path / "good_view.sql"
    p.write_text("SELECT 1")

    class FakeConn:
        def __init__(self):
            self.called = False
            self.last_sql = None

        def execute_string(self, sql):
            self.called = True
            self.last_sql = sql

    conn = FakeConn()
    pv.validate_view(str(p), conn)

    # verify the fake connection was used and counters unchanged
    assert conn.called is True
    assert "CREATE OR REPLACE VIEW TEMP_VALIDATE_VIEW AS" in conn.last_sql
    assert "SELECT 1" in conn.last_sql
    assert pv.view_with_errors == 0
    assert pv.view_with_semicolon == 0

def test_validate_view_compiled_sql_with_semicolon_increments_counter(monkeypatch, tmp_path):
    """If compiled SQL ends with ';', `view_with_semicolon` should increment and
    `execute_string` should not be called.
    """
    # create a dummy file path (content irrelevant because we monkeypatch read_compiled_sql)
    p = tmp_path / "bad_view.sql"
    p.write_text("irrelevant")

    # monkeypatch read_compiled_sql to return a string that ends with semicolon
    monkeypatch.setattr(pv, "read_compiled_sql", lambda path: "SELECT 1;")

    class DummyConn:
        def __init__(self):
            self.called = False

        def execute_string(self, sql):
            self.called = True

    conn = DummyConn()
    pv.validate_view(str(p), conn)

    assert pv.view_with_semicolon == 1
    assert pv.view_with_errors == 0
    assert not getattr(conn, "called", False)

def test_validate_view_execute_string_raises_increments_view_with_errors(tmp_path):
    """If `execute_string` raises, the exception should propagate and the
    `view_with_errors` counter must be incremented.
    """
    p = tmp_path / "error_view.sql"
    p.write_text("SELECT 1")

    class BadConn:
        def execute_string(self, sql):
            raise RuntimeError("snowflake error")

    conn = BadConn()
    with pytest.raises(RuntimeError):
        pv.validate_view(str(p), conn)
    assert pv.view_with_errors == 1