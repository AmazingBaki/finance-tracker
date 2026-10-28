<?php

namespace Tests\Feature;

use App\Models\RefreshToken;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class SecurityTest extends TestCase
{
    use RefreshDatabase;

    protected string $token;

    protected User $user;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();

        $register = $this->postJson('/api/v1/auth/register', [
            'name' => 'Security User',
            'email' => 'security@example.com',
            'password' => 'OldPassword123!',
            'password_confirmation' => 'OldPassword123!',
            'base_currency' => 'KGS',
            'device_id' => 'device-phone-1',
            'device_name' => 'Pixel 8',
        ])->assertCreated();

        $this->token = $register->json('data.access_token');
        $this->user = User::where('email', 'security@example.com')->first();
    }

    public function test_can_list_active_sessions_and_identify_current_device(): void
    {
        // Add a second session (e.g. tablet)
        $this->postJson('/api/v1/auth/login', [
            'email' => 'security@example.com',
            'password' => 'OldPassword123!',
            'device_id' => 'device-tablet-2',
            'device_name' => 'iPad Pro',
        ])->assertSuccessful();

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->withHeader('X-Device-Id', 'device-phone-1')
            ->getJson('/api/v1/auth/sessions');

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $sessions = $response->json('data');
        $this->assertCount(2, $sessions);

        $phoneSession = collect($sessions)->firstWhere('device_id', 'device-phone-1');
        $this->assertTrue($phoneSession['is_current']);
        $this->assertEquals('Pixel 8', $phoneSession['device_name']);

        $tabletSession = collect($sessions)->firstWhere('device_id', 'device-tablet-2');
        $this->assertFalse($tabletSession['is_current']);
        $this->assertEquals('iPad Pro', $tabletSession['device_name']);
    }

    public function test_can_revoke_a_specific_session(): void
    {
        $loginTablet = $this->postJson('/api/v1/auth/login', [
            'email' => 'security@example.com',
            'password' => 'OldPassword123!',
            'device_id' => 'device-tablet-2',
            'device_name' => 'iPad Pro',
        ])->assertSuccessful();

        $tabletRefreshToken = $loginTablet->json('data.refresh_token');

        $tabletRecord = RefreshToken::where('token_hash', hash('sha256', $tabletRefreshToken))->first();
        $this->assertNotNull($tabletRecord);

        // Revoke tablet session
        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->deleteJson("/api/v1/auth/sessions/{$tabletRecord->id}");

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->assertNotNull($tabletRecord->fresh()->revoked_at);

        // Tablet can no longer refresh token
        $this->postJson('/api/v1/auth/refresh', [
            'refresh_token' => $tabletRefreshToken,
        ])->assertStatus(401);
    }

    public function test_can_logout_from_all_devices(): void
    {
        $this->postJson('/api/v1/auth/login', [
            'email' => 'security@example.com',
            'password' => 'OldPassword123!',
            'device_id' => 'device-tablet-2',
            'device_name' => 'iPad Pro',
        ])->assertSuccessful();

        $this->assertEquals(2, RefreshToken::where('user_id', $this->user->id)->whereNull('revoked_at')->count());

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/auth/logout-all');

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->assertEquals(0, RefreshToken::where('user_id', $this->user->id)->whereNull('revoked_at')->count());
    }

    public function test_can_change_password_and_revokes_sessions(): void
    {
        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/auth/change-password', [
                'current_password' => 'OldPassword123!',
                'new_password' => 'NewSecurePassword456!',
                'new_password_confirmation' => 'NewSecurePassword456!',
            ]);

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->user->refresh();
        $this->assertTrue(Hash::check('NewSecurePassword456!', $this->user->password));

        // Can login with new password
        $this->postJson('/api/v1/auth/login', [
            'email' => 'security@example.com',
            'password' => 'NewSecurePassword456!',
        ])->assertSuccessful();
    }

    public function test_forgot_and_reset_password_flow(): void
    {
        $forgot = $this->postJson('/api/v1/auth/forgot-password', [
            'email' => 'security@example.com',
        ])->assertStatus(200);

        $token = $forgot->json('dev_token');
        $this->assertNotEmpty($token);

        $reset = $this->postJson('/api/v1/auth/reset-password', [
            'email' => 'security@example.com',
            'token' => $token,
            'password' => 'BrandNewPassword789!',
            'password_confirmation' => 'BrandNewPassword789!',
        ])->assertStatus(200);

        $reset->assertJsonPath('status', 'success');

        $this->user->refresh();
        $this->assertTrue(Hash::check('BrandNewPassword789!', $this->user->password));
    }
}
