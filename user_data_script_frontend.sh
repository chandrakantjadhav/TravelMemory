# Frontend setup user data script 

#!/bin/bash

# Redirect all output to a log file for tracing
exec > >(tee /var/log/user-data.log | logger -t user-data -s) 2>&1

echo "🚀 Starting Frontend Setup Script at $(date)"

# Update and install packages
echo "🔄 Updating packages..."
yum update -y

echo "📦 Installing git and nginx..."
yum install -y git nginx

# Install Node.js
echo "🌐 Setting up Node.js 22..."
curl -fsSL https://rpm.nodesource.com/setup_22.x | bash -
yum install -y nodejs

# Create app directory and clone repo
echo "📁 Creating application directory..."
mkdir -p /opt/travelmemory
cd /opt/travelmemory

echo "📥 Cloning repository..."
git clone https://github.com/chandrakantjadhav/TravelMemory.git .

# Navigate remove backend directory
echo "📂 Remove backend directory..."
rm -rf backend

# Navigate to frontend and install dependencies
echo "📂 Navigating to frontend directory..."
cd frontend


echo "📦 Installing Node dependencies..."
npm install

echo "🛠 Building React frontend..."
npm run build

# Create .env file
echo "📝 Creating .env file to backend url..."
cat > .env << EOF
REACT_APP_BACKEND_URL= /api
EOF


# Update url.js to use relative URLs
echo "🚦 Proxy to backend in nginx via frontend base url...i.e /api"
cat > /opt/travelmemory/frontend/frontend/src/url.js << 'EOF'
export const baseUrl = process.env.REACT_APP_BACKEND_URL || "/api";
EOF

# Configure nginx
echo "📝 Writing nginx config..."
cat > /etc/nginx/conf.d/travelmemory.conf << EOF
server {
    listen 80;
    server_name _;

    root /opt/travelmemory/frontend/build;
    index index.html;

    # API proxy to backend
    location /api/ {
        proxy_pass http://internal-ALB-BE-Chandrakant-770997852.ca-central-1.elb.amazonaws.com:3001/;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_connect_timeout 30s;
        proxy_send_timeout 30s;
        proxy_read_timeout 30s;
        
        # CORS headers
        add_header Access-Control-Allow-Origin "*" always;
        add_header Access-Control-Allow-Methods "GET, POST, PUT, DELETE, OPTIONS" always;
        add_header Access-Control-Allow-Headers "Content-Type, Authorization, X-Requested-With" always;
        
        # Handle preflight requests
        if ($request_method = 'OPTIONS') {
            add_header Access-Control-Allow-Origin "*" always;
            add_header Access-Control-Allow-Methods "GET, POST, PUT, DELETE, OPTIONS" always;
            add_header Access-Control-Allow-Headers "Content-Type, Authorization, X-Requested-With" always;
            add_header Access-Control-Max-Age 1728000;
            add_header Content-Type 'text/plain charset=UTF-8';
            add_header Content-Length 0;
            return 204;
        }
    }

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    location /health {
        return 200 "healthy\n";
        add_header Content-Type text/plain;
    }
}
EOF

# Enable and start nginx
echo "🚦 Enabling and starting nginx..."
sudo systemctl enable nginx
sudo systemctl restart nginx

# Create a basic health check file (optional, but helpful)
echo "✅ Creating health check endpoint..."
echo "Frontend running" > /var/www/html/health.html

echo "🎉 Frontend setup completed successfully at $(date)"
