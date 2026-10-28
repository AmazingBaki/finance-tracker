<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class NotificationPreference extends Model
{
    use HasFactory, HasUuids;

    protected $fillable = [
        'user_id',
        'budget_alerts',
        'loan_reminders',
        'debt_reminders',
        'goal_milestones',
        'monthly_reports',
        'recurring_reminders',
        'remind_days_before',
    ];

    protected $casts = [
        'budget_alerts' => 'boolean',
        'loan_reminders' => 'boolean',
        'debt_reminders' => 'boolean',
        'goal_milestones' => 'boolean',
        'monthly_reports' => 'boolean',
        'recurring_reminders' => 'boolean',
        'remind_days_before' => 'integer',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
