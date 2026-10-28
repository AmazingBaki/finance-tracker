<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('financial_goals', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('currency_id')->nullable()->constrained('currencies')->nullOnDelete();
            $table->string('name', 100);
            $table->decimal('target_amount', 19, 4);
            $table->decimal('current_amount', 19, 4)->default(0);
            $table->date('target_date');
            $table->string('color', 16)->nullable();
            $table->string('icon', 64)->nullable();
            $table->string('status', 20)->default('active'); // active, completed, archived
            $table->timestamps();
            $table->softDeletes();

            $table->index(['user_id', 'status', 'target_date']);
        });

        Schema::create('goal_contributions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('goal_id')->constrained('financial_goals')->cascadeOnDelete();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('account_id')->nullable()->constrained('accounts')->nullOnDelete();
            $table->foreignUuid('transaction_id')->nullable()->constrained('transactions')->nullOnDelete();
            $table->decimal('amount', 19, 4);
            $table->dateTime('date');
            $table->string('note', 255)->nullable();
            $table->timestamps();

            $table->index(['goal_id', 'date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('goal_contributions');
        Schema::dropIfExists('financial_goals');
    }
};
