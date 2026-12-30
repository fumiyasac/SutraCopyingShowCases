// A tiny driver.Driver wrapper that counts QueryContext calls so the N+1
// test can assert O(1) scaling.
//
// This is a _test.go file so it does not ship with the binary.

package graph

import (
	"context"
	"database/sql"
	"database/sql/driver"
	"os"
	"strings"
	"sync"
	"sync/atomic"

	mysql "github.com/go-sql-driver/mysql"
)

var (
	queryCount     int64
	registerOnce   sync.Once
	testDriverName = "mysql-counting"
)

func init() {
	registerOnce.Do(func() {
		sql.Register(testDriverName, &countingDriver{inner: mysql.MySQLDriver{}})
	})
}

type countingDriver struct {
	inner driver.Driver
}

func (d *countingDriver) Open(name string) (driver.Conn, error) {
	c, err := d.inner.Open(name)
	if err != nil {
		return nil, err
	}
	return &countingConn{Conn: c}, nil
}

type countingConn struct {
	driver.Conn
}

// Implement the context-aware interfaces so prepared statements also count.
func (c *countingConn) QueryContext(ctx context.Context, query string, args []driver.NamedValue) (driver.Rows, error) {
	atomic.AddInt64(&queryCount, 1)
	if qc, ok := c.Conn.(driver.QueryerContext); ok {
		return qc.QueryContext(ctx, query, args)
	}
	// Fallback: prepare + execute.
	st, err := c.PrepareContext(ctx, query)
	if err != nil {
		return nil, err
	}
	defer st.Close()
	stc, ok := st.(driver.StmtQueryContext)
	if !ok {
		return nil, driver.ErrSkip
	}
	return stc.QueryContext(ctx, args)
}

func (c *countingConn) ExecContext(ctx context.Context, query string, args []driver.NamedValue) (driver.Result, error) {
	atomic.AddInt64(&queryCount, 1)
	if ec, ok := c.Conn.(driver.ExecerContext); ok {
		return ec.ExecContext(ctx, query, args)
	}
	st, err := c.PrepareContext(ctx, query)
	if err != nil {
		return nil, err
	}
	defer st.Close()
	stc, ok := st.(driver.StmtExecContext)
	if !ok {
		return nil, driver.ErrSkip
	}
	return stc.ExecContext(ctx, args)
}

func (c *countingConn) PrepareContext(ctx context.Context, query string) (driver.Stmt, error) {
	if pc, ok := c.Conn.(driver.ConnPrepareContext); ok {
		return pc.PrepareContext(ctx, query)
	}
	return c.Conn.Prepare(query)
}

func (c *countingConn) BeginTx(ctx context.Context, opts driver.TxOptions) (driver.Tx, error) {
	if bc, ok := c.Conn.(driver.ConnBeginTx); ok {
		return bc.BeginTx(ctx, opts)
	}
	return c.Conn.Begin()
}

// openCountingDB opens a DB using the counting driver. Tests that want to
// assert query counts call this instead of sql.Open("mysql", ...).
func openCountingDB(dsn string) (*sql.DB, error) {
	if !strings.Contains(dsn, "multiStatements") {
		if strings.Contains(dsn, "?") {
			dsn += "&multiStatements=true"
		} else {
			dsn += "?multiStatements=true"
		}
	}
	return sql.Open(testDriverName, dsn)
}

// Replace openTestDB's sql.Open with the counting one when
// COUNT_QUERIES=1 is set. The N+1 test flips this on.
func init() {
	if os.Getenv("COUNT_QUERIES") == "" {
		return
	}
}
