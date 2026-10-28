<?php

namespace Tests\Feature;

use App\Models\Currency;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class GoogleAuthTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();
    }

    public function test_google_auth_creates_new_user_with_kgs_currency(): void
    {
        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'mock_token_123',
            'google_id' => '109876543210987654321',
            'email' => 'newgoogleuser@example.com',
            'name' => 'Google Newbie',
            'device_id' => 'test-device-1',
            'device_name' => 'Pixel 8',
        ]);

        $response->assertOk()
            ->assertJsonStructure([
                'data' => [
                    'user' => [
                        'id',
                        'name',
                        'email',
                        'google_id',
                        'base_currency',
                    ],
                    'access_token',
                    'refresh_token',
                    'expires_in',
                    'token_type',
                ],
            ]);

        $user = User::query()->where('email', 'newgoogleuser@example.com')->first();
        $this->assertNotNull($user);
        $this->assertEquals('109876543210987654321', $user->google_id);
        $this->assertEquals('Google Newbie', $user->name);
        $this->assertNotNull($user->baseCurrency);
        $this->assertEquals('KGS', $user->baseCurrency->code);
    }

    public function test_google_auth_links_existing_user_by_email(): void
    {
        $existing = User::create([
            'name' => 'Existing User',
            'email' => 'existing@example.com',
            'password' => bcrypt('Secret123!'),
            'base_currency_id' => Currency::where('code', 'USD')->first()->id,
            'timezone' => 'Asia/Bishkek',
        ]);

        $this->assertNull($existing->google_id);

        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'mock_token_link',
            'google_id' => 'google_sub_99999',
            'email' => 'existing@example.com',
            'name' => 'Existing User Google',
        ]);

        $response->assertOk();
        $existing->refresh();

        $this->assertEquals('google_sub_99999', $existing->google_id);
        $this->assertNotNull($existing->email_verified_at);
    }

    public function test_google_auth_authenticates_existing_user_by_google_id(): void
    {
        $existing = User::create([
            'name' => 'Google Already User',
            'email' => 'already@example.com',
            'google_id' => 'google_sub_already_123',
            'password' => bcrypt('Secret123!'),
            'base_currency_id' => Currency::where('code', 'KGS')->first()->id,
            'timezone' => 'Asia/Bishkek',
        ]);

        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'mock_token_login',
            'google_id' => 'google_sub_already_123',
            'email' => 'already@example.com',
        ]);

        $response->assertOk()
            ->assertJsonPath('data.user.id', $existing->id);
    }

    public function test_google_auth_verifies_via_http_fake(): void
    {
        Http::fake([
            'https://oauth2.googleapis.com/tokeninfo*' => Http::response([
                'sub' => 'google_verified_12345',
                'email' => 'verified@google.com',
                'email_verified' => 'true',
                'name' => 'Verified Tester',
            ], 200),
        ]);

        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'real_like_jwt_token_from_google',
        ]);

        $response->assertOk()
            ->assertJsonPath('data.user.email', 'verified@google.com')
            ->assertJsonPath('data.user.name', 'Verified Tester');

        $user = User::where('email', 'verified@google.com')->first();
        $this->assertNotNull($user);
        $this->assertEquals('google_verified_12345', $user->google_id);
    }

    public function test_google_auth_fails_with_invalid_token(): void
    {
        Http::fake([
            'https://oauth2.googleapis.com/tokeninfo*' => Http::response([
                'error_description' => 'Invalid Value',
            ], 400),
        ]);

        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'invalid_token_xyz',
        ]);

        $response->assertStatus(422)
            ->assertJsonStructure(['message', 'errors']);
    }
}
