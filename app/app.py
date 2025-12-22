from flask import Flask, render_template_string
import os

app = Flask(__name__)

HTML_TEMPLATE = """
<!DOCTYPE html>
<html>
<head>
    <title>DevOps Security Project</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            max-width: 800px;
            margin: 50px auto;
            padding: 20px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
        }
        .container {
            background: rgba(255, 255, 255, 0.1);
            padding: 30px;
            border-radius: 10px;
            box-shadow: 0 8px 32px 0 rgba(31, 38, 135, 0.37);
        }
        h1 { text-align: center; }
        .info { background: rgba(255, 255, 255, 0.2); padding: 15px; border-radius: 5px; margin: 10px 0; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 DevOps Security Project</h1>
        <div class="info">
            <h2>Application Status: ✅ Running</h2>
            <p><strong>Hostname:</strong> {{ hostname }}</p>
            <p><strong>Environment:</strong> Production</p>
        </div>
        <div class="info">
            <h3>Project Details</h3>
            <ul>
                <li>✓ Containerized with Docker</li>
                <li>✓ Infrastructure provisioned with Terraform</li>
                <li>✓ CI/CD automated with Jenkins</li>
                <li>✓ Security scanned with Trivy</li>
                <li>✓ AI-powered vulnerability remediation</li>
            </ul>
        </div>
    </div>
</body>
</html>
"""

@app.route('/')
def home():
    hostname = os.getenv('HOSTNAME', 'localhost')
    return render_template_string(HTML_TEMPLATE, hostname=hostname)

@app.route('/health')
def health():
    return {'status': 'healthy'}, 200

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=False)