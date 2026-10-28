<?php

namespace Tests\Unit;

use App\Services\FcmService;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class FcmServiceTest extends TestCase
{
    private string $credentialsPath;

    protected function setUp(): void
    {
        parent::setUp();
        $this->credentialsPath = tempnam(sys_get_temp_dir(), 'fcm-');
        file_put_contents($this->credentialsPath, '{}');
        config()->set('services.fcm.project_id', 'finance-test');
        config()->set('services.fcm.credentials', $this->credentialsPath);
    }

    protected function tearDown(): void
    {
        @unlink($this->credentialsPath);
        parent::tearDown();
    }

    public function test_it_sends_http_v1_message_with_string_data(): void
    {
        Http::preventStrayRequests();
        Http::fake([
            'https://fcm.googleapis.com/v1/projects/finance-test/messages:send' => Http::response([
                'name' => 'projects/finance-test/messages/1',
            ]),
        ]);
        $service = new class extends FcmService
        {
            protected function accessToken(string $credentialsPath): string
            {
                return 'test-access-token';
            }
        };

        $sent = $service->send('device-token', 'Бюджет', 'Достигнуто 80%', [
            'amount' => 100,
            'meta' => ['kind' => 'budget'],
        ]);

        $this->assertTrue($sent);
        Http::assertSent(fn (Request $request): bool => $request->url() === 'https://fcm.googleapis.com/v1/projects/finance-test/messages:send'
            && $request->hasHeader('Authorization', 'Bearer test-access-token')
            && $request['message']['token'] === 'device-token'
            && $request['message']['data']['amount'] === '100'
            && $request['message']['data']['meta'] === '{"kind":"budget"}'
        );
    }
}
