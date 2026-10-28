<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Firebase\JWT\JWT;
use Firebase\JWT\Key;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;
use Throwable;

class AuthenticateJwt
{
    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->bearerToken();

        if ($token === null) {
            return response()->json(['message' => 'Unauthenticated.'], 401);
        }

        try {
            $payload = JWT::decode($token, new Key((string) config('jwt.secret'), 'HS256'));

            if (($payload->type ?? null) !== 'access' || ($payload->iss ?? null) !== config('jwt.issuer')) {
                throw new \UnexpectedValueException('Invalid token type.');
            }

            $user = User::findOrFail($payload->sub);
            Auth::setUser($user);
            $request->setUserResolver(fn () => $user);
        } catch (Throwable) {
            return response()->json(['message' => 'Invalid or expired access token.'], 401);
        }

        return $next($request);
    }
}
