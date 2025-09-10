#!/bin/bash
set -e

echo "🚀 Starting Minikube with Docker driver..."
minikube start --driver=docker

echo "✅ Enabling ingress addon..."
minikube addons enable ingress

echo "✅ Minikube setup complete."

