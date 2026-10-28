<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('sync_mutations', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('client_mutation_id', 128);
            $table->string('entity_type', 32);
            $table->string('entity_id', 64)->nullable();
            $table->string('action', 16); // 'create', 'update', 'delete'
            $table->string('status', 16)->default('applied');
            $table->text('error_message')->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'client_mutation_id']);
            $table->index(['user_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sync_mutations');
    }
};
