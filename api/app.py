from flask import Flask, jsonify
import psycopg2
import os

app = Flask(__name__)


def get_db_connection():
    conn = psycopg2.connect(
        host=os.getenv('DB_HOST', 'localhost'),
        port=os.getenv('DB_PORT', '5432'),
        dbname=os.getenv('DB_NAME'),
        user=os.getenv('DB_USER'),
        password=os.getenv('DB_PASSWORD')
    )
    return conn


@app.route('/status')
def status():
    try:
        conn = get_db_connection()
        conn.close()
        return jsonify({'status': 'OK', 'database': 'Connected'}), 200
    except Exception as e:
        return jsonify({'status': 'Error', 'message': str(e)}), 500


@app.route('/items')
def get_items():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute('SELECT id, name, description FROM items;')
        rows = cur.fetchall()
        cur.close()
        conn.close()
        items = [{'id': row[0], 'name': row[1], 'description': row[2]} for row in rows]
        return jsonify(items), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500


if __name__ == '__main__':
    port = int(os.getenv('API_PORT', 8080))
    app.run(host='0.0.0.0', port=port)
