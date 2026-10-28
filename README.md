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


