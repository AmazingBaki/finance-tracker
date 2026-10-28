<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('exchange_rates', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('from_currency_id')->constrained('currencies')->cascadeOnDelete();
            $table->foreignUuid('to_currency_id')->constrained('currencies')->cascadeOnDelete();
            $table->decimal('rate', 20, 8);
            $table->date('rate_date');
            $table->string('source', 30)->default('auto'); // 'auto', 'manual', 'nbkr', 'cbr'
            $table->foreignUuid('user_id')->nullable()->constrained('users')->cascadeOnDelete();
            $table->boolean('is_custom')->default(false);
            $table->timestamps();

            $table->index(['user_id', 'from_currency_id', 'to_currency_id', 'rate_date'], 'user_rate_lookup_idx');
            $table->index(['from_currency_id', 'to_currency_id', 'rate_date'], 'system_rate_lookup_idx');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('exchange_rates');
    }
};
