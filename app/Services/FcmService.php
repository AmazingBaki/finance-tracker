<?php

namespace App\Services;

use Google\Auth\Credentials\ServiceAccountCredentials;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class FcmService
{
    /**
     * Send push notification to a single device token.
     *
     * @param  array<string, mixed>  $data
     */
    public function send(string $token, string $title, string $body, array $data = []): bool
    {
        $projectId = config('services.fcm.project_id');
        $credentialsPath = config('services.fcm.credentials');

        if (! is_string($projectId) || $projectId === '' || ! is_string($credentialsPath) || ! is_file($credentialsPath)) {
            Log::info('[FCM Sim] Firebase credentials are not configured', [
                'title' => $title,
                'token_suffix' => mb_substr($token, -8),
            ]);

            return true;
        }

        try {
            $accessToken = $this->accessToken($credentialsPath);
            $stringData = collect($data)->mapWithKeys(fn (mixed $value, string $key): array => [
                $key => is_scalar($value) || $value === null
                    ? (string) $value
                    : json_encode($value, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
            ])->all();

            $response = Http::withToken($accessToken)
                ->acceptJson()
                ->connectTimeout(3)
                ->timeout(10)
                ->post("https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send", [
                    'message' => [
                        'token' => $token,
                        'notification' => [
                            'title' => $title,
                            'body' => $body,
                        ],
                        'data' => $stringData,
                        'android' => [
                            'priority' => 'high',
                            'notification' => ['sound' => 'default'],
                        ],
                        'apns' => [
                            'payload' => [
                                'aps' => ['sound' => 'default'],
                            ],
                        ],
                    ],
                ],
                );

            if ($response->successful()) {
                Log::info('[FCM] Push sent successfully', [
                    'token_suffix' => mb_substr($token, -8),
                ]);

                return true;
            }

            Log::warning('[FCM] Push failed', [
                'status' => $response->status(),
                'response' => $response->json(),
                'token_suffix' => mb_substr($token, -8),
            ]);

            return false;
        } catch (\Throwable $e) {
            Log::error('[FCM] Exception sending push', [
                'exception' => $e,
                'token_suffix' => mb_substr($token, -8),
            ]);

            return false;
        }
    }

    /**
     * Send push notification to multiple device tokens.
     *
     * @param  array<string>  $tokens
     * @param  array<string, mixed>  $data
     * @return int count of successfully sent notifications
     */
    public function sendToTokens(array $tokens, string $title, string $body, array $data = []): int
    {
        $successCount = 0;
        foreach ($tokens as $token) {
            if ($this->send($token, $title, $body, $data)) {
                $successCount++;
            }
        }

        return $successCount;
    }

    protected function accessToken(string $credentialsPath): string
    {
        $credentials = new ServiceAccountCredentials(
            ['https://www.googleapis.com/auth/firebase.messaging'],
            $credentialsPath,
        );
        $token = $credentials->fetchAuthToken();

        if (! isset($token['access_token']) || ! is_string($token['access_token'])) {
            throw new \RuntimeException('Firebase access token was not returned.');
        }

        return $token['access_token'];
    }
}
