from flask import Flask, request, jsonify, send_from_directory
from werkzeug.utils import secure_filename
import sqlite3
import os
import uuid
from datetime import datetime

# Basic file storage and SQLite-backed API for notes and users
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
UPLOAD_FOLDER = os.path.join(BASE_DIR, 'uploads')
DB_PATH = os.path.join(BASE_DIR, 'noteshare.db')
ALLOWED_EXTENSIONS = set(['pdf', 'mp4', 'txt', 'png', 'jpg', 'jpeg', 'mp3'])

if not os.path.exists(UPLOAD_FOLDER):
    os.makedirs(UPLOAD_FOLDER)

app = Flask(__name__)
app.config['UPLOAD_FOLDER'] = UPLOAD_FOLDER


def get_db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    conn = get_db()
    c = conn.cursor()
    # users table
    c.execute('''
        CREATE TABLE IF NOT EXISTS users (
            username TEXT PRIMARY KEY,
            password TEXT,
            name TEXT,
            email TEXT,
            token TEXT
        )
    ''')
    # notes table
    c.execute('''
        CREATE TABLE IF NOT EXISTS notes (
            id TEXT PRIMARY KEY,
            title TEXT,
            subject TEXT,
            content TEXT,
            filename TEXT,
            filetype TEXT,
            author TEXT,
            created_at TEXT
        )
    ''')
    conn.commit()
    conn.close()


init_db()


# Helper to extract bearer token

def extract_token_from_header():
    auth = request.headers.get('Authorization')
    if not auth:
        return None
    if auth.lower().startswith('bearer '):
        return auth.split(' ', 1)[1]
    return auth


# Helper to retrieve user by token

def get_user_by_token(token):
    if not token:
        return None
    conn = get_db()
    c = conn.cursor()
    c.execute('SELECT username, name, email FROM users WHERE token = ?', (token,))
    row = c.fetchone()
    conn.close()
    return row


@app.route('/', methods=['GET'])
def home():
    return 'Backend is running'


@app.route('/register', methods=['POST'])
def register():
    data = request.get_json(silent=True)
    if data is None:
        return jsonify({'message': 'Invalid JSON'}), 400

    username = data.get('username')
    password = data.get('password')
    name = data.get('name')
    email = data.get('email')

    if not username or not password:
        return jsonify({'message': 'Missing fields'}), 400

    conn = get_db()
    c = conn.cursor()
    c.execute('SELECT username FROM users WHERE username = ?', (username,))
    if c.fetchone():
        conn.close()
        return jsonify({'message': 'User already exists'}), 400

    token = uuid.uuid4().hex
    c.execute('INSERT INTO users (username, password, name, email, token) VALUES (?,?,?,?,?)', (username, password, name, email, token))
    conn.commit()
    conn.close()
    return jsonify({'message': 'Registered successfully', 'token': token, 'username': username, 'name': name, 'email': email}), 201


@app.route('/login', methods=['POST'])
def login():
    data = request.get_json(silent=True)
    if data is None:
        return jsonify({'message': 'Invalid JSON'}), 400

    username = data.get('username')
    password = data.get('password')

    conn = get_db()
    c = conn.cursor()
    c.execute('SELECT username, password, name, email FROM users WHERE username = ?', (username,))
    row = c.fetchone()
    if not row:
        conn.close()
        return jsonify({'message': 'User not found'}), 401

    if row['password'] != password:
        conn.close()
        return jsonify({'message': 'Wrong password'}), 401

    # generate token and persist
    token = uuid.uuid4().hex
    c.execute('UPDATE users SET token = ? WHERE username = ?', (token, username))
    conn.commit()
    conn.close()

    return jsonify({'message': 'Login successful', 'token': token, 'username': username, 'name': row['name'], 'email': row['email']}), 200


def allowed_file(filename):
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS


@app.route('/notes', methods=['POST'])
def upload_note():
    # Accepts multipart form: title, subject, content (optional), file (optional)
    # Requires Authorization header: Bearer <token>
    token = extract_token_from_header()
    user = get_user_by_token(token)
    if not user:
        return jsonify({'message': 'Unauthorized'}), 401

    title = request.form.get('title')
    subject = request.form.get('subject')
    content = request.form.get('content')

    if not title or not subject:
        return jsonify({'message': 'Missing fields'}), 400

    # author is set from token user
    author = user['username']

    file = request.files.get('file')
    filename_on_disk = None
    filetype = None
    if file:
        filename = secure_filename(file.filename)
        if filename == '' or not allowed_file(filename):
            return jsonify({'message': 'Invalid file'}), 400
        ext = filename.rsplit('.', 1)[1].lower()
        filename_on_disk = f"{uuid.uuid4().hex}.{ext}"
        file.save(os.path.join(app.config['UPLOAD_FOLDER'], filename_on_disk))
        filetype = ext

    note_id = uuid.uuid4().hex
    created_at = datetime.utcnow().isoformat()

    conn = get_db()
    c = conn.cursor()
    c.execute('INSERT INTO notes (id,title,subject,content,filename,filetype,author,created_at) VALUES (?,?,?,?,?,?,?,?)', (note_id, title, subject, content, filename_on_disk, filetype, author, created_at))
    conn.commit()
    conn.close()

    return jsonify({'id': note_id, 'title': title, 'subject': subject, 'content': content, 'filename': filename_on_disk, 'filetype': filetype, 'author': author, 'created_at': created_at}), 201


@app.route('/notes', methods=['GET'])
def list_notes():
    conn = get_db()
    c = conn.cursor()
    c.execute('SELECT * FROM notes ORDER BY created_at DESC')
    rows = c.fetchall()
    # keep connection open for author lookups and close after building notes

    notes = []
    for r in rows:
        # fetch author details
        c2 = conn.cursor()
        author_name = None
        author_email = None
        if r['author']:
            c2.execute('SELECT name, email FROM users WHERE username = ?', (r['author'],))
            u = c2.fetchone()
            if u:
                author_name = u['name']
                author_email = u['email']
        notes.append({
            'id': r['id'],
            'title': r['title'],
            'subject': r['subject'],
            'content': r['content'],
            'filename': r['filename'],
            'filetype': r['filetype'],
            'author': r['author'],
            'author_name': author_name,
            'author_email': author_email,
            'created_at': r['created_at'],
            'file_url': f"/uploads/{r['filename']}" if r['filename'] else None,
        })
    conn.close()
    return jsonify(notes), 200


@app.route('/notes/<note_id>', methods=['DELETE'])
def delete_note(note_id):
    # Requires Authorization header and only the author may delete
    token = extract_token_from_header()
    user = get_user_by_token(token)
    if not user:
        return jsonify({'message': 'Unauthorized'}), 401

    conn = get_db()
    c = conn.cursor()
    c.execute('SELECT filename, author FROM notes WHERE id = ?', (note_id,))
    row = c.fetchone()
    if not row:
        conn.close()
        return jsonify({'message': 'Not found'}), 404

    note_author = row['author']
    if note_author != user['username']:
        conn.close()
        return jsonify({'message': 'Forbidden'}), 403

    filename = row['filename']
    if filename:
        path = os.path.join(app.config['UPLOAD_FOLDER'], filename)
        if os.path.exists(path):
            os.remove(path)
    c.execute('DELETE FROM notes WHERE id = ?', (note_id,))
    conn.commit()
    conn.close()
    return jsonify({'message': 'Deleted'}), 200


@app.route('/uploads/<path:filename>', methods=['GET'])
def serve_upload(filename):
    return send_from_directory(app.config['UPLOAD_FOLDER'], filename)


if __name__ == '__main__':
    app.run(debug=True)
