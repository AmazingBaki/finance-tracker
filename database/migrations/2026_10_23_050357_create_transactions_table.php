<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('transactions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('account_id')->constrained('accounts');
            $table->foreignUuid('category_id')->nullable()->constrained('categories')->nullOnDelete();
            $table->foreignUuid('currency_id')->constrained('currencies');
            $table->foreignUuid('transfer_id')->nullable()->constrained('transfers')->cascadeOnDelete();
            $table->string('type', 16);
            $table->decimal('amount', 19, 4);
            $table->decimal('exchange_rate', 20, 8)->nullable();
            $table->decimal('amount_in_base_currency', 19, 4)->nullable();
            $table->dateTime('transaction_date');
            $table->string('merchant')->nullable();
            $table->text('description')->nullable();
            $table->timestamps();
            $table->softDeletes();
            $table->index(['user_id', 'transaction_date']);
            $table->index(['account_id', 'transaction_date']);
            $table->index(['category_id', 'transaction_date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('transactions');
    }
};
