<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('device_tokens', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('token')->index();
            $table->string('platform', 32)->default('android'); // android, ios, web
            $table->string('device_name')->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'token']);
        });

        Schema::create('notification_preferences', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->boolean('budget_alerts')->default(true);
            $table->boolean('loan_reminders')->default(true);
            $table->boolean('debt_reminders')->default(true);
            $table->boolean('goal_milestones')->default(true);
            $table->boolean('monthly_reports')->default(true);
            $table->boolean('recurring_reminders')->default(true);
            $table->unsignedSmallInteger('remind_days_before')->default(3);
            $table->timestamps();
        });

        Schema::create('user_notifications', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained()->cascadeOnDelete();
            $table->string('type', 64)->index(); // budget_warning, budget_exceeded, loan_payment_due, debt_due_soon, debt_overdue, goal_reached, monthly_summary
            $table->string('title');
            $table->text('body');
            $table->json('data')->nullable();
            $table->boolean('is_read')->default(false)->index();
            $table->timestamp('read_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('user_notifications');
        Schema::dropIfExists('notification_preferences');
        Schema::dropIfExists('device_tokens');
    }
};
