#!/bin/bash
# Minimal Backend Setup Script with Checkpoints

echo "[1/8] Updating packages..."
yum update -y

echo "[2/8] Installing Git..."
yum install -y git

echo "[3/8] Installing Node.js..."
curl -fsSL https://rpm.nodesource.com/setup_22.x | bash -
yum install -y nodejs

echo "[4/8] Creating application directory..."
mkdir -p /opt/travelmemory
cd /opt/travelmemory

echo "[5/8] Cloning repository..."
git clone https://github.com/UnpredictablePrashant/TravelMemory.git .

# Navigate remove frontend directory
echo "📂 Remove frontend directory..."
rm -rf frontend

echo "[6/8] Navigating to backend folder..."
cd backend

echo "[7/8] Installing backend dependencies..."
npm install

echo "[8/8] Creating .env file..."
cat > .env << EOF
MONGO_URI='mongodb+srv://cjadhav393:Q48Quujqf8VTNXpO@herovired.jnt13se.mongodb.net/?retryWrites=true&w=majority&appName=herovired'
PORT=3001
EOF

echo "Starting backend server..."
nohup node index.js > app.log 2>&1 &

echo "✅ Backend setup complete. Logs are in /opt/travelmemory/backend/app.log"
