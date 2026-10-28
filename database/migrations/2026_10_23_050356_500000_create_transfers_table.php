<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('transfers', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('from_account_id')->constrained('accounts');
            $table->foreignUuid('to_account_id')->constrained('accounts');
            $table->decimal('source_amount', 19, 4);
            $table->decimal('destination_amount', 19, 4);
            $table->decimal('exchange_rate', 20, 8)->nullable();
            $table->dateTime('transaction_date');
            $table->text('description')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('transfers');
    }
};
