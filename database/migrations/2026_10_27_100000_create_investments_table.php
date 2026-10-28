<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('investments', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('currency_id')->constrained();
            $table->foreignUuid('account_id')->nullable()->constrained()->nullOnDelete();
            $table->string('type', 32); // deposit, bond, stock, other
            $table->string('title'); // Bank name or Bond issuer
            $table->decimal('amount', 16, 4); // Investment amount
            $table->decimal('interest_rate', 8, 4); // Annual interest rate (%)
            $table->date('start_date'); // Date of investment
            $table->date('end_date')->nullable(); // Maturity / completion date
            $table->string('payout_period', 32)->default('at_maturity'); // monthly, quarterly, semi_annual, annual, at_maturity
            $table->boolean('is_capitalized')->default(false);
            $table->text('notes')->nullable();
            $table->string('status', 32)->default('active'); // active, closed
            $table->timestamps();
            $table->softDeletes();

            $table->index(['user_id', 'status']);
            $table->index(['user_id', 'type']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('investments');
    }
};
