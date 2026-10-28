<?php

namespace Tests\Feature;

use App\Models\Account;
use App\Models\Category;
use App\Models\Currency;
use App\Models\Transaction;
use App\Models\User;
use App\Services\StatementImportService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Tests\TestCase;

class ImportTest extends TestCase
{
    use RefreshDatabase;

    protected string $token;

    protected User $user;

    protected Account $account;

    protected Category $foodCategory;

    protected Category $salaryCategory;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();

        $register = $this->postJson('/api/v1/auth/register', [
            'name' => 'Import User',
            'email' => 'import@example.com',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'base_currency' => 'KGS',
            'device_name' => 'Test phone',
        ])->assertCreated();
        $this->token = $register->json('data.access_token');
        $this->user = User::where('email', 'import@example.com')->first();

        $currency = Currency::where('code', 'KGS')->first();
        $this->account = Account::create([
            'user_id' => $this->user->id,
            'name' => 'Optima Card',
            'type' => 'bank_card',
            'currency_id' => $currency->id,
            'initial_balance' => 10000,
            'current_balance' => 10000,
        ]);

        $this->foodCategory = Category::create([
            'user_id' => $this->user->id,
            'name' => 'Продукты',
            'type' => 'expense',
            'icon' => 'cart',
            'color' => '#FF0000',
        ]);

        $this->salaryCategory = Category::create([
            'user_id' => $this->user->id,
            'name' => 'Зарплата',
            'type' => 'income',
            'icon' => 'cash',
            'color' => '#00FF00',
        ]);
    }

    public function test_can_preview_csv_statement(): void
    {
        $csvContent = implode("\n", [
            'Дата;Описание;Сумма;Тип',
            '2026-10-15;Супермаркет Глобус;1500,50;Расход',
            '2026-10-16;Начисление Зарплата за октябрь;50000;Доход',
            '2026-10-17;Яндекс Такси поездка;350;Списание',
        ]);

        $file = UploadedFile::fake()->createWithContent('statement.csv', $csvContent);

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/imports/preview', [
                'file' => $file,
                'account_id' => $this->account->id,
                'bank' => 'universal',
            ]);

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.summary.total_rows', 3)
            ->assertJsonPath('data.summary.duplicate_count', 0)
            ->assertJsonPath('data.summary.total_income', 50000)
            ->assertJsonPath('data.summary.total_expense', 1850.5);

        $rows = $response->json('data.rows');
        $this->assertCount(3, $rows);

        // Check category guessing for Globus -> Продукты
        $this->assertEquals('expense', $rows[0]['type']);
        $this->assertEquals(1500.5, $rows[0]['amount']);
        $this->assertEquals($this->foodCategory->id, $rows[0]['suggested_category_id']);

        // Check income row
        $this->assertEquals('income', $rows[1]['type']);
        $this->assertEquals(50000, $rows[1]['amount']);
        $this->assertEquals($this->salaryCategory->id, $rows[1]['suggested_category_id']);
    }

    public function test_can_parse_legacy_xls_workbook(): void
    {
        $file = new UploadedFile(
            base_path('vendor/shuchkin/simplexls/examples/books.xls'),
            'books.xls',
            'application/vnd.ms-excel',
            null,
            true,
        );

        $preview = app(StatementImportService::class)->preview(
            $file,
            $this->user,
            $this->account,
        );

        $this->assertSame('books.xls', $preview['file_name']);
        $this->assertNotEmpty($preview['headers']);
    }

    public function test_detects_existing_database_duplicate_and_file_duplicate(): void
    {
        // Pre-create existing transaction in account
        $currency = Currency::where('code', 'KGS')->first();
        Transaction::create([
            'user_id' => $this->user->id,
            'account_id' => $this->account->id,
            'currency_id' => $currency->id,
            'type' => 'expense',
            'amount' => 1200,
            'transaction_date' => '2026-10-15',
            'description' => 'Кафе Нават',
        ]);

        $csvContent = implode("\n", [
            'Дата;Описание;Сумма;Тип',
            '2026-10-15;Кафе Нават ужин;1200;Расход', // Matches existing DB transaction!
            '2026-10-18;Аптека Неман;450;Расход',
            '2026-10-18;Аптека Неман;450;Расход', // Internal file duplicate!
        ]);

        $file = UploadedFile::fake()->createWithContent('statement.csv', $csvContent);

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/imports/preview', [
                'file' => $file,
                'account_id' => $this->account->id,
            ]);

        $response->assertStatus(200);
        $rows = $response->json('data.rows');
        $this->assertCount(3, $rows);

        // Row 0 should be marked duplicate from DB
        $this->assertTrue($rows[0]['is_duplicate']);
        $this->assertFalse($rows[0]['selected']);
        $this->assertNotNull($rows[0]['duplicate_reason']);

        // Row 1 should not be duplicate
        $this->assertFalse($rows[1]['is_duplicate']);
        $this->assertTrue($rows[1]['selected']);

        // Row 2 should be duplicate within file
        $this->assertTrue($rows[2]['is_duplicate']);
        $this->assertFalse($rows[2]['selected']);
    }

    public function test_can_preview_optima_bank_template(): void
    {
        $csvContent = implode("\n", [
            'Дата операции;Описание операции;Расход (KGS);Приход (KGS);Остаток',
            '10.10.2026;GLOBUS BISHKEK;2100.00;;15400.00',
            '11.10.2026;Пополнение карты;;30000.00;45400.00',
        ]);

        $file = UploadedFile::fake()->createWithContent('optima.csv', $csvContent);

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/imports/preview', [
                'file' => $file,
                'account_id' => $this->account->id,
                'bank' => 'optima',
            ]);

        $response->assertStatus(200);
        $rows = $response->json('data.rows');
        $this->assertCount(2, $rows);

        $this->assertEquals('2026-10-10', $rows[0]['date']);
        $this->assertEquals(2100, $rows[0]['amount']);
        $this->assertEquals('expense', $rows[0]['type']);

        $this->assertEquals('2026-10-11', $rows[1]['date']);
        $this->assertEquals(30000, $rows[1]['amount']);
        $this->assertEquals('income', $rows[1]['type']);
    }

    public function test_can_confirm_import_and_update_account_balance(): void
    {
        $payload = [
            'account_id' => $this->account->id,
            'bank' => 'optima',
            'file_name' => 'statement_oct.csv',
            'rows' => [
                [
                    'date' => '2026-10-15',
                    'amount' => 1500,
                    'type' => 'expense',
                    'description' => 'Супермаркет Глобус',
                    'category_id' => $this->foodCategory->id,
                    'selected' => true,
                ],
                [
                    'date' => '2026-10-16',
                    'amount' => 50000,
                    'type' => 'income',
                    'description' => 'Зарплата',
                    'category_id' => $this->salaryCategory->id,
                    'selected' => true,
                ],
                [
                    'date' => '2026-10-17',
                    'amount' => 200,
                    'type' => 'expense',
                    'description' => 'Пропущенная строка',
                    'selected' => false, // Skipped
                ],
            ],
        ];

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/imports/confirm', $payload);

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.imported_count', 2)
            ->assertJsonPath('data.skipped_count', 1)
            ->assertJsonPath('data.total_income', 50000)
            ->assertJsonPath('data.total_expense', 1500);

        // Account initial was 10000: 10000 - 1500 + 50000 = 58500
        $this->account->refresh();
        $this->assertEquals(58500, (float) $this->account->current_balance);

        // Check statement import record in database
        $this->assertDatabaseHas('statement_imports', [
            'account_id' => $this->account->id,
            'imported_count' => 2,
            'skipped_count' => 1,
            'file_name' => 'statement_oct.csv',
        ]);
    }

    public function test_can_list_import_history(): void
    {
        $this->test_can_confirm_import_and_update_account_balance();

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->getJson('/api/v1/imports');

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $this->assertCount(1, $response->json('data'));
        $this->assertEquals('statement_oct.csv', $response->json('data.0.file_name'));
        $this->assertEquals('Optima Card', $response->json('data.0.account_name'));
    }
}
