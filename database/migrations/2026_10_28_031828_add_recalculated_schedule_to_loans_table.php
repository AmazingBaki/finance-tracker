<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('loans', function (Blueprint $table) {
            $table->json('recalculated_schedule')->nullable()->after('paid_interest');
            $table->decimal('schedule_principal_baseline', 19, 4)->default(0)->after('recalculated_schedule');
            $table->decimal('schedule_regular_payment_baseline', 19, 4)->default(0)->after('schedule_principal_baseline');
        });
    }

    public function down(): void
    {
        Schema::table('loans', function (Blueprint $table) {
            $table->dropColumn([
                'recalculated_schedule',
                'schedule_principal_baseline',
                'schedule_regular_payment_baseline',
            ]);
        });
    }
};
