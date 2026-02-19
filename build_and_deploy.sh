#!/bin/bash
set -e

echo "=========================================="
echo "  Démarrage du build et déploiement..."
echo "=========================================="


echo ""
echo "[Étape 1] Validation de la configuration docker-compose..."
docker compose config
echo "✅ Configuration valide."


echo ""
echo "[Étape 2] Build des images Docker (--no-cache)..."
docker compose build --no-cache
echo "✅ Build terminé."


echo ""
echo "[Étape 3] Analyse Docker Scout (optionnel)..."
docker scout quickview || echo "⚠️  Docker Scout non disponible, étape ignorée."


echo ""
echo "[Étape 4] Activation du Docker Content Trust..."
export DOCKER_CONTENT_TRUST=1


echo ""
echo "[Étape 5] Démarrage des services..."
docker compose up -d


echo ""
echo "[Étape 6] Attente de 10 secondes puis vérification des services..."
sleep 10
docker compose ps

echo ""
echo "=========================================="
echo "  ✅ Déploiement terminé !"
echo ""
echo "  🌐 Frontend : http://localhost:8081"
echo "  🔌 API      : http://localhost:8080"
echo "=========================================="
