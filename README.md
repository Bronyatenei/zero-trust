# Zero Trust Kubernetes Demo

Демонстрационный DevSecOps-контур для производственной практики.

## Цепочка поставки

1. GitHub Actions проверяет исходный код, зависимости и секреты через Trivy.
2. Формируется SBOM.
3. Контейнерный образ собирается и сканируется.
4. Образ публикуется в GHCR и подписывается Cosign.
5. Kubernetes-манифесты проверяются Kyverno.
6. Деплой выполняется ограниченной учётной записью через SSH.
7. Kubernetes применяет RBAC, NetworkPolicy и ограничения Pod.

## GitHub Secrets

Потребуются следующие секреты:

- `COSIGN_PRIVATE_KEY` — приватный ключ Cosign;
- `COSIGN_PASSWORD` — пароль ключа Cosign;
- `DEPLOY_HOST` — IPv4 сервера;
- `DEPLOY_USER` — пользователь с ограниченным доступом, например `deploy`;
- `DEPLOY_SSH_PRIVATE_KEY` — отдельный SSH-ключ для GitHub Actions.

Приватные ключи и пароли не хранятся в репозитории.
