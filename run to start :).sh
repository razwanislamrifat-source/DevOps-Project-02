#!/bin/bash

# ============================================
# 🚀 DevOps Project 02 — One Click Startup
# Author: Razwan Islam Rifat
# ============================================

export AWS_PAGER=""
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1

echo "================================================"
echo "🚀 Starting DevOps Project 02..."
echo "================================================"

# ── STEP 1: Start LocalStack ──
echo ""
echo "📦 Step 1 — Starting LocalStack..."
docker start trusting_matsumoto 2>/dev/null || \
docker start localstack-project2 2>/dev/null || \
docker run -d \
  --name localstack-project2 \
  -p 4566:4566 \
  -p 4510-4559:4510-4559 \
  -v /var/run/docker.sock:/var/run/docker.sock \
  localstack/localstack:4.4.0

echo "⏳ Waiting 15 seconds for LocalStack..."
sleep 15
echo "✅ LocalStack ready!"

# ── STEP 2: Start Website Docker Container ──
echo ""
echo "🐳 Step 2 — Starting website container..."
docker start razwan-website 2>/dev/null || \
docker run -d \
  -p 8081:80 \
  --name razwan-website \
  my-website
echo "✅ Website running on port 8081!"

# ── STEP 3: S3 Bucket + Upload Files ──
echo ""
echo "📁 Step 3 — Setting up S3 bucket..."
aws --endpoint-url=http://localhost:4566 s3 mb s3://final-test-bucket 2>/dev/null || true

cd ~/Downloads/DevOps-Projects/DevOps-Project-02/html-web-app
aws --endpoint-url=http://localhost:4566 s3 cp index.html s3://final-test-bucket/ 2>/dev/null || true
aws --endpoint-url=http://localhost:4566 s3 cp css/style.css s3://final-test-bucket/css/style.css 2>/dev/null || true
aws --endpoint-url=http://localhost:4566 s3 cp js/main.js s3://final-test-bucket/js/main.js 2>/dev/null || true
echo "✅ Files uploaded to S3!"

# ── STEP 4: IAM Roles ──
echo ""
echo "🔐 Step 4 — Setting up IAM roles..."
cd ~/Downloads/DevOps-Projects/DevOps-Project-02/VPC\ Architecture

aws --endpoint-url=http://localhost:4566 iam create-role \
  --role-name vpc-flow-logs-role \
  --assume-role-policy-document file://flow-logs-trusted.json 2>/dev/null || true

aws --endpoint-url=http://localhost:4566 iam put-role-policy \
  --role-name vpc-flow-logs-role \
  --policy-name flow-logs-policy \
  --policy-document file://flow-logs.json 2>/dev/null || true

aws --endpoint-url=http://localhost:4566 iam put-role-policy \
  --role-name vpc-flow-logs-role \
  --policy-name memory-metrics-policy \
  --policy-document file://memory_metrics.json 2>/dev/null || true
echo "✅ IAM roles ready!"

# ── STEP 5: Start ngrok ──
echo ""
echo "🌍 Step 5 — Starting ngrok..."
pkill ngrok 2>/dev/null || true
sleep 2
ngrok http 8081 &
sleep 6

PUBLIC_URL=$(curl -s http://127.0.0.1:4040/api/tunnels | grep -o '"public_url":"[^"]*"' | head -1 | cut -d'"' -f4)

echo ""
echo "================================================"
echo "✅ EVERYTHING IS LIVE!"
echo "================================================"
echo ""
echo "🌍 Public URL:  $PUBLIC_URL"
echo "🖥️  Local URL:   http://localhost:8081"
echo ""
echo "⚠️  Keep this terminal open to stay live!"
echo "================================================"
# done :) 
