<?php

return [
    'secret' => env('JWT_SECRET') ?: env('APP_KEY'),
    'issuer' => env('JWT_ISSUER', env('APP_URL', 'finance-tracker')),
    'access_ttl_minutes' => (int) env('JWT_ACCESS_TTL', 30),
    'refresh_ttl_days' => (int) env('JWT_REFRESH_TTL', 30),
];
