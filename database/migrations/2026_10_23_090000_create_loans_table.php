<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('loans', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('currency_id')->nullable()->constrained('currencies')->nullOnDelete();
            $table->foreignUuid('account_id')->nullable()->constrained('accounts')->nullOnDelete();
            $table->string('name', 150);
            $table->string('bank_name', 100)->nullable();
            $table->decimal('total_amount', 19, 4);
            $table->decimal('down_payment', 19, 4)->default(0);
            $table->decimal('principal_amount', 19, 4);
            $table->decimal('interest_rate', 6, 2);
            $table->unsignedInteger('term_months');
            $table->string('payment_type', 20)->default('annuity'); // 'annuity', 'differentiated'
            $table->date('start_date');
            $table->unsignedTinyInteger('payment_day')->default(1);
            $table->decimal('monthly_payment', 19, 4)->default(0);
            $table->decimal('total_interest', 19, 4)->default(0);
            $table->decimal('total_payout', 19, 4)->default(0);
            $table->decimal('paid_principal', 19, 4)->default(0);
            $table->decimal('paid_interest', 19, 4)->default(0);
            $table->string('status', 20)->default('active'); // 'active', 'paid_off', 'archived'
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['user_id', 'status']);
            $table->index(['user_id', 'start_date']);
        });

        Schema::create('loan_payments', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('loan_id')->constrained('loans')->cascadeOnDelete();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('account_id')->nullable()->constrained('accounts')->nullOnDelete();
            $table->foreignUuid('transaction_id')->nullable()->constrained('transactions')->nullOnDelete();
            $table->decimal('amount', 19, 4);
            $table->decimal('principal_part', 19, 4)->default(0);
            $table->decimal('interest_part', 19, 4)->default(0);
            $table->dateTime('payment_date');
            $table->boolean('is_early')->default(false);
            $table->string('early_type', 30)->nullable(); // 'reduce_term', 'reduce_payment'
            $table->string('notes', 255)->nullable();
            $table->timestamps();

            $table->index(['loan_id', 'payment_date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('loan_payments');
        Schema::dropIfExists('loans');
    }
};
