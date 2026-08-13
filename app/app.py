from flask import Flask, jsonify
import os

app = Flask(__name__)

@app.get("/")
def hello():
    return jsonify({
        "message": "Hello World",
        "environment": os.getenv("APP_ENV", "unknown"),
        "model": os.getenv("MODEL_NAME", "demo-model")
    })

@app.get("/health")
def health():
    return jsonify({"status": "ok"}), 200

@app.get("/predict")
def predict():
    # Just a sample endpoint
    return jsonify({
        "prediction": "hello-world",
        "model": os.getenv("MODEL_NAME", "demo-model")
    }), 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
