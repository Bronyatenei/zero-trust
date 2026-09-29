import os
import socket
from flask import Flask, jsonify, request
import psycopg

app = Flask(__name__)

DB_DSN = os.environ.get(
    "DATABASE_URL",
    "postgresql://{user}:{password}@{host}:{port}/{database}".format(
        user=os.environ.get("DB_USER", "app"),
        password=os.environ.get("DB_PASSWORD", "app"),
        host=os.environ.get("DB_HOST", "postgres"),
        port=os.environ.get("DB_PORT", "5432"),
        database=os.environ.get("DB_NAME", "appdb"),
    ),
)
APP_VERSION = os.environ.get("APP_VERSION", "development")


def db_connection():
    return psycopg.connect(DB_DSN, connect_timeout=3)


@app.get("/")
def index():
    return jsonify(application="zero-trust-api", version=APP_VERSION, hostname=socket.gethostname(), status="ok")


@app.get("/healthz")
def healthz():
    return jsonify(status="healthy")


@app.get("/readyz")
def readyz():
    try:
        with db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
                cur.fetchone()
        return jsonify(status="ready", database="ok")
    except Exception as exc:
        app.logger.warning("database readiness check failed: %s", exc)
        return jsonify(status="not-ready", database="unavailable"), 503


@app.get("/api/products/<int:product_id>")
def product(product_id: int):
    with db_connection() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT id, name, category, price, description FROM products WHERE id = %s",
            (product_id,),
        )
        row = cur.fetchone()
    if row is None:
        return jsonify(error="not found"), 404
    return jsonify(id=row[0], name=row[1], category=row[2], price=float(row[3]), description=row[4])


@app.get("/api/products")
def products():
    category = request.args.get("category")
    limit = min(max(request.args.get("limit", 20, type=int), 1), 100)
    with db_connection() as conn, conn.cursor() as cur:
        if category:
            cur.execute(
                "SELECT id, name, category, price FROM products WHERE category = %s ORDER BY id LIMIT %s",
                (category, limit),
            )
        else:
            cur.execute(
                "SELECT id, name, category, price FROM products ORDER BY id LIMIT %s",
                (limit,),
            )
        rows = cur.fetchall()
    return jsonify(items=[{"id": r[0], "name": r[1], "category": r[2], "price": float(r[3])} for r in rows])


@app.get("/api/report")
def report():
    with db_connection() as conn, conn.cursor() as cur:
        cur.execute(
            "SELECT category, count(*), round(avg(price), 2) FROM products GROUP BY category ORDER BY count(*) DESC"
        )
        rows = cur.fetchall()
    return jsonify(categories=[{"category": r[0], "count": r[1], "average_price": float(r[2])} for r in rows])


@app.post("/api/events")
def event():
    payload = request.get_json(silent=True) or {}
    client_id = str(payload.get("client_id", "k6"))[:100]
    with db_connection() as conn, conn.cursor() as cur:
        cur.execute("INSERT INTO events (client_id) VALUES (%s) RETURNING id, created_at", (client_id,))
        row = cur.fetchone()
    return jsonify(id=row[0], created_at=row[1].isoformat()), 201


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
