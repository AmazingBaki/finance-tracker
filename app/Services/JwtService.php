<?php

namespace App\Services;

use App\Models\RefreshToken;
use App\Models\User;
use Firebase\JWT\JWT;
use Illuminate\Support\Str;
use RuntimeException;

class JwtService
{
    public function createAccessToken(User $user): string
    {
        $now = now();
        $secret = (string) config('jwt.secret');

        if ($secret === '') {
            throw new RuntimeException('JWT secret is not configured.');
        }

        return JWT::encode([
            'iss' => config('jwt.issuer'),
            'sub' => $user->getKey(),
            'jti' => (string) Str::uuid(),
            'type' => 'access',
            'iat' => $now->timestamp,
            'exp' => $now->copy()->addMinutes(config('jwt.access_ttl_minutes'))->timestamp,
        ], $secret, 'HS256');
    }

    public function createTokenPair(User $user, ?string $deviceId = null, ?string $deviceName = null): array
    {
        $plainRefreshToken = Str::random(80);

        RefreshToken::create([
            'user_id' => $user->id,
            'token_hash' => hash('sha256', $plainRefreshToken),
            'device_id' => $deviceId,
            'device_name' => $deviceName,
            'expires_at' => now()->addDays(config('jwt.refresh_ttl_days')),
        ]);

        return [
            'token_type' => 'Bearer',
            'access_token' => $this->createAccessToken($user),
            'expires_in' => config('jwt.access_ttl_minutes') * 60,
            'refresh_token' => $plainRefreshToken,
        ];
    }
}
