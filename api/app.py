"""API SalleBook : réservation des salles de l'école.

Variables d'environnement lues :
  DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD (ou DB_PASSWORD_FILE)
"""
import os
import socket

import psycopg
from flask import Flask, jsonify, request

app = Flask(__name__)


def mot_de_passe():
    """Le mot de passe vient de DB_PASSWORD, ou d'un fichier (secret Docker) indiqué par DB_PASSWORD_FILE."""
    fichier = os.environ.get("DB_PASSWORD_FILE")
    if fichier:
        with open(fichier, encoding="utf-8") as f:
            return f.read().strip()
    return os.environ.get("DB_PASSWORD", "")


def connexion():
    return psycopg.connect(
        host=os.environ.get("DB_HOST", "localhost"),
        port=int(os.environ.get("DB_PORT", "5432")),
        dbname=os.environ.get("DB_NAME", "sallebook"),
        user=os.environ.get("DB_USER", "sallebook"),
        password=mot_de_passe(),
        connect_timeout=3,
    )


def verifier_base_au_demarrage():
    """L'API refuse de démarrer si la base est injoignable."""
    with connexion() as conn:
        conn.execute("SELECT 1")


@app.get("/api/health")
def health():
    try:
        with connexion() as conn:
            conn.execute("SELECT 1")
        return jsonify(status="ok", db="ok")
    except Exception as e:  # noqa: BLE001
        return jsonify(status="erreur", db=str(e).strip()), 503


@app.get("/api/info")
def info():
    """Nom du conteneur qui a répondu (utile pour voir la répartition de charge)."""
    return jsonify(conteneur=socket.gethostname())


@app.get("/api/salles")
def salles():
    try:
        with connexion() as conn:
            rows = conn.execute("SELECT code, capacite FROM salles ORDER BY code").fetchall()
        return jsonify([{"code": r[0], "capacite": r[1]} for r in rows])
    except Exception as e:  # noqa: BLE001
        return jsonify(erreur=str(e).strip()), 500


@app.get("/api/reservations")
def lister_reservations():
    try:
        with connexion() as conn:
            rows = conn.execute(
                "SELECT id, salle, creneau, email FROM reservations ORDER BY id"
            ).fetchall()
        return jsonify([{"id": r[0], "salle": r[1], "creneau": r[2], "email": r[3]} for r in rows])
    except Exception as e:  # noqa: BLE001
        return jsonify(erreur=str(e).strip()), 500


@app.post("/api/reservations")
def creer_reservation():
    data = request.get_json(silent=True) or {}
    salle, creneau, email = data.get("salle"), data.get("creneau"), data.get("email")
    if not (salle and creneau and email):
        return jsonify(erreur="Champs obligatoires : salle, creneau, email"), 400
    try:
        with connexion() as conn:
            row = conn.execute(
                "INSERT INTO reservations (salle, creneau, email) VALUES (%s, %s, %s) RETURNING id",
                (salle, creneau, email),
            ).fetchone()
        return jsonify(id=row[0], salle=salle, creneau=creneau, email=email), 201
    except Exception as e:  # noqa: BLE001
        return jsonify(erreur=str(e).strip()), 500


verifier_base_au_demarrage()
