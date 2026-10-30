<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('bank_logos', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('name');
            $table->string('code', 64)->nullable()->unique();
            $table->string('logo_path')->nullable();
            $table->string('color', 16)->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::table('categories', function (Blueprint $table) {
            $table->foreignUuid('bank_logo_id')->nullable()->after('color')->constrained('bank_logos')->nullOnDelete();
        });

        Schema::table('accounts', function (Blueprint $table) {
            $table->foreignUuid('bank_logo_id')->nullable()->after('icon')->constrained('bank_logos')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('accounts', function (Blueprint $table) {
            $table->dropConstrainedForeignId('bank_logo_id');
        });

        Schema::table('categories', function (Blueprint $table) {
            $table->dropConstrainedForeignId('bank_logo_id');
        });

        Schema::dropIfExists('bank_logos');
    }
};

