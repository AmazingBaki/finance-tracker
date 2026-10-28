<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('budgets', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('category_id')->nullable()->constrained('categories')->nullOnDelete();
            $table->foreignUuid('currency_id')->nullable()->constrained('currencies')->nullOnDelete();
            $table->string('name', 100);
            $table->decimal('amount', 19, 4);
            $table->string('period_type', 20)->default('monthly'); // monthly, yearly, custom
            $table->date('start_date');
            $table->date('end_date');
            $table->boolean('rollover_unused')->default(false);
            $table->boolean('notify_at_80')->default(true);
            $table->boolean('notify_at_100')->default(true);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['user_id', 'start_date', 'end_date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('budgets');
    }
};
