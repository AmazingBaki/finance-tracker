# Finance Tracker API

Первый рабочий backend финансового трекера на Laravel. Реализованы регистрация, JWT access/refresh tokens, валюты, счета, категории, доходы, расходы и переводы между счетами.

## Стек

- PHP 8.4 и Laravel 13
- MySQL 8.4
- Eloquent ORM
- JWT access token и ротируемый refresh token
- Docker Compose, Nginx и Redis
- UUID для пользовательских и финансовых записей

## Быстрый локальный запуск

Проект по умолчанию может работать с локальной SQLite для быстрой разработки:

```powershell
composer install
php artisan migrate:fresh --seed
php artisan serve
```

API будет доступно по адресу `http://127.0.0.1:8000/api/v1`.

## Запуск с MySQL в Docker

```powershell
docker compose up -d --build
docker compose exec app php artisan migrate --seed
```

API будет доступно по адресу `http://localhost:8081/api/v1`.

Первое скачивание Docker-образов может занять продолжительное время. Повторный запуск использует локальный кеш.

Остановить контейнеры:

```powershell
docker compose down
```

Данные MySQL сохраняются в Docker volume. Команда `docker compose down` их не удаляет.

## Проверка

```powershell
php artisan test
vendor\bin\pint --test
```

## Основные API-маршруты

```text
POST   /api/v1/auth/register
POST   /api/v1/auth/login
POST   /api/v1/auth/refresh
POST   /api/v1/auth/logout
GET    /api/v1/auth/me

GET    /api/v1/currencies
GET    /api/v1/accounts
POST   /api/v1/accounts
PATCH  /api/v1/accounts/{id}
DELETE /api/v1/accounts/{id}

GET    /api/v1/categories
POST   /api/v1/categories

GET    /api/v1/transactions
POST   /api/v1/transactions
PATCH  /api/v1/transactions/{id}
DELETE /api/v1/transactions/{id}

POST   /api/v1/transfers
```

## Регистрация

```json
{
  "name": "Bakyt",
  "email": "bakyt@example.com",
  "password": "secret123",
  "password_confirmation": "secret123",
  "base_currency": "KGS",
  "timezone": "Asia/Bishkek",
  "device_name": "My phone"
}
```

Защищённые запросы должны содержать заголовок:

```http
Authorization: Bearer ACCESS_TOKEN
```

## Создание счёта

Сначала получите идентификатор валюты через `GET /api/v1/currencies`.

```json
{
  "name": "Наличные",
  "type": "cash",
  "currency_id": "UUID валюты KGS",
  "initial_balance": 10000,
  "include_in_total": true
}
```

## Создание расхода

```json
{
  "account_id": "UUID счёта",
  "category_id": "UUID категории",
  "type": "expense",
  "amount": 1000,
  "transaction_date": "2026-10-23 10:00:00",
  "description": "Покупка продуктов"
}
```

При создании, изменении или удалении операции баланс счёта обновляется внутри одной транзакции базы данных.

## Безопасность

- Пароли хешируются средствами Laravel.
- Access token имеет короткий срок действия.
- Refresh token хранится в базе только в виде SHA-256-хеша и меняется при каждом обновлении.
- Каждый финансовый запрос ограничивается текущим `user_id`.
- Биометрические данные в backend не передаются и не сохраняются.
- Для production задайте отдельный длинный случайный `JWT_SECRET`, отключите `APP_DEBUG` и используйте HTTPS.

## Flutter-клиент

Flutter-приложение находится в каталоге `mobile`. Оно уже поддерживает регистрацию, вход, защищённое хранение токенов, счета, последние операции и добавление расходов.

```powershell
cd mobile
flutter run -d chrome
```

Подробности запуска на Android и физическом телефоне находятся в `mobile/README.md`.

## Следующий этап

Следующий логичный шаг — добавить SQLite/Drift, офлайн-очередь операций и синхронизацию с сервером.
