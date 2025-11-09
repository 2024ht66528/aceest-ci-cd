from flask import Flask, jsonify, request
import os

app = Flask(__name__)
APP_NAME = os.getenv('APP_NAME', 'ACEest Fitness & Gym')
APP_VERSION = os.getenv('APP_VERSION', 'v1.3.0')
COLOR = os.getenv('THEME_COLOR', 'default')

@app.route('/')
def index():
    return jsonify({'app': APP_NAME, 'message': 'Welcome to ACEest Fitness CI/CD demo!', 'version': APP_VERSION, 'theme': COLOR})

@app.route('/health')
def health():
    return jsonify({'status': 'ok'})

@app.route('/version')
def version():
    return jsonify({'version': APP_VERSION})

@app.route('/bmi', methods=['POST'])
def bmi():
    data = request.get_json(force=True, silent=True) or {}
    try:
        w = float(data.get('weight'))
        h = float(data.get('height'))
        if h <= 0:
            raise ValueError('height must be > 0')
        bmi = w / (h * h)
        return jsonify({'bmi': round(bmi, 2)}), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 400

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080)